package de.baupilot.app

import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import de.baupilot.R
import de.baupilot.designsystem.components.SyncBanner
import de.baupilot.designsystem.components.ExampleBanner
import de.baupilot.screens.ownpoint.OwnPointAction
import de.baupilot.screens.ownpoint.OwnPointModel
import de.baupilot.screens.ownpoint.OwnPointScreen
import de.baupilot.screens.ownpoint.PhotoSourceSheet
import de.baupilot.screens.mail.MailPreviewSheet
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.MutableState
import androidx.activity.compose.BackHandler
import de.baupilot.screens.projects.ApplyState
import de.baupilot.screens.projects.HousePlanScreen
import de.baupilot.screens.projects.PlanDoneScreen
import de.baupilot.screens.projects.HouseQuestionsScreen
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.saveable.rememberSaveableStateHolder
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.unit.dp
import de.baupilot.capture.PdfSource
import de.baupilot.capture.StepStatus
import de.baupilot.screens.documents.DOCUMENT_KIND_NAMES
import de.baupilot.screens.documents.DocumentDetailsScreen
import de.baupilot.screens.inspections.ProjectInspectionScreen
import de.baupilot.screens.m10.TradeDocuments
import de.baupilot.screens.ScreenCopy
import de.baupilot.screens.pdf.PdfScreen
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.BaupilotNavigationBar
import de.baupilot.designsystem.components.Tab
import de.baupilot.screens.compare.CompareAction
import de.baupilot.screens.compare.CompareScreen
import de.baupilot.screens.docviewer.DocViewerAction
import de.baupilot.screens.docviewer.DocViewerScreen
import de.baupilot.screens.earlytrades.CheckStepAction
import de.baupilot.screens.earlytrades.ElRaumScreen
import de.baupilot.screens.earlytrades.ElRauchmelderScreen
import de.baupilot.screens.earlytrades.ElUebersichtScreen
import de.baupilot.screens.earlytrades.ElVerteilerScreen
import de.baupilot.screens.earlytrades.ElectricalAction
import de.baupilot.screens.earlytrades.ErdScreen
import de.baupilot.screens.earlytrades.MeasureAction
import de.baupilot.screens.earlytrades.ProtocolAction
import de.baupilot.screens.earlytrades.RohbauMasseScreen
import de.baupilot.screens.earlytrades.RohbauScreen
import de.baupilot.screens.earlytrades.ZimmererScreen
import de.baupilot.screens.defectform.DefectFormAction
import de.baupilot.screens.defectform.DefectFormScreen
import de.baupilot.screens.defects.DefectsAction
import de.baupilot.screens.defects.DefectsScreen
import de.baupilot.screens.documents.DocumentsScreen
import de.baupilot.screens.elements.ElementsAction
import de.baupilot.screens.elements.ElementsScreen
import de.baupilot.screens.gewerk.GewerkScreen
import de.baupilot.screens.home.HomeAction
import de.baupilot.screens.home.HomeScreen
import de.baupilot.screens.inspections.InspectionsAction
import de.baupilot.screens.inspections.InspectionsScreen
import de.baupilot.screens.inspectionstep.InspectionStepScreen
import de.baupilot.screens.inspectionstep.StepAction
import de.baupilot.screens.latertrades.EsBelegreifeScreen
import de.baupilot.screens.latertrades.EsEbenheitScreen
import de.baupilot.screens.latertrades.EsUebersichtScreen
import de.baupilot.screens.latertrades.FlBadScreen
import de.baupilot.screens.latertrades.FlUebersichtScreen
import de.baupilot.screens.latertrades.FlatnessAction
import de.baupilot.screens.latertrades.MaRaumScreen
import de.baupilot.screens.latertrades.MaUebersichtScreen
import de.baupilot.screens.latertrades.OverviewAction
import de.baupilot.screens.latertrades.SanBadAction
import de.baupilot.screens.latertrades.SanBadScreen
import de.baupilot.screens.latertrades.SanDruckAction
import de.baupilot.screens.latertrades.SanDruckScreen
import de.baupilot.screens.latertrades.SanGefaelleScreen
import de.baupilot.screens.latertrades.SanUebersichtScreen
import de.baupilot.screens.latertrades.SlopeAction
import de.baupilot.screens.latertrades.TileAction
import de.baupilot.screens.notifications.NotificationsAction
import de.baupilot.screens.notifications.NotificationsScreen
import de.baupilot.screens.placeholder.PlaceholderPresentation
import de.baupilot.screens.placeholder.PlaceholderScreen
import de.baupilot.screens.profile.ProfileEditScreen
import de.baupilot.screens.profile.ProfileScreen
import de.baupilot.screens.profile.SettingsPage
import de.baupilot.screens.profile.SettingsScreen
import de.baupilot.screens.m10.DocumentsByTradeScreen
import de.baupilot.screens.m10.GuideScreen
import de.baupilot.screens.m10.ResolvedDefectsScreen
import de.baupilot.screens.m10.TemplatesScreen
import de.baupilot.screens.m10.TradeDatesScreen
import de.baupilot.screens.m10.TradeFirmScreen
import de.baupilot.screens.m10.TradeNewScreen
import de.baupilot.screens.m10.TradeMenu
import de.baupilot.screens.costs.SelfPerformedScreen
import de.baupilot.screens.costs.PaymentDraft
import de.baupilot.screens.costs.PaymentScreen
import de.baupilot.screens.costs.PaymentsScreen
import de.baupilot.screens.costs.PaidFromScreen
import de.baupilot.screens.costs.splitSummary
import de.baupilot.screens.costs.SelfTradeModel
import de.baupilot.screens.costs.SelfTradeScreen
import de.baupilot.screens.costs.estimateText
import de.baupilot.screens.m10.PlanDialog
import de.baupilot.screens.projects.EmptyStateScreen
import de.baupilot.screens.projects.InviteEdit
import de.baupilot.screens.projects.InviteScreen
import de.baupilot.screens.projects.MemberRowModel
import de.baupilot.screens.projects.ProjectRowModel
import de.baupilot.backend.ProjectRole
import de.baupilot.data.local.NewProject
import de.baupilot.screens.projects.ProjectCreateScreen
import de.baupilot.screens.projects.ProjectsSheet
import de.baupilot.designsystem.components.TabHeader
import de.baupilot.screens.schedule.ScheduleAction
import de.baupilot.screens.schedule.ScheduleScreen
import de.baupilot.data.CostModel
import de.baupilot.data.CostSummary
import de.baupilot.screens.costs.FundingDraft
import de.baupilot.screens.costs.FundingScreen
import de.baupilot.screens.costs.FundingSourceScreen
import de.baupilot.screens.costs.CostsScreen
import de.baupilot.screens.costs.ExpenseDraft
import de.baupilot.screens.costs.ExpenseScreen
import de.baupilot.screens.costs.ExpenseReceipt
import de.baupilot.screens.costs.FinalPriceModel
import de.baupilot.screens.costs.FinalPriceSheet
import de.baupilot.screens.signoff.SignOffAction
import de.baupilot.screens.signoff.SignOffScreen
import de.baupilot.screens.signoff.ProtocolReviewScreen
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive

private fun AppTab.designSystemTab(): Tab = when (this) {
    AppTab.Home -> Tab.Overview
    AppTab.Schedule -> Tab.Schedule
    AppTab.Costs -> Tab.Costs
    AppTab.Inspections -> Tab.Acceptance
    AppTab.Documents -> Tab.Documents
}

private fun Tab.appTab(): AppTab = when (this) {
    Tab.Overview -> AppTab.Home
    Tab.Schedule -> AppTab.Schedule
    Tab.Costs -> AppTab.Costs
    Tab.Acceptance -> AppTab.Inspections
    Tab.Documents -> AppTab.Documents
}

/** The screen below a sheet: no actions, but the Kosten entries as the user sees them (NV-2). */
private fun AppActions.below(): AppActions =
    if (costsShown) AppActions.None else object : AppActions by AppActions.None { override val costsShown = false }

private val NO_VALUES = JsonObject(emptyMap())

private fun AppActions.record(route: AppRoute, status: StepStatus, part: String? = null) =
    recordStep(route, part, status, NO_VALUES)

private fun AppActions.record(route: AppRoute, values: JsonObject) = recordStep(route, null, null, values)

private const val ELECTRICAL = "electrical"

private fun valuesOf(vararg entries: Pair<String, Int>) =
    JsonObject(entries.associate { (key, value) -> key to JsonPrimitive(value) })

/**
 * Saveable-state key per route (D9): a parent's state survives a push and pop, and Profil keeps `profile/0/root`.
 * Entries of popped routes are not removed, so re-opening a route at the same depth restores its state.
 */
private fun providerKey(tab: AppTab, path: List<AppRoute>, view: InspectionsView): String {
    val top = when (val route = path.lastOrNull()) {
        null -> if (tab == AppTab.Inspections) "root/${view.name.lowercase()}" else "root"
        is AppRoute.Trade -> "trade:${route.id}"
        is AppRoute.Compare -> "compare:${route.tradeId}"
        is AppRoute.Document -> "document:${route.id}"
        AppRoute.Notifications -> "notifications"
        is AppRoute.Inspection -> "inspection:${route.tradeId}"
        is AppRoute.InspectionStep -> "step:${route.tradeId}/${route.elementId}/${route.step}"
        AppRoute.NewDefect -> "defect:new"
        is AppRoute.SignOff -> "sign:${route.inspectionId}"
        is AppRoute.SignOffReview -> "review:${route.inspectionId}"
        is AppRoute.InspectionCheck -> "check:${route.tradeId}/${route.check}"
        is AppRoute.InspectionRoom -> "room:${route.tradeId}/${route.roomId}"
        is AppRoute.InspectionCheckItem -> "item:${route.tradeId}/${route.check}/${route.item}"
        is AppRoute.Pdf -> "pdf:${route.source.name}/${route.id}"
        AppRoute.Profile -> "profile"
        AppRoute.ProfileEdit -> "profile:edit"
        is AppRoute.Settings -> "settings:${route.page.name}"
        AppRoute.Projects -> "projects"
        AppRoute.ProjectNew -> "project:new"
        AppRoute.HouseQuestions -> "project:new:questions"
        AppRoute.HousePlan -> "project:new:plan"
        is AppRoute.HouseDone -> "project:new:done"
        AppRoute.Invite -> "project:invite"
        AppRoute.NoProject -> "empty"
        AppRoute.Templates -> "templates"
        AppRoute.ResolvedDefects -> "defects:resolved"
        AppRoute.DocumentsByTrade -> "documents:bytrade"
        is AppRoute.DocumentDetails -> "documents:details:${route.id}"
        is AppRoute.Guide -> "guide:${route.tradeId}"
        is AppRoute.TradeMenu -> "menu:${route.tradeId}"
        is AppRoute.TradeDates -> "dates:${route.tradeId}"
        is AppRoute.TradeFirm -> "firm:${route.tradeId}"
        AppRoute.TradeNew -> "trade:new"
        is AppRoute.TradeReplan -> "replan:${route.tradeId}"
        AppRoute.CostBudget -> "costs:budget"
        is AppRoute.FundingSource -> "funding:${route.id ?: "new"}"
        is AppRoute.Expense -> "costs:expense:${route.id ?: "new"}:${route.tradeId.orEmpty()}"
        is AppRoute.TradeSelf -> "self:${route.tradeId}"
        is AppRoute.TradePayments -> "payments:${route.tradeId}"
        is AppRoute.Payment -> "payment:${route.tradeId}:${route.id ?: "new"}"
        is AppRoute.FinalPrice -> "final-price:${route.tradeId}"
        is AppRoute.Invoice -> "invoice:${route.documentId}"
        is AppRoute.InvoicePay -> "invoice-pay:${route.documentId}"
        is AppRoute.PaymentPay -> "payment-pay:${route.tradeId}/${route.paymentId}"
        is AppRoute.OwnPoint -> "own:${route.tradeId}/${route.pointId}"
        AppRoute.PhotoSource -> "photo:source"
        is AppRoute.DocumentSource -> "document:source:${route.kind}:${route.tradeId.orEmpty()}"
        is AppRoute.Mail -> "mail:${route.preview.kind}:${route.preview.refId}"
        is AppRoute.ResolveDefect -> "resolve:${route.defectId}"
        is AppRoute.Photo -> "photo:view:${route.set.hashCode()}"
    }
    return "${tab.route}/${path.size}/$top"
}

