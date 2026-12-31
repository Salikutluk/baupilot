package de.baupilot.app

import de.baupilot.capture.LiveStep
import de.baupilot.capture.PdfSource
import de.baupilot.capture.Preferences
import de.baupilot.data.DocumentDetails
import de.baupilot.data.BackendRepository
import de.baupilot.data.DefectFormCheck
import de.baupilot.data.DrainSlopeDto
import de.baupilot.data.DokumenteScreenText
import de.baupilot.data.ElectricalOverviewDto
import de.baupilot.data.ElementsCheck
import de.baupilot.data.EmptyScreenText
import de.baupilot.data.Fact
import de.baupilot.data.FlatnessCheckDto
import de.baupilot.data.GewerkScreenText
import de.baupilot.data.HomeScreenText
import de.baupilot.data.LoginScreenText
import de.baupilot.data.MeasureCheckDto
import de.baupilot.data.ObjectCheckDto
import de.baupilot.data.PaintCheckDto
import de.baupilot.data.PanelCheckDto
import de.baupilot.data.PlatformText
import de.baupilot.data.PressureCheckDto
import de.baupilot.data.ProfilScreenText
import de.baupilot.data.ReadinessCheckDto
import de.baupilot.data.RepositoryException
import de.baupilot.data.RoomCheckDto
import de.baupilot.data.ScreedFlatnessDto
import de.baupilot.data.ScreedHeatingDto
import de.baupilot.data.ShellOpeningDto
import de.baupilot.data.SlopeCheckDto
import de.baupilot.data.SmokeCheckDto
import de.baupilot.data.SignatureCheck
import de.baupilot.data.StepCheck
import de.baupilot.data.TabText
import de.baupilot.data.TabsScreenText
import de.baupilot.data.TileCheckDto
import de.baupilot.data.TradeOverviewDto
import de.baupilot.data.TradeProtocolDto
import de.baupilot.data.ZeitplanScreenText
import de.baupilot.data.inspectionCheck
import de.baupilot.data.inspectionOverview
import de.baupilot.data.measurementSlice
import de.baupilot.data.screenText
import de.baupilot.data.tradeSlice
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.components.StatusChipColors
import de.baupilot.inspection.DeadlineMath
import de.baupilot.inspection.DeadlineStyle
import de.baupilot.inspection.FlatnessLabels
import de.baupilot.inspection.FlatnessViewModel
import de.baupilot.inspection.MeasureDimension
import de.baupilot.inspection.MeasureViewModel
import de.baupilot.inspection.SlopeLabels
import de.baupilot.inspection.SlopeViewModel
import de.baupilot.schedule.PlanShift
import de.baupilot.schedule.ScheduleLayout
import de.baupilot.screens.ScreenCopy
import java.util.Locale
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull

data class LoginModel(
    val chips: List<String>,
    val title: String,
    val intro: String,
    val emailLabel: String,
    val emailPlaceholder: String,
    val passwordLabel: String,
    val forgot: String,
    val submit: String,
    val social: String,
    val create: String,
)

data class HomeTradeRow(
    val initial: String,
    val name: String,
    val `when`: String,
    val statusLabel: String,
    val tradeId: String,
    val colors: StatusChipColors,
)

/** [kind]: the document kind key of the tile's category (UX-7: the tile opens Dokumente filtered to it). */
data class HomeDocTile(val label: String, val count: String, val icon: BaupilotIcon, val kind: String? = null)

data class HomeModel(
    val projectLabel: String,
    val notificationsAria: String,
    /** The unread count (W6); null hides the badge. */
    val badge: String?,
    val phaseLabel: String,
    val phaseTitle: String,
    val progress: Float,
    val moveInLabel: String,
    val trades: List<HomeTradeRow>,
    val docs: List<HomeDocTile>,
    val tabs: List<TabText>,
    /** docs/kosten-endpreis.md: the phase card's „Kosten“ row („176.348 € bezahlt“); shown only with live actions (KO-D2). */
    val costsLabel: String = "",
)

/**
 * docs/ux-review-onboarding.md: the inputs of the house plan: the standard list, the live trades of a real project
 * (`null` in the demo), the Baubeginn (year·12 + month−1, `null` unreadable) and the „Gewerk hinzufügen“ suggestions.
 */
data class HousePlanInput(
    val template: List<PlanTrade> = emptyList(),
    val live: List<LiveTrade>? = null,
    val start: Int? = null,
    val suggestions: List<String> = emptyList(),
    /** FE-1/FE-2: `projects.constructionStart` and `projects.moveIn` as stored. */
    val storedStart: String = "",
    val storedMoveIn: String = "",
    /** docs/ux-review-4.md UX4-A: a real project built as Fertighaus (the extra question and the Hausanbieter). */
    val prefab: Boolean = false,
) {
    fun plan(answers: HouseAnswers): HousePlan = HouseQuestions.plan(template, answers, live, start, storedMoveIn, prefab)

    /** FE-1/FE-2: the month fields' values: the answer once touched, else the stored month („März 2027“, unreadable empty). */
    fun startLabel(answers: HouseAnswers): String = answers.start ?: HouseQuestions.monthLabel(storedStart)
    fun moveInLabel(answers: HouseAnswers): String = answers.moveIn ?: HouseQuestions.monthLabel(storedMoveIn)
}

data class ScheduleAskRow(val name: String, val sub: String, val target: AppRoute?)

data class ScheduleModel(
    val moveInLabel: String,
    val ariaLabel: String,
    val asks: List<ScheduleAskRow>,
    val layout: ScheduleLayout,
    /** A real project: the trades with an awarded firm („Beauftragte Firmen“). */
    val awarded: List<ScheduleAskRow> = emptyList(),
    val tabs: List<TabText>,
    /** docs/ux-review-zeitplan.md ZP-1: the list view (the default). */
    val list: de.baupilot.schedule.ScheduleList = de.baupilot.schedule.ScheduleList(),
)

/** [prefKey] names the user pref a switch stores (W2); null for the other rows. */
data class ProfileRow(val label: String, val sub: String?, val isToggle: Boolean, val checked: Boolean?, val prefKey: String? = null)

data class ProfileGroup(val title: String, val rows: List<ProfileRow>, val link: String? = null)

data class ProfileModel(
    val initials: String,
    val name: String,
    val email: String,
    /** M10 N4: the saved phone; the prototype's sample until the user saves one. */
    val phone: String = de.baupilot.screens.ScreenCopy.ProfilBearbeiten.PHONE_VALUE,
    val groups: List<ProfileGroup>,
    val tabs: List<TabText>,
    /** M10 „Foto ändern“: the profile photo and its modification time (a new photo is a new model); none shows the initials. */
    val photo: java.io.File? = null,
    val photoStamp: Long = 0,
)

enum class DocumentKind(val key: String) {
    Offer("offer"),
    Contract("contract"),
    Invoice("invoice"),
    Plan("plan"),
    ;

    companion object {
        fun of(key: String, field: String): DocumentKind =
            entries.firstOrNull { it.key == key } ?: throw RepositoryException.Decoding(field)
    }
}

enum class NotificationKind(val key: String) {
    Frist("frist"),
    Geld("geld"),
    Angebot("angebot"),
    Termin("termin"),
    ;

    companion object {
        fun of(key: String, field: String): NotificationKind =
            entries.firstOrNull { it.key == key } ?: throw RepositoryException.Decoding(field)
    }
}

data class GewerkFact(val label: String, val value: String, val icon: BaupilotIcon)

data class OfferRow(
    val id: String,
    val firm: String,
    val meta: String,
    val price: String,
    val best: Boolean,
    val pending: Boolean,
    val target: AppRoute?,
)


data class GewerkModel(
    val tradeId: String,
    val title: String,
    val statusLabel: String,
    val phaseLabel: String,
    val facts: List<GewerkFact>,
    val offers: List<OfferRow>,
    val bestLabel: String,
    /** „Angebote (n)“ over the offers (UX-6: was the first of three tabs). */
    val offersLabel: String,
    val compareLabel: String,
    val compareTarget: AppRoute?,
    val addLabel: String,
    val moreLabel: String,
    /** A real project: the firm the trade is awarded to; the chip names it and its offer says „Beauftragt“. */
    val awardedFirm: String? = null,
    /**
     * A real project with exactly one offer and nothing awarded yet: the offer the bottom button awards instead of
     * opening the comparison (which needs two offers), and the question its confirmation asks.
     */
    val awardOfferId: String? = null,
    val awardTitle: String? = null,
)

data class CompareColumn(val offerId: String, val name: String, val best: Boolean, val target: AppRoute?)

/** `highlighted` is `a != b && !strong` (D12); views do no maths. */
data class CompareRow(
    val label: String,
    val a: String,
    val b: String,
    val strong: Boolean,
    val highlighted: Boolean,
    /** One value per column; the demo's two columns are `[a, b]`. */
    val values: List<String> = listOf(a, b),
)

data class PendingOffer(val firm: String, val text: String, val offerId: String = "")

data class CompareModel(
    val tradeId: String,
    val title: String,
    val subtitle: String,
    val tableLabel: String,
    val columns: List<CompareColumn>,
    val rows: List<CompareRow>,
    val note: String,
    val pending: PendingOffer?,
    val remindLabel: String,
    val askLabel: String,
    val awardLabel: String,
    /** W7/W8: the offer "beauftragen" awards and "Rückfrage" asks about (the best column). */
    val awardOfferId: String? = null,
    /** What the confirmation asks when [awardLabel] is too short to name the firm. */
    val awardTitle: String? = null,
    /**
     * A real project: the owner picks the offer in an „Auswahl“ row; nothing is preselected and the award and
     * „Rückfrage“ act on that pick ([awardOfferId] stays null).
     */
    val selectable: Boolean = false,
)

data class DocumentFilter(val text: String, val kind: DocumentKind?)

/** [documentId]: M10 A-P5, the invoice the hint card opens. */
data class DocumentBanner(val title: String, val sub: String, val amount: String, val documentId: String? = null)

data class DocumentRow(
    val id: String,
    val kind: DocumentKind,
    val title: String,
    val meta: String,
    val amount: String?,
    val target: AppRoute?,
    /** W1: the firm the document comes from (viewer issuer or offer firm); searched with title and meta. */
    val firm: String? = null,
)

/**
 * RE-A14: an invoice assigned to an installment ends its meta in „bezahlt“ or „offen“ from that installment; the
 * other rows stay as they are.
 */
fun DocumentsModel.withInvoiceStatus(costs: de.baupilot.data.CostSummary?): DocumentsModel {
    val linked = costs?.trades.orEmpty().flatMap { it.payments }.mapNotNull { p -> p.documentId?.let { it to p.paid } }.toMap()
    if (linked.isEmpty()) return this
    return copy(rows = rows.map { row ->
        val paid = linked[row.id]
        if (row.kind != DocumentKind.Invoice || paid == null) row else row.copy(meta = invoiceMeta(row.meta, paid))
    })
}

/** [meta] with its last part „offen“ / „bezahlt“ replaced, or the status added. */
fun invoiceMeta(meta: String, paid: Boolean): String {
    // The words `LocalRepository.saveInvoice` writes as the document's statusLabel.
    val open = "offen"
    val done = "bezahlt"
    val parts = meta.split(" · ").filter { it.isNotEmpty() }.let { if (it.lastOrNull() in setOf(open, done)) it.dropLast(1) else it }
    return (parts + (if (paid) done else open)).joinToString(" · ")
}

data class DocumentsModel(
    val countBadge: String,
    val addLabel: String,
    val uploadLabel: String,
    val searchLabel: String,
    val filtersLabel: String,
    val filters: List<DocumentFilter>,
    val initialFilter: Int,
    /** `null` for a real project (M10 A-P8): the prototype's invoice hint belongs to the demo. */
    val banner: DocumentBanner?,
    val recentLabel: String,
    val byTradeLabel: String,
    val rows: List<DocumentRow>,
) {
    /** UX-7: the chip of document kind [kind]; `null` or a kind without chip gives [initialFilter]. */
    fun filterOf(kind: String?): Int = filters.indexOfFirst { it.kind?.key == kind }.takeIf { kind != null && it >= 0 } ?: initialFilter

    /**
     * Index 0 shows all, i >= 1 the kind of filter i; out of range shows all. A non-blank [query] (W1) keeps the rows
     * whose title, firm or meta contain it, ignoring case.
     */
    fun rows(filter: Int, query: String = ""): List<DocumentRow> {
        val kind = filters.getOrNull(filter)?.kind
        val needle = query.trim()
        return rows.filter { row ->
            (kind == null || row.kind == kind) &&
                (needle.isEmpty() || listOfNotNull(row.title, row.firm, row.meta).any { it.contains(needle, ignoreCase = true) })
        }
    }
}

data class ViewerLineRow(val pos: String, val text: String, val sum: String)

