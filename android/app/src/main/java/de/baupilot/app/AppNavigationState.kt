package de.baupilot.app

import androidx.compose.runtime.saveable.Saver
import androidx.compose.runtime.saveable.listSaver

/** `route` equals the fixture `tabs[].route` (docs/ux-review-2-navigation.md NV-1: Kosten in place of Profil). */
enum class AppTab(val route: String) {
    Home("home"),
    Schedule("schedule"),
    Costs("costs"),
    Inspections("inspections"),
    Documents("documents"),
}

sealed interface AppRoute {
    data class Trade(val id: String) : AppRoute
    data class Compare(val tradeId: String) : AppRoute
    data class Document(val id: String) : AppRoute
    data object Notifications : AppRoute
    data class Inspection(val tradeId: String) : AppRoute
    data class InspectionStep(val tradeId: String, val elementId: String, val step: Int) : AppRoute
    data class InspectionCheck(val tradeId: String, val check: String) : AppRoute
    data class InspectionRoom(val tradeId: String, val roomId: String) : AppRoute
    data class InspectionCheckItem(val tradeId: String, val check: String, val item: String) : AppRoute
    data object NewDefect : AppRoute
    data class SignOff(val inspectionId: String) : AppRoute

    /** MA-16b: „Protokoll prüfen“ (`inspection/{trade}/review`), between „Protokoll abschließen“ and the protocol. */
    data class SignOffReview(val inspectionId: String) : AppRoute

    /** W9/W10: a PDF on the device or in the `pdfs` bucket; [id] is the document id or, for a protocol, the trade. */
    data class Pdf(val source: de.baupilot.capture.PdfSource, val id: String) : AppRoute

    /** UX-Review 2 NV-8: „Profil“ from a tab root's avatar, pushed with back arrow and without the navigation bar. */
    data object Profile : AppRoute

    /** M10 N4: "Profil bearbeiten" (AndProfilBearbeiten.dc.html). */
    data object ProfileEdit : AppRoute

    /** M10 N4: a settings page (Konto, Benachrichtigungen, Daten exportieren, Hilfe). */
    data class Settings(val page: de.baupilot.screens.profile.SettingsPage) : AppRoute

    /** M10 N3 / NV-7b: „Bauvorhaben wechseln“, a sheet over the route below it. */
    data object Projects : AppRoute
    data object ProjectNew : AppRoute

    /** docs/haus-fragen.md „Fragen zum Bauvorhaben“ (`project/new/questions`, screen 65) and „Ihr Zeitplan“ (screen 66). */
    data object HouseQuestions : AppRoute
    data object HousePlan : AppRoute

    /** docs/ux-review-onboarding.md OB-41a „Ihr Plan steht“ (`project/new/done`, screen 67); [tradeId] the first open trade. */
    data class HouseDone(val tradeId: String? = null) : AppRoute
    data object Invite : AppRoute

    /** M10 S4 (R26): the empty state without a project. */
    data object NoProject : AppRoute

    /** M10 N5–N9. */
    data object Templates : AppRoute
    data object ResolvedDefects : AppRoute
    data class Guide(val tradeId: String) : AppRoute
    data object DocumentsByTrade : AppRoute

    /** The form that files an imported document: kind, trade, firm and price. */
    data class DocumentDetails(val id: String) : AppRoute
    data class TradeMenu(val tradeId: String) : AppRoute
    data class TradeDates(val tradeId: String) : AppRoute
    data class TradeFirm(val tradeId: String) : AppRoute

    /** docs/gewerke-verwalten.md „Gewerk hinzufügen“ (`trade/new`, screen 63). */
    data object TradeNew : AppRoute

    /** docs/gewerk-erledigt.md „Plan anpassen“ (`trade/{id}/replan`): the trade's end moved by [days] to [end] (ISO). */
    data class TradeReplan(val tradeId: String, val days: Int, val end: String) : AppRoute

    /** docs/kosten-endpreis.md: „Budget“ (`costs/budget`); „Kosten“ itself is the tab root [AppTab.Costs] (NV-9). */
    data object CostBudget : AppRoute

    /** docs/finanzierung.md „Geldquelle“ (`costs/budget/new`, [id] `null`) or the edit of the source [id] (screen 64). */
    data class FundingSource(val id: String? = null) : AppRoute