/**
 * Logged-in shell (D4, D5): composes only the selected tab's top route, keeps each tab's saved state in a
 * [androidx.compose.runtime.saveable.SaveableStateHolder], and pins the navigation bar at the bottom while the
 * selected tab is at its root.
 */
@Composable
fun AppShell(
    navigation: AppNavigationState,
    onStateChange: (AppNavigationState) -> Unit,
    data: AppData,
    actions: AppActions = AppActions.None,
) {
    val holder = rememberSaveableStateHolder()
    // M10 N5: the template text chosen in „Vorlagen“ for the next new defect; kept across the route change.
    val template = rememberSaveable { mutableStateOf<String?>(null) }
    val ownFinding = rememberSaveable { mutableStateOf<String?>(null) }
    // MA-16b: the sign-off's drawings, carried to „Protokoll prüfen“ (not saved: a recreation there asks to sign again).
    val ink = remember { mutableStateOf<SignOffAction.Finish?>(null) }
    // docs/haus-fragen.md: the answers of „Fragen zum Bauvorhaben“, shared by screens 65 and 66.
    val houseAnswers = rememberSaveable(stateSaver = HouseAnswers.Saver) { mutableStateOf(HouseAnswers()) }
    // NV-2: a role without costs never shows the Kosten tab, even when it was selected before.
    val state = if (navigation.selectedTab == AppTab.Costs && !actions.costsShown) navigation.copy(selectedTab = AppTab.Home) else navigation
    val tab = state.selectedTab
    Box(Modifier.fillMaxSize().background(Tokens.bg.color())) {
        val path = state.path(tab)
        Column(Modifier.fillMaxSize()) {
            // docs/ux-review-feedback.md FB-17b: above the main screens (a tab's root) while offline or changes wait.
            // ES-6/ES-9: under the status bar (the top bar below starts at 0); the example strip instead of the banner,
            // also under the „Bauvorhaben“ sheet over a tab root (dimmed by its scrim there).
            val example = LocalExampleMode.current
            val sheetOverRoot = path.size == 1 && path[0] == AppRoute.Projects
            val sync = LocalSyncStatus.current?.takeIf { path.isEmpty() && example == null }
            val syncText = sync?.banner
            val showExample = example != null && (path.isEmpty() || sheetOverRoot)
            // docs/willkommen-und-bestaetigung.md WB-3: the e-mail reminder only over the Übersicht; a sync strip wins.
            val reminder = LocalEmailReminder.current?.takeIf { path.isEmpty() && tab == AppTab.Home && example == null && syncText == null }
            val strip = showExample || syncText != null || reminder != null
            if (strip) {
                Box {
                    Column {
                        Spacer(Modifier.height(Tokens.Layout.statusBar))
                        if (example != null) {
                            ExampleBanner(ScreenCopy.FirstRun.EXAMPLE_BANNER, ScreenCopy.FirstRun.CREATE_OWN, example.onCreate)
                        } else if (sync != null && syncText != null) {
                            SyncBanner(
                                syncText, sync.offline, Modifier.testTag("sync.banner"),
                                retry = if (sync.failedShown) SyncText.RETRY else null, onRetry = sync.onRetry,
                            )
                        } else if (reminder != null) {
                            SyncBanner(
                                EmailReminder.TEXT, offline = false, Modifier.testTag("verify.banner"),
                                retry = SyncText.RETRY, onRetry = reminder.onResend, warn = true, retryTag = "verify.resend",
                            )
                        }
                    }
                    if (sheetOverRoot) {
                        Box(Modifier.matchParentSize().background(Tokens.scrim.color()).pointerInput(Unit) { detectTapGestures { onStateChange(state.pop()) } })
                    }
                }
            }
            Box(Modifier.fillMaxWidth().weight(1f)) {
                CompositionLocalProvider(de.baupilot.designsystem.components.LocalStatusBarInset provides if (strip) 0.dp else Tokens.Layout.statusBar) {
                holder.SaveableStateProvider(key = providerKey(tab, path, state.inspectionsView)) {
                    TabContent(
                        tab = tab,
                        route = path.lastOrNull(),
                        state = state,
                        onStateChange = onStateChange,
                        data = data,
                        actions = actions,
                        template = template,
                        ownFinding = ownFinding,
                        houseAnswers = houseAnswers,
                        ink = ink,
                    )
                }
                }
            }
        }
        // FE-6: „Als behoben markieren“ is a dialog over the tab root, its navigation bar included (screen 73).
        val resolving = path.lastOrNull() as? AppRoute.ResolveDefect
        if (state.showsTabBar || (resolving != null && path.size == 1)) {
            Box(Modifier.align(Alignment.BottomCenter)) {
                BaupilotNavigationBar(
                    selected = tab.designSystemTab(),
                    onSelect = { onStateChange(state.select(it.appTab())) },
                    tabs = if (actions.costsShown) Tab.entries else Tab.entries - Tab.Costs,
                    // MA-21b (every project, DM-3): overdue defects and due inspections on the Abnahmen tab.
                    badges = de.baupilot.app.TodayImportant.badgeText(data.inspectionsBadge)?.let {
                        mapOf(de.baupilot.designsystem.components.Tab.Acceptance to (it to de.baupilot.app.TodayImportant.badgeLabel(data.inspectionsBadge)))
                    }.orEmpty(),
                )
            }
        }
        if (resolving != null) ResolveOverlay(resolving, state, onStateChange, data, actions)
    }
}

/** FE-6/FE-7: screen 73; the photo is held until „Als behoben markieren“, leaving (Abbrechen, Zurück) drops it. */
@Composable
private fun ResolveOverlay(route: AppRoute.ResolveDefect, state: AppNavigationState, onStateChange: (AppNavigationState) -> Unit, data: AppData, actions: AppActions) {
    val close = {
        actions.discardResolutionPhoto(route.defectId)
        onStateChange(state.pop())
    }
    if (actions.live) BackHandler { close() }
    val file = actions.resolutionPhoto(route.defectId)
    val card = data.defectsBoard.cards.firstOrNull { it.id == route.defectId }
    val photoSub = stringResource(R.string.photo_sub_resolution, card?.trade.orEmpty())
    de.baupilot.screens.ResolveDefectDialog(
        today = data.today,
        onConfirm = if (actions.live) ({ day -> actions.resolveDefect(route.defectId, day) }) else null,
        onClose = close,
        photo = file != null,
        photoFile = file,
        // docs/eigene-pruefpunkte.md: camera or gallery (screen 60) over the dialog; without a camera the picker opens at once.
        onAddPhoto = if (actions.live) {
            {
                if (actions.hasCamera) onStateChange(state.open(AppRoute.PhotoSource)) else actions.capturePhoto(route, null, fromGallery = true)
            }
        } else {
            null
        },
        onRemovePhoto = if (actions.live) ({ actions.discardResolutionPhoto(route.defectId) }) else null,
        // docs/ux-review-3.md UX3-11: the held photo of the fix in „Foto ansehen“; the dialog comes back with it.
        onViewPhoto = { onStateChange(state.open(AppRoute.Photo(PhotoSet.of(card?.title.orEmpty(), photoSub, listOf(file), 0)))) },
    )
}

/** docs/ux-review-3.md UX3-11: row [index]'s photo of the fix in „Foto ansehen“, „Foto der Behebung · <Gewerk>“. */
@Composable
private fun resolutionPhotos(rows: List<de.baupilot.screens.m10.ResolvedRow>, data: AppData, open: (PhotoSet) -> Unit): (Int) -> Unit {
    val subs = rows.map { row ->
        stringResource(R.string.photo_sub_resolution, row.tradeId?.let { data.tradeNames[it] } ?: row.meta.substringBefore(" · "))
    }
    return { index -> open(PhotoSet.of(rows[index].title, subs[index], listOf(rows[index].photoFile), 0)) }
}

/** OB-35: the state below the house questions (screens 65, 66 popped). */
private fun AppNavigationState.leaveHouse(): AppNavigationState {
    var next = this
    while (next.path(next.selectedTab).lastOrNull().let { it == AppRoute.HouseQuestions || it == AppRoute.HousePlan }) next = next.pop()
    return next
}