data class DocViewerModel(
    val id: String,
    val title: String,
    val subtitle: String,
    val pageLabel: String,
    val issuerName: String,
    val issuerAddress: String,
    val number: String,
    val reference: String,
    val lines: List<ViewerLineRow>,
    val totalLabel: String,
    val total: String,
    val facts: List<Fact>,
    val compareLabel: String,
    val compareTarget: AppRoute?,
    val shareLabel: String,
    val changeLabel: String,
)

data class NotificationRow(
    val id: String,
    val kind: NotificationKind,
    val title: String,
    val text: String,
    val `when`: String,
    val unread: Boolean,
    val target: NavigationTarget?,
)

data class NotificationGroupRow(val title: String, val items: List<NotificationRow>)

data class NotificationsModel(
    val title: String,
    val markAllLabel: String,
    val groups: List<NotificationGroupRow>,
    val unreadCount: Int,
)

/** Every screen model, built once from the repository (D11). */
data class AppData(
    val login: LoginModel,
    val home: HomeModel,
    val schedule: ScheduleModel,
    val profile: ProfileModel,
    val trades: Map<String, GewerkModel>,
    val comparisons: Map<String, CompareModel>,
    val documents: DocumentsModel,
    val viewers: Map<String, DocViewerModel>,
    val notifications: NotificationsModel,
    val tradeNames: Map<String, String>,
    val inspections: InspectionsModel,
    val defectsBoard: DefectsBoardModel,
    val inspectionElements: Map<String, ElementsModel>,
    val inspectionSteps: Map<AppRoute, StepModel>,
    val defectForm: DefectFormModel,
    val signOffs: Map<String, SignOffModel>,
    val tradeProtocols: Map<String, TradeProtocolModel>,
    val electricalOverviews: Map<String, ElectricalOverviewModel>,
    val measureChecks: Map<AppRoute, MeasureCheckModel>,
    val roomChecks: Map<AppRoute, RoomCheckModel>,
    val panelChecks: Map<AppRoute, PanelCheckModel>,
    val smokeChecks: Map<AppRoute, SmokeCheckModel>,
    val tradeOverviews: Map<String, TradeOverviewModel>,
    val slopeChecks: Map<AppRoute, SlopeCheckModel>,
    val pressureChecks: Map<AppRoute, PressureCheckModel>,
    val flatnessChecks: Map<AppRoute, FlatnessCheckModel>,
    val readinessChecks: Map<AppRoute, ReadinessCheckModel>,
    val objectChecks: Map<AppRoute, ObjectCheckModel>,
    val tileChecks: Map<AppRoute, TileCheckModel>,
    val paintChecks: Map<AppRoute, PaintCheckModel>,
    /** M10 A-P3: „light“, „dark“ or „system“; the root applies it to every screen. */
    val appearance: String = de.baupilot.data.APPEARANCE_SYSTEM,
    /** What is stored about each document, for the form that files it. */
    val documentDetails: Map<String, DocumentDetails> = emptyMap(),
    /** docs/rechnungen.md: the documents stored as final invoices. */
    val finalInvoices: Set<String> = emptySet(),
    /** The trade ids by phase. */
    val tradeOrder: List<String> = emptyList(),
    /**
     * docs/ux-review-3.md UX3-2: trades whose Gewerk-Menü shows „Behobene Mängel als PDF“ without live actions (the gallery
     * state `report = true`); the live app asks [AppActions.loadReportTrades].
     */
    val reportTrades: Set<String> = emptySet(),
    /** Created project: the inspection per trade and the defect form per step; empty for the demo project. */
    val projectInspections: Map<String, ProjectInspectionModel> = emptyMap(),
    /** docs/eigene-pruefpunkte.md: every own point of the project, saved ones and drafts. */
    val ownPoints: List<OwnPoint> = emptyList(),
    val defectForms: Map<AppRoute, DefectFormModel> = emptyMap(),
    /** docs/gewerk-erledigt.md: the done trades (menu „Wieder öffnen“) and each trade's following open trades by name. */
    val doneTrades: Set<String> = emptySet(),
    val followers: Map<String, List<String>> = emptyMap(),
    /** docs/kosten-endpreis.md: the cost overview (Kosten, Endpreis, Ausgaben, Budget). */
    val costs: de.baupilot.data.CostSummary? = null,
    /** docs/ux-review-2-scannen.md SC-4: the receipts linked to expenses, by document id. */
    val receipts: Map<String, Receipt> = emptyMap(),
    /** A created or synced project (not the demo): „Endpreis eintragen“ follows its sign-offs. */
    val realProject: Boolean = false,
    /** docs/eigenleistung.md: the Eigenleistung trades (screen 58), by trade id. */
    val selfTrades: Map<String, de.baupilot.screens.costs.SelfTradeModel> = emptyMap(),
    /** docs/haus-fragen.md: the optional trades (menu „Fest einplanen“). */
    val optionalTrades: Set<String> = emptySet(),
    /** docs/ux-review-onboarding.md: what the house questions plan from (screens 65, 66). */
    val housePlan: HousePlanInput = HousePlanInput(),
    /** OB-35b: the Zeitplan card „Zeitplan an Ihr Haus anpassen“ shows. */
    val houseQuestionsOpen: Boolean = false,
    /**
     * docs/ux-review-4.md UX4-A: the firm „Hausanbieter“ and its trades (Gewerk-Menü „Hausanbieter bearbeiten“, screen 49
     * as „Hausanbieter“); `null` without one (the demo; the gallery state sets it).
     */
    val provider: Provider? = null,
    /** docs/ux-review-2-erster-start.md ES-1–ES-3: „Erste Schritte“ of a new real project, else `null`. */
    val firstSteps: FirstSteps? = null,
    /** The repository's today (Europe/Berlin): „Behoben am“ (MA-22c) and „Heute wichtig“ (MA-21a). */
    val today: java.time.LocalDate = java.time.LocalDate.now(),
    /** MA-21a/b (docs/ux-review-2-demo.md DM-2/DM-3: every project): the lines of „Heute wichtig“ and the Abnahmen badge count. */
    val important: List<ImportantItem> = emptyList(),
    val inspectionsBadge: Int = 0,
) {
    /**
     * The „Mangel erfassen“ form over [below]. Over an own point (docs/eigene-pruefpunkte.md) it is the form of the
     * trade with the point's title as the finding ([title] while the point is still being stored).
     */
    fun defectFormFor(below: AppRoute?, title: String? = null): DefectFormModel {
        if (below !is AppRoute.OwnPoint) return defectForms[below] ?: defectForm
        val point = ownPoints.firstOrNull { it.route == below }
        val tradeName = tradeNames[below.tradeId] ?: below.tradeId
        return defectForm.copy(
            tradeId = below.tradeId,
            context = "$tradeName · ${de.baupilot.screens.ownpoint.OwnPointCopy.TITLE}",
            finding = title ?: point?.title.orEmpty(),
            description = point?.text.orEmpty(),
            photosLabel = "Fotos",
            photoLabels = emptyList(),
            responsible = signOffs[below.tradeId]?.craftsmanName ?: defectForm.responsible,
            ownProject = true,
        )
    }

    companion object {
        /** The one trade with inspection models in M4 (the other trades are M5/M6). */
        private const val INSPECTED_TRADE = "windows"

        private const val CHECKS = "inspections.byTrade.$INSPECTED_TRADE.checks"

        private const val OVERVIEW = "inspections.overview"

        /** The window step of the prototype (F8, step 3); the N1 steps of the other windows sit beside it. */
        private const val FIXTURE_STEP = "stepF8"

        private const val STEP_SCREEN = "AbnPruefung"

        private val STEP_NUMBER = Regex("^[1-9][0-9]*$")

        private const val ELECTRICAL_TRADE = "electrical"

        /** The screens of M5 carry no text of their own; each must still exist for Android (M3 D8). */
        private val M5_SCREENS = listOf(
            "Erd", "Rohbau", "RohbauMasse", "Zimmerer", "ElUebersicht", "ElRaum", "ElVerteiler", "ElRauchmelder",
        )

        /** The 11 screens of M6 carry no text of their own; each must still exist for Android (M3 D8). */
        private val M6_SCREENS = listOf(
            "SanUebersicht", "SanGefaelle", "SanDruck", "SanBad", "EsUebersicht", "EsEbenheit", "EsBelegreife",
            "FlUebersicht", "FlBad", "MaUebersicht", "MaRaum",
        )

        /** "3 / 4": the Android counter of a step or section. */
        private val SLOPE_COUNTER = Regex("^(\\d+) / (\\d+)$")

        /** A measured section label of the drain slope: "1,4 %". */
        private val SECTION_PERCENT = Regex("^(\\d+),(\\d) %$")

        private const val TICK_SUFFIX = " ✓"

        /** Content width of the Zeitplan chart on the 390 dp screen (AndZeitplan.dc.html), fixed, not measured. */
        private const val CHART_WIDTH = 358f

        /** Document tile icons by position: document, contract, receipt, map (AndHome.dc.html:106-109). */
        private val DOC_ICONS = listOf(BaupilotIcon.Document, BaupilotIcon.Contract, BaupilotIcon.Receipt, BaupilotIcon.Map)

        suspend fun load(repository: BackendRepository): AppData {
            val project = repository.project()
            val trades = repository.trades()
            val optionalTrades = repository.optionalTrades()
            val schedule = repository.schedule()
            val loginText = repository.screenText("Login", LoginScreenText.serializer())
            val homeText = repository.screenText("Home", HomeScreenText.serializer())
            val zeitplanText = repository.screenText("Zeitplan", ZeitplanScreenText.serializer())
            val profilText = repository.screenText("Profil", ProfilScreenText.serializer())

            // M10 A-P8: a real project shows its own record and counts instead of the prototype's texts.
            val real = if (repository.isDemoProject()) null else RealProject(project, trades, repository.offers(null), repository.awardedFirms())
            // docs/gewerke-verwalten.md: a real project without trades has no phase title.
            val phaseTitle = trades.firstOrNull { it.id == project.phase.tradeId }?.name
                ?: if (real != null) "" else throw RepositoryException.Decoding("project.phase.tradeId")

            val login = LoginModel(
                chips = loginText.chips,
                title = loginText.title,
                intro = loginText.intro,
                emailLabel = loginText.emailLabel,
                emailPlaceholder = loginText.emailPlaceholder,
                passwordLabel = loginText.passwordLabel,
                forgot = loginText.forgot,
                submit = loginText.submit,
                social = loginText.social,
                create = loginText.create,
            )
            val homeDocuments = repository.documents()
            val costInputs = repository.costInputs()
            val costs = de.baupilot.data.CostModel.summary(costInputs)
            val unread = repository.notifications().sumOf { group -> group.items.count { it.unread } }
            val home = HomeModel(
                projectLabel = real?.projectLabel ?: homeText.projectLabel,
                // W6: the bell follows the unread count; the fixture texts keep their wording.
                notificationsAria = LiveStatus.withNumbers(homeText.notificationsAria, unread),
                badge = if (unread == 0) null else LiveStatus.withNumbers(homeText.badge, unread),
                phaseLabel = real?.phaseLabel ?: homeText.phaseLabel,
                phaseTitle = phaseTitle,
                progress = project.phase.progressPercent / 100f,
                moveInLabel = real?.moveInLabel ?: homeText.moveInLabel,
                trades = real?.homeTrades() ?: homeText.trades.map { row ->
                    HomeTradeRow(
                        initial = row.initial,
                        name = row.name,
                        `when` = row.`when`,
                        statusLabel = row.statusLabel,
                        tradeId = row.tradeId,
                        colors = ScreenCopy.Home.tone(row.tradeId)
                            ?: throw RepositoryException.Decoding("screens.Home.android.trades.tradeId"),
                    )
                },
                docs = homeText.docs.mapIndexed { index, doc ->
                    val category = homeDocuments.categories.firstOrNull { it.label == doc.label }
                    HomeDocTile(
                        doc.label,
                        real?.let { category?.count } ?: doc.count,
                        DOC_ICONS.getOrNull(index) ?: throw RepositoryException.Decoding("screens.Home.android.docs"),
                        category?.kind,
                    )
                },
                tabs = homeText.tabs,
                costsLabel = ScreenCopy.Costs.paidLabel(costs.paidCents),
            )
            val shownSchedule = real?.schedule(schedule, repository.now()) ?: schedule
            val layout = ScheduleLayout.make(trades, shownSchedule, CHART_WIDTH, optionalTrades)
            // ZP-2: the awarded firm per trade (demo and real project), Eigenleistung from the cost inputs.
            val firms = costInputs.offers.filter { it.id in costInputs.awardedOfferIds }.associate { it.tradeId to it.firm }
            val scheduleList = de.baupilot.schedule.ScheduleList.make(
                trades, layout.rows.associate { it.tradeId to it.state }, optionalTrades, costInputs.selfTrades.keys, firms,
                RealProject.month(project.constructionStart), shownSchedule.todayMonth,
            )
            val scheduleModel = ScheduleModel(
                moveInLabel = real?.moveInLabel ?: zeitplanText.moveInLabel,
                ariaLabel = if (real != null) ScreenCopy.RealProject.SCHEDULE_ARIA else zeitplanText.ariaLabel,
                awarded = real?.awardedRows().orEmpty(),
                asks = real?.asks() ?: schedule.asks.map { ask -> ScheduleAskRow(ask.name, ask.sub, RouteParser.route(ask.target, "schedule.asks.target")) },
                layout = layout,
                tabs = zeitplanText.tabs,
                list = scheduleList,
            )
            val preferences = repository.preferences()
            var toggleIndex = 0
            val saved = repository.profile()
            val appearance = repository.appearance()
            val avatar = repository.avatar()
            val profile = ProfileModel(
                initials = saved?.let { initialsOf(it.name) } ?: project.owner.initials,
                name = saved?.name ?: project.owner.name,
                email = project.owner.email,
                phone = saved?.phone ?: ScreenCopy.ProfilBearbeiten.PHONE_VALUE,
                groups = profilText.groups.map { group ->
                    ProfileGroup(
                        group.title,
                        group.rows.map { row ->
                            val key = if (row.isToggle) Preferences.KEYS.getOrNull(toggleIndex++) else null
                            // M10 A-P3: the Design row names the chosen appearance (the fixture's text for „system“).
                            val sub = if (row.label == ScreenCopy.Profil.DESIGN) ScreenCopy.Profil.appearanceLabel(appearance) ?: row.sub else row.sub
                            val (label, value) = real?.profileRow(group.title, row.label, sub) ?: (row.label to sub)
                            ProfileRow(label, value, row.isToggle, key?.let { preferences[it] } ?: row.checked, key)
                        },
                        group.link,
                    )
                },
                tabs = profilText.tabs,
                photo = avatar,
                photoStamp = avatar?.lastModified() ?: 0,
            )
            val offers = repository.offers(null)
            val documentItems = repository.documents()
            val notificationGroups = repository.notifications()
            val comparisonList = trades.mapNotNull { repository.comparison(it.id) }
            val withViewer = documentItems.items.filter { it.viewer != null }.map { it.id }.toSet()
            val withFile = repository.documentFiles()
            val invoices = documentItems.items.filter { it.kind == "invoice" }.map { it.id }.toSet()
            // W9: the drawn page of the fixture, else the real PDF; a document with neither has no link.
            fun documentTarget(documentId: String?): AppRoute? = when (documentId) {
                null -> null
                in withViewer -> AppRoute.Document(documentId)
                in withFile -> AppRoute.Pdf(PdfSource.Document, documentId)
                // docs/rechnungen.md (RE-D7): an invoice without a file (the demo's) opens „Rechnung prüfen“ itself.
                in invoices -> AppRoute.Invoice(documentId)
                else -> null
            }

            val gewerkText = repository.screenText("Gewerk", GewerkScreenText.serializer())
            val dokumenteText = repository.screenText("Dokumente", DokumenteScreenText.serializer())
            repository.screenText("DokViewer", EmptyScreenText.serializer())
            repository.screenText("Vergleich", EmptyScreenText.serializer())
            repository.screenText("Mitteilungen", EmptyScreenText.serializer())

            val compareByTrade = comparisonList.map { it.tradeId }.toSet()
            val gewerke = trades.filter { it.detail != null }.associate { trade ->
                val detail = trade.detail!!
                val tradeOffers = offers.filter { it.tradeId == trade.id }
                val single = tradeOffers.singleOrNull()?.takeIf {
                    real != null && !it.pending && trade.id !in compareByTrade && real.awarded[trade.id] == null
                }
                trade.id to GewerkModel(
                    tradeId = trade.id,
                    title = trade.name,
                    statusLabel = trade.statusLabel ?: throw RepositoryException.Decoding("trades.statusLabel"),
                    phaseLabel = detail.phaseLabel,
                    facts = detail.facts.mapIndexed { index, fact ->
                        GewerkFact(
                            fact.label,
                            fact.value,
                            ScreenCopy.Gewerk.FACT_ICONS.getOrNull(index) ?: throw RepositoryException.Decoding("trades.detail.facts"),
                        )
                    },
                    offers = tradeOffers.map { offer ->
                        OfferRow(
                            id = offer.id,
                            firm = offer.firm,
                            meta = offer.meta.value ?: throw RepositoryException.Decoding("offers[${offers.indexOf(offer)}].meta"),
                            price = offer.price,
                            best = offer.best,
                            pending = offer.pending,
                            target = documentTarget(offer.documentId),
                        )
                    },
                    bestLabel = ScreenCopy.Gewerk.BEST,
                    awardedFirm = real?.awarded?.get(trade.id),
                    offersLabel = if (real == null) gewerkText.offersLabel else ScreenCopy.Gewerk.offers(tradeOffers.size),
                    compareLabel = ScreenCopy.Gewerk.COMPARE,
                    compareTarget = if (trade.id in compareByTrade) AppRoute.Compare(trade.id) else null,
                    addLabel = ScreenCopy.Gewerk.ADD,
                    moreLabel = ScreenCopy.Gewerk.MORE,
                    awardOfferId = single?.id,
                    awardTitle = single?.let { offer ->
                        "${offer.firm}${offer.price.takeIf { de.baupilot.data.Money.parse(it) != null }?.let { " für $it" }.orEmpty()} beauftragen"
                    },
                )
            }

            val comparisons = comparisonList.associate { comparison ->
                val columnOffers = comparison.offerIds.map { id -> offers.firstOrNull { it.id == id } }
                if (columnOffers.size != comparison.columns.size || columnOffers.any { it == null }) {
                    throw RepositoryException.Decoding("comparisons.offerIds")
                }
                val pendingOffer = offers.firstOrNull { it.tradeId == comparison.tradeId && it.pending }
                comparison.tradeId to CompareModel(
                    tradeId = comparison.tradeId,
                    title = ScreenCopy.Vergleich.TITLE,
                    subtitle = comparison.hint.value ?: throw RepositoryException.Decoding("comparisons.hint"),
                    tableLabel = if (real == null) ScreenCopy.Vergleich.TABLE
                    else "Vergleich der Angebote für ${trades.firstOrNull { it.id == comparison.tradeId }?.name ?: comparison.tradeId}",
                    columns = comparison.columns.mapIndexed { index, name ->
                        val offer = columnOffers[index]!!
                        CompareColumn(offer.id, name, offer.best, documentTarget(offer.documentId))
                    },
                    rows = comparison.rows.map {
                        val values = it.values ?: listOf(it.a, it.b)
                        CompareRow(it.label, it.a, it.b, it.strong, values.toSet().size > 1 && !it.strong, values)
                    },
                    note = comparison.summary.value ?: throw RepositoryException.Decoding("comparisons.summary"),
                    pending = pendingOffer?.let {
                        PendingOffer(
                            it.firm,
                            comparison.pending.value ?: throw RepositoryException.Decoding("comparisons.pending"),
                            it.id,
                        )
                    },
                    remindLabel = ScreenCopy.Vergleich.REMIND,
                    askLabel = ScreenCopy.Vergleich.ASK,
                    awardLabel = if (real == null) ScreenCopy.Vergleich.AWARD else "Angebot auswählen",
                    awardOfferId = if (real == null) columnOffers.firstOrNull { it!!.best }?.id else null,
                    selectable = real != null,
                )
            }

            // The chip text is frozen design copy ("Angebote 7"); only its label is checked, as an import raises the count.
            val filterField = "screens.Dokumente.android.filters"
            val categories = documentItems.categories
            if (dokumenteText.filters.size != categories.size + 1 ||
                categories.indices.any { !dokumenteText.filters[it + 1].text.startsWith("${categories[it].label} ") }
            ) {
                throw RepositoryException.Decoding(filterField)
            }
            val documents = DocumentsModel(
                countBadge = if (real != null) documentItems.counts.all.toString() else dokumenteText.countBadge,
                addLabel = ScreenCopy.Dokumente.UPLOAD,
                uploadLabel = ScreenCopy.Dokumente.UPLOAD,
                searchLabel = dokumenteText.searchLabel,
                filtersLabel = ScreenCopy.Dokumente.FILTERS,
                filters = dokumenteText.filters.mapIndexed { index, chip ->
                    // M10 A-P8: a real project's chips carry its own counts („Alle 0“).
                    val text = if (real == null) chip.text else chip.text.substringBeforeLast(' ') + " " +
                        (if (index == 0) documentItems.counts.all.toString() else categories[index - 1].count)
                    DocumentFilter(text, if (index == 0) null else DocumentKind.of(categories[index - 1].kind, filterField))
                },
                initialFilter = dokumenteText.filters.indexOfFirst { it.selected }.takeIf { it >= 0 }
                    ?: throw RepositoryException.Decoding(filterField),
                banner = if (real != null) null else DocumentBanner(
                    dokumenteText.banner.title, dokumenteText.banner.sub, dokumenteText.banner.amount, dokumenteText.banner.documentId,
                ),
                recentLabel = dokumenteText.recentLabel,
                byTradeLabel = dokumenteText.byTradeLabel,
                rows = documentItems.items.map { item ->
                    val firm = item.viewer?.issuer?.name ?: offers.firstOrNull { it.documentId == item.id }?.firm
                    DocumentRow(
                        id = item.id,
                        kind = DocumentKind.of(item.kind, "documents.items.kind"),
                        title = item.title,
                        meta = item.meta.value ?: throw RepositoryException.Decoding("documents.items.meta"),
                        amount = item.amount,
                        target = documentTarget(item.id),
                        firm = firm,
                    )
                },
            )

            val viewers = documentItems.items.filter { it.viewer != null }.associate { item ->
                val viewer = item.viewer!!
                if (viewer.facts.size < 3) throw RepositoryException.Decoding("documents.items.viewer.facts")
                item.id to DocViewerModel(
                    id = item.id,
                    title = item.title,
                    subtitle = viewer.subtitle.value ?: throw RepositoryException.Decoding("viewer.subtitle"),
                    pageLabel = viewer.pageLabel,
                    issuerName = viewer.issuer.name,
                    issuerAddress = viewer.issuer.address,
                    number = viewer.number,
                    reference = viewer.reference,
                    lines = viewer.lines.map { ViewerLineRow(it.pos, it.text, it.sum) },
                    totalLabel = ScreenCopy.DokViewer.TOTAL,
                    total = viewer.total,
                    facts = viewer.facts,
                    compareLabel = ScreenCopy.DokViewer.COMPARE,
                    compareTarget = item.tradeId?.takeIf { it in compareByTrade }?.let { AppRoute.Compare(it) },
                    shareLabel = ScreenCopy.DokViewer.SHARE,
                    changeLabel = ScreenCopy.DokViewer.CHANGE,
                )
            }

            val notificationsModel = NotificationsModel(
                title = ScreenCopy.NOTIFICATIONS_TITLE,
                markAllLabel = ScreenCopy.Mitteilungen.MARK_ALL,
                groups = notificationGroups.map { group ->
                    NotificationGroupRow(
                        group.title,
                        group.items.map { item ->
                            NotificationRow(
                                id = item.id,
                                kind = NotificationKind.of(item.kind, "notifications.items.kind"),
                                title = item.title,
                                text = item.text,
                                `when` = item.`when`,
                                unread = item.unread,
                                target = RouteParser.target(item.target, "notifications.items.target"),
                            )
                        },
                    )
                },
                unreadCount = notificationGroups.sumOf { group -> group.items.count { it.unread } },
            )
            val allSteps = repository.steps()
            // docs/eigene-pruefpunkte.md: own points are read on their own; the check screens see only their steps.
            val ownPoints = OwnPoints.of(allSteps)
            val steps = allSteps.filterNot { OwnPoints.isKey(it.key) }
            val inspection = loadInspections(repository, steps)
            val early = loadEarlyTrades(repository, inspection.inspections.rows, steps)
            val earlyChecks: Set<AppRoute> =
                early.measureChecks.keys + early.roomChecks.keys + early.panelChecks.keys + early.smokeChecks.keys + early.steps.keys
            val later = loadLaterTrades(repository, earlyChecks, steps)
            // Created project: its inspections come from the check lists and its own records.
            val own = if (real == null) null else {
                val labels = repository.inspectionOverview().statusLabels
                ProjectInspections(
                    // docs/haus-fragen.md: without a basement there is no Kellerabdichtung to check.
                    checklists = ProjectChecklists.parse(repository.projectChecklists())
                        .let { if (repository.basement() == "no") it.withoutBasement() else it },
                    project = project,
                    trades = trades,
                    firms = repository.awardedFirms(),
                    defects = repository.defects(),
                    steps = steps,
                    ownPoints = ownPoints,
                    signed = inspection.inspections.rows,
                    statusLabel = { labels[it]?.value ?: throw RepositoryException.Decoding("$OVERVIEW.statusLabels") },
                    today = DeadlineMath.label(repository.now(), 0),
                    documents = documentItems.items.associate { it.id to (it.title to documentTarget(it.id)) },
                )
            }
            val documentDetails = documentItems.items.associate { item ->
                val offer = offers.firstOrNull { it.documentId == item.id }
                val price = offer?.price ?: item.amount.orEmpty()
                item.id to DocumentDetails(
                    item.kind, item.tradeId, offer?.firm.orEmpty(), if (price == DocumentDetails.MISSING_PRICE) "" else price,
                )
            }
            val inspectionRows = own?.let { inspection.inspections.copy(rows = it.rows()) } ?: inspection.inspections
            // docs/ux-review-2-demo.md DM-2/DM-3: card and badge in every project, the demo included.
            val liveDefects = repository.defects()
            return AppData(
                important = TodayImportant.items(liveDefects, inspectionRows.rows, costs, repository.now()),
                inspectionsBadge = TodayImportant.badge(liveDefects, inspectionRows.rows),
                documentDetails = documentDetails,
                receipts = costs.expenses.mapNotNull { it.receiptId }.mapNotNull { id ->
                    val item = documentItems.items.firstOrNull { it.id == id } ?: return@mapNotNull null
                    id to Receipt(item.title, item.meta.value.orEmpty(), repository.documentFile(id), documentTarget(id))
                }.toMap(),
                tradeOrder = trades.sortedBy { it.phase }.map { it.id },
                doneTrades = trades.filter { it.scheduleState == PlanShift.DONE }.map { it.id }.toSet(),
                followers = trades.associate { t -> t.id to PlanShift.followers(trades, t.id).map { it.name } },
                costs = costs,
                finalInvoices = repository.finalInvoices(),
                realProject = real != null,
                today = repository.now(),
                optionalTrades = optionalTrades,
                housePlan = run {
                    val template = repository.planTemplate()
                    HousePlanInput(
                        template = template,
                        live = repository.liveTrades(),
                        start = RealProject.month(project.constructionStart),
                        storedStart = project.constructionStart,
                        storedMoveIn = project.moveIn,
                        prefab = real != null && repository.construction() == HouseQuestions.PREFAB_CONSTRUCTION,
                        suggestions = repository.deletedTrades().map { it.second } + template.map { it.name } + ScreenCopy.TradeNew.EXTRA,
                    )
                },
                houseQuestionsOpen = repository.houseQuestionsOpen(),
                provider = repository.provider(),
                firstSteps = repository.firstSteps(),
                selfTrades = costs.trades.filter { it.kind == de.baupilot.data.CostKind.Self }.mapNotNull { cost ->
                    val trade = trades.firstOrNull { it.id == cost.tradeId } ?: return@mapNotNull null
                    cost.tradeId to de.baupilot.screens.costs.SelfTradeModel(
                        tradeId = cost.tradeId,
                        name = cost.name,
                        phaseLabel = "Phase ${trade.phase} · ${trade.name}",
                        // The demo's weeks are the prototype's (EL-A2); a real project counts from its Baubeginn.
                        window = if (real == null) ScreenCopy.Costs.SELF_SAMPLE_WINDOW else real.weeks(trade) ?: ScreenCopy.Costs.NO_VALUE,
                        materialCents = cost.materialCents,
                        estimateCents = cost.estimateCents,
                        material = costs.expenses.filter { it.tradeId == cost.tradeId },
                    )
                }.toMap(),
                projectInspections = own?.models().orEmpty(),
                ownPoints = ownPoints,
                defectForms = own?.defectForms(inspection.defectForm).orEmpty(),
                appearance = appearance,
                login = login,
                home = home,
                schedule = scheduleModel,
                profile = profile,
                trades = gewerke,
                comparisons = comparisons,
                documents = documents,
                viewers = viewers,
                notifications = notificationsModel,
                tradeNames = trades.associate { it.id to it.name },
                inspections = inspectionRows,
                // MA-22b, docs/ux-review-2-demo.md DM-1: every open card carries the actions, the demo included.
                defectsBoard = inspection.defectsBoard,
                inspectionElements = mapOf(INSPECTED_TRADE to inspection.elements),
                inspectionSteps = own?.stepScreens() ?: (inspection.steps + early.steps + later.steps),
                defectForm = inspection.defectForm,
                signOffs = (own?.signOffs() ?: mapOf(INSPECTED_TRADE to inspection.signOff)).mapValues { it.value.withOwnPoints(ownPoints) },
                tradeProtocols = early.tradeProtocols,
                electricalOverviews = early.electricalOverviews,
                measureChecks = early.measureChecks,
                roomChecks = early.roomChecks,
                panelChecks = early.panelChecks,
                smokeChecks = early.smokeChecks,
                tradeOverviews = later.tradeOverviews,
                slopeChecks = later.slopeChecks,
                pressureChecks = later.pressureChecks,
                flatnessChecks = later.flatnessChecks,
                readinessChecks = later.readinessChecks,
                objectChecks = later.objectChecks,
                tileChecks = later.tileChecks,
                paintChecks = later.paintChecks,
            )
        }

        private class InspectionParts(
            val inspections: InspectionsModel,
            val defectsBoard: DefectsBoardModel,
            val elements: ElementsModel,
            val steps: Map<AppRoute.InspectionStep, StepModel>,
            val defectForm: DefectFormModel,
            val signOff: SignOffModel,
        )

        /** The platform's side of [text]; null there is a decoding error at [field] (D16, I6). */
        private fun side(text: PlatformText, field: String): String = text.value ?: throw RepositoryException.Decoding(field)

        private suspend fun loadInspections(repository: BackendRepository, steps: List<LiveStep>): InspectionParts {
            val now = repository.now()
            val defects = repository.defects()
            val resolved = repository.resolvedDefects()
            val gewerkeText = repository.screenText("AbnGewerke", TabsScreenText.serializer())
            val maengelText = repository.screenText("AbnMaengel", TabsScreenText.serializer())
            for (name in listOf("AbnElemente", "AbnPruefung", "AbnMangel", "AbnSignatur")) {
                repository.screenText(name, EmptyScreenText.serializer())
            }
            val overview = repository.inspectionOverview()
            val elementsCheck = repository.inspectionCheck(INSPECTED_TRADE, "elements", ElementsCheck.serializer())
            val stepCheck = repository.inspectionCheck(INSPECTED_TRADE, FIXTURE_STEP, StepCheck.serializer())
            val formCheck = repository.inspectionCheck(INSPECTED_TRADE, "defectF2", DefectFormCheck.serializer())
            val signatureCheck = repository.inspectionCheck(INSPECTED_TRADE, "signature", SignatureCheck.serializer())

            fun tabTitle(text: TabsScreenText, screen: String): String =
                text.tabs.firstOrNull { it.route == AppTab.Inspections.route }?.label
                    ?: throw RepositoryException.Decoding("screens.$screen.android.tabs")

            fun statusLabel(key: String): String =
                overview.statusLabels[key]?.value ?: throw RepositoryException.Decoding("$OVERVIEW.statusLabels")

            val views = listOf(
                ScreenCopy.AbnGewerke.TRADES_VIEW,
                String.format(Locale.ROOT, ScreenCopy.AbnGewerke.DEFECTS_VIEW_FORMAT, defects.size),
            )
            val fixtureInspections = InspectionsModel(
                title = tabTitle(gewerkeText, "AbnGewerke"),
                templatesLabel = ScreenCopy.AbnGewerke.TEMPLATES,
                views = views,
                viewsLabel = ScreenCopy.AbnGewerke.VIEWS,
                rows = overview.rows.map { row ->
                    InspectionTradeRow(
                        tradeId = row.tradeId,
                        name = row.name,
                        subtitle = side(row.sub, "$OVERVIEW.rows.sub"),
                        status = InspectionStatus.of(row.status, "$OVERVIEW.rows.status"),
                        statusLabel = statusLabel(row.status),
                        target = RouteParser.route(row.route, "$OVERVIEW.rows.route"),
                    )
                },
            )
            val defectsBoard = DefectsBoardModel(
                title = tabTitle(maengelText, "AbnMaengel"),
                templatesLabel = ScreenCopy.AbnGewerke.TEMPLATES,
                views = views,
                viewsLabel = ScreenCopy.AbnGewerke.VIEWS,
                cards = defects.map { defect ->
                    val urgency = DefectUrgency.of(defect.urgency, "defects.urgency")
                    DefectCard(
                        id = defect.id,
                        trade = side(defect.trade, "defects.trade"),
                        title = defect.title,
                        dueLabel = defect.dueLabel,
                        meta = defect.meta,
                        urgency = urgency,
                        showsActions = true, // DM-1: every open card
                    )
                },
                remindLabel = ScreenCopy.AbnMaengel.REMIND,
                resolveLabel = ScreenCopy.AbnMaengel.RESOLVE_LIVE,
                resolvedLabel = ScreenCopy.AbnMaengel.RESOLVED,
                resolvedCount = resolved.count,
            )

            // F2: the fixture models are the baseline the captured steps are laid over.
            val fixtureElements = buildElements(elementsCheck)
            val step = buildStep(
                stepCheck,
                fixtureElements.nextTarget as? AppRoute.InspectionStep
                    ?: throw RepositoryException.Decoding("$CHECKS.elements.floors.items.route"),
                ::statusLabel,
                "$CHECKS.$FIXTURE_STEP",
                elementTitle = true,
            )
            val labels = stepLabels(step)
            val stepScreens = LiveStatus.stepScreens(step, fixtureElements, steps, labels, statusLabel("ok"), statusLabel("open")).toMutableMap()
            // M10 N1 (M10A-D50): every other window step check (fixtures/n1-content.json) is built the same way.
            for (key in stepCheckKeys(repository, INSPECTED_TRADE) - FIXTURE_STEP) {
                val path = "${tradePath(INSPECTED_TRADE)}.checks.$key"
                val check = repository.inspectionCheck(INSPECTED_TRADE, key, StepCheck.serializer())
                val elementId = key.removePrefix("step")
                val route = AppRoute.InspectionStep(INSPECTED_TRADE, elementId, stepNumber(check.current.n, "$path.current"))
                val model = buildStep(check, route, ::statusLabel, path, elementTitle = true)
                stepScreens += LiveStatus.stepScreens(model, fixtureElements, steps, stepLabels(model), statusLabel("ok"), statusLabel("open"))
            }
            val elements = LiveStatus.floorMore(
                LiveStatus.elements(fixtureElements, steps, labels.size, statusLabel("ok"), statusLabel("open")),
                statusLabel("ok"),
                statusLabel("defect"),
                statusLabel("open"),
                stepScreens.keys,
            )
            return InspectionParts(
                inspections = LiveStatus.inspections(fixtureInspections, steps, elements, now, statusLabel("today")),
                defectsBoard = defectsBoard,
                elements = elements,
                steps = stepScreens,
                defectForm = buildDefectForm(formCheck, now, repository.designNow()),
                signOff = buildSignOff(signatureCheck),
            )
        }

        private class EarlyTradeParts(
            val tradeProtocols: Map<String, TradeProtocolModel>,
            val electricalOverviews: Map<String, ElectricalOverviewModel>,
            val measureChecks: Map<AppRoute, MeasureCheckModel>,
            val roomChecks: Map<AppRoute, RoomCheckModel>,
            val panelChecks: Map<AppRoute, PanelCheckModel>,
            val smokeChecks: Map<AppRoute, SmokeCheckModel>,
            val steps: Map<AppRoute, StepModel>,
        )

        private fun tradePath(tradeId: String) = "inspections.byTrade.$tradeId"

        /** M9: the values stored at the step of [route] (no part), or null. */
        private fun valuesAt(steps: List<LiveStep>, route: AppRoute): kotlinx.serialization.json.JsonObject? {
            val key = de.baupilot.capture.StepKeys.of(route) ?: return null
            return steps.firstOrNull { it.key == key }?.values?.takeIf { it.isNotEmpty() }
        }

        private fun stepLabels(step: StepModel): List<String> =
            step.done.map { it.label } + step.current.title + step.next.map { it.label }

        /** The keys of [tradeId]'s checks whose `screen` is AbnPruefung, in fixture order. */
        private suspend fun stepCheckKeys(repository: BackendRepository, tradeId: String): List<String> {
            val trade = ((repository.inspections() as? JsonObject)?.get("byTrade") as? JsonObject)?.get(tradeId) as? JsonObject
            val checks = trade?.get("checks") as? JsonObject ?: return emptyList()
            return checks.filter { (_, node) -> ((node as? JsonObject)?.get("screen") as? JsonPrimitive)?.contentOrNull == STEP_SCREEN }
                .keys.toList()
        }

        /**
         * M10 N1 (M10A-D50): a check of another trade shown on the step screen (AbnPruefung). Its steps are
         * `inspection/<trade>/<check>/step/<n>`, so recording, photos and "In Ordnung -> next step" work as for a window.
         */
        private fun checkStepScreens(
            tradeId: String,
            key: String,
            check: StepCheck,
            steps: List<LiveStep>,
            statusLabel: (String) -> String,
        ): Map<AppRoute.InspectionStep, StepModel> {
            val path = "${tradePath(tradeId)}.checks.$key"
            val route = AppRoute.InspectionStep(tradeId, key, stepNumber(check.current.n, "$path.current"))
            val model = buildStep(check, route, statusLabel, path, elementTitle = false)
            return LiveStatus.stepScreens(model, null, steps, stepLabels(model), statusLabel("ok"), statusLabel("open"))
        }

        /** A step number: a JSON string holding a positive integer; anything else is a decoding error at [field]. */
        private fun stepNumber(text: String, field: String): Int =
            text.takeIf { STEP_NUMBER.matches(it) }?.toIntOrNull() ?: throw RepositoryException.Decoding(field)

        /** Earthworks, shell, carpentry and electrical, with every check they link to (M5 D2, D7, D9). */
        private suspend fun loadEarlyTrades(
            repository: BackendRepository,
            rows: List<InspectionTradeRow>,
            steps: List<LiveStep>,
        ): EarlyTradeParts {
            for (name in M5_SCREENS) repository.screenText(name, EmptyScreenText.serializer())
            val overviewLabels = repository.inspectionOverview().statusLabels
            fun statusLabel(key: String): String =
                overviewLabels[key]?.value ?: throw RepositoryException.Decoding("$OVERVIEW.statusLabels")
            val defectLabel = statusLabel("defect")
            val statusByTrade = rows.associate { it.tradeId to it.status }

            val protocols = ScreenCopy.Protocol.TRADES.associateWith { repository.tradeSlice(it, TradeProtocolDto.serializer()) }
            val electrical = repository.tradeSlice(ELECTRICAL_TRADE, ElectricalOverviewDto.serializer())

            val measureChecks = LinkedHashMap<AppRoute, MeasureCheckModel>()
            val roomChecks = LinkedHashMap<AppRoute, RoomCheckModel>()
            val panelChecks = LinkedHashMap<AppRoute, PanelCheckModel>()
            val smokeChecks = LinkedHashMap<AppRoute, SmokeCheckModel>()
            val stepScreens = LinkedHashMap<AppRoute, StepModel>()
            val checkSources = protocols.map { (tradeId, dto) -> tradeId to dto.checks } + (ELECTRICAL_TRADE to electrical.checks)
            for ((tradeId, checks) in checkSources) {
                for ((key, node) in checks.orEmpty()) {
                    val path = "${tradePath(tradeId)}.checks.$key"
                    // D2: the fixture `screen` value decides which screen a check is built for.
                    when (((node as? JsonObject)?.get("screen") as? JsonPrimitive)?.contentOrNull) {
                        "RohbauMasse" -> {
                            val route = AppRoute.InspectionCheck(tradeId, key)
                            val check = repository.inspectionCheck(tradeId, key, MeasureCheckDto.serializer())
                            if (check.measurementKey != "shellOpening") throw RepositoryException.Decoding("$path.measurementKey")
                            val opening = repository.measurementSlice(check.measurementKey, ShellOpeningDto.serializer())
                            measureChecks[route] = buildMeasure(route, check, opening, defectLabel, path)
                        }
                        "ElRaum" -> {
                            val route = AppRoute.InspectionRoom(tradeId, key)
                            roomChecks[route] = buildRoom(
                                route,
                                repository.inspectionCheck(tradeId, key, RoomCheckDto.serializer()),
                                defectLabel,
                                path,
                            )
                        }
                        "ElVerteiler" -> {
                            val route = AppRoute.InspectionCheck(tradeId, key)
                            panelChecks[route] = buildPanel(
                                route,
                                repository.inspectionCheck(tradeId, key, PanelCheckDto.serializer()),
                                path,
                            )
                        }
                        "ElRauchmelder" -> {
                            val route = AppRoute.InspectionCheck(tradeId, key)
                            smokeChecks[route] = LiveValues.smoke(
                                buildSmoke(route, repository.inspectionCheck(tradeId, key, SmokeCheckDto.serializer()), path),
                                valuesAt(steps, route),
                            )
                        }
                        STEP_SCREEN -> stepScreens += checkStepScreens(
                            tradeId, key, repository.inspectionCheck(tradeId, key, StepCheck.serializer()), steps, ::statusLabel,
                        )
                        else -> throw RepositoryException.Decoding(path)
                    }
                }
            }

            val resolvable: Set<AppRoute> = measureChecks.keys + roomChecks.keys + panelChecks.keys + smokeChecks.keys + stepScreens.keys
            // D9: a link to a check, room or (N1) check step must resolve at load time, never on tap.
            fun resolve(route: AppRoute?, field: String) {
                if ((route is AppRoute.InspectionCheck || route is AppRoute.InspectionRoom || route is AppRoute.InspectionStep) &&
                    route !in resolvable
                ) {
                    throw RepositoryException.Decoding(field)
                }
            }

            // M10 A-P8: a real project without an overview row of the trade has no protocol to open.
            val tradeProtocols = protocols.filterKeys { it in statusByTrade }.mapValues { (tradeId, dto) ->
                val model = buildProtocol(tradeId, dto, statusByTrade[tradeId], defectLabel)
                model.groups.flatMap { it.rows }.forEach { row ->
                    resolve((row.target as? NavigationTarget.Push)?.route, "${tradePath(tradeId)}.groups.rows.route")
                }
                model
            }
            val overview = LiveStatus.electrical(buildElectrical(electrical), steps, ScreenCopy.ElUebersicht::tone)
            overview.groups.flatMap { it.rows }.forEach { resolve(it.target, "${tradePath(ELECTRICAL_TRADE)}.groups.rows.route") }
            return EarlyTradeParts(
                tradeProtocols = tradeProtocols,
                electricalOverviews = mapOf(ELECTRICAL_TRADE to overview),
                measureChecks = measureChecks,
                roomChecks = roomChecks,
                panelChecks = panelChecks,
                smokeChecks = smokeChecks,
                steps = stepScreens,
            )
        }

        private class LaterTradeParts(
            val tradeOverviews: Map<String, TradeOverviewModel>,
            val slopeChecks: Map<AppRoute, SlopeCheckModel>,
            val pressureChecks: Map<AppRoute, PressureCheckModel>,
            val flatnessChecks: Map<AppRoute, FlatnessCheckModel>,
            val readinessChecks: Map<AppRoute, ReadinessCheckModel>,
            val objectChecks: Map<AppRoute, ObjectCheckModel>,
            val tileChecks: Map<AppRoute, TileCheckModel>,
            val paintChecks: Map<AppRoute, PaintCheckModel>,
            val steps: Map<AppRoute, StepModel>,
        )

        /**
         * Sanitär, Estrich, Fliesen and Maler with every check they link to (M6 D2, D7, D8, D16).
         * [earlyChecks] are the M5 check routes; the resolve below runs over them and the M6 routes.
         */
        private suspend fun loadLaterTrades(
            repository: BackendRepository,
            earlyChecks: Set<AppRoute>,
            steps: List<LiveStep>,
        ): LaterTradeParts {
            for (name in M6_SCREENS) repository.screenText(name, EmptyScreenText.serializer())
            val statusLabels = repository.inspectionOverview().statusLabels
            fun statusLabel(key: String): String =
                statusLabels[key]?.value ?: throw RepositoryException.Decoding("$OVERVIEW.statusLabels")
            val defectLabel = statusLabel("defect")
            val okLabel = statusLabel("ok")
            val acceptedLabel = statusLabel("accepted")

            val trades = ScreenCopy.TradeOverview.TRADES.associateWith { repository.tradeSlice(it, TradeOverviewDto.serializer()) }

            val slopeChecks = LinkedHashMap<AppRoute, SlopeCheckModel>()
            val pressureChecks = LinkedHashMap<AppRoute, PressureCheckModel>()
            val flatnessChecks = LinkedHashMap<AppRoute, FlatnessCheckModel>()
            val readinessChecks = LinkedHashMap<AppRoute, ReadinessCheckModel>()
            val objectChecks = LinkedHashMap<AppRoute, ObjectCheckModel>()
            val tileChecks = LinkedHashMap<AppRoute, TileCheckModel>()
            val paintChecks = LinkedHashMap<AppRoute, PaintCheckModel>()
            val stepScreens = LinkedHashMap<AppRoute, StepModel>()
            for ((tradeId, dto) in trades) {
                for ((key, node) in dto.checks.orEmpty()) {
                    val path = "${tradePath(tradeId)}.checks.$key"
                    // D2: the fixture `screen` value decides which screen a check is built for.
                    when (((node as? JsonObject)?.get("screen") as? JsonPrimitive)?.contentOrNull) {
                        "SanGefaelle" -> {
                            val check = repository.inspectionCheck(tradeId, key, SlopeCheckDto.serializer())
                            if (check.measurementKey != "drainSlope") throw RepositoryException.Decoding("$path.measurementKey")
                            val slope = repository.measurementSlice(check.measurementKey, DrainSlopeDto.serializer())
                            val model = buildSlope(tradeId, key, check, slope, defectLabel, path)
                            slopeChecks[model.route] = model
                        }
                        "SanDruck" -> {
                            val route = AppRoute.InspectionCheck(tradeId, key)
                            val values = valuesAt(steps, route)
                            pressureChecks[route] =
                                buildPressure(route, repository.inspectionCheck(tradeId, key, PressureCheckDto.serializer()), path)
                                    .copy(startedAt = LiveValues.startedAt(values), endReading = LiveValues.endReading(values))
                        }
                        "SanBad" -> {
                            val route = AppRoute.InspectionRoom(tradeId, key)
                            objectChecks[route] =
                                buildObjects(route, repository.inspectionCheck(tradeId, key, ObjectCheckDto.serializer()), path)
                        }
                        "EsEbenheit" -> {
                            val route = AppRoute.InspectionCheck(tradeId, key)
                            val check = repository.inspectionCheck(tradeId, key, FlatnessCheckDto.serializer())
                            if (check.measurementKey != "screedFlatness") throw RepositoryException.Decoding("$path.measurementKey")
                            val flatness = repository.measurementSlice(check.measurementKey, ScreedFlatnessDto.serializer())
                            flatnessChecks[route] = buildFlatness(route, check, flatness, path)
                        }
                        "EsBelegreife" -> {
                            val route = AppRoute.InspectionCheck(tradeId, key)
                            val check = repository.inspectionCheck(tradeId, key, ReadinessCheckDto.serializer())
                            if (check.measurementKey != "screedHeating") throw RepositoryException.Decoding("$path.measurementKey")
                            val heating = repository.measurementSlice(check.measurementKey, ScreedHeatingDto.serializer())
                            val values = valuesAt(steps, route)
                            val stored = LiveValues.days(values)
                            readinessChecks[route] = LiveValues.readiness(buildReadiness(route, check, heating), values, heating.recordedDays)
                                .copy(nextDay = LiveValues.nextDay(heating.recordedDays, stored), storedDays = stored)
                        }
                        "FlBad" -> {
                            val route = AppRoute.InspectionRoom(tradeId, key)
                            tileChecks[route] = LiveValues.tiles(
                                buildTiles(route, repository.inspectionCheck(tradeId, key, TileCheckDto.serializer()), path),
                                valuesAt(steps, route),
                            )
                        }
                        "MaRaum" -> {
                            val route = AppRoute.InspectionRoom(tradeId, key)
                            paintChecks[route] = LiveValues.paint(
                                buildPaint(route, repository.inspectionCheck(tradeId, key, PaintCheckDto.serializer()), defectLabel, okLabel, path),
                                valuesAt(steps, route),
                            )
                        }
                        STEP_SCREEN -> stepScreens += checkStepScreens(
                            tradeId, key, repository.inspectionCheck(tradeId, key, StepCheck.serializer()), steps, ::statusLabel,
                        )
                        else -> throw RepositoryException.Decoding("$path.screen")
                    }
                }
            }

            // D2: the union of the M5 and M6 check routes. Every kind of check route is tested here, including
            // `InspectionCheckItem`; a copy of the M5 condition would let item routes pass unchecked.
            val resolvable: Set<AppRoute> = earlyChecks + slopeChecks.keys + pressureChecks.keys + flatnessChecks.keys +
                readinessChecks.keys + objectChecks.keys + tileChecks.keys + paintChecks.keys + stepScreens.keys
            fun resolve(route: AppRoute?, field: String) {
                if ((route is AppRoute.InspectionCheck || route is AppRoute.InspectionRoom || route is AppRoute.InspectionCheckItem ||
                        route is AppRoute.InspectionStep) &&
                    route !in resolvable
                ) {
                    throw RepositoryException.Decoding(field)
                }
            }

            val overviews = trades.mapValues { (tradeId, dto) ->
                val model = LiveStatus.overview(buildTradeOverview(tradeId, dto, acceptedLabel), steps, ScreenCopy.TradeOverview::tone)
                model.groups.flatMap { it.rows }.forEach { resolve(it.target, "${tradePath(tradeId)}.groups.rows.route") }
                model
            }
            return LaterTradeParts(
                tradeOverviews = overviews,
                slopeChecks = slopeChecks,
                pressureChecks = pressureChecks,
                flatnessChecks = flatnessChecks,
                readinessChecks = readinessChecks,
                objectChecks = objectChecks,
                tileChecks = tileChecks,
                paintChecks = paintChecks,
                steps = stepScreens,
            )
        }

        private fun buildTradeOverview(tradeId: String, dto: TradeOverviewDto, acceptedLabel: String): TradeOverviewModel {
            val path = tradePath(tradeId)
            val phases = dto.phases
            val facts = dto.facts
            val header = when {
                phases != null && facts == null -> OverviewHeader.Phases(phases.map { phase ->
                    val status = phase.statusLabel
                    val progress = phase.progressLabel
                    // D16: Android reads neither `dateLabel` nor the iOS side of the status.
                    val kind = when {
                        status == null && progress != null -> PhaseKind.Active(
                            progress,
                            ScreenCopy.TradeOverview.activePhaseFraction(tradeId) ?: throw RepositoryException.Decoding("$path.phases"),
                        )
                        status != null && progress == null -> {
                            val text = side(status, "$path.phases.statusLabel")
                            if (text.startsWith(acceptedLabel)) PhaseKind.Done(text, null) else PhaseKind.Planned(text)
                        }
                        else -> throw RepositoryException.Decoding("$path.phases")
                    }
                    PhaseModel(phase.title, kind)
                })
                phases == null && facts != null -> OverviewHeader.Facts(facts.map { OverviewFact(it.label, it.value) })
                else -> throw RepositoryException.Decoding(path)
            }
            return TradeOverviewModel(
                tradeId = tradeId,
                title = dto.title,
                subtitle = side(dto.subtitle, "$path.subtitle"),
                header = header,
                notice = dto.banner?.text,
                groups = dto.groups.mapIndexed { groupIndex, group ->
                    TradeOverviewGroup(
                        title = group.title,
                        rows = group.rows.mapIndexed { rowIndex, row ->
                            val sub = side(row.sub, "$path.groups.rows.sub")
                            TradeOverviewRow(
                                name = row.name,
                                sub = sub,
                                statusLabel = row.statusLabel,
                                tone = ScreenCopy.TradeOverview.tone(row.statusLabel)
                                    ?: throw RepositoryException.Decoding("$path.groups.rows.statusLabel"),
                                leading = when (tradeId) {
                                    "plumbing" -> OverviewLeading.Icon(
                                        ScreenCopy.TradeOverview.plumbingIcon(groupIndex, rowIndex)
                                            ?: throw RepositoryException.Decoding("$path.groups"),
                                    )
                                    "painting" -> OverviewLeading.Swatch(
                                        ScreenCopy.MaUebersicht.swatch(sub.trim().substringBefore(' ').trim(',', '·'))
                                            ?: throw RepositoryException.Decoding("$path.groups.rows.sub"),
                                    )
                                    else -> OverviewLeading.None
                                },
                                target = RouteParser.route(row.route, "$path.groups.rows.route"),
                            )
                        },
                    )
                },
            )
        }

        /**
         * Step continuity as in M5: `current.n` is `doneCount + 1` and `next[i].n` is `current.n + 1 + i`; anything
         * else is a decoding error at `<path>.next`. Returns the number of the current step.
         */
        private fun checkSteps(doneCount: Int, currentN: String, nextNs: List<String>, path: String): Int {
            val current = stepNumber(currentN, "$path.current")
            val next = nextNs.map { stepNumber(it, "$path.next") }
            if (current != doneCount + 1 || next.indices.any { next[it] != current + 1 + it }) {
                throw RepositoryException.Decoding("$path.next")
            }
            return current
        }

        /** D7: "jetzt" and "offen" are the current and the open section; a measured one is ok at or above the Soll. */
        private fun sectionStatus(label: String, sollTenths: Int): SectionStatus = when (label) {
            ScreenCopy.SanGefaelle.SECTION_NOW -> SectionStatus.Now
            ScreenCopy.SanGefaelle.SECTION_OPEN -> SectionStatus.Open
            else -> {
                val match = SECTION_PERCENT.find(label) ?: throw RepositoryException.Decoding("measurements.drainSlope.sections")
                val tenths = match.groupValues[1].toInt() * 10 + match.groupValues[2].toInt()
                if (tenths >= sollTenths) SectionStatus.Ok else SectionStatus.Defect
            }
        }

        private fun buildSlope(
            tradeId: String,
            key: String,
            check: SlopeCheckDto,
            slope: DrainSlopeDto,
            defectLabel: String,
            path: String,
        ): SlopeCheckModel {
            val initial = SlopeViewModel.of(
                lenDm = slope.lengthDm,
                dropMm = slope.dropMm,
                sollDefault = slope.parameter.default,
                sollMin = slope.parameter.min,
                sollMax = slope.parameter.max,
                lengthMin = slope.lengthRange.min,
                lengthMax = slope.lengthRange.max,
                lengthStep = slope.lengthRange.step,
                dropMin = slope.dropRange.min,
                dropMax = slope.dropRange.max,
                dropStep = slope.dropRange.step,
                labels = SlopeLabels(slope.labels.sufficient, slope.labels.tooFlat, slope.labels.sollPrefix),
            )
            val sections = slope.sections.map { SlopeSection(it.id, it.label, sectionStatus(it.label, initial.sollTenths)) }
            val now = sections.singleOrNull { it.status == SectionStatus.Now } ?: throw RepositoryException.Decoding(path)
            val counter = side(check.counter, "$path.counter")
            val numbers = SLOPE_COUNTER.find(counter)?.groupValues
            if (check.subtitle.substringBefore(" · ") != now.id ||
                numbers == null ||
                numbers[1].toInt() != sections.indexOf(now) + 1 ||
                numbers[2].toInt() != sections.size
            ) {
                throw RepositoryException.Decoding(path)
            }
            return SlopeCheckModel(
                route = AppRoute.InspectionCheckItem(tradeId, key, now.id),
                counter = counter,
                title = check.title,
                subtitle = check.subtitle,
                hint = check.hint,
                warning = check.warning,
                sections = sections,
                initial = initial,
                defectLabel = defectLabel,
                lengthLabel = ScreenCopy.SanGefaelle.LENGTH,
                dropLabel = ScreenCopy.SanGefaelle.DROP,
                saveLabel = ScreenCopy.SanGefaelle.SAVE,
                photoLabel = ScreenCopy.SanGefaelle.PHOTO,
                schemaLevelLabel = ScreenCopy.SanGefaelle.SCHEMA_LEVEL,
                schemaDeltaLabel = ScreenCopy.SanGefaelle.SCHEMA_DELTA,
                defectTarget = AppRoute.NewDefect,
            )
        }

        private fun buildPressure(route: AppRoute.InspectionCheck, check: PressureCheckDto, path: String): PressureCheckModel {
            val current = checkSteps(check.done.size, check.current.n, check.next.map { it.n }, path)
            return PressureCheckModel(
                route = route,
                counter = side(check.counter, "$path.counter"),
                title = check.title,
                subtitle = side(check.subtitle, "$path.subtitle"),
                done = check.done.map { StepDoneRow(it.label, side(it.meta, "$path.done.meta")) },
                current = PressureCurrent(current, check.current.title),
                timer = PressureTimer(
                    fraction = ScreenCopy.SanDruck.RING_FRACTION,
                    remaining = check.timer.remaining,
                    accessibilityLabel = check.timer.progressLabel,
                    remainingLabel = check.timer.remainingLabel,
                    note = check.timer.note,
                    startLabel = check.timer.start.label,
                    startValue = check.timer.start.value,
                    endLabel = check.timer.end.label,
                    endPlaceholder = check.timer.end.value,
                ),
                next = check.next.map { PressureNextRow(it.n, it.label, it.tag) },
                photoLabel = ScreenCopy.SanDruck.PHOTO,
                progress = ScreenCopy.SanDruck.PROGRESS,
            )
        }

        private fun buildObjects(route: AppRoute.InspectionRoom, check: ObjectCheckDto, path: String): ObjectCheckModel {
            // D16/D17: the Android line under the title is `counter`; `subtitle` is the iOS back-bar text and is never read.
            val selected = check.objects.singleOrNull { it.selected }
            if (selected == null || check.objects.any { it.done && it.selected }) throw RepositoryException.Decoding("$path.objects")
            return ObjectCheckModel(
                route = route,
                counter = side(check.counter, "$path.counter"),
                title = check.title,
                objects = check.objects.map {
                    ObjectTab(it.name, if (it.selected) ObjectState.Now else if (it.done) ObjectState.Done else ObjectState.Open)
                },
                heading = selected.name,
                checks = check.checks.map { ObjectCheckRow(it.label, side(it.hint, "$path.checks.hint"), it.ok) },
                nextHint = check.nextHint,
                tabsLabel = ScreenCopy.SanBad.TABS,
            )
        }

        private fun buildFlatness(
            route: AppRoute.InspectionCheck,
            check: FlatnessCheckDto,
            flatness: ScreedFlatnessDto,
            path: String,
        ): FlatnessCheckModel = FlatnessCheckModel(
            route = route,
            counter = side(check.counter, "$path.counter"),
            title = check.title,
            subtitleFormat = ScreenCopy.EsEbenheit.SUBTITLE_FORMAT,
            instruction = ScreenCopy.EsEbenheit.INSTRUCTION,
            stepperLabelPrefix = ScreenCopy.EsEbenheit.STEPPER_LABEL_PREFIX,
            stepperAccessibilityNoun = ScreenCopy.EsEbenheit.STEPPER_NOUN,
            saveLabel = ScreenCopy.EsEbenheit.SAVE,
            photoLabel = ScreenCopy.EsEbenheit.PHOTO,
            measuredFormat = ScreenCopy.EsEbenheit.MEASURED_FORMAT,
            initial = FlatnessViewModel.of(
                limitDefault = flatness.parameter.default,
                limitMin = flatness.parameter.min,
                limitMax = flatness.parameter.max,
                gap = flatness.gap,
                points = flatness.points,
                gapMin = flatness.gapMin,
                gapMax = flatness.gapMax,
                gapStep = flatness.gapStep,
                labels = FlatnessLabels(
                    flatness.labels.within,
                    flatness.labels.outside,
                    flatness.labels.none,
                    flatness.labels.point,
                    flatness.labels.pluralSuffix,
                    flatness.labels.overLimit,
                ),
            ),
            defectTarget = AppRoute.NewDefect,
        )

        private fun buildReadiness(route: AppRoute.InspectionCheck, check: ReadinessCheckDto, heating: ScreedHeatingDto): ReadinessCheckModel {
            val field = "measurements.screedHeating"
            val days = heating.planCelsius.size
            if (heating.todayDay !in 1..days || heating.recordedDays < 0 || heating.recordedDays >= heating.todayDay) {
                throw RepositoryException.Decoding(field)
            }
            val scaleMax = ScreenCopy.EsBelegreife.BAR_SCALE_MAX
            val scaleHeight = ScreenCopy.EsBelegreife.BAR_SCALE_HEIGHT
            val bars = heating.planCelsius.mapIndexed { index, celsius ->
                HeatingBar(
                    // round(value / 45 * 72), half up, in integers.
                    height = (2 * celsius * scaleHeight + scaleMax) / (2 * scaleMax),
                    kind = when {
                        index < heating.recordedDays -> HeatingBarKind.Recorded
                        index == heating.todayDay - 1 -> HeatingBarKind.Today
                        else -> HeatingBarKind.Planned
                    },
                )
            }
            return ReadinessCheckModel(
                route = route,
                screenTitle = ScreenCopy.EsBelegreife.TITLE,
                cardTitle = check.title,
                counter = check.counter,
                text = check.subtitle,
                chart = HeatingChart(
                    bars = bars,
                    accessibilityLabel = check.chart.label,
                    start = check.chart.start,
                    max = check.chart.max,
                    end = check.chart.end,
                    today = check.chart.today,
                    plan = check.chart.plan,
                    action = check.chart.action,
                ),
                cm = CmSection(
                    title = check.cmTitle,
                    tag = check.cmTag,
                    text = check.cmText,
                    rows = check.cm.map { CmRow(it.label, it.meta, it.done) },
                    note = check.cmNote,
                ),
            )
        }

        private fun buildTiles(route: AppRoute.InspectionRoom, check: TileCheckDto, path: String): TileCheckModel {
            val current = checkSteps(check.done.size, check.current.n, check.next.map { it.n }, path)
            val columns = ScreenCopy.FlBad.COLUMNS
            if (check.tiles.size != columns * ScreenCopy.FlBad.ROWS) throw RepositoryException.Decoding("$path.tiles")
            return TileCheckModel(
                route = route,
                counter = side(check.counter, "$path.counter"),
                title = check.title,
                subtitle = side(check.subtitle, "$path.subtitle"),
                done = check.done.map { it.label },
                current = TileCurrent(current, check.current.title, check.current.text),
                next = check.next.map { StepNextRow(it.n, it.label) },
                columns = columns,
                tiles = check.tiles.map { tile ->
                    val hollow = when (tile.status) {
                        "ok" -> false
                        "defect" -> true
                        else -> throw RepositoryException.Decoding("$path.tiles")
                    }
                    TileModel(tile.id, hollow, tile.label, tile.aria)
                },
                wallLabel = check.wallLabel,
                markHint = check.markHint,
                gridAccessibilityLabel = check.gridAria,
                result = check.result,
                defectLabel = ScreenCopy.FlBad.DEFECT,
                noneLabel = ScreenCopy.FlBad.NONE,
                progress = ScreenCopy.FlBad.PROGRESS,
                defectTarget = AppRoute.NewDefect,
            )
        }

        private fun buildPaint(
            route: AppRoute.InspectionRoom,
            check: PaintCheckDto,
            defectLabel: String,
            okLabel: String,
            path: String,
        ): PaintCheckModel {
            val current = checkSteps(check.done.size, check.current.n, check.next.map { it.n }, path)
            val selected = check.walls.singleOrNull { it.selected }
            if (selected == null || selected.name.endsWith(TICK_SUFFIX)) throw RepositoryException.Decoding("$path.walls")
            return PaintCheckModel(
                route = route,
                counter = side(check.counter, "$path.counter"),
                title = check.title,
                subtitle = side(check.subtitle, "$path.subtitle"),
                done = check.done.map { it.label },
                doneSwatch = ScreenCopy.MaRaum.DONE_SWATCH,
                current = TileCurrent(current, check.current.title, check.current.text),
                walls = check.walls.map {
                    WallTab(it.name, if (it.selected) WallState.Now else if (it.name.endsWith(TICK_SUFFIX)) WallState.Done else WallState.Open)
                },
                wallsLabel = ScreenCopy.MaRaum.WALLS,
                next = check.next.map { StepNextRow(it.n, it.label) },
                defectLabel = defectLabel,
                okLabel = okLabel,
                photoLabel = ScreenCopy.MaRaum.PHOTO,
                progress = ScreenCopy.MaRaum.PROGRESS,
                defectTarget = AppRoute.NewDefect,
            )
        }

        private fun buildProtocol(tradeId: String, dto: TradeProtocolDto, status: InspectionStatus?, defectLabel: String): TradeProtocolModel {
            val path = tradePath(tradeId)
            val tone = status?.let(ScreenCopy.Protocol::bannerTone) ?: throw RepositoryException.Decoding("$path.banner")
            return TradeProtocolModel(
                tradeId = tradeId,
                title = dto.title,
                subtitle = side(dto.subtitle, "$path.subtitle"),
                banner = ProtocolBanner(
                    tone = tone,
                    title = dto.banner.title,
                    text = dto.banner.text,
                    documentLabel = dto.banner.documentLabel,
                    target = if (tone == BannerTone.Warn) NavigationTarget.Defects else null,
                ),
                groups = dto.groups.map { group ->
                    ProtocolGroup(
                        group.title,
                        group.rows.map { row ->
                            ProtocolRow(
                                label = side(row.label, "$path.groups.rows.label"),
                                meta = row.meta,
                                mark = ScreenCopy.Protocol.rowMark(row.meta, defectLabel),
                                target = row.route?.let { RouteParser.inspectionLink(it, "$path.groups.rows.route") },
                            )
                        },
                    )
                },
            )
        }

        private fun buildElectrical(dto: ElectricalOverviewDto): ElectricalOverviewModel {
            val path = tradePath(ELECTRICAL_TRADE)
            return ElectricalOverviewModel(
                tradeId = ELECTRICAL_TRADE,
                title = dto.title,
                subtitle = side(dto.subtitle, "$path.subtitle"),
                // D16: Android reads neither `dateLabel` nor `more`; both are null there.
                phases = dto.phases.map { phase ->
                    val kind = when {
                        phase.statusLabel != null && phase.progressLabel == null ->
                            PhaseKind.Done(side(phase.statusLabel, "$path.phases.statusLabel"), null)
                        phase.statusLabel == null && phase.progressLabel != null ->
                            PhaseKind.Active(phase.progressLabel, ScreenCopy.ElUebersicht.ACTIVE_PHASE_FRACTION)
                        else -> throw RepositoryException.Decoding("$path.phases")
                    }
                    PhaseModel(phase.title, kind)
                },
                groups = dto.groups.mapIndexed { groupIndex, group ->
                    ElectricalGroup(
                        title = side(group.title, "$path.groups.title"),
                        moreLabel = null,
                        rows = group.rows.mapIndexed { rowIndex, row ->
                            ElectricalRow(
                                name = row.name,
                                sub = row.sub,
                                icon = ScreenCopy.ElUebersicht.icon(groupIndex, rowIndex) ?: throw RepositoryException.Decoding("$path.groups"),
                                statusLabel = row.statusLabel,
                                tone = ScreenCopy.ElUebersicht.tone(row.statusLabel)
                                    ?: throw RepositoryException.Decoding("$path.groups.rows.statusLabel"),
                                target = RouteParser.route(row.route, "$path.groups.rows.route"),
                            )
                        },
                    )
                },
            )
        }

        private fun buildMeasure(
            route: AppRoute.InspectionCheck,
            check: MeasureCheckDto,
            opening: ShellOpeningDto,
            defectLabel: String,
            path: String,
        ): MeasureCheckModel = MeasureCheckModel(
            route = route,
            counter = side(check.counter, "$path.counter"),
            title = check.title,
            subtitleFormat = ScreenCopy.RohbauMasse.SUBTITLE_FORMAT,
            instruction = ScreenCopy.RohbauMasse.INSTRUCTION,
            measuredHeading = ScreenCopy.RohbauMasse.MEASURED_HEADING,
            plumbTitle = ScreenCopy.RohbauMasse.PLUMB_TITLE,
            plumbSubtitle = ScreenCopy.RohbauMasse.PLUMB_SUBTITLE,
            plumbValue = ScreenCopy.RohbauMasse.PLUMB_VALUE,
            saveLabel = ScreenCopy.RohbauMasse.SAVE,
            photoLabel = ScreenCopy.RohbauMasse.PHOTO,
            defectLabel = defectLabel,
            withinLabel = opening.labels.within,
            outsideLabel = opening.labels.outside,
            dimensions = listOf(
                MeasureDimensionModel(MeasureDimension.WIDTH, opening.dimLabels.w),
                MeasureDimensionModel(MeasureDimension.HEIGHT, opening.dimLabels.h),
            ),
            measured = opening.measured,
            initial = MeasureViewModel.of(
                target = opening.target.w to opening.target.h,
                actual = opening.actual.w to opening.actual.h,
                step = opening.stepperDelta,
                toleranceDefault = opening.parameter.default,
                toleranceMin = opening.parameter.min,
                toleranceMax = opening.parameter.max,
                unit = opening.parameter.unit,
            ),
            defectTarget = AppRoute.NewDefect,
        )

        private fun buildRoom(route: AppRoute.InspectionRoom, check: RoomCheckDto, defectLabel: String, path: String): RoomCheckModel =
            RoomCheckModel(
                route = route,
                counter = side(check.counter, "$path.counter"),
                title = check.title,
                subtitle = side(check.subtitle, "$path.subtitle"),
                done = check.done.map { StepDoneRow(it.label, side(it.meta, "$path.done.meta")) },
                current = RoomCurrent(stepNumber(check.current.n, "$path.current"), check.current.title, check.current.text),
                sockets = check.sockets.map {
                    SocketTile(it.id, it.label, SocketStatus.of(it.status, "$path.sockets"), it.aria)
                },
                progressLabel = side(check.progress, "$path.progress"),
                defectNote = check.defectNote,
                okNote = check.okNote,
                defectLabel = defectLabel,
                next = check.next.map {
                    stepNumber(it.n, "$path.next")
                    StepNextRow(it.n, side(it.label, "$path.next.label"))
                },
                progress = ScreenCopy.ElRaum.PROGRESS,
                defectTarget = AppRoute.NewDefect,
            )

        private fun buildPanel(route: AppRoute.InspectionCheck, check: PanelCheckDto, path: String): PanelCheckModel {
            if (check.current.outcomes.size != 2) throw RepositoryException.Decoding("$path.current.outcomes")
            return PanelCheckModel(
                route = route,
                counter = side(check.counter, "$path.counter"),
                title = check.title,
                callout = check.subtitle,
                done = check.done.map { StepDoneRow(it.label, side(it.meta, "$path.done.meta")) },
                current = PanelCurrent(
                    stepNumber(check.current.n, "$path.current"),
                    check.current.title,
                    check.current.text,
                    check.current.steps,
                ),
                fis = check.fis.map {
                    FiRow(it.name, it.sub, it.statusLabel, ScreenCopy.ElVerteiler.tone(it.statusLabel) ?: throw RepositoryException.Decoding("$path.fis"))
                },
                outcomes = check.current.outcomes,
                next = check.next.map {
                    stepNumber(it.n, "$path.next")
                    PanelNextRow(it.n, it.label, it.tag)
                },
                progress = ScreenCopy.ElVerteiler.PROGRESS,
                defectTarget = AppRoute.NewDefect,
            )
        }

        private fun buildSmoke(route: AppRoute.InspectionCheck, check: SmokeCheckDto, path: String): SmokeCheckModel {
            val rooms = check.rooms.map {
                SmokeRoom(
                    it.name,
                    it.statusLabel,
                    ScreenCopy.ElRauchmelder.roomStatus(it.statusLabel) ?: throw RepositoryException.Decoding("$path.rooms"),
                )
            }
            if (rooms.singleOrNull { it.status == SmokeRoomStatus.Now }?.name != check.current.room) {
                throw RepositoryException.Decoding("$path.current.room")
            }
            if (check.current.outcomes.size != 2) throw RepositoryException.Decoding("$path.current.outcomes")
            val done = ScreenCopy.ElRauchmelder.CHECKS_DONE
            if (check.checks.size != done.size) throw RepositoryException.Decoding("$path.checks")
            return SmokeCheckModel(
                route = route,
                counter = side(check.counter, "$path.counter"),
                title = check.title,
                subtitle = check.subtitle,
                room = check.current.room,
                nowLabel = check.current.title,
                checks = check.checks.mapIndexed { index, step -> SmokeCheckRow(step.label, step.hint, done[index]) },
                outcomes = check.current.outcomes,
                rooms = rooms,
                reminder = check.reminder,
                battery = check.battery,
                reminderInitiallyOn = ScreenCopy.ElRauchmelder.REMINDER_INITIALLY_ON,
                defectTarget = AppRoute.NewDefect,
            )
        }

        private fun buildElements(check: ElementsCheck): ElementsModel {
            val path = "$CHECKS.elements"
            val progress = check.progress.map { key ->
                ElementStatus.of(key, "$path.progress").also {
                    if (it == ElementStatus.Now) throw RepositoryException.Decoding("$path.progress")
                }
            }
            val floors = check.floors.map { floor ->
                FloorSection(
                    title = floor.title,
                    moreLabel = floor.more,
                    items = floor.items.map { item ->
                        ElementRow(
                            id = item.id,
                            room = item.room,
                            type = item.type,
                            label = item.label,
                            status = ElementStatus.of(item.status, "$path.floors.items.status"),
                            target = RouteParser.route(item.route, "$path.floors.items.route"),
                        )
                    },
                )
            }
            val current = floors.flatMap { it.items }.filter { it.status == ElementStatus.Now }
            if (current.size != 1) throw RepositoryException.Decoding("$path.floors")
            val nextTarget = current.single().target ?: throw RepositoryException.Decoding("$path.floors.items.route")
            fun summaryLabel(status: String): String =
                side(
                    check.summary.firstOrNull { it.status == status }?.label ?: throw RepositoryException.Decoding("$path.summary"),
                    "$path.summary.label",
                )
            return ElementsModel(
                tradeId = INSPECTED_TRADE,
                title = check.title,
                subtitle = side(check.subtitle, "$path.subtitle"),
                counter = side(check.counter, "$path.counter"),
                guide = side(check.guide, "$path.guide"),
                helpLabel = ScreenCopy.AbnElemente.GUIDE,
                progress = progress,
                // AndAbnElemente.dc.html:44-49: all, open, defect.
                chips = listOf(side(check.allLabel, "$path.allLabel"), summaryLabel("open"), summaryLabel("defect")),
                floors = floors,
                nextLabel = side(check.nextLabel, "$path.nextLabel"),
                nextTarget = nextTarget,
            )
        }

        /**
         * The step screen of [check] at [path]. A window step ([elementTitle]) names its element first: "F8 · Schlafen", or
         * "F4" alone (N1, no room in the fixture). The fixture step has two photo texts; an N1 step may have one, which
         * then labels both tiles.
         */
        private fun buildStep(
            check: StepCheck,
            route: AppRoute.InspectionStep,
            statusLabel: (String) -> String,
            path: String,
            elementTitle: Boolean,
        ): StepModel {
            val number = check.current.n.takeIf { STEP_NUMBER.matches(it) }?.toIntOrNull()
            val titled = !elementTitle || check.title == route.elementId || check.title.startsWith("${route.elementId} · ")
            if (number != route.step || !titled) {
                throw RepositoryException.Decoding(path)
            }
            val photoCount = if (path.endsWith(".$FIXTURE_STEP")) 2..2 else 1..2
            if (check.current.photos.size !in photoCount) throw RepositoryException.Decoding("$path.current.photos")
            return StepModel(
                route = route,
                counter = side(check.counter, "$path.counter"),
                title = check.title,
                subtitle = side(check.subtitle, "$path.subtitle"),
                done = check.done.map { StepDoneRow(it.label, side(it.meta, "$path.done.meta")) },
                current = StepCurrent(
                    n = number,
                    title = check.current.title,
                    text = check.current.text,
                    photoCaption = check.current.photos.first(),
                    addPhotoLabel = check.current.photos.last(),
                ),
                guideLabel = ScreenCopy.AbnPruefung.GUIDE,
                defectLabel = statusLabel("defect"),
                okLabel = statusLabel("ok"),
                next = check.next.map { StepNextRow(it.n, side(it.label, "$path.next.label")) },
                defectTarget = AppRoute.NewDefect,
                progress = ScreenCopy.AbnPruefung.PROGRESS,
            )
        }

        /** F1: the options count from [now]; the frozen default Frist is matched against the design day [designNow]. */
        private fun buildDefectForm(check: DefectFormCheck, now: java.time.LocalDate, designNow: java.time.LocalDate): DefectFormModel {
            val path = "$CHECKS.defectF2"
            val severity = check.severity.options.indexOf(check.severity.selected)
            if (severity < 0) throw RepositoryException.Decoding("$path.severity")
            val offsets = ScreenCopy.AbnMangel.DEADLINE_OFFSET_DAYS
            if (check.deadlineOptions.size > offsets.size) throw RepositoryException.Decoding("$path.deadlineOptions")
            val options = check.deadlineOptions.mapIndexed { index, option ->
                DeadlineOption(side(option, "$path.deadlineOptions"), offsets[index])
            }
            val deadline = side(check.deadlineLabel, "$path.deadlineLabel")
            val initialDeadline = options.indexOfFirst { option ->
                option.offsetDays?.let { DeadlineMath.label(designNow, it, DeadlineStyle.Android) } == deadline
            }
            if (initialDeadline < 0) throw RepositoryException.Decoding("$path.deadlineLabel")
            return DefectFormModel(
                tradeId = INSPECTED_TRADE,
                title = ScreenCopy.AbnMangel.TITLE,
                saveLabel = ScreenCopy.AbnMangel.SAVE,
                context = check.context,
                finding = check.title,
                descriptionLabel = ScreenCopy.AbnMangel.DESCRIPTION,
                description = check.description,
                photosLabel = check.photosLabel,
                photoLabels = check.photos,
                addPhotoLabel = ScreenCopy.AbnMangel.ADD_PHOTO,
                severityLabel = ScreenCopy.AbnMangel.SEVERITY,
                severities = check.severity.options,
                initialSeverity = severity,
                selectedPrefix = ScreenCopy.AbnMangel.SELECTED_PREFIX,
                deadlineLabel = ScreenCopy.AbnMangel.DEADLINE,
                deadlineOptions = options,
                deadlineBase = now,
                initialDeadline = initialDeadline,
                responsibleLabel = ScreenCopy.AbnMangel.RESPONSIBLE,
                responsible = check.responsible,
                notifyLabel = check.notify.label,
                notifyInitial = check.notify.enabled,
            )
        }

        private fun buildSignOff(check: SignatureCheck): SignOffModel {
            val path = "$CHECKS.signature"
            // Tones by position, as the renderVals stats of AndAbnSignatur.dc.html:85-88.
            val tones = listOf(CountTone.Surface, CountTone.Ok, CountTone.Error)
            if (check.stats.size != tones.size) throw RepositoryException.Decoding("$path.stats")
            return SignOffModel(
                inspectionId = INSPECTED_TRADE,
                title = check.title,
                subtitle = side(check.subtitle, "$path.subtitle"),
                stats = check.stats.mapIndexed { index, stat -> SignOffStat(stat.n, stat.label, tones[index]) },
                reservedHeading = ScreenCopy.AbnSignatur.RESERVED,
                defects = check.defects.map {
                    SignOffDefect(it.title, it.meta, "${ScreenCopy.AbnSignatur.DUE_PREFIX} ${it.due}")
                },
                reservation = check.reservation,
                craftsmanLabel = ScreenCopy.AbnSignatur.CRAFTSMAN,
                craftsmanName = check.craftsman.name,
                craftsmanStatus = check.craftsman.signed,
                ownerLabel = side(check.owner, "$path.owner"),
                signHereLabel = ScreenCopy.AbnSignatur.SIGN_HERE,
                signatureLabel = ScreenCopy.AbnSignatur.SIGNATURE,
                finishLabel = ScreenCopy.AbnSignatur.FINISH,
                note = check.note,
                finishTarget = NavigationTarget.Defects,
            )
        }
    }
}

