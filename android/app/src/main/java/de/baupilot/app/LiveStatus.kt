package de.baupilot.app

import de.baupilot.capture.LiveStep
import de.baupilot.capture.StepKeys
import de.baupilot.capture.StepStatus
import java.time.LocalDate

/**
 * F2 (R22): the read models that follow the captured `steps` records. Every function is pure and returns its input
 * unchanged when no step concerns it, so a store without records shows exactly the fixture. The frozen design texts
 * are kept; only their numbers are replaced (`"7 von 12 geprüft"` → `"8 von 12 geprüft"`).
 */
object LiveStatus {
    private val ELEMENT_STEP = Regex("^([^/]+)/element/([^/]+)/step/([1-9][0-9]*)$")
    private val ELEMENT_NUMBER = Regex("^[A-Za-z]+([1-9][0-9]*)$")
    private val STEP_LABEL = Regex("^Schritt ([1-9][0-9]*)/[1-9][0-9]*$")
    private val NUMBER = Regex("[0-9]+")
    private val TRAILING_COUNT = Regex("[0-9]+ / [0-9]+$")

    /** Overview labels a first capture turns into [RUNNING]: the row has not started in the fixture. */
    private val NOT_STARTED = setOf("Offen", "Geplant", "Heute")
    const val RUNNING = "Läuft"

    /** "1 Mangel", "2 Mängel" (the singular is the fixture's). */
    fun defectLabel(count: Int): String = if (count == 1) "1 Mangel" else "$count Mängel"

    /** "Schritt k/n", the label of an element in progress (fixture F8). */
    fun stepLabel(step: Int, total: Int): String = "Schritt $step/$total"

    /** Replaces the numbers of [text] in order; numbers beyond [values] stay. */
    fun withNumbers(text: String, vararg values: Int): String {
        var index = 0
        return NUMBER.replace(text) { match -> values.getOrNull(index++)?.toString() ?: match.value }
    }

    /** Step statuses per element of [tradeId] from the steps: element id → (step number → status). */
    fun elementSteps(tradeId: String, steps: List<LiveStep>): Map<String, Map<Int, StepStatus>> {
        val byElement = LinkedHashMap<String, MutableMap<Int, StepStatus>>()
        for (step in steps) {
            val status = step.status ?: continue
            val match = ELEMENT_STEP.matchEntire(step.key) ?: continue
            if (match.groupValues[1] != tradeId) continue
            byElement.getOrPut(match.groupValues[2]) { LinkedHashMap() }[match.groupValues[3].toInt()] = status
        }
        return byElement
    }

    /** The fixture's steps of an element, from its row (if shown) or its progress segment; index 0 is step 1. */
    private fun baseline(row: ElementRow?, segment: ElementStatus?, total: Int): List<StepStatus?> {
        val status = row?.status ?: segment ?: ElementStatus.Open
        return when (status) {
            ElementStatus.Ok -> List(total) { StepStatus.OK }
            // Fixture F2: the defect is in step 1 ("F2 · Wohnen · Schritt 1"), the element counts as checked.
            ElementStatus.Defect -> List(total) { if (it == 0) StepStatus.DEFECT else StepStatus.OK }
            ElementStatus.Now -> {
                val next = STEP_LABEL.matchEntire(row?.label.orEmpty())?.groupValues?.get(1)?.toInt() ?: 1
                List(total) { if (it < next - 1) StepStatus.OK else null }
            }
            ElementStatus.Open -> List(total) { null }
        }
    }

    private fun merged(base: List<StepStatus?>, recorded: Map<Int, StepStatus>?): List<StepStatus?> =
        if (recorded == null) base else base.mapIndexed { index, status -> recorded[index + 1] ?: status }

    private fun statusOf(steps: List<StepStatus?>): ElementStatus = when {
        StepStatus.DEFECT in steps -> ElementStatus.Defect
        steps.all { it == StepStatus.OK } -> ElementStatus.Ok
        steps.any { it != null } -> ElementStatus.Now
        else -> ElementStatus.Open
    }

    /** Position of an element in the progress bar: F1 is 0 (the fixture orders the segments by number). */
    private fun indexOf(id: String): Int? = ELEMENT_NUMBER.matchEntire(id)?.groupValues?.get(1)?.toInt()?.minus(1)