@Composable
private fun TabContent(
    tab: AppTab,
    route: AppRoute?,
    state: AppNavigationState,
    onStateChange: (AppNavigationState) -> Unit,
    data: AppData,
    actions: AppActions,
    template: MutableState<String?>,
    /** docs/eigene-pruefpunkte.md: the own point's title for the defect form that „Mangel“ opens. */
    ownFinding: MutableState<String?>,
    houseAnswers: MutableState<HouseAnswers>,
    ink: MutableState<SignOffAction.Finish?> = remember { mutableStateOf(null) },
) {
    var templateText by template
    val onBack = { onStateChange(state.pop()) }
    // Work that outlives the click (sign-off export, sign-out) navigates from the state of its end, not of its start.
    val latestState by rememberUpdatedState(state)
    val latestChange by rememberUpdatedState(onStateChange)
    // MA-23a: „E-Mail-Vorschau“ over the screen that asked; the reply may come after the user moved on.
    val openMail: (MailPreview) -> Unit = { latestChange(latestState.open(AppRoute.Mail(it))) }
    // docs/ux-review-rollen.md RO-24a: only in a real project with a known role; the demo and an unknown role keep all.
    val lead = !(actions.live && data.realProject) || actions.knownRole != de.baupilot.backend.ProjectRole.Handwerker
    // The document is stored first; the form that files it follows and can be closed without losing it.
    // docs/eigene-pruefpunkte.md: „Foto“ asks camera or gallery (screen 60); without a camera the picker opens at once.
    val addPhoto = { target: AppRoute ->
        when {
            !actions.live -> actions.capturePhoto(target, null)
            !actions.hasCamera -> actions.capturePhoto(target, null, fromGallery = true)
            else -> onStateChange(state.open(AppRoute.PhotoSource))
        }
    }
    // docs/ux-review-2-navigation.md NV-4/NV-5: every tab root's switcher (the sheet, NV-7) and avatar (Profil, NV-8).
    val header = TabHeader(
        project = data.home.projectLabel,
        initials = data.profile.initials,
        name = data.profile.name,
        onProject = { onStateChange(state.open(AppRoute.Projects)) },
        onAvatar = { onStateChange(state.open(AppRoute.Profile)) },
    )
    val newOwnPoint = { tradeId: String -> onStateChange(state.open(AppRoute.OwnPoint(tradeId, OwnPointIds.next()))) }
    // docs/ux-review-3.md UX3-11: every photo opens „Foto ansehen“ (screen 76) with the photos of the same item.
    val openPhotos = { set: PhotoSet -> onStateChange(state.open(AppRoute.Photo(set))) }
    // docs/ux-review-2-scannen.md SC-1: every entry opens „Dokument hinzufügen“ (screen 74); without actions nothing opens.
    val onImport = { tradeId: String?, kind: String ->
        if (actions.live) {
            onStateChange(state.open(AppRoute.DocumentSource(tradeId, kind)))
        } else {
            actions.importDocument(tradeId, kind) { id -> latestChange(latestState.open(AppRoute.DocumentDetails(id))) }
        }
    }
    if (route != null) {
        when (route) {
            is AppRoute.Trade -> {
                val model = data.trades[route.id]
                val self = data.selfTrades[route.id]
                if (self != null) {
                    SelfTradeView(self, data, state, onStateChange, actions, onBack, lead) { onImport(self.tradeId, "offer") }
                } else if (model != null) {
                    GewerkScreen(
                        model = model,
                        onBack = onBack,
                        onNavigate = { onStateChange(state.open(it)) },
                        onAttach = { onImport(model.tradeId, "offer") },
                        onMore = { onStateChange(state.open(AppRoute.TradeMenu(model.tradeId))) },
                        showMore = lead,
                        onAward = { offerId, title -> actions.awardOffer(offerId, title, openMail) },
                    )
                } else {
                    PushedPlaceholder(data.tradeNames[route.id] ?: route.id, "screen.trade.${route.id}", onBack)
                }
            }

            is AppRoute.Compare -> {
                val model = data.comparisons[route.tradeId]
                if (model != null) {
                    CompareScreen(
                        model = model,
                        onBack = onBack,
                        onAction = { action ->
                            when (action) {
                                is CompareAction.OpenDocument ->
                                    onStateChange(state.open(AppRoute.Document(action.id)))
                                is CompareAction.Remind -> actions.remindOffer(action.offerId, openMail)
                                is CompareAction.Ask -> actions.askOffer(action.offerId)
                                is CompareAction.Award -> actions.awardOffer(action.offerId, action.label, openMail)
                            }
                        },
                    )
                } else {
                    PushedPlaceholder(data.tradeNames[route.tradeId] ?: route.tradeId, "screen.compare.${route.tradeId}", onBack)
                }
            }

            is AppRoute.Document -> {
                val model = data.viewers[route.id]
                if (model != null) {
                    DocViewerScreen(
                        model = model,
                        onBack = onBack,
                        onAction = { action ->
                            when (action) {
                                is DocViewerAction.OpenCompare ->
                                    onStateChange(state.open(AppRoute.Compare(action.tradeId)))
                                DocViewerAction.Share -> actions.sharePdf(PdfSource.Document, model.id, model.title)
                                DocViewerAction.Change -> actions.changeDocument(model.id)
                            }
                        },
                    )
                } else {
                    val title = data.documents.rows.firstOrNull { it.id == route.id }?.title ?: route.id
                    PushedPlaceholder(title, "screen.document.${route.id}", onBack)
                }
            }

            is AppRoute.Inspection -> {
                // D2 lookup chain: windows (M4), a trade protocol, the electrical overview, else the placeholder.
                val elements = data.inspectionElements[route.tradeId]
                val protocol = data.tradeProtocols[route.tradeId]
                val electrical = data.electricalOverviews[route.tradeId]
                val overview = data.tradeOverviews[route.tradeId]
                val onProtocol = { action: ProtocolAction ->
                    when (action) {
                        is ProtocolAction.Open -> onStateChange(state.go(action.target))
                        ProtocolAction.Pdf -> actions.openProtocol(route.tradeId) { pdf ->
                            if (latestState.path(tab).lastOrNull() == route) latestChange(latestState.open(pdf))
                        }
                    }
                }
                val own = data.projectInspections[route.tradeId]
                if (own != null) {
                    ProjectInspectionScreen(
                        model = own,
                        onBack = onBack,
                        onOpen = { onStateChange(state.open(it)) },
                        onProtocol = { onProtocol(ProtocolAction.Pdf) },
                        onAddOwn = { newOwnPoint(route.tradeId) },
                    )
                } else if (elements != null) {
                    ElementsScreen(
                        model = elements,
                        onBack = onBack,
                        onAction = { action ->
                            when (action) {
                                is ElementsAction.Open -> onStateChange(state.open(action.route))
                            }
                        },
                        live = actions.live,
                        onGuide = { onStateChange(state.open(AppRoute.Guide(route.tradeId))) },
                    )
                } else if (protocol != null) {
                    when (route.tradeId) {
                        "earthworks" -> ErdScreen(model = protocol, onBack = onBack, onAction = onProtocol)
                        "shell" -> RohbauScreen(model = protocol, onBack = onBack, onAction = onProtocol)
                        "carpentry" -> ZimmererScreen(model = protocol, onBack = onBack, onAction = onProtocol)
                        else -> InspectionPlaceholder(data, route.tradeId, onBack)
                    }
                } else if (electrical != null) {
                    ElUebersichtScreen(
                        model = electrical,
                        onBack = onBack,
                        onAction = { action ->
                            when (action) {
                                is ElectricalAction.Open -> onStateChange(state.open(action.route))
                            }
                        },
                    )
                } else if (overview != null) {
                    val onOverview = { action: OverviewAction ->
                        when (action) {
                            is OverviewAction.Open -> onStateChange(state.open(action.route))
                        }
                    }
                    when (route.tradeId) {
                        "plumbing" -> SanUebersichtScreen(model = overview, onBack = onBack, onAction = onOverview)
                        "screed" -> EsUebersichtScreen(model = overview, onBack = onBack, onAction = onOverview)
                        "tiles" -> FlUebersichtScreen(model = overview, onBack = onBack, onAction = onOverview)
                        "painting" -> MaUebersichtScreen(model = overview, onBack = onBack, onAction = onOverview)
                        else -> InspectionPlaceholder(data, route.tradeId, onBack)
                    }
                } else {
                    InspectionPlaceholder(data, route.tradeId, onBack)
                }
            }

            is AppRoute.InspectionStep -> {
                val model = data.inspectionSteps[route]
                val stepPhotoSub = stringResource(R.string.photo_sub_step, model?.subtitle.orEmpty())
                if (model != null) {
                    InspectionStepScreen(
                        model = model,
                        onClose = onBack,
                        onAction = { action ->
                            when (action) {
                                is StepAction.Open -> {
                                    actions.record(route, StepStatus.DEFECT)
                                    onStateChange(state.open(action.route))
                                }
                                // F4: on to the next open step, after the last one back to the element list.
                                StepAction.Ok -> actions.passStep(route, JsonObject(emptyMap())) {
                                    if (latestState.path(tab).lastOrNull() == route) {
                                        val back = latestState.pop()
                                        latestChange(model.nextOpen?.let { back.open(it) } ?: back)
                                    }
                                }
                                StepAction.AddPhoto -> addPhoto(route)
                                // docs/ux-review-2-messschritte.md MS-6: status and values in one recordStep.
                                is StepAction.Measured -> if (action.ok) {
                                    actions.passStep(route, action.values) {
                                        if (latestState.path(tab).lastOrNull() == route) {
                                            val back = latestState.pop()
                                            latestChange(model.nextOpen?.let { back.open(it) } ?: back)
                                        }
                                    }
                                } else {
                                    actions.recordStep(route, null, StepStatus.DEFECT, action.values)
                                    onStateChange(state.open(model.defectTarget))
                                }
                                is StepAction.EnterDay -> actions.enterReading(route, action.day, model.measure?.stored?.days.orEmpty())
                                is StepAction.ViewPhoto -> openPhotos(
                                    PhotoSet.of(model.current.title, stepPhotoSub, (0 until (model.photos ?: 0)).map { model.photoFiles.getOrNull(it) }, action.index),
                                )
                                // docs/ux-review-3.md UX3-5: „Dokument hinzufügen“ (74) with the step's kind and trade.
                                StepAction.AddDocument -> model.document?.let { onImport(route.tradeId, it.kind) }
                                is StepAction.OpenDocument -> onStateChange(state.open(action.route))
                            }
                        },
                    )
                } else {
                    PushedPlaceholder(
                        route.elementId,
                        "screen.inspection.${route.tradeId}.${route.elementId}.step.${route.step}",
                        onBack,
                    )
                }
            }

            AppRoute.NewDefect -> {
              val below = state.path(tab).let { it.getOrNull(it.size - 2) }
              val base = data.defectFormFor(below, ownFinding.value)
              var photoFiles by remember { mutableStateOf<List<java.io.File?>>(emptyList()) }
              if (base.ownProject) LaunchedEffect(data) { actions.loadDraftPhotos { photoFiles = it } }
              val photos = photoFiles.size
              val form = if (photos == 0) base else base.copy(
                  photosLabel = stringResource(R.string.shell_fotos, photos),
                  photoLabels = (1..photos.coerceAtMost(3)).map { stringResource(R.string.shell_foto, it) },
                  photoFiles = photoFiles,
              )
              val defectPhotoSub = stringResource(R.string.photo_sub_defect, data.tradeNames[form.tradeId] ?: form.tradeId)
              DefectFormScreen(
                model = templateText?.let { form.copy(description = it) } ?: form,
                loadTemplates = if (actions.live) ({ ready -> actions.loadTemplatesFor(form.tradeId, ready) }) else null,
                onAction = { action ->
                    when (action) {
                        DefectFormAction.Cancel -> {
                            templateText = null
                            onStateChange(state.pop())
                        }
                        DefectFormAction.AddPhoto -> addPhoto(AppRoute.NewDefect)
                        is DefectFormAction.ViewPhoto -> openPhotos(
                            PhotoSet.of(
                                form.finding, defectPhotoSub,
                                form.photoFiles.ifEmpty { List(form.photoLabels.size) { null } }, action.index,
                            ),
                        )
                        is DefectFormAction.Save -> {
                            templateText = null
                            val path = state.path(tab)
                            actions.saveDefect(action.values, path.getOrNull(path.size - 2))
                            onStateChange(
                                state.saveDefect(
                                    formTradeId = action.tradeId,
                                    // A created project goes on with the next check; its inspection has the sign-off button.
                                    hasSignOff = !base.ownProject && data.signOffs[action.tradeId] != null,
                                ),
                            )
                        }
                    }
                },
              )
            }

            is AppRoute.SignOffReview -> {
                val model = data.signOffs[route.inspectionId]
                if (model != null) {
                    val signed = ink.value
                    ProtocolReviewScreen(
                        model = model,
                        ownerSigned = signed?.strokes?.isEmpty == false,
                        craftsmanSigned = model.craftsmanSample || signed?.craftsman?.isEmpty == false,
                        onBack = onBack,
                        onFinish = {
                            val empty = de.baupilot.inspection.SignatureStrokes(de.baupilot.inspection.Extent(0f, 0f))
                            actions.finishSignOff(route.inspectionId, signed?.strokes ?: empty, signed?.craftsman) {
                                ink.value = null
                                // The review and the sign-off below it: the result follows from the sign-off's state.
                                val below = latestState.pop()
                                // docs/kosten-endpreis.md (KO-A6): in a real project the final price follows the signature.
                                latestChange(
                                    // docs/eigenleistung.md: an Eigenleistung has no final price.
                                    if (actions.showsCosts && data.realProject &&
                                        data.costs?.trades?.any { it.tradeId == route.inspectionId && it.kind != de.baupilot.data.CostKind.Self } == true
                                    ) {
                                        below.open(AppRoute.FinalPrice(route.inspectionId))
                                    } else {
                                        below.go(signed?.target ?: model.finishTarget)
                                    },
                                )
                            }
                        },
                    )
                } else {
                    PushedPlaceholder(route.inspectionId, "screen.inspection.${route.inspectionId}.review", onBack)
                }
            }

            is AppRoute.SignOff -> {
                val model = data.signOffs[route.inspectionId]
                if (model != null) {
                    SignOffScreen(
                        model = model,
                        onBack = onBack,
                        onAction = { action ->
                            when (action) {
                                is SignOffAction.OpenOwn -> onStateChange(state.open(action.point.route))
                                SignOffAction.AddOwn -> newOwnPoint(route.inspectionId)
                                // MA-16b: „Protokoll abschließen“ opens „Protokoll prüfen“ first.
                                is SignOffAction.Finish -> {
                                    ink.value = action
                                    onStateChange(state.open(AppRoute.SignOffReview(route.inspectionId)))
                                }
                            }
                        },
                    )
                } else {
                    PushedPlaceholder(route.inspectionId, "screen.inspection.${route.inspectionId}.sign", onBack)
                }
            }

            is AppRoute.InspectionCheck -> {
                val measure = data.measureChecks[route]
                val panel = data.panelChecks[route]
                val smoke = data.smokeChecks[route]
                val pressure = data.pressureChecks[route]
                val flatness = data.flatnessChecks[route]
                val readiness = data.readinessChecks[route]
                val onStep = { action: CheckStepAction ->
                    when (action) {
                        is CheckStepAction.Open -> {
                            // W16: like iOS, "Mangel" on an electrical check stores the defect before the form opens.
                            if (route.tradeId == ELECTRICAL) actions.record(route, StepStatus.DEFECT)
                            onStateChange(state.open(action.route))
                        }
                        CheckStepAction.Ok -> actions.record(route, StepStatus.OK)
                    }
                }
                if (measure != null) {
                    RohbauMasseScreen(
                        model = measure,
                        onBack = onBack,
                        onAction = { action ->
                            when (action) {
                                is MeasureAction.Open -> onStateChange(state.open(action.route))
                                is MeasureAction.Save ->
                                    actions.record(route, valuesOf("actualW" to action.actualW, "actualH" to action.actualH))
                                MeasureAction.Photo -> addPhoto(route)
                            }
                        },
                    )
                } else if (panel != null) {
                    ElVerteilerScreen(model = panel, onClose = onBack, onAction = onStep)
                } else if (smoke != null) {
                    ElRauchmelderScreen(
                        model = smoke,
                        onBack = onBack,
                        onAction = onStep,
                        onReminder = { on -> actions.setSmokeReminder(route, on, smoke.title, smoke.reminder) },
                    )
                } else if (pressure != null) {
                    SanDruckScreen(
                        model = pressure,
                        onClose = onBack,
                        onAction = { action ->
                            when (action) {
                                SanDruckAction.Photo -> addPhoto(route)
                                // W12: start and end reading live together in the step's values.
                                SanDruckAction.Start ->
                                    actions.record(route, JsonObject(mapOf("startedAt" to JsonPrimitive(java.time.Instant.now().toString()))))
                                is SanDruckAction.End -> actions.record(route, JsonObject(mapOf("endBar" to JsonPrimitive(action.value))))
                            }
                        },
                        live = actions.live,
                    )
                } else if (flatness != null) {
                    EsEbenheitScreen(
                        model = flatness,
                        onClose = onBack,
                        onAction = { action ->
                            when (action) {
                                is FlatnessAction.Open -> onStateChange(state.open(action.route))
                                is FlatnessAction.Saved -> actions.record(
                                    route,
                                    JsonObject(mapOf("points" to JsonArray(action.points.map { JsonPrimitive(it) }))),
                                )
                                FlatnessAction.Photo -> addPhoto(route)
                            }
                        },
                    )
                } else if (readiness != null) {
                    EsBelegreifeScreen(
                        model = readiness,
                        onBack = onBack,
                        onRecord = if (actions.live) ({ actions.enterReading(route, readiness.nextDay, readiness.storedDays) }) else null,
                    )
                } else {
                    PushedPlaceholder(route.check, "screen.inspection.${route.tradeId}.${route.check}", onBack)
                }
            }

            is AppRoute.InspectionRoom -> {
                val room = data.roomChecks[route]
                val objects = data.objectChecks[route]
                val tiles = data.tileChecks[route]
                val paint = data.paintChecks[route]
                val onStep = { action: CheckStepAction ->
                    when (action) {
                        is CheckStepAction.Open -> {
                            if (route.tradeId == ELECTRICAL) actions.record(route, StepStatus.DEFECT)
                            onStateChange(state.open(action.route))
                        }
                        CheckStepAction.Ok -> actions.record(route, StepStatus.OK)
                    }
                }
                if (room != null) {
                    ElRaumScreen(model = room, onClose = onBack, onAction = onStep)
                } else if (objects != null) {
                    SanBadScreen(
                        model = objects,
                        onClose = onBack,
                        onAction = { action ->
                            when (action) {
                                is SanBadAction.Ok -> actions.record(route, StepStatus.OK, "object/${action.n}")
                                is SanBadAction.Defect -> actions.record(route, StepStatus.DEFECT, "object/${action.n}")
                            }
                        },
                    )
                } else if (tiles != null) {
                    FlBadScreen(
                        model = tiles,
                        onClose = onBack,
                        onAction = { action ->
                            when (action) {
                                is TileAction.Open -> onStateChange(state.open(action.route))
                                TileAction.NoFindings -> actions.record(route, StepStatus.OK)
                                is TileAction.Toggle -> {
                                    val hollow = tiles.tiles.filter { it.hollow }.map { it.id }.toMutableSet()
                                    if (!hollow.add(action.tileId)) hollow.remove(action.tileId)
                                    val ordered = tiles.tiles.map { it.id }.filter { it in hollow }
                                    actions.record(route, JsonObject(mapOf("hollow" to JsonArray(ordered.map { JsonPrimitive(it) }))))
                                }
                            }
                        },
                        live = actions.live,
                    )
                } else if (paint != null) {
                    MaRaumScreen(
                        model = paint,
                        onClose = onBack,
                        onAction = onStep,
                        onPhoto = { addPhoto(route) },
                        onWall = if (actions.live) ({ wall -> actions.record(route, JsonObject(mapOf("wall" to JsonPrimitive(wall)))) }) else null,
                    )
                } else {
                    PushedPlaceholder(route.roomId, "screen.inspection.${route.tradeId}.room.${route.roomId}", onBack)
                }
            }

            is AppRoute.InspectionCheckItem -> {
                val slope = data.slopeChecks[route]
                if (slope != null) {
                    SanGefaelleScreen(
                        model = slope,
                        onClose = onBack,
                        onAction = { action ->
                            when (action) {
                                is SlopeAction.Open -> onStateChange(state.open(action.route))
                                is SlopeAction.Save ->
                                    actions.record(route, valuesOf("lenDm" to action.lenDm, "dropMm" to action.dropMm))
                                SlopeAction.Photo -> addPhoto(route)
                            }
                        },
                    )
                } else {
                    PushedPlaceholder(
                        route.item,
                        "screen.inspection.${route.tradeId}.${route.check}.${route.item}",
                        onBack,
                    )
                }
            }

            is AppRoute.Pdf -> {
                val title = when (route.source) {
                    PdfSource.Document -> data.documents.rows.firstOrNull { it.id == route.id }?.title
                    PdfSource.Protocol -> data.tradeProtocols[route.id]?.title ?: data.tradeNames[route.id]
                    // docs/ux-review-3.md UX3-2: the report „Behobene Mängel“ of a trade.
                    PdfSource.Report -> stringResource(R.string.root_report_title, data.tradeNames[route.id] ?: route.id)
                } ?: route.id
                PdfScreen(
                    route = route,
                    title = title,
                    shareLabel = ScreenCopy.DokViewer.SHARE,
                    onBack = onBack,
                    load = actions::loadPdf,
                    onShare = { actions.sharePdf(route.source, route.id, title) },
                    filing = data.documentDetails[route.id]?.takeIf { route.source == PdfSource.Document }?.let { details ->
                        val kind = DOCUMENT_KIND_NAMES.firstOrNull { it.first.key == details.kind }?.second?.let { stringResource(it) }
                        val trade = details.tradeId?.let { data.tradeNames[it] } ?: stringResource(R.string.shell_kein_gewerk)
                        listOfNotNull(kind, trade, details.amount.ifEmpty { null }).joinToString(" · ") to
                            { onStateChange(state.open(AppRoute.DocumentDetails(route.id))) }
                    },
                    // docs/ux-review-2-scannen.md SC-5: a receipt of an expense belongs to no installment.
                    onInvoice = data.documentDetails[route.id]
                        ?.takeIf { route.source == PdfSource.Document && it.kind == DocumentKind.Invoice.key && route.id !in data.receipts }
                        ?.let { { onStateChange(state.open(AppRoute.Invoice(route.id))) } },
                )
            }

            AppRoute.ProfileEdit -> ProfileEditScreen(
                model = data.profile,
                onClose = onBack,
                onAccount = { onStateChange(state.open(AppRoute.Settings(SettingsPage.Account))) },
                onSave = if (actions.live) ({ first, last, phone -> actions.saveProfile(first, last, phone) { latestChange(latestState.pop()) } }) else null,
                onPhoto = if (actions.live) actions::changePhoto else null,
            )

            is AppRoute.Settings -> SettingsScreen(
                page = route.page,
                onBack = onBack,
                onPassword = if (actions.live) actions::changePassword else null,
                onDeleteAccount = if (actions.live) ({ actions.deleteAccount { latestChange(latestState.logOut()) } }) else null,
                onAction = { page -> if (actions.live && page == SettingsPage.Export) actions.exportProject() },
            )

            AppRoute.Templates -> {
              var own by remember { mutableStateOf<List<Pair<String, String>>>(emptyList()) }
              var reload by remember { mutableIntStateOf(0) }
              if (actions.live) LaunchedEffect(data, reload) { actions.loadTemplates { own = it } }
              TemplatesScreen(
                own = own,
                onAdd = if (actions.live) ({ actions.addTemplate { reload++ } }) else null,
                onBack = onBack,
                // M10 N5: the template text opens a new defect with it as its description.
                onUse = if (actions.live) ({ text -> templateText = text; onStateChange(state.open(AppRoute.NewDefect)) }) else null,
            )
            }
            AppRoute.ResolvedDefects -> {
                // M10 N6: the defects resolved in the app come first, then the prototype's history (live only).
                var live by remember { mutableStateOf<Pair<List<de.baupilot.screens.m10.ResolvedRow>, Int>?>(null) }
                if (actions.live) LaunchedEffect(data) { actions.loadResolved { rows, total -> live = rows to total } }
                val resolved = live
                // docs/ux-review-3.md UX3-2: „Bericht“ (with one trade at once, else „Bericht für welches Gewerk?“); UX3-11: the photo.
                val report = if (actions.live) ({ actions.openResolvedReport(null) { latestChange(latestState.open(it)) } }) else null
                if (resolved == null) {
                    val rows = de.baupilot.screens.m10.ResolvedRow.sample()
                    ResolvedDefectsScreen(onBack = onBack, rows = rows, onReport = report, onPhoto = resolutionPhotos(rows, data, openPhotos))
                } else {
                    // The prototype's rows stand for the fixture's earlier resolved defects: only as many as it counts.
                    val history = (resolved.second - resolved.first.size).coerceAtLeast(0)
                    val rows = (resolved.first + de.baupilot.screens.m10.ResolvedRow.sample().take(history)).take(ScreenCopy.M10Lists.RESOLVED_SHOWN)
                    ResolvedDefectsScreen(
                        onBack = onBack, rows = rows, sub = ScreenCopy.M10Lists.resolvedSub(resolved.second, rows.size),
                        onReport = report, onPhoto = resolutionPhotos(rows, data, openPhotos),
                    )
                }
            }
            is AppRoute.Guide -> GuideScreen(onBack = onBack)
            AppRoute.DocumentsByTrade -> DocumentsByTradeScreen(
                onBack = onBack,
                live = if (actions.live) documentsByTrade(data) else null,
                onOpen = { onStateChange(state.open(it)) },
            )
            is AppRoute.DocumentDetails -> {
                // Right after an import the reload that brings the document may still run.
                val details = data.documentDetails[route.id]
                if (details != null) {
                    // docs/angebot-auslesen.md: right after an import the screen reads firm and price from the PDF.
                    val canRead = remember(route.id) { actions.canReadDocument(route.id) }
                    DocumentDetailsScreen(
                        details = details,
                        read = if (canRead) ({ actions.readDocument(route.id) }) else null,
                        trades = data.tradeOrder.map { it to (data.tradeNames[it] ?: it) },
                        onClose = onBack,
                        onSave = {
                            actions.saveDocumentDetails(route.id, it)
                            // docs/rechnungen.md: a filed invoice is checked right away (screen 71).
                            if (actions.live && it.kind == DocumentKind.Invoice.key && it.tradeId != null) {
                                onStateChange(state.pop().open(AppRoute.Invoice(route.id)))
                            } else {
                                onBack()
                            }
                        },
                        offerLocked = if (lead) null else stringResource(R.string.root_offer_price_forbidden),
                    )
                }
            }
            is AppRoute.TradeMenu -> {
                // docs/ux-review-3.md UX3-2: „Behobene Mängel als PDF“ only for a trade with a fixed defect.
                var reportTrades by remember { mutableStateOf(emptyList<String>()) }
                if (actions.live) LaunchedEffect(data) { actions.loadReportTrades { reportTrades = it } }
                val model = data.trades[route.tradeId]
                val self = data.selfTrades[route.tradeId]
                if (self != null) SelfTradeScreen(self, onBack = onBack, showMore = lead) else if (model != null) GewerkScreen(model = model, onBack = onBack, showMore = lead)
                // The menu replaces the Gewerk route: choosing an action keeps "back" on the Gewerk screen.
                // DM-6 (decision G): a Handwerker's menu is empty, so a deep link `menu/<id>` shows the Gewerk alone.
                if (lead) TradeMenu(
                    onDates = { onStateChange(state.pop().open(AppRoute.TradeDates(route.tradeId))) },
                    onFirm = { onStateChange(state.pop().open(AppRoute.TradeFirm(route.tradeId))) },
                    onSelf = { onStateChange(state.pop().open(AppRoute.TradeSelf(route.tradeId))) },
                    self = self != null,
                    // docs/haus-fragen.md: only in a real project; the demo keeps the row without action (HF-A8).
                    optional = route.tradeId in data.optionalTrades,
                    onOptional = if (actions.live && data.realProject) {
                        { actions.setTradeOptional(route.tradeId, route.tradeId !in data.optionalTrades) { latestChange(latestState.pop()) } }
                    } else {
                        null
                    },
                    onDismiss = onBack,
                    onDelete = if (actions.live && (model != null || self != null)) {
                        { actions.deleteTrade(route.tradeId, model?.title ?: self!!.name) { latestChange(latestState.pop().pop()) } }
                    } else {
                        null
                    },
                    lead = lead,
                    report = route.tradeId in reportTrades || route.tradeId in data.reportTrades,
                    provider = data.provider?.trades?.contains(route.tradeId) == true,
                    onReport = if (actions.live) {
                        { actions.openResolvedReport(route.tradeId) { latestChange(latestState.pop().open(it)) } }
                    } else {
                        null
                    },
                    done = route.tradeId in data.doneTrades,
                    onDone = when {
                        !actions.live -> null
                        route.tradeId in data.doneTrades -> {
                            { actions.reopenTrade(route.tradeId) { latestChange(latestState.pop()) } }
                        }
                        else -> {
                            { actions.markTradeDone(route.tradeId) { replan -> latestChange(latestState.pop().let { s -> replan?.let(s::open) ?: s }) } }
                        }
                    },
                )
            }
            is AppRoute.TradeSelf -> {
                val self = data.selfTrades[route.tradeId]
                SelfPerformedScreen(
                    tradeName = if (actions.live) data.tradeNames[route.tradeId] ?: route.tradeId else ScreenCopy.Costs.SELF_SAMPLE_TRADE,
                    initialSelf = true,
                    initialEstimate = if (actions.live) self?.estimateCents?.let(::estimateText).orEmpty() else ScreenCopy.Costs.SELF_SAMPLE_ESTIMATE,
                    onClose = onBack,
                    onSave = if (actions.live) {
                        { on, estimate -> actions.saveSelfPerformed(route.tradeId, on, estimate) { latestChange(latestState.pop()) } }
                    } else {
                        null
                    },
                )
            }
            is AppRoute.TradeDates -> {
                var initial by remember { mutableStateOf<Pair<List<String>, List<Boolean>>?>(null) }
                if (actions.live) LaunchedEffect(route) { actions.loadTradeDates(route.tradeId) { d, s -> initial = d to s } }
                val name = data.tradeNames[route.tradeId]
                TradeDatesScreen(
                    onClose = onBack,
                    initial = initial,
                    title = if (actions.live && name != null) ScreenCopy.M10Lists.datesTitle(name) else ScreenCopy.M10Lists.DATES_TITLE,
                    onSave = if (actions.live && initial != null) {
                        { dates, schedule, remind ->
                            actions.saveTradeDates(route.tradeId, dates, schedule, remind) { replan ->
                                latestChange(latestState.pop().let { s -> replan?.let(s::open) ?: s })
                            }
                        }
                    } else {
                        null
                    },
                )
            }
            is AppRoute.TradeReplan -> {
                data.trades[route.tradeId]?.let { GewerkScreen(model = it, onBack = onBack) }
                val end = de.baupilot.schedule.PlanShift.parse(route.end)
                if (end != null) {
                    val text = de.baupilot.schedule.PlanShift.dialog(
                        data.tradeNames[route.tradeId] ?: route.tradeId, end, route.days, data.followers[route.tradeId].orEmpty(),
                    )
                    PlanDialog(
                        title = text.title, body = text.body, keep = text.keep, move = text.move,
                        onKeep = onBack,
                        onMove = if (actions.live) {
                            { actions.shiftFollowing(route.tradeId, route.days) { latestChange(latestState.pop()) } }
                        } else {
                            null
                        },
                    )
                }
            }
            AppRoute.TradeNew -> {
                // docs/gewerke-verwalten.md: live in a real project; otherwise the prototype's sample without action.
                val live = actions.live && data.realProject
                var suggestions by remember { mutableStateOf<List<String>?>(null) }
                if (live) LaunchedEffect(data) { actions.loadTradeSuggestions { suggestions = it } }
                if (!live) {
                    TradeNewScreen(onClose = onBack)
                } else if (suggestions != null) {
                    val order = data.tradeOrder
                    TradeNewScreen(
                        onClose = onBack,
                        onAdd = { name, after, start, end ->
                            actions.addTrade(name, order.getOrNull(after), start, end) { latestChange(latestState.pop()) }
                        },
                        suggestions = suggestions.orEmpty(),
                        trades = order.map { data.tradeNames[it] ?: it },
                        sample = false,
                    )
                }
            }
            is AppRoute.TradeFirm -> {
                // docs/ux-review-4.md UX4-A: a trade „über Hausanbieter“ edits the firm „Hausanbieter“.
                val provider = data.provider?.takeIf { route.tradeId in it.trades }
                TradeFirmScreen(
                    onClose = onBack,
                    onSave = if (actions.live && provider != null) {
                        { name, email, phone, contact, _ ->
                            actions.saveProvider(name, email, phone, contact) { latestChange(latestState.pop()) }
                        }
                    } else if (actions.live) {
                        { name, email, phone, contact, trade ->
                            actions.addFirmWith(name, email, phone, contact, trade) { latestChange(latestState.pop()) }
                        }
                    } else {
                        null
                    },
                    provider = provider?.let { listOf(it.name, it.contact, it.email, it.phone) },
                    sample = !actions.live,
                    trades = if (actions.live) data.tradeOrder.map { data.tradeNames[it] ?: it } else ScreenCopy.M10Lists.FIRM_TRADES,
                    initialTrade = if (actions.live) data.tradeOrder.indexOf(route.tradeId).coerceAtLeast(0) else 0,
                )
            }

            AppRoute.Projects -> {
                // S1: the live list comes from the device's projects; without live actions the prototype's content.
                var projects by remember { mutableStateOf<List<ProjectRowModel>?>(null) }
                val resources = LocalContext.current.resources
                if (actions.live) {
                    LaunchedEffect(data) {
                        actions.loadProjects { list ->
                            projects = list.map { p ->
                                val role = ProjectRole.of(p.role)?.label
                                val start = p.constructionStart.takeIf { it.isNotBlank() }?.let { resources.getString(R.string.shell_baubeginn, it) }
                                ProjectRowModel(p.id, p.title, listOfNotNull(role, start).joinToString(" · "), p.active)
                            }
                        }
                    }
                }
                // NV-7b: a sheet over the route below it; „Neues Bauvorhaben anlegen“ closes it and opens screen 35.
                val below = state.path(tab).let { it.getOrNull(it.size - 2) }
                Box(Modifier.fillMaxSize()) {
                    TabContent(tab, below, state.pop(), {}, data, actions.below(), template, ownFinding, houseAnswers)
                    val example = LocalExampleMode.current
                    ProjectsSheet(
                        onDismiss = onBack,
                        // ES-7: in the example mode the last row is „Eigenes Bauvorhaben anlegen“ (ES-6).
                        onNew = example?.onCreate ?: { onStateChange(state.pop().open(AppRoute.ProjectNew)) },
                        example = example != null,
                        projects = if (actions.live) projects.orEmpty() else null,
                        onOpen = if (actions.live) ({ id -> actions.switchProject(id) { latestChange(latestState.logIn()) } }) else null,
                    )
                }
            }
            AppRoute.ProjectNew -> ProjectCreateScreen(
                onClose = onBack,
                onCreate = if (actions.live) {
                    { name, address, start, construction ->
                        actions.createProject(NewProject(name, address, start, construction)) {
                            latestChange(latestState.logIn().open(AppRoute.HouseQuestions))
                        }
                    }
                } else {
                    null
                },
                sample = !actions.live,
            )
            AppRoute.HouseQuestions -> {
                // docs/haus-fragen.md (HF-A3): the questions keep their page; the answers live above both routes.
                // docs/ux-review-4.md UX4-A: a Fertighaus starts with „Wie weit baut Ihr Hausanbieter aus?“.
                val prefab = data.housePlan.prefab
                val first = HouseQuestions.first(prefab)
                var step by rememberSaveable { mutableIntStateOf(if (actions.live) first else ScreenCopy.HouseQuestions.SAMPLE_STEP) }
                var answers by houseAnswers
                // OB-35: leaving goes back to where the questions were opened (Übersicht, Zeitplan or Profil).
                val home = { latestChange(latestState.leaveHouse()) }
                val back = {
                    val previous = HouseQuestions.previous(step, answers, prefab)
                    if (previous < 1) home() else step = previous
                }
                if (actions.live && step != first) BackHandler { back() }
                val plan = data.housePlan.plan(answers)
                HouseQuestionsScreen(
                    step = step,
                    answers = if (actions.live) answers else answers.with(step, ScreenCopy.HouseQuestions.SAMPLE_PICK),
                    onBack = if (actions.live) back else null,
                    onSkip = if (actions.live) home else null,
                    onAnswer = if (actions.live) ({ answers = answers.with(step, it) }) else null,
                    onExtra = if (actions.live) ({ row, value -> answers = answers.copy(extras = answers.extras.toMutableList().also { it[row] = value }) }) else null,
                    onNext = if (actions.live && (step in HouseQuestions.EXTRAS_STEP..HouseQuestions.PROGRESS_STEP || answers.of(step) >= 0)) {
                        {
                            if (step == HouseQuestions.TOTAL) onStateChange(state.open(AppRoute.HousePlan)) else step = HouseQuestions.next(step, answers)
                        }
                    } else {
                        null
                    },
                    progressTrades = plan.trades.map { it.key to it.name },
                    onProgress = if (actions.live) ({ key -> answers = answers.copy(progress = key) }) else null,
                    // FE-1/FE-2: Baubeginn and Einzug, preset from the project until touched.
                    // UX3-14: without actions the prototype's sample months (März 2027, Mai 2028).
                    month = when (step) {
                        HouseQuestions.START_STEP -> if (actions.live) data.housePlan.startLabel(answers) else HouseAnswers.SAMPLE_START
                        HouseQuestions.MOVE_IN_STEP -> if (actions.live) data.housePlan.moveInLabel(answers) else HouseAnswers.SAMPLE_MOVE_IN
                        else -> ""
                    },
                    onMonth = if (actions.live) {
                        { value -> answers = if (step == HouseQuestions.START_STEP) answers.copy(start = value) else answers.copy(moveIn = value) }
                    } else {
                        null
                    },
                    prefab = prefab,
                )
            }
            AppRoute.HousePlan -> {
                var answers by houseAnswers
                val shown = if (actions.live) answers else HouseAnswers.SHOWN_SAMPLE
                val plan = data.housePlan.plan(shown)
                // UX-33: inert while the plan is written; a failure shows its message with „Erneut versuchen“.
                var applying by remember { mutableStateOf(ApplyState.Idle) }
                HousePlanScreen(
                    plan = plan,
                    onBack = if (actions.live) onBack else null,
                    onApply = if (actions.live) {
                        {
                            applying = ApplyState.Working
                            actions.applyHouseAnswers(
                                shown,
                                onDone = { first ->
                                    houseAnswers.value = HouseAnswers()
                                    latestChange(latestState.leaveHouse().open(AppRoute.HouseDone(first)))
                                },
                                onFailed = { applying = ApplyState.Failed },
                            )
                        }
                    } else {
                        null
                    },
                    applying = applying,
                    onChoose = if (actions.live) ({ key, choice -> answers = HouseQuestions.choose(answers, key, choice) }) else null,
                    suggestions = HouseQuestions.suggestions(data.housePlan.suggestions, plan),
                    onAdd = if (actions.live) ({ name -> answers = HouseQuestions.add(answers, name, data.housePlan.template) }) else null,
                )
            }
            is AppRoute.HouseDone -> {
                // OB-41a: the first open trade of the written plan (the prototype's sample without live actions).
                val name = if (actions.live) route.tradeId?.let { data.tradeNames[it] ?: it } else ScreenCopy.HouseQuestions.DONE_SAMPLE
                val home = { latestChange(latestState.logIn()) }
                if (actions.live) BackHandler { home() }
                PlanDoneScreen(
                    trade = name,
                    onTrade = if (actions.live && route.tradeId != null) ({ latestChange(latestState.logIn().open(AppRoute.Trade(route.tradeId))) }) else null,
                    onHome = if (actions.live) home else null,
                )
            }
            AppRoute.Invite -> {
                var members by remember { mutableStateOf<List<MemberRowModel>>(emptyList()) }
                var reload by remember { mutableIntStateOf(0) }
                var mayInvite by remember { mutableStateOf(true) }
                var editing by remember { mutableStateOf<InviteEdit?>(null) }
                if (actions.live) {
                    LaunchedEffect(data, reload) {
                        actions.loadMembers { list ->
                            mayInvite = !data.realProject || actions.mayInvite(list)
                            // The changed invitation is gone once the new one is sent.
                            if (list.none { it.membershipId == editing?.membershipId }) editing = null
                            members = list.map { m ->
                                val role = m.role?.label.orEmpty()
                                val onClick = if (m.pending && mayInvite && m.membershipId.isNotEmpty()) {
                                    {
                                        actions.manageInvitation(
                                            m,
                                            onEdit = { editing = InviteEdit(m.membershipId, m.email, (m.role ?: ProjectRole.Handwerker).ordinal) },
                                            onDone = { reload++ },
                                        )
                                    }
                                } else {
                                    null
                                }
                                MemberRowModel(m.name, if (m.pending) listOf(role, "eingeladen").filter { it.isNotEmpty() }.joinToString(" · ") else role, m.pending, onClick)
                            }
                        }
                    }
                }
                InviteScreen(
                    onClose = onBack,
                    onSend = if (actions.live) ({ email, role -> actions.invite(email, ProjectRole.entries[role], editing?.membershipId) { reload++ } }) else null,
                    members = if (actions.live) members else null,
                    membersTitle = if (actions.live) stringResource(R.string.shell_beteiligte) else ScreenCopy.Projekte.MEMBERS,
                    inviteLocked = if (mayInvite) null else stringResource(R.string.root_invite_forbidden),
                    editing = editing,
                )
            }
            AppRoute.Profile -> ProfileScreen(
                model = data.profile,
                onBack = onBack,
                onSignOut = { actions.signOut { latestChange(latestState.logOut()) } },
                onToggle = actions::setPreference,
                onEdit = { onStateChange(state.open(AppRoute.ProfileEdit)) },
                // NV-7b: the project row opens the switcher sheet over Profil.
                onProject = { onStateChange(state.open(AppRoute.Projects)) },
                onMembers = { onStateChange(state.open(AppRoute.Invite)) },
                onNotifications = { onStateChange(state.open(AppRoute.Settings(SettingsPage.Notifications))) },
                onExport = { onStateChange(state.open(AppRoute.Settings(SettingsPage.Export))) },
                onDesign = if (actions.live) actions::chooseAppearance else null,
                // FB-17a: only in a real project with a backend (the root provides the status only there).
                syncLine = LocalSyncStatus.current?.lastSync,
                // OB-35c: the second way back to the house questions, in every real project (lead roles).
                onHouseQuestions = if (actions.live && data.realProject && actions.mayPlan) {
                    {
                        houseAnswers.value = HouseAnswers()
                        onStateChange(state.open(AppRoute.HouseQuestions))
                    }
                } else {
                    null
                },
            )

            AppRoute.CostBudget -> {
                val costs = data.costs ?: CostSummary.EMPTY
                FundingScreen(
                    sources = costs.sources,
                    funding = costs.funding(costsToday(actions)),
                    subtitle = data.home.projectLabel,
                    onBack = onBack,
                    onSource = if (actions.live) ({ id -> onStateChange(state.open(AppRoute.FundingSource(id))) }) else null,
                    onAdd = { onStateChange(state.open(AppRoute.FundingSource())) },
                )
            }

            is AppRoute.FundingSource -> {
                val existing = route.id?.let { id -> data.costs?.sources?.firstOrNull { it.id == id } }
                FundingSourceScreen(
                    initial = when {
                        !actions.live -> FundingDraft.SAMPLE
                        existing != null -> FundingDraft.of(existing)
                        else -> FundingDraft.NEW
                    },
                    onClose = onBack,
                    onSave = if (actions.live) ({ draft -> actions.saveFunding(existing?.id, draft) { latestChange(latestState.pop()) } }) else null,
                    onDelete = if (actions.live && existing != null) ({ actions.deleteFunding(existing.id) { latestChange(latestState.pop()) } }) else null,
                )
            }

            is AppRoute.Expense -> {
                val existing = route.id?.let { id -> data.costs?.expenses?.firstOrNull { it.id == id } }
                // docs/ux-review-2-scannen.md SC-4/SC-5: a drafted receipt until „Sichern“; a removed saved one is only unlinked.
                // The draft is kept by [actions] (it outlives a process death); leaving the screen drops it (RootActions.onNavigation).
                val draft = actions.receiptDraft
                var unlinked by rememberSaveable(route) { mutableStateOf(false) }
                val saved = existing?.receiptId?.takeUnless { unlinked }?.let { data.receipts[it] }
                val discard = { actions.discardReceipt() }
                ExpenseScreen(
                    receipt = when {
                        draft != null -> ExpenseReceipt(null, stringResource(R.string.shell_pdf, de.baupilot.inspection.DeadlineMath.label(data.today, 0)), draft)
                        saved != null -> ExpenseReceipt(saved.title, saved.meta, saved.file)
                        else -> null
                    },
                    canScan = actions.canScan,
                    onReceiptSource = if (actions.live) ({ source -> actions.draftReceipt(source) }) else null,
                    onOpenReceipt = saved?.target?.takeIf { draft == null }?.let { target -> { onStateChange(state.open(target)) } },
                    onRemoveReceipt = when {
                        !actions.live -> null
                        draft != null -> discard
                        saved != null -> ({ unlinked = true })
                        else -> null
                    },
                    initial = when {
                        !actions.live -> ExpenseDraft.SAMPLE
                        existing != null -> ExpenseDraft.of(existing)
                        else -> ExpenseDraft(listOf("", "", "", CostModel.date(java.time.LocalDate.now().toString())), route.tradeId)
                    },
                    trades = data.tradeOrder.map { it to (data.tradeNames[it] ?: it) },
                    editing = existing != null,
                    onClose = onBack,
                    onSave = if (actions.live) {
                        { fields, tradeId ->
                            val receipt = draft
                            actions.saveExpense(
                                existing?.id, fields[0], fields[1], fields[2], fields[3], tradeId,
                                receipt = receipt, unlinkReceipt = unlinked,
                            ) {
                                latestChange(latestState.pop())
                            }
                        }
                    } else {
                        null
                    },
                    onDelete = if (actions.live && existing != null) ({ actions.deleteExpense(existing.id) { latestChange(latestState.pop()) } }) else null,
                )
            }

            is AppRoute.OwnPoint -> {
                val point = data.ownPoints.firstOrNull { it.route == route } ?: OwnPoint(route.tradeId, route.pointId, "", "", null, 0)
                val ownPhotoSub = stringResource(R.string.photo_sub_own_point, data.tradeNames[route.tradeId] ?: route.tradeId)
                OwnPointScreen(
                    model = OwnPointModel(point, data.tradeNames[route.tradeId] ?: route.tradeId, existing = point.status != null),
                    onBack = onBack,
                    onAction = { action ->
                        when (action) {
                            OwnPointAction.AddPhoto -> addPhoto(route)
                            is OwnPointAction.ViewPhoto -> openPhotos(
                                PhotoSet.of(
                                    action.title.trim().ifEmpty { de.baupilot.screens.ownpoint.OwnPointCopy.TITLE }, ownPhotoSub,
                                    (0 until point.photos).map { point.photoFiles.getOrNull(it) }, action.index,
                                ),
                            )
                            OwnPointAction.Delete -> actions.deleteOwnPoint(route) { latestChange(latestState.pop()) }
                            is OwnPointAction.Save -> actions.saveOwnPoint(route, action.title, action.text, action.status) {
                                if (action.status == StepStatus.DEFECT) {
                                    // „Mangel“: the defect form follows, prefilled with the point's title and text.
                                    ownFinding.value = action.title.trim()
                                    templateText = action.text.trim()
                                    latestChange(latestState.open(AppRoute.NewDefect))
                                } else {
                                    latestChange(latestState.pop())
                                }
                            }
                        }
                    },
                )
            }

            is AppRoute.DocumentSource -> {
                val below = state.path(tab).let { it.getOrNull(it.size - 2) }
                val close = { onStateChange(state.pop()) }
                // docs/ux-review-3.md UX3-5: over a step that asks for a document (the Heizplan) the stored document gets the
                // step's title and is linked to the step, which stays open; any other entry files the document as before.
                val step = (below as? AppRoute.InspectionStep)?.let { s -> data.inspectionSteps[s]?.document?.takeIf { it.kind == route.kind }?.let { s to it } }
                val pick = { source: DocumentSource ->
                    close()
                    if (step != null) {
                        actions.importFrom(source, route.tradeId, route.kind, title = step.second.label) { id -> actions.linkStepDocument(step.first, id) }
                    } else {
                        actions.importFrom(source, route.tradeId, route.kind) { id -> latestChange(latestState.open(AppRoute.DocumentDetails(id))) }
                    }
                }
                Box(Modifier.fillMaxSize()) {
                    TabContent(tab, below, state.pop(), {}, data, AppActions.None, template, ownFinding, houseAnswers)
                    de.baupilot.screens.ownpoint.DocumentSourceSheet(
                        onScan = { pick(DocumentSource.Scan) },
                        onPhoto = { pick(DocumentSource.Photo) },
                        onFile = { pick(DocumentSource.File) },
                        onDismiss = close,
                        canScan = actions.canScan,
                    )
                }
            }

            AppRoute.PhotoSource -> {
                val below = state.path(tab).let { it.getOrNull(it.size - 2) }
                val close = { onStateChange(state.pop()) }
                Box(Modifier.fillMaxSize()) {
                    TabContent(tab, below, state.pop(), {}, data, AppActions.None, template, ownFinding, houseAnswers)
                    PhotoSourceSheet(
                        onCamera = { close(); if (below != null) actions.capturePhoto(below, null) },
                        onGallery = { close(); if (below != null) actions.capturePhoto(below, null, fromGallery = true) },
                        onDismiss = close,
                    )
                }
            }

            // FE-6: the screen below; the dialog itself is drawn by [AppShell] above the navigation bar.
            is AppRoute.ResolveDefect -> {
                val below = state.path(tab).let { it.getOrNull(it.size - 2) }
                TabContent(tab, below, state.pop(), {}, data, AppActions.None, template, ownFinding, houseAnswers)
            }

            is AppRoute.Mail -> {
                val below = state.path(tab).let { it.getOrNull(it.size - 2) }
                val close = { onStateChange(state.pop()) }
                Box(Modifier.fillMaxSize()) {
                    TabContent(tab, below, state.pop(), {}, data, AppActions.None, template, ownFinding, houseAnswers)
                    MailPreviewSheet(
                        preview = route.preview,
                        onSend = if (actions.live) ({ close(); actions.sendMail(route.preview) }) else null,
                        onCancel = close,
                    )
                }
            }

            is AppRoute.TradePayments -> {
                val trade = data.costs?.trades?.firstOrNull { it.tradeId == route.tradeId }
                if (trade != null) {
                    PaymentsScreen(
                        trade = trade,
                        onBack = onBack,
                        onPayment = if (actions.live) ({ id -> onStateChange(state.open(AppRoute.Payment(route.tradeId, id))) }) else null,
                        onFinalPrice = if (actions.live) ({ onStateChange(state.open(AppRoute.FinalPrice(route.tradeId))) }) else null,
                        onAdd = { onStateChange(state.open(AppRoute.Payment(route.tradeId))) },
                        sources = data.costs?.sources.orEmpty(),
                    )
                }
            }

            is AppRoute.Payment -> {
                val trade = data.costs?.trades?.firstOrNull { it.tradeId == route.tradeId }
                val existing = route.id?.let { id -> trade?.payments?.firstOrNull { it.id == id } }
                val today = CostModel.date(java.time.LocalDate.now().toString())
                PaymentScreen(
                    initial = existing?.let { PaymentDraft.of(it, today) } ?: PaymentDraft.new(today),
                    awardCents = trade?.awardCents,
                    firm = trade?.offerFirm,
                    otherBp = trade?.payments.orEmpty().filter { it.id != existing?.id }.sumOf { it.shareBp(trade?.awardCents) },
                    onClose = onBack,
                    onSave = if (actions.live) ({ draft -> actions.savePayment(route.tradeId, existing?.id, draft) { latestChange(latestState.pop()) } }) else null,
                    onDelete = if (actions.live && existing != null) ({ actions.deletePayment(existing.id) { latestChange(latestState.pop()) } }) else null,
                    // docs/rechnungen.md (RE-D9): only for a paid installment of a project with committed Geldquellen.
                    paidFrom = existing?.takeIf { it.paid && data.costs?.sources.orEmpty().any { s -> s.committed } }
                        ?.let { splitSummary(it, data.costs?.sources.orEmpty()) ?: ScreenCopy.Costs.NOT_SPLIT },
                    onPaidFrom = existing?.let { { onStateChange(state.open(AppRoute.PaymentPay(route.tradeId, it.id))) } },
                )
            }

            is AppRoute.Invoice -> InvoiceRoute(route, data, state, onStateChange, actions, onBack)

            is AppRoute.InvoicePay -> {
                val costs = data.costs ?: CostSummary.EMPTY
                val tradeId = data.documentDetails[route.documentId]?.tradeId
                val trade = costs.trades.firstOrNull { it.tradeId == tradeId }
                val title = data.documents.rows.firstOrNull { it.id == route.documentId }?.title ?: route.documentId
                val existing = trade?.payments?.firstOrNull { p ->
                    (route.target as? de.baupilot.data.InvoiceTarget.Payment)?.id?.let { it == p.id } ?: (p.documentId == route.documentId)
                }
                val rest = trade?.let { finalRest(it, route.documentId, route.cents) }
                val amount = if (route.target == de.baupilot.data.InvoiceTarget.Final) rest ?: route.cents else route.cents
                val read = if (actions.live) actions.readInvoice(route.documentId) else null
                fun save(paid: Boolean, date: String?, values: Map<String, Long>?) = actions.saveInvoice(
                    de.baupilot.data.InvoiceSave(
                        tradeId.orEmpty(), route.target, route.documentId, route.cents, title, rest, paid, date,
                        values?.map { (id, cents) -> de.baupilot.data.PaymentSplit(id, cents) }?.takeIf { it.isNotEmpty() }, read,
                    ),
                ) { latestChange(latestState.pop().pop()) }
                PaidFromScreen(
                    model = payModel(costs, "$title · ${CostModel.amount(amount)}", amount, existing, payToday(actions), sample = !actions.live),
                    onClose = onBack,
                    onSave = if (actions.live && tradeId != null) ({ date, values -> save(true, date, values) }) else null,
                    onOpen = if (actions.live && tradeId != null) ({ save(false, null, null) }) else null,
                )
            }

            is AppRoute.PaymentPay -> {
                val costs = data.costs ?: CostSummary.EMPTY
                val trade = costs.trades.firstOrNull { it.tradeId == route.tradeId }
                val payment = trade?.payments?.firstOrNull { it.id == route.paymentId }
                if (trade != null && payment != null) {
                    val amount = payment.paidCents(trade.awardCents)
                    fun save(paid: Boolean, date: String?, values: Map<String, Long>?) = actions.saveInvoice(
                        de.baupilot.data.InvoiceSave(
                            route.tradeId, de.baupilot.data.InvoiceTarget.Payment(payment.id), paid = paid, paidAt = date,
                            splits = values?.map { (id, cents) -> de.baupilot.data.PaymentSplit(id, cents) }?.takeIf { it.isNotEmpty() },
                        ),
                    ) { latestChange(latestState.pop()) }
                    PaidFromScreen(
                        model = payModel(costs, "${payment.title} · ${CostModel.amount(amount)}", amount, payment, payToday(actions)),
                        onClose = onBack,
                        onSave = if (actions.live) ({ date, values -> save(true, date, values) }) else null,
                        onOpen = if (actions.live) ({ save(false, null, null) }) else null,
                    )
                }
            }

            is AppRoute.FinalPrice -> {
                val below = state.path(tab).let { it.getOrNull(it.size - 2) }
                // After „Protokoll abschließen“ the sheet closes onto the sign-off's own target.
                val close = {
                    val signOff = (below as? AppRoute.SignOff)?.let { data.signOffs[it.inspectionId] }
                    latestChange(if (signOff != null) latestState.pop().go(signOff.finishTarget) else latestState.pop())
                }
                val trade = data.costs?.trades?.firstOrNull { it.tradeId == route.tradeId }
                Box(Modifier.fillMaxSize()) {
                    when (below) {
                        is AppRoute.SignOff -> data.signOffs[below.inspectionId]?.let { SignOffScreen(model = it, onBack = {}, onAction = {}) }
                        is AppRoute.TradePayments -> trade?.let { PaymentsScreen(it) }
                        else -> CostsScreen(data.costs ?: CostSummary.EMPTY, header, today = costsToday(actions))
                    }
                    if (trade != null) {
                        FinalPriceSheet(
                            model = FinalPriceModel.of(trade),
                            initial = if (actions.live) FinalPriceModel.of(trade).prefill else ScreenCopy.Costs.FINAL_SAMPLE,
                            onSave = if (actions.live) ({ text -> actions.setFinalPrice(route.tradeId, text) { close() } }) else null,
                            onLater = close,
                        )
                    }
                }
            }

            // docs/ux-review-3.md UX3-11: screen 76; the system back gesture closes it like the close button.
            is AppRoute.Photo -> {
                var index by rememberSaveable(route) { mutableIntStateOf(route.set.index.coerceIn(0, (route.set.files.size - 1).coerceAtLeast(0))) }
                de.baupilot.designsystem.components.PhotoViewer(
                    files = route.set.files.map { path -> path?.let { java.io.File(it) } },
                    index = index,
                    title = route.set.title,
                    sub = route.set.sub,
                    onIndexChange = { index = it },
                    onClose = onBack,
                )
            }

            AppRoute.NoProject -> EmptyStateScreen(
                onCreate = { onStateChange(state.open(AppRoute.ProjectNew)) },
                onSignOut = { actions.signOut { latestChange(latestState.logOut()) } },
            )

            AppRoute.Notifications -> NotificationsScreen(
                model = data.notifications,
                onBack = onBack,
                onAction = { action ->
                    when (action) {
                        is NotificationsAction.Open -> onStateChange(state.go(action.target))
                        is NotificationsAction.MarkRead -> actions.markNotificationRead(action.id)
                        NotificationsAction.MarkAll -> actions.markAllNotificationsRead()
                    }
                },
                live = actions.live,
            )
        }
        return
    }
    when (tab) {
        AppTab.Home -> HomeScreen(
            model = data.home,
            onAction = { action ->
                // SC-1: the import opens screen 74 itself (a pushed route), so it must not be overwritten here.
                if (action == HomeAction.ImportDocument) {
                    onImport(null, "plan")
                } else {
                    onStateChange(
                        when (action) {
                            HomeAction.OpenNotifications -> state.open(AppRoute.Notifications)
                            is HomeAction.OpenTrade -> state.open(AppRoute.Trade(action.id))
                            is HomeAction.OpenDocuments -> state.showDocuments(action.kind)
                            HomeAction.OpenSchedule -> state.go(NavigationTarget.Tab(AppTab.Schedule))
                            HomeAction.ImportDocument -> state
                        },
                    )
                }
            },
            // NV-10: the row switches to the Kosten tab and pushes nothing.
            onCosts = if (actions.costsShown) ({ onStateChange(state.select(AppTab.Costs)) }) else null,
            // FE-5: „Abschlag fällig“ only for roles that see the costs.
            important = data.important.filter { !it.payment || actions.costsShown },
            onImportant = { onStateChange(state.go(it)) },
            header = header,
            // docs/ux-review-2-erster-start.md ES-1–ES-3: a new real project, lead roles only (rule of OB-35a).
            firstSteps = data.firstSteps?.takeIf { actions.mayPlan || !actions.live },
            onFirstStep = if (actions.live) ({ index ->
                when (index) {
                    0 -> {
                        houseAnswers.value = HouseAnswers()
                        onStateChange(state.open(AppRoute.HouseQuestions))
                    }
                    1 -> onStateChange(data.firstSteps?.firmTarget?.let { state.open(AppRoute.TradeFirm(it)) } ?: state.go(NavigationTarget.Tab(AppTab.Schedule)))
                    2 -> onStateChange(state.open(AppRoute.Invite))
                    else -> onImport(null, "plan")
                }
            }) else null,
            onHideFirstSteps = if (actions.live) actions::hideFirstSteps else null,
        )

        AppTab.Schedule -> ScheduleScreen(
            model = data.schedule,
            onAction = { action ->
                when (action) {
                    is ScheduleAction.OpenTrade -> onStateChange(state.open(AppRoute.Trade(action.id)))
                    ScheduleAction.AddTrade -> onStateChange(state.open(AppRoute.TradeNew))
                }
            },
            // docs/gewerke-verwalten.md (GV-A1): the „+“ adds only in a real project; the demo stays as it is.
            canAdd = actions.live && data.realProject && lead,
            addLocked = if (lead) null else stringResource(R.string.root_trade_add_forbidden),
            // OB-35a/b: the card in a real project until the questions are applied or dismissed; lead roles only.
            onHouseQuestions = if (actions.live && data.realProject && data.houseQuestionsOpen && actions.mayPlan) {
                {
                    houseAnswers.value = HouseAnswers()
                    onStateChange(state.open(AppRoute.HouseQuestions))
                }
            } else {
                null
            },
            onHouseDismiss = actions::dismissHouseQuestions,
            // docs/ux-review-zeitplan.md ZP-1: „Liste | Balken“ for this session.
            bars = state.scheduleBars,
            onView = { bars -> onStateChange(state.copy(scheduleBars = bars)) },
            header = header,
        )

        // NV-9: Kosten as a tab root; its pages are pushed on the Kosten stack.
        AppTab.Costs -> CostsScreen(
            summary = data.costs ?: CostSummary.EMPTY,
            header = header,
            onBudget = { onStateChange(state.open(AppRoute.CostBudget)) },
            // docs/eigenleistung.md: an Eigenleistung opens its trade (screen 58); docs/abschlagszahlungen.md: an awarded
            // trade its installments (screen 61); the others „Endpreis eintragen“.
            onTrade = if (actions.live) ({ id -> onStateChange(state.open(costRoute(data, id))) }) else null,
            onExpense = if (actions.live) ({ id -> onStateChange(state.open(AppRoute.Expense(id))) }) else null,
            onAdd = { onStateChange(state.open(AppRoute.Expense())) },
            today = costsToday(actions),
        )

        AppTab.Inspections -> when (state.inspectionsView) {
            InspectionsView.Trades -> InspectionsScreen(
                model = data.inspections,
                modifier = Modifier.testTag("screen.inspections"),
                onAction = { action ->
                    onStateChange(
                        when (action) {
                            is InspectionsAction.SelectView -> state.selectInspectionsView(action.view)
                            is InspectionsAction.Open -> state.open(action.route)
                        },
                    )
                },
                onTemplates = { onStateChange(state.open(AppRoute.Templates)) },
                header = header,
            )

            InspectionsView.Defects -> {
              // MA-22c / FE-6: „Als behoben markieren“ asks first in screen 73 (live only; the demo's buttons stay placeholders).
              DefectsScreen(
                model = data.defectsBoard,
                modifier = Modifier.testTag("screen.inspections"),
                onAction = { action ->
                    when (action) {
                        is DefectsAction.SelectView -> onStateChange(state.selectInspectionsView(action.view))
                        is DefectsAction.Remind -> actions.remindDefect(action.defectId, openMail)
                        is DefectsAction.Resolve -> if (actions.live) onStateChange(state.open(AppRoute.ResolveDefect(action.defectId)))
                    }
                },
                onNavigate = { onStateChange(state.open(it)) },
                header = header,
              )
            }
        }

        AppTab.Documents -> DocumentsScreen(
            model = if (actions.showsCosts) data.documents.withInvoiceStatus(data.costs) else data.documents,
            kind = state.documentsKind,
            // docs/rechnungen.md (RE-A7): the demo invoice opens „Rechnung prüfen“ only in the running app (M8 D24 placeholders).
            onOpen = { if (actions.live || it !is AppRoute.Invoice) onStateChange(state.open(it)) },
            onImport = { kind -> onImport(null, kind ?: "plan") },
            searchable = actions.live,
            onByTrade = { onStateChange(state.open(AppRoute.DocumentsByTrade)) },
            header = header,
        )
    }
}