/** M10 N4: „Max Mustermann“ → „MM“; one word gives its first letter. */
internal fun initialsOf(name: String): String =
    name.trim().split(Regex("\\s+")).filter { it.isNotEmpty() }.let { words ->
        (words.take(1) + words.drop(1).takeLast(1)).joinToString("") { it.take(1).uppercase() }
    }

/**
 * M10 A-P8: the texts of a real (created or synced) project, built from its record instead of the prototype's
 * „Musterweg 12“ texts; the wording follows the prototype.
 */
internal class RealProject(
    private val project: de.baupilot.data.Project,
    private val trades: List<de.baupilot.data.Trade>,
    private val offers: List<de.baupilot.data.Offer>,
    /** Trade id → the firm of its awarded offer. */
    val awarded: Map<String, String> = emptyMap(),
) {
    val projectLabel: String get() = listOf(project.buildingType, project.address).filter { it.isNotEmpty() }.joinToString(" · ")
    val phaseLabel: String get() = "${project.phase.current} / ${project.phase.total}"
    val moveInLabel: String get() = if (project.moveIn.isEmpty()) "" else "Einzug geplant ${project.moveIn}"

    /**
     * Zeitplan: the axis starts at the project's Baubeginn („Mai 2027“, „05.2027“) and today is counted from it; a
     * Baubeginn that does not parse gives no axis labels and no today line. No asks.
     */
    fun schedule(base: de.baupilot.data.Schedule, now: java.time.LocalDate): de.baupilot.data.Schedule {
        val start = month(project.constructionStart)
            ?: return base.copy(originLabel = project.constructionStart, todayMonth = -1.0, axis = emptyList(), asks = emptyList())
        val elapsed = (now.year * 12 + now.monthValue - 1 - start) + (now.dayOfMonth - 1).toDouble() / now.lengthOfMonth()
        val axis = base.axis.map { tick ->
            val index = start + tick.month
            val name = MONTH_NAMES[index % 12]
            de.baupilot.data.AxisTick(tick.month, if (tick.month % 12 == 0) "$name ${"%02d".format((index / 12) % 100)}" else name)
        }
        return base.copy(originLabel = project.constructionStart, todayMonth = elapsed, axis = axis, asks = emptyList())
    }

    /** The trades to look at next with their offers: not done and not awarded, those with offers first, then by phase. */
    private val next: List<Pair<de.baupilot.data.Trade, Int>> =
        trades.filter { it.scheduleState != "done" && it.statusLabel != DocumentDetails.AWARDED }
            .map { trade -> trade to offers.count { it.tradeId == trade.id } }
            .sortedWith(compareBy({ it.second == 0 }, { it.first.phase })).take(3)

    private fun offersText(count: Int) = when (count) {
        0 -> "Noch keine Angebote"
        1 -> "1 Angebot da"
        else -> "$count Angebote da"
    }

    /** „KW 8“: the week the trade starts in, counted from the Baubeginn; `null` without a readable one. */
    private fun week(trade: de.baupilot.data.Trade): String? {
        val start = month(project.constructionStart) ?: return null
        val months = trade.window.startMonth.toInt()
        val index = start + months
        val day = java.time.LocalDate.of(index / 12, index % 12 + 1, 1).plusDays(((trade.window.startMonth - months) * 30).toLong())
        return "KW ${day.get(java.time.temporal.IsoFields.WEEK_OF_WEEK_BASED_YEAR)}"
    }

    /** docs/eigenleistung.md „Zeitfenster“: „KW 15–22“ from the trade's window, counted from the Baubeginn. */
    fun weeks(trade: de.baupilot.data.Trade): String? {
        val start = month(project.constructionStart) ?: return null
        fun week(months: Double): Int {
            val whole = months.toInt()
            val index = start + whole
            val day = java.time.LocalDate.of(index / 12, index % 12 + 1, 1).plusDays(((months - whole) * 30).toLong())
            return day.get(java.time.temporal.IsoFields.WEEK_OF_WEEK_BASED_YEAR)
        }
        val from = week(trade.window.startMonth)
        val to = week(trade.window.endMonth)
        return if (from == to) "KW $from" else "KW $from–$to"
    }

    /** Übersicht → „Als Nächstes benötigt“. */
    fun homeTrades(): List<HomeTradeRow> = next.map { (trade, count) ->
        HomeTradeRow(
            initial = trade.name.take(2),
            name = trade.name,
            `when` = listOfNotNull(week(trade)?.let { "ab $it" }, offersText(count)).joinToString(" · "),
            statusLabel = if (count >= 2) "Vergleichen" else "Anfragen",
            tradeId = trade.id,
            colors = StatusChipColors.Warn(), // FA-3: Vergleichen and Anfragen are warn
        )
    } + awardedHomeRows()

    /** Awarded trades that are not done yet, by phase. */
    private val awardedTrades: List<Pair<de.baupilot.data.Trade, String>> =
        trades.filter { it.scheduleState != "done" }.sortedBy { it.phase }
            .mapNotNull { trade -> awarded[trade.id]?.let { trade to it } }

    /** Übersicht → after „Als Nächstes benötigt“: the awarded trades with their firm. */
    private fun awardedHomeRows(): List<HomeTradeRow> = awardedTrades.take(3).map { (trade, firm) ->
        HomeTradeRow(
            initial = trade.name.take(2),
            name = trade.name,
            `when` = listOfNotNull(week(trade)?.let { "ab $it" }, firm).joinToString(" · "),
            statusLabel = DocumentDetails.AWARDED, // FA-3: „Beauftragt“ is the running role (info)
            tradeId = trade.id,
            colors = StatusChipColors.Info,
        )
    }

    /** Zeitplan → „Beauftragte Firmen“. */
    fun awardedRows(): List<ScheduleAskRow> = awardedTrades.map { (trade, firm) ->
        ScheduleAskRow(
            trade.name,
            listOfNotNull("✓ $firm", week(trade)?.let { "Start $it" }).joinToString(" · "),
            AppRoute.Trade(trade.id),
        )
    }

    /** Zeitplan → „Jetzt Handwerker anfragen“. */
    fun asks(): List<ScheduleAskRow> = next.map { (trade, count) ->
        ScheduleAskRow(
            trade.name,
            listOfNotNull(week(trade)?.let { "Start $it" }, offersText(count)).joinToString(" · "),
            AppRoute.Trade(trade.id),
        )
    }

    companion object {
        val MONTH_NAMES = listOf("Jan", "Feb", "Mär", "Apr", "Mai", "Jun", "Jul", "Aug", "Sep", "Okt", "Nov", "Dez")
        private val KEYS = listOf("jan", "feb", "mar", "apr", "mai", "jun", "jul", "aug", "sep", "okt", "nov", "dez")

        /** „März 2026“, „Mär 2026“, „3.2026“, „03/2026“ → months since year 0 (year·12 + month−1); anything else `null`. */
        fun month(text: String): Int? {
            var parts = text.lowercase().split(' ', '.', '/', '-').filter { it.isNotEmpty() }
            // „01.03.2026“: the day does not matter.
            if (parts.size == 3 && parts[0].toIntOrNull() in 1..31) parts = parts.drop(1)
            if (parts.size != 2) return null
            val year = parts[1].toIntOrNull()?.takeIf { it >= 1900 } ?: return null
            val number = parts[0].toIntOrNull()
            val month = if (number != null) {
                number.takeIf { it in 1..12 }
            } else {
                val word = parts[0].replace("ä", "a").replace("ae", "a")
                KEYS.indexOfFirst { word.startsWith(it) }.takeIf { it >= 0 }?.plus(1)
            }
            return month?.let { year * 12 + it - 1 }
        }
    }

    /** Profil → Bauvorhaben: the project row names the project and its start, „Beteiligte“ names nobody yet. */
    fun profileRow(group: String, label: String, sub: String?): Pair<String, String?>? {
        if (group != ScreenCopy.RealProject.PROFILE_GROUP) return null
        return when (label) {
            ScreenCopy.RealProject.PARTICIPANTS -> label to ""
            else -> projectLabel to (if (project.constructionStart.isEmpty()) "" else "Baubeginn ${project.constructionStart}")
        }
    }
}

/** docs/ux-review-2-scannen.md SC-4: a saved receipt on „Ausgabe“; [target] opens it („Dokument ansehen“). */
data class Receipt(val title: String, val meta: String, val file: java.io.File?, val target: AppRoute?)