    /**
     * The element list (AbnElemente): status and label per element, the progress segments, the counter, the chips
     * and "Weiter". [total] is the number of steps per element; [okLabel] and [openLabel] are the overview labels.
     */
    fun elements(
        model: ElementsModel,
        steps: List<LiveStep>,
        total: Int,
        okLabel: String,
        openLabel: String,
    ): ElementsModel {
        val recorded = elementSteps(model.tradeId, steps)
        if (recorded.isEmpty()) return model
        val rows = model.floors.flatMap { it.items }.associateBy { it.id }
        val prefix = rows.keys.firstOrNull()?.takeWhile { it.isLetter() }.orEmpty()

        fun stepsOf(id: String): List<StepStatus?> =
            merged(baseline(rows[id], indexOf(id)?.let { model.progress.getOrNull(it) }, total), recorded[id])

        fun live(row: ElementRow): ElementRow {
            if (row.id !in recorded) return row
            val statuses = stepsOf(row.id)
            val status = statusOf(statuses)
            val label = when (status) {
                ElementStatus.Ok -> okLabel
                ElementStatus.Defect -> defectLabel(statuses.count { it == StepStatus.DEFECT })
                ElementStatus.Now -> stepLabel(statuses.indexOf(null) + 1, total)
                ElementStatus.Open -> openLabel
            }
            if (status == row.status && label == row.label) return row
            val target = when (status) {
                ElementStatus.Now -> AppRoute.InspectionStep(model.tradeId, row.id, statuses.indexOf(null) + 1)
                ElementStatus.Defect -> if (row.status == ElementStatus.Defect) row.target else AppRoute.NewDefect
                else -> null
            }
            return row.copy(label = label, status = status, target = target)
        }

        val floors = model.floors.map { floor -> floor.copy(items = floor.items.map(::live)) }
        val progress = model.progress.mapIndexed { index, segment ->
            val id = "$prefix${index + 1}"
            if (id !in recorded) {
                segment
            } else {
                statusOf(stepsOf(id)).let { if (it == ElementStatus.Now) ElementStatus.Open else it }
            }
        }
        val checked = progress.count { it != ElementStatus.Open }
        val defects = progress.count { it == ElementStatus.Defect }
        val chips = model.chips.mapIndexed { index, chip ->
            when (index) {
                0 -> withNumbers(chip, progress.size)
                1 -> withNumbers(chip, progress.size - checked)
                2 -> withNumbers(chip, defects)
                else -> chip
            }
        }
        val now = floors.flatMap { it.items }.firstOrNull { it.status == ElementStatus.Now && it.target != null }
        val previous = model.floors.flatMap { it.items }.firstOrNull { it.target == model.nextTarget }
        val nextLabel = if (now != null && previous != null && now.id != previous.id) {
            model.nextLabel.removeSuffix("${previous.id} · ${previous.room}") + "${now.id} · ${now.room}"
        } else {
            model.nextLabel
        }
        return model.copy(
            counter = withNumbers(model.counter, checked, progress.size),
            progress = progress,
            chips = chips,
            floors = floors,
            nextLabel = nextLabel,
            nextTarget = now?.target ?: model.nextTarget,
        )
    }

    /**
     * M9 W17: the elements "Alle n" adds to each floor. Floor i holds the elements i·n+1 … i·n+n (EG F1–F6, OG F7–F12, as
     * the fixture numbers them); the listed ones are left out. The status is the progress segment; the prototype has no
     * room or type for them, so the row shows the id only. M10 N1: a row opens its step 1 when [stepRoutes] holds it.
     */
    fun floorMore(
        model: ElementsModel,
        okLabel: String,
        defectLabel: String,
        openLabel: String,
        stepRoutes: Set<AppRoute> = emptySet(),
    ): ElementsModel {
        val prefix = model.floors.flatMap { it.items }.firstOrNull()?.id?.takeWhile { it.isLetter() } ?: return model
        return model.copy(
            floors = model.floors.mapIndexed { index, floor ->
                val size = NUMBER.find(floor.moreLabel)?.value?.toIntOrNull() ?: return@mapIndexed floor
                val listed = floor.items.map { it.id }.toSet()
                val more = (index * size + 1..index * size + size).mapNotNull { number ->
                    val id = "$prefix$number"
                    if (id in listed) return@mapNotNull null
                    val status = model.progress.getOrNull(number - 1) ?: return@mapNotNull null
                    val label = when (status) {
                        ElementStatus.Ok -> okLabel
                        ElementStatus.Defect -> defectLabel
                        else -> openLabel
                    }
                    val first = AppRoute.InspectionStep(model.tradeId, id, 1)
                    ElementRow(id = id, room = id, type = "", label = label, status = status, target = first.takeIf { it in stepRoutes })
                }
                floor.copy(more = more)
            },
        )
    }