/** „Nach Gewerk“: every trade by phase with its documents, then the documents without a trade. */
@Composable
private fun documentsByTrade(data: AppData): List<TradeDocuments> {
    val byTrade = data.documents.rows.groupBy { row -> data.documentDetails[row.id]?.tradeId?.takeIf { it in data.tradeNames } }
    val kindNames = DOCUMENT_KIND_NAMES.associate { (kind, name) -> kind to stringResource(name) }
    fun documents(tradeId: String?) = byTrade[tradeId].orEmpty().map { row ->
        val kind = kindNames.entries.firstOrNull { it.key == row.kind }?.value
        TradeDocuments.Document(row.title, listOfNotNull(kind, row.amount ?: row.meta).joinToString(" · "), row.target)
    }
    val loose = documents(null)
    return data.tradeOrder.map { TradeDocuments(data.tradeNames[it] ?: it, AppRoute.Trade(it), documents(it)) } +
        if (loose.isEmpty()) emptyList() else listOf(TradeDocuments(stringResource(R.string.shell_ohne_gewerk), null, loose))
}

@Composable
private fun PushedPlaceholder(title: String, tag: String, onBack: () -> Unit) {
    PlaceholderScreen(
        title = title,
        presentation = PlaceholderPresentation.Pushed(onBack = onBack),
        modifier = Modifier.testTag(tag),
    )
}

