package de.baupilot.app

import de.baupilot.capture.LiveStep
import de.baupilot.capture.StepKeys
import de.baupilot.capture.StepStatus
import de.baupilot.data.Defect
import de.baupilot.data.Project
import de.baupilot.data.RepositoryException
import de.baupilot.data.Trade
import de.baupilot.screens.ScreenCopy
import kotlinx.serialization.Serializable
import kotlinx.serialization.SerializationException
import kotlinx.serialization.json.Json

/** The check lists of a created project (`fixtures/project-checklists.json`): per trade its checks with their steps. */
@Serializable
data class ProjectChecklists(val trades: Map<String, List<Check>>) {
    /** docs/haus-fragen.md: `projects.basement` „no“ drops the Rohbau check Kellerabdichtung. */
    fun withoutBasement(): ProjectChecklists =
        copy(trades = trades.mapValues { (trade, checks) -> if (trade == "shell") checks.filter { it.id != "basementSealing" } else checks })

    @Serializable
    data class Step(val label: String, val text: String)

    @Serializable
    data class Check(val id: String, val name: String, val steps: List<Step>)

    companion object {
        const val ASSET_PATH = "project-checklists.json"
        private val json = Json { ignoreUnknownKeys = true }

        /** No text (no asset) gives no check lists, so a created project has no inspections. */
        fun parse(text: String?): ProjectChecklists = try {
            if (text == null) ProjectChecklists(emptyMap()) else json.decodeFromString(serializer(), text)
        } catch (e: SerializationException) {
            throw RepositoryException.Decoding(ASSET_PATH)
        }
    }
}

/** One trade's inspection in a created project: its checks, then the sign-off or the signed protocol. */
data class ProjectInspectionModel(
    val tradeId: String,
    val title: String,
    val subtitle: String,
    val rows: List<Row>,
    val canSign: Boolean,
    val signed: Boolean,
    /** docs/eigene-pruefpunkte.md: the trade's saved own points. */
    val ownPoints: List<OwnPoint> = emptyList(),
) {
    data class Row(
        val id: String,
        val name: String,
        val sub: String,
        val statusLabel: String,
        val status: ElementStatus,
        val target: AppRoute,
    )
}