    /**
     * „Ausgabe hinzufügen“ (`costs/expense/new`, [id] `null`) or the edit of the expense [id]. [tradeId]: a new one with
     * the trade chosen („Material hinzufügen“ of an Eigenleistung, docs/eigenleistung.md).
     */
    data class Expense(val id: String? = null, val tradeId: String? = null) : AppRoute

    /** docs/eigenleistung.md „Eigenleistung“ (`trade/{id}/self`, screen 57). */
    data class TradeSelf(val tradeId: String) : AppRoute

    /** docs/eigene-pruefpunkte.md „Eigener Prüfpunkt“ (`inspection/{tradeId}/own/{pointId}`, screen 59); a new point has a fresh id. */
    data class OwnPoint(val tradeId: String, val pointId: String) : AppRoute

    /** docs/eigene-pruefpunkte.md „Foto hinzufügen“ (screen 60): a sheet over the route whose photo is added. */
    data object PhotoSource : AppRoute

    /**
     * docs/ux-review-2-scannen.md SC-1 „Dokument hinzufügen“ (`document/source`, screen 74): a sheet over the screen whose
     * document is added, with the trade and kind the stored document gets.
     */
    data class DocumentSource(val tradeId: String? = null, val kind: String = "plan") : AppRoute

    /** docs/ux-review-2-felder.md FE-6 „Als behoben markieren“ (`defects/{id}/resolve`, screen 73): a dialog over „Offene Mängel“. */
    data class ResolveDefect(val defectId: String) : AppRoute

    /** docs/ux-review-rollen.md MA-23 „E-Mail-Vorschau“ (`mail/preview`, screen 70): a sheet over the screen that asked. */
    data class Mail(val preview: MailPreview) : AppRoute

    /** docs/abschlagszahlungen.md „Abschläge“ (`trade/{id}/payments`, screen 61). */
    data class TradePayments(val tradeId: String) : AppRoute

    /** „Abschlag“ (`trade/{id}/payments/new`, [id] `null`) or the edit of the installment [id] (screen 62). */
    data class Payment(val tradeId: String, val id: String? = null) : AppRoute

    /** docs/rechnungen.md „Rechnung prüfen“ (`document/{id}/invoice`, screen 71). */
    data class Invoice(val documentId: String) : AppRoute

    /**
     * „Bezahlt aus“ for an invoice (`document/{id}/invoice/pay`, screen 72): what screen 71 chose ([target]) and the
     * invoice amount [cents].
     */
    data class InvoicePay(val documentId: String, val target: de.baupilot.data.InvoiceTarget, val cents: Long) : AppRoute

    /** „Bezahlt aus“ of an installment (`trade/{id}/payments/{pid}/pay`, screen 72 from „Abschlag“). */
    data class PaymentPay(val tradeId: String, val paymentId: String) : AppRoute

    /** „Endpreis eintragen“ (`trade/{id}/final-price`): a sheet over the route below it (Abnahme-Unterschrift or Kosten). */
    data class FinalPrice(val tradeId: String) : AppRoute

    /** docs/ux-review-3.md UX3-11 „Foto ansehen“ (`photo/{owner}/{id}`, screen 76): the photos of one item, full screen. */
    data class Photo(val set: PhotoSet) : AppRoute
}

/**
 * UX3-11: what screen 76 shows: the item's [title], the kind of photo with its trade ([sub]), the item's photos as
 * absolute paths ([files], null for one not on this device) and the one tapped ([index]).
 */
@kotlinx.serialization.Serializable
data class PhotoSet(val title: String, val sub: String, val files: List<String?>, val index: Int = 0) {
    companion object {
        fun of(title: String, sub: String, files: List<java.io.File?>, index: Int) = PhotoSet(title, sub, files.map { it?.path }, index)
    }
}

/** The two views of the Abnahmen tab root (D2); part of the navigation state, so snapshots can render either. */
enum class InspectionsView { Trades, Defects }

/**
 * A navigation request: push a route on the selected tab, switch tab (never touches a stack),
 * or show the Mängel view of the Abnahmen root.
 */
sealed interface NavigationTarget {
    data class Push(val route: AppRoute) : NavigationTarget
    data class Tab(val tab: AppTab) : NavigationTarget
    data object Defects : NavigationTarget
}