@Composable
private fun InspectionPlaceholder(data: AppData, tradeId: String, onBack: () -> Unit) {
    val title = data.inspections.rows.firstOrNull { it.tradeId == tradeId }?.name ?: tradeId
    PushedPlaceholder(title, "screen.inspection.$tradeId", onBack)
}

/** The route of a Kosten trade row: Eigenleistung → its trade, awarded → „Abschläge“, else „Endpreis eintragen“. */
/** docs/finanzierung.md (FI-D5): the running app counts from today, snapshots from the prototype's day. */
private fun costsToday(actions: AppActions): java.time.LocalDate =
    if (actions.live) java.time.LocalDate.now() else ScreenCopy.Costs.SAMPLE_TODAY

/** docs/rechnungen.md: screen 72 counts from today; the snapshots from the prototype's day (26.12.2026). */
private fun payToday(actions: AppActions): java.time.LocalDate =
    if (actions.live) java.time.LocalDate.now() else ScreenCopy.Costs.PAY_SAMPLE_TODAY

/** A final invoice [cents] minus what the trade's other paid installments already paid, never below 0. */
private fun finalRest(trade: de.baupilot.data.TradeCost, documentId: String, cents: Long): Long =
    (cents - de.baupilot.data.InvoiceModel.paidBefore(trade, documentId, de.baupilot.data.InvoiceTarget.Final).sumOf { it.paidCents(trade.awardCents) })
        .coerceAtLeast(0)