/** The inspections of a created project, built from its own step, defect and inspection records. */
internal class ProjectInspections(
    private val checklists: ProjectChecklists,
    private val project: Project,
    private val trades: List<Trade>,
    /** The firm with the order per trade. */
    private val firms: Map<String, String>,
    private val defects: List<Defect>,
    private val steps: List<LiveStep>,
    /** docs/eigene-pruefpunkte.md: the project's own points (they count as checked). */
    private val ownPoints: List<OwnPoint> = emptyList(),
    /** The rows of the signed inspections. */
    private val signed: List<InspectionTradeRow>,
    private val statusLabel: (String) -> String,
    /** „14.12.2026“. */
    private val today: String,
) {
    private val recorded = trades.associate { it.id to LiveStatus.elementSteps(it.id, steps) }

    private fun checks(trade: Trade) = checklists.trades[trade.id].orEmpty()

    private fun statuses(trade: Trade, check: ProjectChecklists.Check): List<StepStatus?> {
        val own = recorded[trade.id]?.get(check.id).orEmpty()
        return check.steps.indices.map { own[it + 1] }
    }

    private fun all(trade: Trade) = checks(trade).flatMap { statuses(trade, it) }

    private fun own(trade: Trade) = ownPoints.filter { it.tradeId == trade.id && it.status != null }

    private fun signedRow(trade: Trade) = signed.firstOrNull {
        it.tradeId == trade.id && (it.status == InspectionStatus.Accepted || it.status == InspectionStatus.Reserved)
    }

    private fun checked(done: Int, total: Int) = "$done von $total geprüft"

    fun rows(): List<InspectionTradeRow> = trades.sortedBy { it.phase }.mapNotNull { trade ->
        val all = all(trade)
        if (all.isEmpty()) return@mapNotNull null
        val route = AppRoute.Inspection(trade.id)
        signedRow(trade)?.let { return@mapNotNull it.copy(name = trade.name, target = route) }
        val done = all.count { it != null }
        InspectionTradeRow(
            tradeId = trade.id,
            name = trade.name,
            subtitle = if (done == 0) "${all.size} Prüfschritte" else checked(done, all.size),
            status = if (done == 0) InspectionStatus.Planned else InspectionStatus.Today,
            statusLabel = if (done == 0) statusLabel("planned") else LiveStatus.RUNNING,
            target = route,
        )
    }

    fun models(): Map<String, ProjectInspectionModel> = trades.filter { checks(it).isNotEmpty() }.associate { trade ->
        val rows = checks(trade).map { check ->
            val statuses = statuses(trade, check)
            val bad = statuses.count { it == StepStatus.DEFECT }
            val done = statuses.count { it != null }
            val status = when {
                bad > 0 -> ElementStatus.Defect
                done == 0 -> ElementStatus.Open
                done == statuses.size -> ElementStatus.Ok
                else -> ElementStatus.Now
            }
            val next = statuses.indexOf(null).takeIf { it >= 0 } ?: statuses.indexOf(StepStatus.DEFECT).coerceAtLeast(0)
            ProjectInspectionModel.Row(
                id = check.id,
                name = check.name,
                sub = if (done == 0) "${statuses.size} Prüfschritte" else checked(done, statuses.size),
                statusLabel = when (status) {
                    ElementStatus.Defect -> LiveStatus.defectLabel(bad)
                    ElementStatus.Ok -> statusLabel("ok")
                    ElementStatus.Now -> LiveStatus.RUNNING
                    ElementStatus.Open -> statusLabel("open")
                },
                status = status,
                target = AppRoute.InspectionStep(trade.id, check.id, next + 1),
            )
        }
        val all = all(trade)
        val own = own(trade)
        trade.id to ProjectInspectionModel(
            tradeId = trade.id,
            title = trade.name,
            subtitle = checked(all.count { it != null } + own.size, all.size + own.size),
            rows = rows,
            canSign = all.any { it != null } || own.isNotEmpty(),
            signed = signedRow(trade) != null,
            ownPoints = own,
        )
    }

    fun stepScreens(): Map<AppRoute, StepModel> {
        val out = LinkedHashMap<AppRoute, StepModel>()
        for (trade in trades) for (check in checks(trade)) {
            val first = check.steps.firstOrNull() ?: continue
            val base = StepModel(
                route = AppRoute.InspectionStep(trade.id, check.id, 1),
                counter = "1 / ${check.steps.size}",
                title = check.name,
                subtitle = trade.name,
                done = emptyList(),
                current = StepCurrent(1, first.label, first.text, photoCaption = "", addPhotoLabel = "Foto"),
                guideLabel = "",
                defectLabel = statusLabel("defect"),
                okLabel = statusLabel("ok"),
                next = check.steps.drop(1).mapIndexed { index, step -> StepNextRow("${index + 2}", step.label) },
                defectTarget = AppRoute.NewDefect,
                progress = 0.5f / check.steps.size,
            )
            val screens = LiveStatus.stepScreens(base, null, steps, check.steps.map { it.label }, statusLabel("ok"), statusLabel("open"))
            for ((route, model) in screens) {
                out[route] = model.copy(
                    current = model.current.copy(text = check.steps[route.step - 1].text),
                    photos = steps.firstOrNull { it.key == StepKeys.of(route) }?.photos ?: 0,
                    photoFiles = steps.firstOrNull { it.key == StepKeys.of(route) }?.photoFiles.orEmpty(),
                )
            }
        }
        return out
    }

    /** The defect form of a step: the form's severities and dates, nothing of the prototype's defect. */
    fun defectForms(form: DefectFormModel): Map<AppRoute, DefectFormModel> {
        val out = LinkedHashMap<AppRoute, DefectFormModel>()
        for (trade in trades) for (check in checks(trade)) check.steps.forEachIndexed { index, step ->
            out[AppRoute.InspectionStep(trade.id, check.id, index + 1)] = form.copy(
                tradeId = trade.id,
                context = "${trade.name} · ${check.name}",
                finding = step.label,
                description = "",
                photosLabel = "Fotos",
                photoLabels = emptyList(),
                initialDeadline = 0,
                responsible = firms[trade.id] ?: "Noch offen",
                notifyInitial = false,
                ownProject = true,
            )
        }
        return out
    }

    fun signOffs(): Map<String, SignOffModel> {
        val out = LinkedHashMap<String, SignOffModel>()
        for (trade in trades) {
            val all = all(trade)
            val done = all.count { it != null }
            if (done == 0 && own(trade).isEmpty()) continue
            val open = defects.filter { it.tradeId == trade.id }
            val missing = all.size - done
            val reservation = buildString {
                append(
                    if (open.isEmpty()) "Es sind keine offenen Mängel erfasst."
                    else "Die Abnahme erfolgt unter Vorbehalt der aufgeführten Mängel und Fristen.",
                )
                if (missing > 0) append(" $missing von ${all.size} Prüfschritten ${if (missing == 1) "wurde" else "wurden"} nicht geprüft.")
            }
            out[trade.id] = SignOffModel(
                inspectionId = trade.id,
                title = "Abnahme abschließen",
                subtitle = "${trade.name} · $today",
                stats = listOf(
                    SignOffStat("$done", "geprüft", CountTone.Surface),
                    SignOffStat("${all.count { it == StepStatus.OK }}", "in Ordnung", CountTone.Ok),
                    SignOffStat("${open.size}", if (open.size == 1) "Mangel" else "Mängel", CountTone.Error),
                ),
                reservedHeading = ScreenCopy.AbnSignatur.RESERVED,
                defects = open.map {
                    SignOffDefect(
                        it.title,
                        it.severity.orEmpty(),
                        "${ScreenCopy.AbnSignatur.DUE_PREFIX} ${it.deadlineLabel.removePrefix("Frist ")}",
                    )
                },
                reservation = reservation,
                craftsmanLabel = ScreenCopy.AbnSignatur.CRAFTSMAN,
                craftsmanName = firms[trade.id] ?: "Nicht benannt",
                craftsmanStatus = "",
                ownerLabel = "Bauherr · ${project.owner.name}",
                signHereLabel = ScreenCopy.AbnSignatur.SIGN_HERE,
                signatureLabel = ScreenCopy.AbnSignatur.SIGNATURE,
                finishLabel = ScreenCopy.AbnSignatur.FINISH,
                note = "Das Protokoll wird als PDF gespeichert",
                finishTarget = NavigationTarget.Push(AppRoute.Inspection(trade.id)),
                craftsmanSample = false,
                checkedOf = checked(done, all.size),
            )
        }
        return out
    }
}