/**
 * Pure navigation model (D4): one stack per tab, refused navigation changes nothing.
 * Empty stacks are never stored, so equal states compare equal.
 */
data class AppNavigationState(
    val isLoggedIn: Boolean = false,
    val selectedTab: AppTab = AppTab.Home,
    val paths: Map<AppTab, List<AppRoute>> = emptyMap(),
    val inspectionsView: InspectionsView = InspectionsView.Trades,
    /**
     * „Konto erstellen“ (screen 51) over the login. Not in [Saver]: a recreation returns to the login.
     * ponytail: not saved across process death, add to the Saver if users lose half-filled forms.
     */
    val registering: Boolean = false,
    /**
     * UX-7: the document kind the Dokumente root opens filtered to (a Übersicht tile); `null` keeps the default chip.
     * Cleared by every tab switch. ponytail: not in [Saver], a recreation shows the chip the screen saved itself.
     */
    val documentsKind: String? = null,
    /**
     * docs/ux-review-zeitplan.md ZP-1: the Zeitplan shows „Balken“ instead of the list (`schedule?view=bars`, screen 68).
     * For this session only: not in [Saver], not cleared by tab switches.
     */
    val scheduleBars: Boolean = false,
) {
    /** Login → „Konto erstellen“ opens screen 51; only while logged out. */
    fun register(): AppNavigationState = if (isLoggedIn) this else copy(registering = true)

    fun closeRegister(): AppNavigationState = copy(registering = false)

    fun path(tab: AppTab): List<AppRoute> = paths[tab].orEmpty()

    val canPop: Boolean get() = path(selectedTab).isNotEmpty()

    val showsTabBar: Boolean get() = !canPop

    fun logIn(): AppNavigationState = AppNavigationState(isLoggedIn = true)

    /** Another tab: switch only. The same tab: pop to its root. */
    fun select(tab: AppTab): AppNavigationState =
        if (tab == selectedTab) copy(paths = paths - tab, documentsKind = null) else copy(selectedTab = tab, documentsKind = null)

    /** UX-7: the Dokumente root filtered to [kind] (its stack cleared). */
    fun showDocuments(kind: String?): AppNavigationState =
        if (!isLoggedIn) this else copy(selectedTab = AppTab.Documents, paths = paths - AppTab.Documents, documentsKind = kind)

    fun push(route: AppRoute): AppNavigationState =
        if (!isLoggedIn) this else copy(paths = paths + (selectedTab to path(selectedTab) + route))

    /** Pops back to [route] when it is already in the selected tab's path, otherwise appends it (I3). */
    fun open(route: AppRoute): AppNavigationState {
        if (!isLoggedIn) return this
        val path = path(selectedTab)
        val index = path.indexOf(route)
        return if (index >= 0) copy(paths = paths + (selectedTab to path.take(index + 1))) else push(route)
    }

    /** [open] the [anchor], then [route] on top of it, in one state change (D3). */
    fun open(route: AppRoute, above: AppRoute): AppNavigationState = open(above).open(route)

    /** Changes only the view of the Abnahmen root; a tab switch or re-tap never does (D2). */
    fun selectInspectionsView(view: InspectionsView): AppNavigationState =
        if (!isLoggedIn) this else copy(inspectionsView = view)

    /** The Mängel root view: clears only the Abnahmen stack, other stacks stay (D2, I3). */
    fun showDefects(): AppNavigationState =
        if (!isLoggedIn) {
            this
        } else {
            copy(
                selectedTab = AppTab.Inspections,
                paths = paths - AppTab.Inspections,
                inspectionsView = InspectionsView.Defects,
            )
        }

    fun go(target: NavigationTarget): AppNavigationState = when (target) {
        is NavigationTarget.Push -> open(target.route)
        is NavigationTarget.Tab -> select(target.tab)
        NavigationTarget.Defects -> showDefects()
    }

    /**
     * Saving a defect form (D4): from a trade's inspection or step it keeps the M4 flow (sign-off or inspection),
     * from anywhere else the form was a plain push and the save just closes it. Not on top: nothing changes.
     */
    fun saveDefect(formTradeId: String, hasSignOff: Boolean): AppNavigationState {
        if (!isLoggedIn) return this
        val path = path(selectedTab)
        if (path.lastOrNull() != AppRoute.NewDefect) return this
        val inspection = AppRoute.Inspection(formTradeId)
        return when (val below = path.getOrNull(path.size - 2)) {
            // docs/eigene-pruefpunkte.md: back over the own point to where it was opened (Abnahme abschließen).
            is AppRoute.OwnPoint -> pop().pop()
            is AppRoute.Inspection, is AppRoute.InspectionStep -> {
                val belongsToForm = below == inspection || (below is AppRoute.InspectionStep && below.tradeId == formTradeId)
                when {
                    !belongsToForm -> pop()
                    hasSignOff -> open(AppRoute.SignOff(formTradeId), above = inspection)
                    else -> open(inspection)
                }
            }
            else -> pop()
        }
    }

    fun pop(): AppNavigationState {
        if (!isLoggedIn || !canPop) return this
        val rest = path(selectedTab).dropLast(1)
        return copy(paths = if (rest.isEmpty()) paths - selectedTab else paths + (selectedTab to rest))
    }

    companion object {
        /** Survives configuration changes (D17); saved as primitives and lists only. */
        val Saver: Saver<AppNavigationState, Any> = listSaver<AppNavigationState, Any>(
            save = { state ->
                listOf(
                    state.isLoggedIn,
                    state.selectedTab.route,
                    // Each stack starts with its tab's route, so a tab that no longer exists drops only its own stack.
                    AppTab.entries.map { tab -> listOf(tab.route) + state.path(tab).map(::encode) },
                    state.inspectionsView.name,
                )
            },
            // A malformed or older (3-element) saved value restores nothing: the caller falls back to the initial state.
            // NV-13: a saved tab that is gone (`profile`) opens the Übersicht; its stack is dropped.
            restore = { saved ->
                runCatching {
                    require(saved.size == 4)
                    val stacks = (saved[2] as List<*>).map { it as List<*> }
                    AppNavigationState(
                        isLoggedIn = saved[0] as Boolean,
                        selectedTab = AppTab.entries.firstOrNull { it.route == saved[1] } ?: AppTab.Home,
                        paths = stacks.mapNotNull { stack ->
                            AppTab.entries.firstOrNull { it.route == stack.firstOrNull() }
                                ?.let { tab -> tab to stack.drop(1).map { decode(it as String) } }
                        }.toMap().filterValues { it.isNotEmpty() },
                        inspectionsView = InspectionsView.valueOf(saved[3] as String),
                    )
                }.getOrNull()
            },
        )

        private const val TRADE_PREFIX = "trade:"
        private const val COMPARE_PREFIX = "compare:"
        private const val PDF_PREFIX = "pdf:"
        private const val DOCUMENT_PREFIX = "document:"
        private const val NOTIFICATIONS = "notifications"
        private const val PROFILE = "profile"
        private const val PROFILE_EDIT = "profile/edit"
        private const val SETTINGS_PREFIX = "settings:"
        private const val PROJECTS = "projects"
        private const val PROJECT_NEW = "project/new"
        private const val HOUSE_QUESTIONS = "project/new/questions"
        private const val HOUSE_PLAN = "project/new/plan"
        private const val HOUSE_DONE = "project/new/done"
        private const val HOUSE_DONE_PREFIX = "project/new/done:"
        private const val INVITE = "project/invite"
        private const val NO_PROJECT = "empty"
        private const val TEMPLATES = "templates"
        private const val RESOLVED = "defects/resolved"
        private const val BY_TRADE = "documents/by-trade"
        private const val DETAILS_PREFIX = "details:"
        private const val GUIDE_PREFIX = "guide:"
        private const val MENU_PREFIX = "menu:"
        private const val DATES_PREFIX = "dates:"
        private const val FIRM_PREFIX = "firm:"
        private const val TRADE_NEW = "trade/new"
        private const val REPLAN_PREFIX = "replan:"
        private const val COST_BUDGET = "costs/budget"
        private const val FUNDING_NEW = "costs/budget/new"
        private const val FUNDING_PREFIX = "funding:"
        /** Funding ids may carry the project id with dots (legacy sources, `<projectId>.funding-own`). */
        private val FUNDING_ID = Regex("^[A-Za-z0-9][A-Za-z0-9._-]*$")
        private const val EXPENSE_NEW = "costs/expense/new"
        private const val EXPENSE_PREFIX = "expense:"
        private const val FINAL_PRICE_PREFIX = "final-price:"
        private const val EXPENSE_FOR_PREFIX = "costs/expense/new:"
        private const val SELF_PREFIX = "self:"
        private const val OWN_PREFIX = "own:"
        private const val PHOTO_SOURCE = "photo:source"
        private const val DOCUMENT_SOURCE = "document/source"
        private const val MAIL_PREFIX = "mail/preview:"
        private const val PHOTO_PREFIX = "photo/view:"
        private const val RESOLVE_PREFIX = "defects/resolve:"

        private const val PAYMENTS_PREFIX = "payments:"
        private const val PAYMENT_PREFIX = "payment:"
        private const val INVOICE_PREFIX = "invoice:"
        private const val INVOICE_PAY_PREFIX = "invoice-pay:"
        private const val PAYMENT_PAY_PREFIX = "payment-pay:"
        private const val INSPECTION_PREFIX = "inspection:"
        private const val STEP_PREFIX = "step:"
        private const val NEW_DEFECT = "defect:new"
        private const val SIGN_PREFIX = "sign:"
        private const val REVIEW_PREFIX = "review:"
        private const val CHECK_PREFIX = "check:"
        private const val ROOM_PREFIX = "room:"
        private const val ITEM_PREFIX = "item:"
        private val ID = Regex("^[A-Za-z0-9][A-Za-z0-9_-]*$")
        private val STEP_NUMBER = Regex("^[1-9][0-9]*$")
        private val PLAN_DATE = Regex("^[0-9]{4}-[0-9]{2}-[0-9]{2}$")

        private fun encode(route: AppRoute): String = when (route) {
            is AppRoute.Trade -> TRADE_PREFIX + route.id
            is AppRoute.Compare -> COMPARE_PREFIX + route.tradeId
            is AppRoute.Document -> DOCUMENT_PREFIX + route.id
            AppRoute.Notifications -> NOTIFICATIONS
            is AppRoute.Inspection -> INSPECTION_PREFIX + route.tradeId
            is AppRoute.InspectionStep -> "$STEP_PREFIX${route.tradeId}/${route.elementId}/${route.step}"
            AppRoute.NewDefect -> NEW_DEFECT
            is AppRoute.SignOff -> SIGN_PREFIX + route.inspectionId
            is AppRoute.SignOffReview -> REVIEW_PREFIX + route.inspectionId
            is AppRoute.InspectionCheck -> "$CHECK_PREFIX${route.tradeId}/${route.check}"
            is AppRoute.InspectionRoom -> "$ROOM_PREFIX${route.tradeId}/${route.roomId}"
            is AppRoute.InspectionCheckItem -> "$ITEM_PREFIX${route.tradeId}/${route.check}/${route.item}"
            is AppRoute.Pdf -> "$PDF_PREFIX${route.source.name}/${route.id}"
            AppRoute.Profile -> PROFILE
            AppRoute.ProfileEdit -> PROFILE_EDIT
            is AppRoute.Settings -> SETTINGS_PREFIX + route.page.name
            AppRoute.Projects -> PROJECTS
            AppRoute.ProjectNew -> PROJECT_NEW
            AppRoute.HouseQuestions -> HOUSE_QUESTIONS
            AppRoute.HousePlan -> HOUSE_PLAN
            is AppRoute.HouseDone -> route.tradeId?.let { HOUSE_DONE_PREFIX + it } ?: HOUSE_DONE
            AppRoute.Invite -> INVITE
            AppRoute.NoProject -> NO_PROJECT
            AppRoute.Templates -> TEMPLATES
            AppRoute.ResolvedDefects -> RESOLVED
            AppRoute.DocumentsByTrade -> BY_TRADE
            is AppRoute.DocumentDetails -> DETAILS_PREFIX + route.id
            is AppRoute.Guide -> GUIDE_PREFIX + route.tradeId
            is AppRoute.TradeMenu -> MENU_PREFIX + route.tradeId
            is AppRoute.TradeDates -> DATES_PREFIX + route.tradeId
            is AppRoute.TradeFirm -> FIRM_PREFIX + route.tradeId
            AppRoute.TradeNew -> TRADE_NEW
            is AppRoute.TradeReplan -> "$REPLAN_PREFIX${route.tradeId}/${route.days}/${route.end}"
            AppRoute.CostBudget -> COST_BUDGET
            is AppRoute.FundingSource -> route.id?.let { FUNDING_PREFIX + it } ?: FUNDING_NEW
            is AppRoute.Expense -> route.id?.let { EXPENSE_PREFIX + it } ?: route.tradeId?.let { EXPENSE_FOR_PREFIX + it } ?: EXPENSE_NEW
            is AppRoute.TradeSelf -> SELF_PREFIX + route.tradeId
            is AppRoute.TradePayments -> PAYMENTS_PREFIX + route.tradeId
            is AppRoute.Payment -> PAYMENT_PREFIX + route.tradeId + (route.id?.let { "/$it" } ?: "")
            is AppRoute.FinalPrice -> FINAL_PRICE_PREFIX + route.tradeId
            is AppRoute.Invoice -> INVOICE_PREFIX + route.documentId
            is AppRoute.InvoicePay -> "$INVOICE_PAY_PREFIX${route.documentId}/${encodeTarget(route.target)}/${route.cents}"
            is AppRoute.PaymentPay -> "$PAYMENT_PAY_PREFIX${route.tradeId}/${route.paymentId}"
            is AppRoute.OwnPoint -> "$OWN_PREFIX${route.tradeId}/${route.pointId}"
            AppRoute.PhotoSource -> PHOTO_SOURCE
            is AppRoute.DocumentSource ->
                if (route.tradeId == null && route.kind == "plan") DOCUMENT_SOURCE else "$DOCUMENT_SOURCE:${route.kind}/${route.tradeId.orEmpty()}"
            is AppRoute.ResolveDefect -> RESOLVE_PREFIX + route.defectId
            is AppRoute.Mail -> MAIL_PREFIX + kotlinx.serialization.json.Json.encodeToString(MailPreview.serializer(), route.preview)
            is AppRoute.Photo -> PHOTO_PREFIX + kotlinx.serialization.json.Json.encodeToString(PhotoSet.serializer(), route.set)
        }

        /** Throws on an unknown string, so [Saver] restores nothing instead of guessing a route (I7). */
        private fun decode(text: String): AppRoute = when {
            text == NOTIFICATIONS -> AppRoute.Notifications
            text == PROFILE -> AppRoute.Profile
            text == PROFILE_EDIT -> AppRoute.ProfileEdit
            text == PROJECTS -> AppRoute.Projects
            text == PROJECT_NEW -> AppRoute.ProjectNew
            text == HOUSE_QUESTIONS -> AppRoute.HouseQuestions
            text == HOUSE_PLAN -> AppRoute.HousePlan
            text == HOUSE_DONE -> AppRoute.HouseDone()
            text.startsWith(HOUSE_DONE_PREFIX) ->
                AppRoute.HouseDone(text.removePrefix(HOUSE_DONE_PREFIX).also { require(ID.matches(it)) { "Unknown route: $text" } })
            text == TRADE_NEW -> AppRoute.TradeNew
            text == INVITE -> AppRoute.Invite
            text == NO_PROJECT -> AppRoute.NoProject
            text == TEMPLATES -> AppRoute.Templates
            text == RESOLVED -> AppRoute.ResolvedDefects
            text == BY_TRADE -> AppRoute.DocumentsByTrade
            text == COST_BUDGET -> AppRoute.CostBudget
            text == FUNDING_NEW -> AppRoute.FundingSource()
            text.startsWith(FUNDING_PREFIX) ->
                AppRoute.FundingSource(text.removePrefix(FUNDING_PREFIX).also { require(FUNDING_ID.matches(it)) { "Unknown route: $text" } })
            text == EXPENSE_NEW -> AppRoute.Expense()
            text == PHOTO_SOURCE -> AppRoute.PhotoSource
            text == DOCUMENT_SOURCE -> AppRoute.DocumentSource()
            text.startsWith("$DOCUMENT_SOURCE:") -> text.removePrefix("$DOCUMENT_SOURCE:").split('/').let { parts ->
                require(parts.size == 2 && ID.matches(parts[0]) && (parts[1].isEmpty() || ID.matches(parts[1]))) { "Unknown route: $text" }
                AppRoute.DocumentSource(parts[1].ifEmpty { null }, parts[0])
            }
            text.startsWith(RESOLVE_PREFIX) ->
                AppRoute.ResolveDefect(text.removePrefix(RESOLVE_PREFIX).also { require(ID.matches(it)) { "Unknown route: $text" } })
            text.startsWith(PHOTO_PREFIX) ->
                AppRoute.Photo(kotlinx.serialization.json.Json.decodeFromString(PhotoSet.serializer(), text.removePrefix(PHOTO_PREFIX)))
            text.startsWith(MAIL_PREFIX) ->
                AppRoute.Mail(kotlinx.serialization.json.Json.decodeFromString(MailPreview.serializer(), text.removePrefix(MAIL_PREFIX)))
            text.startsWith(OWN_PREFIX) -> decodePair(text, OWN_PREFIX, AppRoute::OwnPoint)
            text.startsWith(EXPENSE_FOR_PREFIX) ->
                AppRoute.Expense(tradeId = text.removePrefix(EXPENSE_FOR_PREFIX).also { require(ID.matches(it)) { "Unknown route: $text" } })
            text.startsWith(INVOICE_PREFIX) ->
                AppRoute.Invoice(text.removePrefix(INVOICE_PREFIX).also { require(ID.matches(it)) { "Unknown route: $text" } })
            text.startsWith(INVOICE_PAY_PREFIX) -> text.removePrefix(INVOICE_PAY_PREFIX).split('/').let { parts ->
                val cents = parts.getOrNull(2)?.toLongOrNull()
                require(parts.size == 3 && ID.matches(parts[0]) && cents != null && cents >= 0) { "Unknown route: $text" }
                AppRoute.InvoicePay(parts[0], decodeTarget(parts[1]) ?: throw IllegalArgumentException("Unknown route: $text"), cents)
            }
            text.startsWith(PAYMENT_PAY_PREFIX) -> decodePair(text, PAYMENT_PAY_PREFIX, AppRoute::PaymentPay)
            text.startsWith(PAYMENTS_PREFIX) ->
                AppRoute.TradePayments(text.removePrefix(PAYMENTS_PREFIX).also { require(ID.matches(it)) { "Unknown route: $text" } })
            text.startsWith(PAYMENT_PREFIX) -> text.removePrefix(PAYMENT_PREFIX).split('/').let { parts ->
                require(parts.size <= 2 && parts.all { ID.matches(it) }) { "Unknown route: $text" }
                AppRoute.Payment(parts[0], parts.getOrNull(1))
            }
            text.startsWith(SELF_PREFIX) -> AppRoute.TradeSelf(text.removePrefix(SELF_PREFIX).also { require(ID.matches(it)) { "Unknown route: $text" } })
            text.startsWith(EXPENSE_PREFIX) -> AppRoute.Expense(text.removePrefix(EXPENSE_PREFIX).also { require(ID.matches(it)) { "Unknown route: $text" } })
            text.startsWith(FINAL_PRICE_PREFIX) ->
                AppRoute.FinalPrice(text.removePrefix(FINAL_PRICE_PREFIX).also { require(ID.matches(it)) { "Unknown route: $text" } })
            text.startsWith(DETAILS_PREFIX) -> AppRoute.DocumentDetails(text.removePrefix(DETAILS_PREFIX))
            text.startsWith(GUIDE_PREFIX) -> AppRoute.Guide(text.removePrefix(GUIDE_PREFIX))
            text.startsWith(MENU_PREFIX) -> AppRoute.TradeMenu(text.removePrefix(MENU_PREFIX))
            text.startsWith(DATES_PREFIX) -> AppRoute.TradeDates(text.removePrefix(DATES_PREFIX))
            text.startsWith(FIRM_PREFIX) -> AppRoute.TradeFirm(text.removePrefix(FIRM_PREFIX))
            text.startsWith(REPLAN_PREFIX) -> decodeReplan(text)
            text.startsWith(SETTINGS_PREFIX) ->
                AppRoute.Settings(de.baupilot.screens.profile.SettingsPage.valueOf(text.removePrefix(SETTINGS_PREFIX)))
            text.startsWith(TRADE_PREFIX) -> AppRoute.Trade(text.removePrefix(TRADE_PREFIX))
            text.startsWith(COMPARE_PREFIX) -> AppRoute.Compare(text.removePrefix(COMPARE_PREFIX))
            text.startsWith(DOCUMENT_PREFIX) -> AppRoute.Document(text.removePrefix(DOCUMENT_PREFIX))
            text == NEW_DEFECT -> AppRoute.NewDefect
            text.startsWith(INSPECTION_PREFIX) -> AppRoute.Inspection(text.removePrefix(INSPECTION_PREFIX))
            text.startsWith(SIGN_PREFIX) -> AppRoute.SignOff(text.removePrefix(SIGN_PREFIX))
            text.startsWith(REVIEW_PREFIX) -> AppRoute.SignOffReview(text.removePrefix(REVIEW_PREFIX))
            text.startsWith(STEP_PREFIX) -> decodeStep(text.removePrefix(STEP_PREFIX))
            text.startsWith(CHECK_PREFIX) -> decodePair(text, CHECK_PREFIX, AppRoute::InspectionCheck)
            text.startsWith(ROOM_PREFIX) -> decodePair(text, ROOM_PREFIX, AppRoute::InspectionRoom)
            text.startsWith(ITEM_PREFIX) -> decodeTriple(text)
            text.startsWith(PDF_PREFIX) -> decodePair(text, PDF_PREFIX) { source, id ->
                AppRoute.Pdf(de.baupilot.capture.PdfSource.valueOf(source), id)
            }
            else -> throw IllegalArgumentException("Unknown route: $text")
        }

        private const val TARGET_PAYMENT = "p_"

        private fun encodeTarget(target: de.baupilot.data.InvoiceTarget): String = when (target) {
            is de.baupilot.data.InvoiceTarget.Payment -> TARGET_PAYMENT + target.id
            de.baupilot.data.InvoiceTarget.Final -> "final"
            de.baupilot.data.InvoiceTarget.New -> "new"
        }

        private fun decodeTarget(text: String): de.baupilot.data.InvoiceTarget? = when {
            text == "final" -> de.baupilot.data.InvoiceTarget.Final
            text == "new" -> de.baupilot.data.InvoiceTarget.New
            text.startsWith(TARGET_PAYMENT) && ID.matches(text.removePrefix(TARGET_PAYMENT)) ->
                de.baupilot.data.InvoiceTarget.Payment(text.removePrefix(TARGET_PAYMENT))
            else -> null
        }

        /** `<trade>/<days>/<yyyy-MM-dd>`. */
        private fun decodeReplan(text: String): AppRoute {
            val parts = text.removePrefix(REPLAN_PREFIX).split("/")
            val days = parts.getOrNull(1)?.toIntOrNull()
            require(parts.size == 3 && ID.matches(parts[0]) && days != null && days != 0 && PLAN_DATE.matches(parts[2])) { "Unknown route: $text" }
            return AppRoute.TradeReplan(parts[0], days, parts[2])
        }

        /** `<trade>/<check>/<item>`: exactly three parts, each a valid id. */
        private fun decodeTriple(text: String): AppRoute {
            val parts = text.removePrefix(ITEM_PREFIX).split("/")
            require(parts.size == 3 && parts.all { ID.matches(it) }) { "Unknown route: $text" }
            return AppRoute.InspectionCheckItem(parts[0], parts[1], parts[2])
        }

        /** `<trade>/<id>`: exactly two parts, each a valid id. */
        private fun decodePair(text: String, prefix: String, build: (String, String) -> AppRoute): AppRoute {
            val parts = text.removePrefix(prefix).split("/")
            require(parts.size == 2 && parts.all { ID.matches(it) }) { "Unknown route: $text" }
            return build(parts[0], parts[1])
        }

        /** `<trade>/<element>/<n>`: exactly three parts, `n` a positive integer without leading zero. */
        private fun decodeStep(body: String): AppRoute {
            val parts = body.split("/")
            require(parts.size == 3 && STEP_NUMBER.matches(parts[2])) { "Unknown route: $STEP_PREFIX$body" }
            return AppRoute.InspectionStep(parts[0], parts[1], parts[2].toInt())
        }
    }
}

/** Sign-out (D22): back to the logged-out default; the next [AppNavigationState.logIn] starts on Home again. */
fun AppNavigationState.logOut(): AppNavigationState = AppNavigationState()