/**
 * Screen 72 for [existing] (or a new payment) of [amount]: the Geldquellen with what is left without this payment, its
 * saved split or the prefill (RE-D11). [sample]: the prototype's state, changed by hand to 50/50.
 */
private fun payModel(
    costs: CostSummary,
    subtitle: String,
    amount: Long,
    existing: de.baupilot.data.PaymentRecord?,
    today: java.time.LocalDate,
    sample: Boolean = false,
): de.baupilot.screens.costs.PayModel {
    val own = costs.paidPayments.firstOrNull { it.payment.id == existing?.id }
    val others = costs.paidPayments.filter { it.payment.id != existing?.id }
    val paidCents = costs.paidCents - (own?.cents ?: 0)
    val funding = CostModel.funding(costs.sources, paidCents, costs.forecastCents, today, others)
    val unsplit = paidCents - others.filter { it.splits.isNotEmpty() }.sumOf { it.cents }
    val rows = de.baupilot.data.InvoiceModel.splitSources(costs.sources, funding, others, unsplit)
    val saved = existing?.splits?.filter { it.cents > 0 }?.takeIf { it.isNotEmpty() }?.associate { it.fundingId to it.cents }
    val prefillRows = if (sample) rows.map { if (it.source.isLoan) it else it.copy(leftCents = minOf(it.leftCents, amount / 2)) } else rows
    return de.baupilot.screens.costs.PayModel(
        subtitle, amount, rows, saved ?: de.baupilot.data.InvoiceModel.prefill(prefillRows, amount),
        existing?.paidAt?.let(CostModel::date) ?: CostModel.date(today.toString()), existing?.paid == true,
    )
}