    /**
     * The step screens of the element of [base] (AbnPruefung), one per step (F4). [labels] are the step titles in
     * order; the fixture step keeps its card, the others take their title from [labels] and the photo texts of
     * [base]. Done rows show the captured status; `nextOpen` is the first later step without a status. Without [elements]
     * (M10 N1: a check of another trade) every step starts open.
     */
    fun stepScreens(
        base: StepModel,
        elements: ElementsModel?,
        steps: List<LiveStep>,
        labels: List<String>,
        okLabel: String,
        openLabel: String,
    ): Map<AppRoute.InspectionStep, StepModel> {
        val total = labels.size
        val route = base.route
        val row = elements?.floors?.flatMap { it.items }?.firstOrNull { it.id == route.elementId }
        val segment = elements?.let { indexOf(route.elementId)?.let { index -> it.progress.getOrNull(index) } }
        val baseline = baseline(row, segment, total)
        val recorded = elementSteps(route.tradeId, steps)[route.elementId].orEmpty()
        val statuses = merged(baseline, recorded)
        val photos = elementPhotos(route, steps)

        fun meta(step: Int): String {
            val fixture = base.done.getOrNull(step - 1)?.meta
            if (step !in recorded && fixture != null) return fixture
            val label = when (statuses[step - 1]) {
                StepStatus.OK -> okLabel
                StepStatus.DEFECT -> base.defectLabel
                null -> return openLabel
            }
            return when (val count = photos[step] ?: 0) {
                0 -> label
                1 -> "$label · 1 Foto"
                else -> "$label · $count Fotos"
            }
        }

        fun nextOpen(step: Int): AppRoute.InspectionStep? =
            ((step + 1)..total).firstOrNull { statuses[it - 1] == null }?.let { AppRoute.InspectionStep(route.tradeId, route.elementId, it) }

        return (1..total).associate { n ->
            val stepRoute = AppRoute.InspectionStep(route.tradeId, route.elementId, n)
            val done = (1 until n).map { StepDoneRow(labels[it - 1], meta(it)) }
            val model = if (n == base.current.n) {
                base.copy(done = if (recorded.keys.any { it < n }) done else base.done, nextOpen = nextOpen(n))
            } else {
                base.copy(
                    route = stepRoute,
                    counter = withNumbers(base.counter, n, total),
                    done = done,
                    current = base.current.copy(n = n, title = labels[n - 1], text = ""),
                    next = ((n + 1)..total).map { StepNextRow(it.toString(), labels[it - 1]) },
                    progress = (n - 0.5f) / total,
                    nextOpen = nextOpen(n),
                )
            }
            stepRoute to model
        }
    }

    private fun elementPhotos(route: AppRoute.InspectionStep, steps: List<LiveStep>): Map<Int, Int> =
        steps.mapNotNull { step ->
            val match = ELEMENT_STEP.matchEntire(step.key) ?: return@mapNotNull null
            if (match.groupValues[1] != route.tradeId || match.groupValues[2] != route.elementId) return@mapNotNull null
            match.groupValues[3].toInt() to step.photos
        }.toMap()

    /**
     * "Abnahmen je Gewerk": the element counter of [elements]' trade follows the live elements, and a planned trade
     * with a step captured [today] shows [todayLabel].
     */
    fun inspections(
        model: InspectionsModel,
        steps: List<LiveStep>,
        elements: ElementsModel,
        today: LocalDate,
        todayLabel: String,
    ): InspectionsModel {
        if (steps.isEmpty()) return model
        val checked = elements.progress.count { it != ElementStatus.Open }
        val capturedToday = steps.filter { it.capturedOn == today }.map { it.tradeId }.toSet()
        return model.copy(
            rows = model.rows.map { row ->
                var next = row
                if (row.tradeId == elements.tradeId && elementSteps(row.tradeId, steps).isNotEmpty()) {
                    next = next.copy(subtitle = TRAILING_COUNT.replace(row.subtitle, "$checked / ${elements.progress.size}"))
                }
                if (row.status == InspectionStatus.Planned && row.tradeId in capturedToday) {
                    next = next.copy(status = InspectionStatus.Today, statusLabel = todayLabel)
                }
                next
            },
        )
    }

    /**
     * The badge of an overview row that links to a check, a room or a check item: a captured defect shows
     * "n Mangel/Mängel", any other capture turns a row that had not started into [RUNNING]. `null` keeps [label].
     */
    fun rowLabel(target: AppRoute?, label: String, steps: List<LiveStep>): String? {
        // M10 N1: a row opening step 1 of a check counts every step of that check.
        val key = when (target) {
            is AppRoute.InspectionStep -> "${target.tradeId}/element/${target.elementId}"
            null -> return null
            else -> StepKeys.of(target) ?: return null
        }
        val captured = steps.filter { it.key == key || it.key.startsWith("$key/") }
        if (captured.isEmpty()) return null
        val defects = captured.count { it.status == StepStatus.DEFECT }
        return when {
            defects > 0 -> defectLabel(defects)
            label in NOT_STARTED -> RUNNING
            else -> null
        }
    }

    /** Sanitär, Estrich, Fliesen, Maler (M6 overviews) with live badges. */
    fun overview(model: TradeOverviewModel, steps: List<LiveStep>, tone: (String) -> OverviewTone?): TradeOverviewModel {
        if (steps.isEmpty()) return model
        return model.copy(
            groups = model.groups.map { group ->
                group.copy(
                    rows = group.rows.map { row ->
                        val label = rowLabel(row.target, row.statusLabel, steps) ?: return@map row
                        row.copy(statusLabel = label, tone = tone(label) ?: row.tone)
                    },
                )
            },
        )
    }

    /** Elektro overview with live badges. */
    fun electrical(model: ElectricalOverviewModel, steps: List<LiveStep>, tone: (String) -> ElectricalTone?): ElectricalOverviewModel {
        if (steps.isEmpty()) return model
        return model.copy(
            groups = model.groups.map { group ->
                group.copy(
                    rows = group.rows.map { row ->
                        val label = rowLabel(row.target, row.statusLabel, steps) ?: return@map row
                        row.copy(statusLabel = label, tone = tone(label) ?: row.tone)
                    },
                )
            },
        )
    }
}