/** docs/rechnungen.md „Rechnung prüfen“ (screen 71) of the invoice [route]. */
@Composable
private fun InvoiceRoute(
    route: AppRoute.Invoice,
    data: AppData,
    state: AppNavigationState,
    onStateChange: (AppNavigationState) -> Unit,
    actions: AppActions,
    onBack: () -> Unit,
) {
    val details = data.documentDetails[route.documentId] ?: return
    val tradeId = details.tradeId
    val trade = data.costs?.trades?.firstOrNull { it.tradeId == tradeId }
    val title = data.documents.rows.firstOrNull { it.id == route.documentId }?.title ?: route.documentId
    val amount = CostModel.cents(details.amount)
    // RE-D10: the firm is only known right after the import; the snapshot shows the demo invoice as read from its PDF.
    val read = if (actions.live) actions.readInvoice(route.documentId)
    else de.baupilot.data.DocumentSuggestion(ScreenCopy.Costs.INVOICE_SAMPLE_FIRM, amount?.let { java.math.BigDecimal.valueOf(it, 2) })
    val model = de.baupilot.screens.costs.InvoiceScreenModel(
        route.documentId, title,
        listOfNotNull(tradeId?.let { data.tradeNames[it] ?: it }, trade?.offerFirm ?: read?.firm).joinToString(" · "),
        trade, amount, read, route.documentId in data.finalInvoices,
    )
    de.baupilot.screens.costs.InvoiceCheckScreen(
        model = model,
        onClose = onBack,
        onPaid = if (tradeId != null) ({ target, cents -> onStateChange(state.open(AppRoute.InvoicePay(route.documentId, target, cents))) }) else null,
        onSave = if (actions.live && tradeId != null) {
            { target, cents ->
                actions.saveInvoice(
                    de.baupilot.data.InvoiceSave(
                        tradeId, target, route.documentId, cents, title, trade?.let { finalRest(it, route.documentId, cents) }, read = read,
                    ),
                ) { onBack() }
            }
        } else {
            null
        },
    )
}

private fun costRoute(data: AppData, tradeId: String): AppRoute {
    val trade = data.costs?.trades?.firstOrNull { it.tradeId == tradeId }
    return when {
        tradeId in data.selfTrades -> AppRoute.Trade(tradeId)
        trade?.offerAwarded == true -> AppRoute.TradePayments(tradeId)
        else -> AppRoute.FinalPrice(tradeId)
    }
}

/** docs/eigenleistung.md: screen 58 with its routes (menu, „Material hinzufügen“, an expense). */
@Composable
private fun SelfTradeView(
    model: SelfTradeModel,
    data: AppData,
    state: AppNavigationState,
    onStateChange: (AppNavigationState) -> Unit,
    actions: AppActions,
    onBack: () -> Unit,
    lead: Boolean,
    onAttach: () -> Unit,
) {
    SelfTradeScreen(
        model = model,
        onBack = onBack,
        onMore = { onStateChange(state.open(AppRoute.TradeMenu(model.tradeId))) },
        showMore = lead,
        onAttach = onAttach,
        onAdd = { onStateChange(state.open(AppRoute.Expense(tradeId = model.tradeId))) },
        onExpense = if (actions.live) ({ id -> onStateChange(state.open(AppRoute.Expense(id))) }) else null,
    )
}
