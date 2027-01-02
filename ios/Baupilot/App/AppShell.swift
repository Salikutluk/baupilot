import SwiftUI

/// Five navigation stacks, one per tab, with the tab bar drawn over them while the selected stack is at its root;
/// the Profil page sheet and „Bauvorhaben wechseln“ over them (docs/ux-review-2-navigation.md).
struct AppShell: View {
    @Binding var navigation: AppNavigation
    let data: AppData
    @State private var profileToggles: [String: Bool]
    @State private var documentsFilter: Int
    @Environment(\.appActions) private var actions
    /// docs/ux-review-2-erster-start.md ES-6: set only in the example mode.
    @Environment(\.exampleMode) private var exampleMode
    /// The gallery states of docs/ux-review-2-erster-start.md (snapshots only).
    @Environment(\.shellStates) private var shellStates
    @Environment(\.scenePhase) private var scenePhase
    /// M9 S3: the number of unsent captures while the sign-out asks whether to discard them.
    @State private var unsent: Int?
    /// M10 S1: the live content of the project screens, loaded when one opens.
    @State private var projectsLive = M10ProjectsLive()
    /// docs/ux-review-3.md UX3-2: „Bericht für welches Gewerk?“ over „Behobene Mängel“.
    @State private var choosingReport = false
    /// docs/ux-review-3.md UX3-11: screen 76 over everything while shown.
    @State private var viewingPhotos: PhotoViewerContent?
    /// docs/gewerk-erledigt.md: what „Plan anpassen“ asks about while it shows.
    @State private var replan: PlanStep.Replan?
    /// M10 N5: the template text chosen in „Vorlagen“ for the next new defect.
    @State private var templateText: String?
    /// MA-16b: the strokes and target of the sign-off under „Protokoll prüfen“.
    @State private var reviewStrokes: (SignatureStrokes, SignatureStrokes, NavigationTarget)?
    /// MA-22a: the choices of „Vorlage einfügen“ for the open defect form.
    @State private var defectTemplates: [(String, String)] = []
    /// MA-22c: the defect of „Mangel als behoben markieren?“.
    @State private var resolving: String?
    @State private var resolvePhoto: Data?
    /// The photos taken for the open defect form (their files, for the thumbnails).
    @State private var draftFiles: [URL] = []
    /// docs/eigene-pruefpunkte.md: the own point whose „Mangel“ opened the defect form (title and text).
    @State private var ownPointDefect: (title: String, text: String)?
    /// M10 A-P3: the Darstellung choice is showing.
    @State private var choosingAppearance = false
    /// M10 A-P2: the password alert is showing, with its two fields.
    @State private var changingPassword = false
    @State private var oldPassword = ""
    @State private var newPassword = ""
    /// M10 „Vorlage anlegen“: the alert with title and text.
    @State private var addingTemplate = false
    @State private var templateTitle = ""
    @State private var templateBody = ""
    /// M10 „Konto löschen“: the system confirmation is showing.
    @State private var deletingAccount = false
    /// docs/gewerke-verwalten.md: the trade „Gewerk löschen“ asks about (GV-I2), and the suggestions of screen 63.
    @State private var deletingTrade: String?
    @State private var tradeSuggestions: [String]?
    /// The document being filed („Zuordnen“).
    @State private var filing: DocumentDraft?
    /// docs/kosten-endpreis.md: Kosten is shown, the trade of „Endpreis eintragen“, the expense being edited (`nil`: a
    /// new one) and where a finished sign-off goes once the final price sheet closes (KO-A6).
    @State private var showsCosts = false
    @State private var costTrade: String?
    @State private var costExpense: String?
    /// docs/eigenleistung.md: the trade a new expense starts with („Material hinzufügen“).
    @State private var costExpenseTrade: String?
    /// docs/abschlagszahlungen.md: the installment „Abschlag“ edits (`nil`: a new one).
    @State private var costPayment: String?
    /// docs/finanzierung.md: the Geldquelle open in screen 64 (`nil`: a new one).
    @State private var costFunding: String?
    /// docs/rechnungen.md: the invoice of screen 71, what the PDF said, and its draft once „Als bezahlt markieren“
    /// opens 72 (`nil`: 72 came from „Bezahlt aus“ of screen 62).
    @State private var costInvoice: String?
    @State private var invoiceRead: [String: DocumentSuggestion] = [:]
    @State private var invoicePayDraft: InvoiceDraft?
    @State private var finishTarget: NavigationTarget?
    /// docs/ux-review-feedback.md FB-17: the sync status of a real project with a backend; `nil` otherwise.
    @State private var syncStatus: SyncStatus?
    /// docs/willkommen-und-bestaetigung.md WB-3: whether the address is confirmed; `nil` unknown or not asked.
    @State private var emailVerified: Bool?
    /// docs/ux-review-rollen.md RO-24a: the signed-in role, only in a real project of the running app.
    @State private var role: Role?
    /// MA-23a: screen 70 „E-Mail-Vorschau“ before a firm e-mail is written.
    @State private var mailPreview: MailPreview?

    init(navigation: Binding<AppNavigation>, data: AppData) {
        _navigation = navigation
        self.data = data
        _profileToggles = State(initialValue: ProfileScreen.initialToggles(for: data.profile))
        _documentsFilter = State(initialValue: data.documents.initialFilter)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            ProfilePresenter(showsProfile: navigation.showsProfile) {
                ZStack(alignment: .bottom) {
                    ZStack {
                        ForEach(AppTab.allCases, id: \.self) { tab in
                            stack(for: tab)
                                .opacity(tab == navigation.selectedTab ? 1 : 0)
                                .allowsHitTesting(tab == navigation.selectedTab)
                                .hiddenUnless(tab == navigation.selectedTab)
                                .accessibilityHidden(tab != navigation.selectedTab)
                        }
                    }
                    if navigation.showsTabBar {
                        TabBar(
                            tabs: TabBar.Tab.allCases.filter { $0 != .costs || costsTab },
                            selected: Self.barTab(navigation.selectedTab), border: tabBarBorder,
                            badges: TodayImportant.badgeText(data.inspectionsBadge).map {
                                [.inspections: ($0, TodayImportant.badgeLabel(data.inspectionsBadge))]
                            } ?? [:],
                            onSelect: { navigation.select(Self.appTab($0)) })
                    }
                }
            } sheet: {
                profileStack
            }
            if navigation.showsProjects {
                projectsSheet
            }
            if let id = resolving {
                // FE-6/FE-7: the photo is held here until „Als behoben markieren“; cancel or × drops it.
                ResolveDefectSheet(
                    title: data.defectsBoard.cards.first { $0.id == id }?.title ?? "", now: data.now, photo: resolvePhoto,
                    onAddPhoto: { Task { if let jpeg = await actions.takeResolutionPhoto() { resolvePhoto = jpeg } } },
                    onRemovePhoto: { resolvePhoto = nil },
                    onOpenPhoto: {
                        guard let photo = resolvePhoto, let card = data.defectsBoard.cards.first(where: { $0.id == id }) else { return }
                        viewingPhotos = PhotoRequest(
                            photos: [.data(photo)], index: 0, title: card.title, kind: .resolution, tradeName: card.trade
                        ).content(tradeNames: data.tradeNames)
                    },
                    onConfirm: { day in
                        let photo = resolvePhoto
                        resolving = nil
                        resolvePhoto = nil
                        run { await $0.resolveDefect(id, on: day, photo: photo) }
                    },
                    onCancel: {
                        resolving = nil
                        resolvePhoto = nil
                    })
            }
            if let preview = mailPreview {
                MailPreviewSheet(
                    preview: preview,
                    onSend: {
                        mailPreview = nil
                        run { await $0.sendMail(preview) }
                    },
                    onCancel: { mailPreview = nil })
            }
        }
        .environment(\.tabHeader, TabHeaderContext(
            project: data.home.projectLabel, name: data.profile.name, initials: data.profile.initials,
            onProject: { navigation.openProjects() }, onAvatar: { navigation.openProfile() }))
        // docs/ux-review-3.md UX3-11: every photo tile opens screen 76.
        .environment(\.showPhotos, { [tradeNames = data.tradeNames] request in viewingPhotos = request.content(tradeNames: tradeNames) })
        .fullScreenCover(item: $viewingPhotos) { content in
            PhotoViewer(content: content, onClose: { viewingPhotos = nil })
        }
        .ignoresSafeArea()
        .task(id: data.realProject) {
            showsCosts = await actions.showsCosts()
            role = actions.live && data.realProject ? await actions.knownRole() : nil
        }
        // FB-17: read once a second while shown (one store count); the demo and the snapshots never ask.
        .task(id: data.realProject) {
            guard actions.live, data.realProject else {
                syncStatus = nil
                return
            }
            while !Task.isCancelled {
                syncStatus = await actions.syncStatus()
                try? await Task.sleep(for: .seconds(1))
            }
        }
        // WB-3: read when the shell appears (start, after a login) and on every return to the app; offline unknown.
        .task(id: "\(data.realProject)|\(scenePhase == .active)") {
            guard actions.live, data.realProject, scenePhase == .active else { return }
            emailVerified = await actions.emailVerified()
        }
        .onChange(of: navigation) { _, new in
            actions.navigationChanged(new)
            if !new.currentPath.contains(.newDefect) { draftFiles = [] }
        }
        .alert(
            AppShellRouting.unsentTitle,
            isPresented: Binding(get: { unsent != nil }, set: { if !$0 { unsent = nil } })
        ) {
            Button(AppShellRouting.unsentConfirm, role: .destructive) { signOut() }
                .accessibilityIdentifier("signout.discard")
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text(AppShellRouting.unsent(unsent ?? 0))
        }
        .confirmationDialog(String(localized: "Bericht für welches Gewerk?"), isPresented: $choosingReport, titleVisibility: .visible) {
            ForEach(projectsLive.reportTrades, id: \.self) { tradeId in
                Button(data.tradeNames[tradeId] ?? tradeId) { navigation.open(.pdf(source: .resolvedReport, id: tradeId)) }
            }
            Button("Abbrechen", role: .cancel) {}
        }
        .confirmationDialog(ScreenCopy.Profil.appearance, isPresented: $choosingAppearance, titleVisibility: .visible) {
            ForEach(ScreenCopy.Profil.appearances, id: \.1) { label, value in
                Button(label) { run { await $0.setAppearance(value) } }
            }
            Button("Abbrechen", role: .cancel) {}
        }
        .alert("Passwort ändern", isPresented: $changingPassword) {
            SecureField("Aktuelles Passwort", text: $oldPassword)
            SecureField("Neues Passwort", text: $newPassword)
            Button("Ändern") {
                let old = oldPassword, new = newPassword
                oldPassword = ""
                newPassword = ""
                run { await $0.changePassword(old: old, new: new) }
            }
            Button("Abbrechen", role: .cancel) {
                oldPassword = ""
                newPassword = ""
            }
        } message: {
            Text("Das neue Passwort braucht mindestens 8 Zeichen.")
        }
        .alert("Vorlage anlegen", isPresented: $addingTemplate) {
            TextField("Titel", text: $templateTitle)
            TextField("Mängeltext", text: $templateBody)
            Button("Sichern") {
                let title = templateTitle, text = templateBody
                templateTitle = ""
                templateBody = ""
                Task { if await actions.addTemplate(title: title, text: text) { await loadProjectsLive(.vorlagen) } }
            }
            Button("Abbrechen", role: .cancel) {
                templateTitle = ""
                templateBody = ""
            }
        }
        .sheet(item: $filing) { draft in
            DocumentDetailsSheet(
                draft: draft, trades: data.tradeOrder.map { (id: $0, name: data.tradeNames[$0] ?? $0) },
                read: { [actions] in await actions.readDocument(draft.id) },
                onCancel: { filing = nil },
                onSave: { saved in
                    filing = nil
                    // docs/rechnungen.md: a filed invoice of a trade goes on to „Rechnung prüfen“.
                    let checks = showsCosts && saved.details.kind == DocumentKind.invoice.rawValue && saved.details.tradeId != nil
                    let actions = actions
                    let navigation = $navigation
                    Task {
                        await actions.saveDocumentDetails(saved.id, saved.details)
                        if checks { navigation.wrappedValue.open(.invoice(documentId: saved.id)) }
                    }
                },
                priceLocked: craftsman)
        }
        .alert("Konto löschen?", isPresented: $deletingAccount) {
            Button("Konto löschen", role: .destructive) {
                let navigation = $navigation
                let actions = actions
                Task { if await actions.deleteAccount() { navigation.wrappedValue.logOut() } }
            }
            .accessibilityIdentifier("konto.delete.confirm")
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Beim Löschen gehen Ihr Konto und alle Bauvorhaben, die nur Sie verwalten, verloren.")
        }
        .alert(
            TradeNewCopy.deleteTitle,
            isPresented: Binding(get: { deletingTrade != nil }, set: { if !$0 { deletingTrade = nil } })
        ) {
            Button(TradeNewCopy.deleteConfirm, role: .destructive) {
                guard let tradeId = deletingTrade else { return }
                let navigation = $navigation
                let actions = actions
                Task {
                    // The menu sits above the Gewerk; both leave once the trade is gone.
                    if await actions.deleteTrade(tradeId) {
                        navigation.wrappedValue.pop()
                        navigation.wrappedValue.pop()
                    }
                }
            }
            .accessibilityIdentifier("trade.delete.confirm")
            Button(TradeNewCopy.cancel, role: .cancel) {}
        } message: {
            Text(TradeNewCopy.deleteMessage(deletingTrade.flatMap { data.tradeNames[$0] ?? data.selfTrades[$0]?.name } ?? ""))
        }
    }

    /// The open-defects view draws the tab bar's top border in its own token (IosAbnMaengel.dc.html:56).
    private var tabBarBorder: ColorToken {
        navigation.selectedTab == .inspections && navigation.inspectionsView == .defects && navigation.showsTabBar
            ? Tokens.border.abnMaengel : Tokens.border.core
    }

    private func stack(for tab: AppTab) -> some View {
        NavigationStack(path: pathBinding(for: tab)) {
            root(for: tab)
                .modifier(SyncBannerSlot(
                    status: shellStates?.sync ?? syncStatus, onRetry: { run { await $0.retrySync() } },
                    onCreate: exampleMode?.onCreate,
                    onResend: tab == .home && showsEmailReminder ? { run { await $0.resendVerification() } } : nil))
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: AppRoute.self) { route in
                    destination(route, from: tab)
                        .toolbar(.hidden, for: .navigationBar)
                }
        }
    }

    /// NV-8/NV-8a: the Profil sheet with its own stack; its pages push inside the sheet.
    private var profileStack: some View {
        NavigationStack(path: Binding(get: { navigation.profilePath }, set: { navigation.setProfilePath($0) })) {
            ProfileScreen(
                model: profileModel, toggles: $profileToggles, onAction: handle, onM10: openM10,
                // FB-17a: as fresh as the last drawing of the Profil.
                syncLine: syncStatus.map { SyncText.lastSync($0.lastSyncAt, now: Date()) },
                onDone: { navigation.closeProfile() })
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: AppRoute.self) { route in
                destination(route, from: nil)
                    .toolbar(.hidden, for: .navigationBar)
            }
        }
    }

    /// NV-7: „Bauvorhaben wechseln“ over the current screen; a project switches, „Neues Bauvorhaben anlegen“ opens
    /// screen 35 on the current stack.
    private var projectsSheet: some View {
        M10ScreenView(screen: .projektWechseln, live: actions.live ? liveContent : nil) { action in
            switch action {
            case let .open(target):
                navigation.showsProjects = false
                navigation.open(.m10(target))
            case let .switchProject(id):
                Task { if await actions.switchProject(id) { navigation.logIn() } }
            default:
                navigation.showsProjects = false
            }
        }
        .task { if actions.live { await loadProjectsLive(.projektWechseln) } }
    }

    /// NV-2: the Kosten tab where the costs show (`showsCosts`); without live actions (snapshots, gallery) like the design.
    private var costsTab: Bool { !actions.live || showsCosts }

    /// docs/ux-review-2-erster-start.md ES-3: real projects created on this device, lead roles (like OB-35a) only.
    private var firstSteps: FirstSteps? {
        shellStates?.firstSteps ?? (actions.live && data.realProject && showsCosts ? data.firstSteps : nil)
    }

    /// ES-2: the targets of the four steps (done steps open the same).
    private func openFirstStep(_ index: Int) {
        switch index {
        case 0: openM10(.hausFragen)
        case 1:
            // „Firma hinzufügen“ of the first open trade (phase order) that is neither Eigenleistung nor has a firm.
            let firms = data.firstSteps?.firmTrades ?? []
            if let tradeId = data.tradeOrder.first(where: {
                !data.doneTrades.contains($0) && data.selfTrades[$0] == nil && !firms.contains($0)
            }) {
                navigation.open(.trade(id: tradeId))
                navigation.open(.m10(.firmaHinzufuegen))
            } else {
                navigation.select(.schedule)
            }
        case 2: openM10(.mitgliedEinladen)
        default: importDocument(tradeId: nil, kind: DocumentKind.plan.rawValue)
        }
    }

    /// FE-5: „Abschlag fällig“ only for roles that see costs.
    private var important: [ImportantItem] { costsTab ? data.importantWithCosts : data.important }

    private func pathBinding(for tab: AppTab) -> Binding<[AppRoute]> {
        Binding(
            get: { navigation.path(for: tab) },
            set: { navigation.setPath($0, for: tab) })
    }

    @ViewBuilder
    private func root(for tab: AppTab) -> some View {
        switch tab {
        case .home:
            HomeScreen(
                model: data.home, onAction: handle,
                costsLabel: costsTab ? CostCopy.paidLabel(data.costs.paidCents) : nil,
                important: important.map(\.text),
                onImportant: { index in
                    guard let item = important[safe: index] else { return }
                    // FE-5: the Abschläge need the shell's trade.
                    if case let .payments(id) = item.target { handle(CostAction.trade(id)) } else { navigation.go(item.target) }
                },
                firstSteps: firstSteps, onFirstStep: openFirstStep, onHideFirstSteps: { run { await $0.hideFirstSteps() } })
        case .schedule:
            ScheduleScreen(
                model: data.schedule, onAction: handle, canAdd: actions.live && data.realProject, locked: craftsman,
                // OB-35a/b: like the costs, Bauherr and Architekt (or an unknown role) only.
                // ES-4: not while „Erste Schritte“ show (step 1 takes its role).
                showsHausCard: actions.live && data.realProject && data.showsHausCard && showsCosts && firstSteps == nil,
                showsBars: navigation.scheduleBars)
        case .costs:
            CostsScreen(summary: data.costs, onAction: handle)
        case .documents:
            DocumentsScreen(model: documentsModel, filter: $documentsFilter, onAction: handle, live: actions.live, onM10: openM10)
        case .inspections:
            inspectionsRoot
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("screen.\(tab.rawValue)")
        }
    }

    /// Only the visible view is composed, so the hidden one never reaches the accessibility tree.
    @ViewBuilder
    private var inspectionsRoot: some View {
        switch navigation.inspectionsView {
        case .trades:
            InspectionsScreen(model: data.inspections, onAction: handle, onM10: openM10)
        case .defects:
            DefectsScreen(model: data.defectsBoard, onAction: handle, live: actions.live, onM10: openM10)
        }
    }

    @ViewBuilder
    private func destination(_ route: AppRoute, from tab: AppTab?) -> some View {
        let backLabel = backLabel(for: route, from: tab)
        let onBack = { navigation.pop() }
        let fallback = PlaceholderScreen.Presentation.pushed(backLabel: backLabel, onBack: onBack)
        switch route {
        case .notifications:
            NotificationsScreen(
                model: data.notifications, backLabel: backLabel, onBack: onBack, onAction: handle, live: actions.live)
        case let .trade(id):
            if let model = data.selfTrades[id] {
                selfTrade(model, backLabel: backLabel)
            } else if let model = data.trades[id] {
                GewerkScreen(model: model, backLabel: backLabel, onBack: onBack, onAction: handle, onM10: openM10, showsMore: !craftsman)
            } else {
                PlaceholderScreen(title: data.routeTitles.title(route), presentation: fallback)
                    .accessibilityIdentifier("screen.trade.\(id)")
            }
        case let .compare(tradeId):
            if let model = data.comparisons[tradeId] {
                CompareScreen(model: model, backLabel: backLabel, onBack: onBack, onAction: handle, live: actions.live)
            } else {
                PlaceholderScreen(title: data.routeTitles.title(route), presentation: fallback)
                    .accessibilityIdentifier("screen.compare.\(tradeId)")
            }
        case let .document(id):
            if let model = data.viewers[id] {
                DocViewerScreen(
                    model: model, backLabel: backLabel, onBack: onBack, onAction: { handle($0, documentId: id) },
                    live: actions.live, trades: tradeChoices, kinds: kindChoices)
            } else {
                PlaceholderScreen(title: data.routeTitles.title(route), presentation: fallback)
                    .accessibilityIdentifier("screen.document.\(id)")
            }
        case let .inspection(tradeId):
            inspectionDestination(tradeId, route: route, backLabel: backLabel, onBack: onBack, fallback: fallback)
        case let .inspectionStep(tradeId, elementId, step):
            if let model = data.inspectionSteps[route] {
                InspectionStepScreen(
                    model: model, backLabel: backLabel, onBack: onBack,
                    onAction: { action in
                        // M9 F4: "In Ordnung" moves on to the next open step, after the last back to the elements.
                        // MS-6: with its measured values in the same capture.
                        if case .record(status: .ok, values: let values) = action {
                            passStep(route: route, next: model.nextOpen, values: values)
                        } else {
                            perform(AppShellRouting.effect(action), route: route)
                        }
                    })
            } else {
                PlaceholderScreen(title: data.routeTitles.title(route), presentation: fallback)
                    .accessibilityIdentifier("screen.inspection.\(tradeId).\(elementId).step.\(step)")
            }
        case .newDefect:
            DefectFormScreen(model: templatedDefectForm, templates: actions.live ? defectTemplates : nil, onAction: handle)
                .task {
                    let model = templatedDefectForm
                    defectTemplates = await actions.defectTemplates(
                        tradeId: model.tradeId, tradeName: data.tradeNames[model.tradeId] ?? model.tradeId)
                }
        case let .ownPoint(tradeId, pointId):
            let model = ownPointModel(tradeId: tradeId, pointId: pointId)
            OwnPointScreen(
                model: model, onBack: onBack, onAction: { handle($0, model: model) },
                takePhoto: { [actions] in await actions.takeDraftPhoto(ownPoint: true) })
            // Saved (after „Mangel“), the point's photos come from the store: the screen starts over without its drafts.
            .id("\(pointId).\(model.saved).\(model.photoFiles.count)")
        case let .signOffReview(inspectionId):
            if let model = data.signOffs[inspectionId] {
                ProtocolReviewScreen(
                    model: ProtocolReviewModel(
                        signOff: model, tradeName: data.tradeNames[inspectionId] ?? inspectionId,
                        today: DateEntry.day(removable: false).text(data.now),
                        owner: reviewStrokes.map { !$0.0.isEmpty } ?? false,
                        craftsman: reviewStrokes.map { !$0.1.isEmpty } ?? false),
                    backLabel: backLabel, onBack: onBack, onFinish: { finishReview(inspectionId: inspectionId) })
            } else {
                PlaceholderScreen(title: data.routeTitles.title(route), presentation: fallback)
            }
        case let .signOff(inspectionId):
            if let model = data.signOffs[inspectionId] {
                SignOffScreen(
                    model: model, backLabel: backLabel, onBack: onBack,
                    onAction: { handle($0, inspectionId: inspectionId) })
            } else {
                PlaceholderScreen(title: data.routeTitles.title(route), presentation: fallback)
                    .accessibilityIdentifier("screen.inspection.\(inspectionId).sign")
            }
        case let .inspectionCheck(tradeId, check):
            if let model = data.measureChecks[route] {
                RohbauMasseScreen(
                    model: model, backLabel: backLabel, onBack: onBack,
                    onAction: { perform(AppShellRouting.effect($0), route: route) })
            } else if let model = data.roomChecks[route] {
                ElRaumScreen(
                    model: model, backLabel: backLabel, onBack: onBack,
                    onAction: { perform(AppShellRouting.effect($0), route: route) })
            } else if let model = data.panelChecks[route] {
                ElVerteilerScreen(
                    model: model, backLabel: backLabel, onBack: onBack,
                    onAction: { perform(AppShellRouting.effect($0), route: route) })
            } else if let model = data.smokeChecks[route] {
                ElRauchmelderScreen(
                    model: model, backLabel: backLabel, onBack: onBack,
                    onAction: { perform(AppShellRouting.effect($0), route: route) })
            } else if let model = data.pressureChecks[route] {
                SanDruckScreen(
                    model: model, backLabel: backLabel, onBack: onBack,
                    onAction: { perform(AppShellRouting.effect($0), route: route) })
            } else if let model = data.flatnessChecks[route] {
                EsEbenheitScreen(
                    model: model, backLabel: backLabel, onBack: onBack,
                    onAction: { perform(AppShellRouting.effect($0), route: route) })
            } else if let model = data.readinessChecks[route] {
                EsBelegreifeScreen(model: model, backLabel: backLabel, onBack: onBack)
            } else {
                PlaceholderScreen(title: data.routeTitles.title(route), presentation: fallback)
                    .accessibilityIdentifier("screen.inspection.\(tradeId).\(check)")
            }
        case let .inspectionRoom(tradeId, roomId):
            if let model = data.roomChecks[route] {
                ElRaumScreen(
                    model: model, backLabel: backLabel, onBack: onBack,
                    onAction: { perform(AppShellRouting.effect($0), route: route) })
            } else if let model = data.objectChecks[route] {
                SanBadScreen(
                    model: model, backLabel: backLabel, onBack: onBack,
                    onAction: { perform(AppShellRouting.effect($0), route: route) })
            } else if let model = data.tileChecks[route] {
                FlBadScreen(
                    model: model, backLabel: backLabel, onBack: onBack,
                    onAction: { perform(AppShellRouting.effect($0), route: route) })
            } else if let model = data.paintChecks[route] {
                MaRaumScreen(
                    model: model, backLabel: backLabel, onBack: onBack,
                    onAction: { perform(AppShellRouting.effect($0), route: route) })
            } else {
                PlaceholderScreen(title: data.routeTitles.title(route), presentation: fallback)
                    .accessibilityIdentifier("screen.inspection.\(tradeId).room.\(roomId)")
            }
        case let .invoice(id):
            if let live = invoiceLive(id) {
                InvoiceScreen(live: live, onAction: { action in
                    costInvoice = id
                    handle(action)
                })
                // The read PDF and the trade (the filed details load a moment after „Zuordnen“) reset the draft.
                .id("\(invoiceRead[id] != nil)-\(live.trade?.tradeId ?? "")")
                .task(id: id) { if let read = await actions.readDocument(id) { invoiceRead[id] = read } }
            } else {
                PlaceholderScreen(title: data.routeTitles.title(route), presentation: fallback)
                    .accessibilityIdentifier("screen.invoice.\(id)")
            }
        case let .m10(screen):
            m10Destination(screen, backLabel: backLabel)
        case let .pdf(source, id):
            let title = data.routeTitles.title(route)
            PdfScreen(
                route: route, title: title, backLabel: backLabel, onBack: onBack,
                load: { [actions] in await actions.pdfFile(source, id) },
                onShare: { run { await $0.sharePdf(source, id, title: title) } },
                filing: source == .document ? data.documentDetails[id].map { details in
                    (text: filingText(details), action: { filing = DocumentDraft(id: id, details: details) })
                } : nil,
                // docs/ux-review-2-scannen.md SC-5: a receipt of an expense belongs to no installment.
                checkInvoice: source == .document && showsCosts && data.documentDetails[id]?.kind == DocumentKind.invoice.rawValue
                    && !data.costs.expenses.contains { $0.documentId == id }
                    ? { navigation.open(.invoice(documentId: id)) } : nil)
        case let .inspectionCheckItem(tradeId, check, item):
            if let model = data.slopeChecks[route] {
                SanGefaelleScreen(
                    model: model, backLabel: backLabel, onBack: onBack,
                    onAction: { perform(AppShellRouting.effect($0), route: route) })
            } else {
                PlaceholderScreen(title: data.routeTitles.title(route), presentation: fallback)
                    .accessibilityIdentifier("screen.inspection.\(tradeId).\(check).\(item)")
            }
        }
    }

    /// The lookup chain of an inspection trade (D2): element list, protocol, electrical overview, M6 overview,
    /// placeholder.
    @ViewBuilder
    private func inspectionDestination(
        _ tradeId: String, route: AppRoute, backLabel: String, onBack: @escaping () -> Void,
        fallback: PlaceholderScreen.Presentation
    ) -> some View {
        if let model = data.projectInspections[tradeId] {
            ProjectInspectionScreen(model: model, backLabel: backLabel, onBack: onBack, onAction: handle)
        } else if let model = data.inspectionElements[tradeId] {
            ElementsScreen(model: model, backLabel: backLabel, onBack: onBack, onAction: handle, onM10: openM10)
        } else if let model = data.tradeProtocols[tradeId], let screen = protocolScreen(
            model, backLabel: backLabel, onBack: onBack) {
            screen
        } else if let model = data.electricalOverviews[tradeId] {
            ElUebersichtScreen(model: model, backLabel: backLabel, onBack: onBack, onAction: handle)
        } else if let model = data.tradeOverviews[tradeId], let screen = overviewScreen(
            model, backLabel: backLabel, onBack: onBack) {
            screen
        } else {
            PlaceholderScreen(title: data.routeTitles.title(route), presentation: fallback)
                .accessibilityIdentifier("screen.inspection.\(tradeId)")
        }
    }

    /// Plumbing, screed, tiles and painting each have their own overview screen.
    private func overviewScreen(
        _ model: TradeOverviewModel, backLabel: String, onBack: @escaping () -> Void
    ) -> AnyView? {
        switch model.tradeId {
        case "plumbing":
            return AnyView(SanUebersichtScreen(model: model, backLabel: backLabel, onBack: onBack, onAction: handle))
        case "screed":
            return AnyView(EsUebersichtScreen(model: model, backLabel: backLabel, onBack: onBack, onAction: handle))
        case "tiles":
            return AnyView(FlUebersichtScreen(model: model, backLabel: backLabel, onBack: onBack, onAction: handle))
        case "painting":
            return AnyView(MaUebersichtScreen(model: model, backLabel: backLabel, onBack: onBack, onAction: handle))
        default:
            return nil
        }
    }

    /// Earthworks, shell and carpentry each have their own protocol screen.
    private func protocolScreen(
        _ model: TradeProtocolModel, backLabel: String, onBack: @escaping () -> Void
    ) -> AnyView? {
        switch model.tradeId {
        case "earthworks":
            return AnyView(ErdScreen(model: model, backLabel: backLabel, onBack: onBack, onAction: handle))
        case "shell":
            return AnyView(RohbauScreen(model: model, backLabel: backLabel, onBack: onBack, onAction: handle))
        case "carpentry":
            return AnyView(ZimmererScreen(model: model, backLabel: backLabel, onBack: onBack, onAction: handle))
        default:
            return nil
        }
    }

    /// Title of the screen below `route` on its stack, or the tab label for the first entry („Profil“ in the sheet).
    private func backLabel(for route: AppRoute, from tab: AppTab?) -> String {
        let path = tab.map(navigation.path(for:)) ?? navigation.profilePath
        let index = path.firstIndex(of: route) ?? 0
        guard let tab else { return index > 0 ? data.routeTitles.backLabel(path: path, index: index, tab: .home) : ScreenCopy.Profil.title }
        return data.routeTitles.backLabel(path: path, index: index, tab: tab)
    }

    private func handle(_ action: HomeAction) {
        switch action {
        case .openNotifications: navigation.open(.notifications)
        case .openScheduleTab: navigation.go(.tab(.schedule))
        case let .openTrade(id): navigation.open(.trade(id: id))
        case let .openDocuments(category):
            documentsFilter = data.documents.filterIndex(category: category)
            navigation.go(.tab(.documents))
        // NV-10: the Kosten row switches to the Kosten tab and pushes nothing.
        case .openCosts: navigation.go(.tab(.costs))
        }
    }

    /// M10: a new screen above the current one.
    /// OB-35c: „Fragen zum Bauvorhaben“ for the roles that see the costs (Bauherr, Architekt, unknown role) only.
    private var profileModel: ProfileModel {
        guard !showsCosts else { return data.profile }
        var model = data.profile
        model.groups = model.groups.map { group in
            ProfileModel.Group(title: group.title, rows: group.rows.filter { $0.label != HausCopy.profileRow }, link: group.link)
        }
        return model
    }

    /// NV-7b: „Bauvorhaben wechseln“ is the sheet, not a page.
    private func openM10(_ screen: M10Screen) {
        // DM-6 (Entscheidung G): the trade menu is empty for a Handwerker, so it never opens.
        if screen == .gewerkMenue && craftsman { return }
        if screen == .projektWechseln {
            navigation.openProjects()
        } else {
            navigation.open(.m10(screen))
        }
    }

    /// M10 screens; the trade menu replaces itself with the form it opens, so „Zurück“ returns to the Gewerk.
    @ViewBuilder
    private func m10Destination(_ screen: M10Screen, backLabel: String) -> some View {
        let projectScreen = [
            .projektAnlegen, .projektWechseln, .mitgliedEinladen, .profilBearbeiten, .firmaHinzufuegen, .gewerkMenue, .vorlagen,
            .behobeneMaengel, .konto, .termineBearbeiten, .datenexport, .dokumenteNachGewerk, .planAnpassen,
        ].contains(screen)
        let costScreen = [M10Screen.kosten, .ausgabe, .endpreis, .budget, .abschlaege, .abschlag, .geldquelle, .rechnungPruefen, .bezahltAus]
            .contains(screen)
        let live = costScreen ? M10ProjectsLive(costs: costsLive) : actions.live && projectScreen ? liveContent : nil
        let view = M10ScreenView(screen: screen, live: live) { action in
            switch action {
            case let .cost(action):
                handle(action)
            case let .report(tradeId):
                // docs/ux-review-3.md UX3-2: one trade opens its report at once, several ask first.
                if screen == .gewerkMenue { navigation.pop() }
                if let tradeId {
                    navigation.open(.pdf(source: .resolvedReport, id: tradeId))
                } else if projectsLive.reportTrades.count == 1, let only = projectsLive.reportTrades.first {
                    navigation.open(.pdf(source: .resolvedReport, id: only))
                } else {
                    choosingReport = true
                }
            case .back:
                navigation.pop()
            case let .open(target):
                if screen == .gewerkMenue { navigation.pop() }
                openM10(target)
            case .signOut:
                handle(ProfileAction.signOut)
            case let .createProject(project):
                // docs/haus-fragen.md: a created project asks its questions first (screen 65).
                Task {
                    if await actions.createProject(project) {
                        navigation.logIn()
                        navigation.open(.m10(.hausFragen))
                    }
                }
            case let .switchProject(id):
                Task { if await actions.switchProject(id) { navigation.logIn() } }
            case let .saveProfile(first, last, phone):
                Task { if await actions.saveProfile(firstName: first, lastName: last, phone: phone) { navigation.pop() } }
            case let .addFirm(name, email, phone, contact, trade):
                let tradeId = currentTradeId ?? M10Copy.firmTrades[safe: trade]?.1 ?? "screed"
                Task {
                    if await actions.addFirm(name: name, email: email, phone: phone, contact: contact, tradeId: tradeId) {
                        navigation.pop()
                    }
                }
            case let .saveHouseProvider(name, email, phone, contact):
                guard let firm = projectsLive.houseProvider else { break }
                Task {
                    let provider = HouseProvider(firmId: firm.firmId, name: name, contact: contact, email: email, phone: phone)
                    if await actions.saveHouseProvider(provider) { navigation.pop() }
                }
            case let .route(route):
                navigation.open(route)
            case let .saveDates(dates, schedule, remind):
                let tradeId = currentTradeId ?? "screed"
                Task { replanAfter(await actions.saveTradeDates(tradeId, dates: dates, schedule: schedule, remind: remind)) }
            case .markDone:
                let tradeId = currentTradeId ?? "screed"
                Task {
                    if data.doneTrades.contains(tradeId) {
                        if await actions.reopenTrade(tradeId) { navigation.pop() }
                    } else {
                        replanAfter(await actions.markTradeDone(tradeId))
                    }
                }
            case .keepPlan:
                navigation.pop()
            case .movePlan:
                guard let replan else { navigation.pop(); break }
                Task { if await actions.shiftFollowing(replan.tradeId, days: replan.days) { navigation.pop() } }
            case .addTemplate:
                addingTemplate = true
            case .deleteAccount:
                deletingAccount = true
            case let .photo(bytes):
                Task { await actions.changePhoto(bytes) }
            case .export:
                Task { await actions.exportProject() }
            case .register:
                break
            case .toggleOptional:
                let tradeId = currentTradeId ?? "screed"
                let optional = !data.optionalTrades.contains(tradeId)
                Task { if await actions.setTradeOptional(tradeId, optional: optional) { navigation.pop() } }
            case .deleteTrade:
                // docs/gewerke-verwalten.md (GV-I2): the system alert asks first.
                deletingTrade = currentTradeId ?? "screed"
            case .changePassword:
                changingPassword = true
            case let .useTemplate(text):
                templateText = text
                navigation.open(.newDefect)
            case let .invite(email, role, replacing):
                Task {
                    let sent = await actions.invite(email: email, role: ProjectRole.allCases[role], replacing: replacing)
                    // A changed invitation reloads even when sending failed: the old one may be gone already.
                    if sent || replacing != nil { await loadProjectsLive(screen) }
                }
            case let .cancelInvite(membershipId):
                Task {
                    _ = await actions.cancelInvitation(membershipId)
                    await loadProjectsLive(screen)
                }
            }
        }
        .task(id: screen) { if actions.live && projectScreen { await loadProjectsLive(screen) } }
        if screen == .endpreis {
            ZStack {
                finalPriceBase()
                view
            }
        } else if screen == .gewerkMenue || screen == .planAnpassen, let model = data.selfTrades[currentTradeId ?? "screed"] {
            ZStack {
                selfTrade(model, backLabel: backLabel)
                // DM-6 (Entscheidung G): a Handwerker reaching the menu directly sees the trade, not an empty menu.
                if !(screen == .gewerkMenue && craftsman) { view }
            }
        } else if screen == .gewerkMenue || screen == .planAnpassen, let model = data.trades[currentTradeId ?? "screed"] {
            ZStack {
                GewerkScreen(model: model, backLabel: backLabel, onBack: { navigation.pop() }, onAction: handle, showsMore: !craftsman)
                if !(screen == .gewerkMenue && craftsman) { view }
            }
        } else if screen == .hausFragen, actions.live, data.realProject {
            // docs/haus-fragen.md screens 65–67: the live questions. „Später“/„Überspringen“ return where they were opened
            // (Home after „Anlegen“, Zeitplan, Profil); „Zur Übersicht“ shows Home, „Angebote für … einholen“ the trade.
            HausFragenFlow(
                actions: actions, onLeave: { navigation.pop() }, onDone: { navigation.logIn() },
                onOpenTrade: { id in
                    navigation.logIn()
                    navigation.open(.trade(id: id))
                })
        } else if screen == .gewerkHinzufuegen, actions.live, data.realProject {
            // docs/gewerke-verwalten.md screen 63: the live form; „Hinzufügen“ returns to the Zeitplan.
            let order = data.tradeOrder
            TradeNewScreen(
                suggestions: tradeSuggestions ?? [], trades: order.map { data.tradeNames[$0] ?? $0 },
                onAdd: { name, after, start, end in
                    Task {
                        if await actions.addTrade(name: name, after: order[safe: after], start: start, end: end) { navigation.pop() }
                    }
                },
                onCancel: { navigation.pop() })
            .task { tradeSuggestions = await actions.loadTradeSuggestions() }
        } else if screen == .eigenleistung, actions.live, let tradeId = currentTradeId {
            // docs/eigenleistung.md screen 57: the trade's switch and estimate; „Sichern“ returns to the Gewerk.
            let current = data.selfTrades[tradeId]
            SelfPerformedScreen(
                trade: data.tradeNames[tradeId] ?? tradeId, selfPerformed: true,
                estimate: current?.estimateCents.map(CostCopy.estimate) ?? "",
                onSave: { on, estimate in
                    Task { if await actions.saveSelfPerformed(tradeId: tradeId, selfPerformed: on, estimate: estimate) { navigation.pop() } }
                },
                onCancel: { navigation.pop() })
        } else {
            view
        }
    }

    // MARK: - docs/kosten-endpreis.md

    /// docs/eigenleistung.md screen 58: „Material hinzufügen“ opens „Ausgabe“ with the trade set.
    private func selfTrade(_ model: SelfTradeModel, backLabel: String) -> some View {
        SelfTradeScreen(
            model: model, backLabel: backLabel, onBack: { navigation.pop() }, onMore: { openM10(.gewerkMenue) },
            onExpense: showsCosts ? { id in handle(CostAction.expense(id)) } : nil,
            onAdd: showsCosts ? {
                costExpense = nil
                costExpenseTrade = model.tradeId
                navigation.open(.m10(.ausgabe))
            } : nil, showsMore: !craftsman)
    }

    private var costsLive: CostsLive {
        var live = CostsLive(summary: data.costs, projectLabel: data.home.projectLabel)
        live.trades = data.tradeOrder.map { (id: $0, name: data.tradeNames[$0] ?? $0) }
        if let id = costExpense, let expense = data.costs.expenses.first(where: { $0.id == id }) {
            live.expense = .of(expense)
            live.editing = true
            live.receipt = expense.documentId.flatMap { id in
                data.documents.rows.first { $0.id == id }.map { ReceiptInfo(id: id, title: $0.title, meta: $0.meta) }
            }
        } else {
            live.expense = .new(today: Date())
            live.expense.tradeId = costExpenseTrade
        }
        let source = costFunding.flatMap { id in data.costs.sources.first { $0.id == id } }
        live.funding = FundingLive(draft: source.map(FundingDraft.of) ?? FundingDraft(), editing: source != nil)
        let trade = costTrade.flatMap { id in data.costs.trades.first { $0.tradeId == id } }
        live.finalPrice = trade.map(FinalPriceModel.of)
        live.paymentsTrade = trade
        if let trade {
            let existing = costPayment.flatMap { id in trade.payments.first { $0.id == id } }
            live.payment = PaymentLive(
                draft: existing.map { .of($0, today: Date()) } ?? .new(today: Date()), editing: existing != nil,
                awardCents: trade.awardCents, firm: trade.offerFirm,
                otherBp: trade.payments.filter { $0.id != existing?.id }.reduce(0) { $0 + $1.shareBp(trade.awardCents) },
                splitSummary: existing.flatMap { payment in
                    payment.paid && data.costs.sources.contains(where: \.committed)
                        ? InvoiceModel.splitSummary(payment.splits, sources: data.costs.sources) : nil
                })
        }
        live.invoice = costInvoice.flatMap(invoiceLive)
        live.pay = payLive
        return live
    }

    // MARK: - docs/rechnungen.md

    /// Dokumente: an invoice without viewer or file opens screen 71 when costs are shown; an invoice assigned to an
    /// installment ends its meta in „bezahlt“ or „offen“ from that installment (RE-I15).
    private var documentsModel: DocumentsModel {
        var model = data.documents
        guard showsCosts else { return model }
        let linked = Dictionary(
            data.costs.trades.flatMap(\.payments).compactMap { p in p.documentId.map { ($0, p.paid) } }, uniquingKeysWith: { a, _ in a })
        model.rows = model.rows.map { row in
            guard row.kind == .invoice else { return row }
            return DocumentsModel.Row(
                id: row.id, kind: row.kind, title: row.title, meta: linked[row.id].map { Self.invoiceMeta(row.meta, paid: $0) } ?? row.meta,
                amount: row.amount, target: row.target ?? .invoice(documentId: row.id), firm: row.firm)
        }
        return model
    }

    /// `meta` with its last part „offen“ / „bezahlt“ replaced, or the status added.
    static func invoiceMeta(_ meta: String, paid: Bool) -> String {
        var parts = meta.components(separatedBy: " · ")
        if let last = parts.last, [CostCopy.statusOpen, CostCopy.statusPaid].contains(last) { parts.removeLast() }
        return (parts.filter { !$0.isEmpty } + [paid ? CostCopy.statusPaid : CostCopy.statusOpen]).joined(separator: " · ")
    }

    /// Screen 71: the invoice with its trade; the saved assignment, else what the PDF said and the preselection.
    private func invoiceLive(_ id: String) -> InvoiceLive? {
        guard let details = data.documentDetails[id] else { return nil }
        let trade = details.tradeId.flatMap { tradeId in data.costs.trades.first { $0.tradeId == tradeId } }
        let linked = trade?.payments.first { $0.documentId == id }
        let read = invoiceRead[id]
        let readCents = read?.amount.map { CostModel.cents($0) }
        let cents = linked?.invoiceCents ?? readCents ?? CostModel.parseInput(details.amount)
        let target: InvoiceTarget = linked.map { $0.title == CostCopy.finalPayment ? .final : .payment($0.id) }
            ?? InvoiceModel.preselect(trade: trade, documentId: id, invoiceCents: cents, final: read?.invoiceFinal ?? false)
        return InvoiceLive(
            documentId: id, title: invoiceTitle(id),
            tradeName: details.tradeId.flatMap { data.tradeNames[$0] } ?? "", trade: trade,
            draft: InvoiceDraft(amount: cents.map(CostModel.field) ?? "", target: target),
            fromPdf: linked == nil && readCents != nil, readFirm: read?.firm)
    }

    /// The heading of 71/72 (RE-I9): „Rechnung RE-2026-0412“ when the PDF named its number, else the document's title
    /// (an import's file name) with a capital first letter, „Rechnung“ for an unnamed one.
    private func invoiceTitle(_ id: String) -> String {
        if let number = invoiceRead[id]?.invoiceNumber { return CostCopy.invoiceNumbered(number) }
        let title = data.routeTitles.title(.document(id: id))
        guard !title.isEmpty, title != id, title != "Dokument" else { return CostCopy.invoiceKind }
        return title.prefix(1).uppercased() + title.dropFirst()
    }

    /// The installment 72 pays: the invoice's target, else the one of screen 62.
    private var payPayment: (trade: TradeCost, payment: PaymentRecord?)? {
        if let draft = invoicePayDraft, let id = costInvoice, let invoice = invoiceLive(id), let trade = invoice.trade {
            let payment: PaymentRecord? = switch draft.target {
            case let .payment(paymentId): trade.payments.first { $0.id == paymentId }
            case .final: trade.payments.first { $0.documentId == id && $0.title == CostCopy.finalPayment }
            case .new: trade.payments.first { $0.documentId == id }
            }
            return (trade, payment)
        }
        guard let trade = costTrade.flatMap({ id in data.costs.trades.first { $0.tradeId == id } }) else { return nil }
        return (trade, costPayment.flatMap { id in trade.payments.first { $0.id == id } })
    }

    /// Screen 72: the amount, the committed sources with their prefill, and the date.
    private var payLive: PayLive? {
        guard let (trade, payment) = payPayment else { return nil }
        let cents: Int64
        let title: String
        if let draft = invoicePayDraft, let id = costInvoice {
            cents = InvoiceModel.payCents(trade: trade, target: draft.target, invoiceCents: CostModel.parseInput(draft.amount) ?? 0)
            title = invoiceTitle(id)
        } else if let payment {
            cents = payment.paidCents(trade.awardCents)
            title = payment.title
        } else {
            return nil
        }
        return PayLive(
            title: title, cents: cents,
            paidAt: payment?.paidAt.map(CostModel.date) ?? PaymentDraft.new(today: Date()).paidAt,
            sources: InvoiceModel.splitSources(summary: data.costs, cents: cents, payment: payment),
            paid: invoicePayDraft == nil && payment?.paid == true)
    }

    /// Under „Endpreis eintragen“: the sign-off it follows, else the cost overview.
    @ViewBuilder
    private func finalPriceBase() -> some View {
        let path = navigation.currentPath
        if path.count > 1, path[path.count - 2] == .m10(.abschlaege),
           let trade = costTrade.flatMap({ id in data.costs.trades.first { $0.tradeId == id } }) {
            PaymentsScreen(trade: trade)
        } else if path.count > 1, case let .signOff(id) = path[path.count - 2], let model = data.signOffs[id] {
            SignOffScreen(
                model: model, backLabel: self.backLabel(
                    for: .signOff(inspectionId: id), from: navigation.showsProfile ? nil : navigation.selectedTab),
                onBack: {}, onAction: { _ in })
        } else {
            CostsScreen(summary: data.costs)
        }
    }

    private func handle(_ action: CostAction) {
        let actions = actions
        switch action {
        case .back:
            navigation.pop()
        case .budget:
            navigation.open(.m10(.budget))
        case let .trade(id) where data.selfTrades[id] != nil:
            // An Eigenleistung has no final price: its row opens the trade (screen 58).
            navigation.open(.trade(id: id))
        case let .trade(id) where data.costs.trades.contains(where: { $0.tradeId == id && $0.offerAwarded }):
            // docs/abschlagszahlungen.md (AZ-A10): an awarded trade opens its Abschläge.
            costTrade = id
            navigation.open(.m10(.abschlaege))
        case let .trade(id):
            costTrade = id
            navigation.open(.m10(.endpreis))
        case let .payment(id):
            costPayment = id
            navigation.open(.m10(.abschlag))
        case .addPayment:
            costPayment = nil
            navigation.open(.m10(.abschlag))
        case .finalPrice:
            navigation.open(.m10(.endpreis))
        case let .savePayment(draft):
            guard let tradeId = costTrade else { return }
            let id = costPayment
            Task { if await actions.savePayment(tradeId: tradeId, id: id, draft: draft) { navigation.pop() } }
        case .deletePayment:
            guard let id = costPayment else { return }
            Task { if await actions.deletePayment(id) { navigation.pop() } }
        case let .expense(id):
            costExpense = id
            costExpenseTrade = nil
            navigation.open(.m10(.ausgabe))
        case .add:
            costExpense = nil
            costExpenseTrade = nil
            navigation.open(.m10(.ausgabe))
        case let .openReceipt(id):
            navigation.open(.pdf(source: .document, id: id))
        case let .saveExpense(fields, tradeId, receipt):
            let id = costExpense
            Task {
                if await actions.saveExpense(
                    id: id, title: fields[0], vendor: fields[1], amount: fields[2], date: fields[3], tradeId: tradeId,
                    receipt: receipt) {
                    navigation.pop()
                }
            }
        case .deleteExpense:
            guard let id = costExpense else { return }
            Task { if await actions.deleteExpense(id) { navigation.pop() } }
        case let .funding(id):
            costFunding = id
            navigation.open(.m10(.geldquelle))
        case .addFunding:
            costFunding = nil
            navigation.open(.m10(.geldquelle))
        case let .saveFunding(draft):
            let id = costFunding
            Task { if await actions.saveFunding(id: id, draft: draft) { navigation.pop() } }
        case .deleteFunding:
            guard let id = costFunding else { return }
            Task { if await actions.deleteFunding(id) { navigation.pop() } }
        case let .invoiceSave(draft, pay):
            guard let id = costInvoice, let invoice = invoiceLive(id) else { return }
            if pay {
                invoicePayDraft = draft
                navigation.open(.m10(.bezahltAus))
                return
            }
            let submission = InvoiceSubmission(documentId: id, title: invoice.title, trade: invoice.trade, draft: draft)
            Task { if await actions.saveInvoice(submission) { navigation.pop() } }
        case .paySplit:
            invoicePayDraft = nil
            navigation.open(.m10(.bezahltAus))
        case let .paySave(paidAt, amounts):
            guard let pay = payLive else { return }
            let parts = zip(pay.sources, amounts).map { (fundingId: $0.source.id, text: $1) }
            // The prototype's date may carry its weekday („Sa, 26.12.2026“).
            let date = paidAt.split(separator: ",").last.map { $0.trimmingCharacters(in: .whitespaces) } ?? paidAt
            if let draft = invoicePayDraft, let id = costInvoice, let invoice = invoiceLive(id) {
                let submission = InvoiceSubmission(
                    documentId: id, title: invoice.title, trade: invoice.trade, draft: draft, paidAt: date, amounts: parts)
                Task {
                    if await actions.saveInvoice(submission) {
                        invoicePayDraft = nil
                        navigation.pop()
                        navigation.pop()
                    }
                }
            } else if let payment = payPayment?.payment {
                Task {
                    if await actions.savePaymentSplit(
                        paymentId: payment.id, paidAt: date, amounts: parts, cents: pay.cents, reopen: false) {
                        navigation.pop()
                    }
                }
            }
        case .payReopen:
            guard let payment = payPayment?.payment else { return }
            Task {
                if await actions.savePaymentSplit(paymentId: payment.id, paidAt: "", amounts: [], cents: 0, reopen: true) {
                    navigation.pop()
                    navigation.pop()
                }
            }
        case let .saveFinalPrice(text):
            guard let tradeId = costTrade else { return }
            Task { if await actions.setFinalPrice(tradeId: tradeId, text: text) { closeFinalPrice() } }
        case .later:
            closeFinalPrice()
        }
    }

    /// The sheet closes; after a sign-off the app goes on to the sign-off's target (KO-A6).
    private func closeFinalPrice() {
        navigation.pop()
        if let target = finishTarget {
            finishTarget = nil
            if case .signOff = navigation.currentPath.last { navigation.go(target) }
        }
    }

    /// The menu or the „Termine“ form closes; „Plan anpassen“ takes its place when the end moved.
    private func replanAfter(_ step: PlanStep) {
        guard step.stored else { return }
        navigation.pop()
        if let next = step.replan {
            replan = next
            navigation.open(.m10(.planAnpassen))
        }
    }

    /// M10: the live content of the M10 screens; the profile comes straight from the loaded data.
    private var liveContent: M10ProjectsLive {
        var live = projectsLive
        let parts = data.profile.name.split(separator: " ", maxSplits: 1).map(String.init)
        let email = data.profile.contact.components(separatedBy: ScreenCopy.Profil.contactSeparator).first ?? ""
        live.profile = (parts.first ?? "", parts.count > 1 ? parts[1] : "", data.profile.phone, email, data.profile.initials)
        live.photo = data.profile.photo
        live.trade = currentTradeId.map { (id: $0, name: data.tradeNames[$0] ?? $0) }
        live.done = currentTradeId.map(data.doneTrades.contains) ?? false
        live.selfPerformed = currentTradeId.map { data.selfTrades[$0] != nil } ?? false
        live.optional = currentTradeId.map(data.optionalTrades.contains) ?? false
        live.replan = replan.flatMap { step in
            PlanShift.parse(step.end).map { end in
                PlanShift.dialog(
                    trade: data.tradeNames[step.tradeId] ?? step.tradeId, end: end, days: step.days,
                    followers: data.followers[step.tradeId] ?? [])
            }
        }
        live.byTrade = documentsByTrade
        live.craftsman = craftsman
        return live
    }

    private var documentsByTrade: [(name: String, route: AppRoute?, documents: [(title: String, sub: String, route: AppRoute?)])] {
        let byTrade = Dictionary(grouping: data.documents.rows) { row -> String in
            data.documentDetails[row.id]?.tradeId.flatMap { data.tradeNames[$0] == nil ? nil : $0 } ?? ""
        }
        func documents(_ id: String) -> [(title: String, sub: String, route: AppRoute?)] {
            (byTrade[id] ?? []).map { row in
                let kind = DocumentDetailsSheet.kinds.first { $0.0 == row.kind }?.1
                return (title: row.title, sub: [kind, row.amount ?? row.meta].compactMap { $0 }.joined(separator: " · "), route: row.target)
            }
        }
        let loose = documents("")
        return data.tradeOrder.map { (name: data.tradeNames[$0] ?? $0, route: .trade(id: $0), documents: documents($0)) }
            + (loose.isEmpty ? [] : [(name: String(localized: "Ohne Gewerk"), route: nil, documents: loose)])
    }

    /// M10 N5: the defect form, with the chosen template's text as its description.
    private var templatedDefectForm: DefectFormModel {
        let path = navigation.currentPath
        let below = AppShellRouting.stepRoute(below: path)
        var model = below.flatMap { data.defectForms[$0] } ?? data.defectForm
        if case let .ownPoint(tradeId, _)? = below {
            model = data.defectForm.forOwnPoint(
                tradeId: tradeId, tradeName: data.tradeNames[tradeId] ?? tradeId, title: ownPointDefect?.title ?? "",
                text: ownPointDefect?.text ?? "",
                responsible: data.defectForms.values.first { $0.tradeId == tradeId }?.responsible ?? data.defectForm.responsible,
                ownProject: data.realProject)
        }
        // A created project and an own point show the photos taken here; the demo's form keeps the prototype's.
        if model.ownProject || model.fixedTitle != nil, !draftFiles.isEmpty {
            model.photosLabel = String(localized: "Fotos (\(draftFiles.count))")
            model.photoLabels = (1...min(draftFiles.count, 3)).map { String(localized: "Foto \($0)") }
            model.photoFiles = draftFiles
        }
        if let templateText { model.description = templateText }
        return model
    }

    /// M10 S1: the device's projects („Bauvorhaben wechseln“) or the team members from the server („Beteiligte“).
    private func loadProjectsLive(_ screen: M10Screen) async {
        switch screen {
        case .behobeneMaengel:
            projectsLive.resolved = await actions.loadResolved()
            projectsLive.reportTrades = await actions.resolvedReportTrades()
        case .gewerkMenue:
            projectsLive.reportTrades = await actions.resolvedReportTrades()
            projectsLive.houseProvider = await actions.houseProvider(currentTradeId ?? "")
        case .firmaHinzufuegen:
            // docs/ux-review-4.md UX4-A: a trade over the Hausanbieter edits that firm.
            projectsLive.houseProvider = await actions.houseProvider(currentTradeId ?? "")
        case .termineBearbeiten:
            // Without the reset the fields stay empty when the same dates load again.
            projectsLive.dates = nil
            projectsLive.dates = await actions.loadTradeDates(currentTradeId ?? "screed") ?? (["", "", ""], true, true)
        case .vorlagen:
            projectsLive.templates = await actions.loadTemplates()
        case .projektWechseln:
            projectsLive.projects = await actions.loadProjects().map { p in
                let role = p.role.flatMap(ProjectRole.init(rawValue:))?.label
                let start = p.constructionStart.isEmpty ? nil : String(localized: "Baubeginn \(p.constructionStart)")
                return (p.id, p.title, [role, start].compactMap { $0 }.joined(separator: " · "), p.active)
            }
        case .mitgliedEinladen:
            let members = await actions.loadMembers()
            projectsLive.mayInvite = await actions.mayInvite(members)
            projectsLive.members = members.map { m in
                let role = m.role?.label ?? ""
                return (m.name, m.pending ? [role, String(localized: "eingeladen")].filter { !$0.isEmpty }.joined(separator: " · ") : role, m.pending,
                        m.membershipId, m.email, m.role.flatMap(ProjectRole.allCases.firstIndex(of:)) ?? 2)
            }
        default:
            break
        }
    }

    private func handle(_ action: ScheduleAction) {
        switch action {
        case let .openTrade(id): navigation.open(.trade(id: id))
        case .addTrade: openM10(.gewerkHinzufuegen)
        case .answerQuestions: openM10(.hausFragen)
        case .dismissQuestions: run { await $0.dismissHausCard() }
        case let .showBars(bars): navigation.scheduleBars = bars
        }
    }

    private func handle(_ action: GewerkAction) {
        switch action {
        case let .openDocument(route): navigation.open(route)
        case let .openCompare(tradeId): navigation.open(.compare(tradeId: tradeId))
        case let .importOffer(tradeId): importDocument(tradeId: tradeId, kind: DocumentKind.offer.rawValue)
        case let .award(id): preview { await $0.awardOffer(id) }
        }
    }

    private func handle(_ action: DocumentsAction) {
        switch action {
        case let .openDocument(route): navigation.open(route)
        case let .importDocument(kind): importDocument(tradeId: nil, kind: kind.rawValue)
        }
    }

    private func handle(_ action: DocViewerAction, documentId: String) {
        switch action {
        case let .openCompare(tradeId): navigation.open(.compare(tradeId: tradeId))
        case .share:
            let title = data.routeTitles.title(.document(id: documentId))
            run { await $0.sharePdf(.document, documentId, title: title) }
        case let .change(tradeId, kind): run { await $0.changeDocument(documentId, tradeId: tradeId, kind: kind) }
        }
    }

    /// M9 W11: the trades by name, and the document kinds with the chip labels without their count.
    private var tradeChoices: [(id: String, label: String)] {
        data.routeTitles.tradeNames.map { (id: $0.key, label: $0.value) }.sorted { $0.label < $1.label }
    }

    private var kindChoices: [(id: String, label: String)] {
        data.documents.filters.compactMap { filter in
            filter.kind.map { (id: $0.rawValue, label: filter.text.split(separator: " ").dropLast().joined(separator: " ")) }
        }
    }

    private func handle(_ action: CompareAction) {
        switch action {
        case let .openDocument(route): navigation.open(route)
        case let .remind(id): preview { await $0.remindOffer(id) }
        case let .award(id): preview { await $0.awardOffer(id) }
        case let .ask(id): run { await $0.askOffer(id) }
        }
    }

    private func handle(_ action: NotificationsAction) {
        switch action {
        case let .open(target): navigation.go(target)
        case let .markRead(id): run { await $0.markNotificationRead(id) }
        case let .markAll(ids): run { await $0.markAllNotificationsRead(ids) }
        }
    }

    /// MA-23a: the preview the action gives (a firm with an address) shows before anything is written.
    private func preview(_ work: @escaping @Sendable (any AppActions) async -> MailPreview?) {
        let actions = actions
        Task { if let next = await work(actions) { mailPreview = next } }
    }

    /// WB-3: the reminder over the Übersicht, only in a real project of the running app whose account says „not
    /// confirmed“ (never the demo, the example mode or the snapshots unless a state sets it).
    private var showsEmailReminder: Bool {
        guard exampleMode == nil else { return false }
        return shellStates?.emailReminder ?? (actions.live && data.realProject && emailVerified == false)
    }

    /// RO-24a: a Handwerker in a real project of the running app (Bauherr, Bauleitung and an unknown role change nothing).
    private var craftsman: Bool { role == .handwerker }

    /// M9: an action that only writes; the reload (F3) shows its effect.
    private func run(_ work: @escaping @Sendable (any AppActions) async -> Void) {
        let actions = actions
        Task { await work(actions) }
    }

    private func handle(_ action: InspectionsAction) {
        switch action {
        case let .selectView(view): navigation.selectInspectionsView(view)
        case let .open(route): navigation.open(route)
        }
    }

    private func handle(_ action: DefectsAction) {
        switch action {
        case let .selectView(view): navigation.selectInspectionsView(view)
        case let .remind(id): preview { await $0.remindDefect(id) }
        // MA-22c: the question first; the defect is resolved on the chosen day.
        case let .resolve(id): resolving = id
        }
    }

    private func handle(_ action: ElementsAction) {
        switch action {
        case let .open(route): navigation.open(route)
        }
    }

    private func handle(_ action: DefectFormAction) {
        switch action {
        case .cancel:
            templateText = nil
            navigation.pop()
        case let .save(tradeId, values):
            templateText = nil
            // A created project goes on with the next check; the sign-off is a button of the trade's inspection.
            let hasSignOff = data.projectInspections.isEmpty && data.signOffs[tradeId] != nil
            let actions = actions
            let navigation = $navigation
            Task {
                await AppShellRouting.saveDefect(
                    tradeId: tradeId, values: values, hasSignOff: hasSignOff, actions: actions,
                    navigation: navigation)
            }
        case .photo:
            let actions = actions
            let taken = $draftFiles
            Task { if let url = await actions.takeDraftPhoto(ownPoint: false) { taken.wrappedValue.append(url) } }
        }
    }

    private func handle(_ action: ProtocolAction) {
        switch action {
        case let .open(target): navigation.go(target)
        case let .pdf(tradeId):
            let actions = actions
            let navigation = $navigation
            Task {
                guard await actions.openProtocol(tradeId) else { return }
                navigation.wrappedValue.open(.pdf(source: .signedProtocol, id: tradeId))
            }
        }
    }

    private func handle(_ action: ElectricalAction) {
        switch action {
        case let .open(route): navigation.open(route)
        }
    }

    private func handle(_ action: OverviewAction) {
        switch action {
        case let .open(route): navigation.open(route)
        }
    }

    /// Screen 59 for a saved point, or an empty new one.
    private func ownPointModel(tradeId: String, pointId: String) -> OwnPointModel {
        let point = data.ownPoints[tradeId]?.first { $0.id == pointId }
        return OwnPointModel(
            tradeId: tradeId, pointId: pointId,
            subtitle: [data.tradeNames[tradeId] ?? tradeId, data.projectStreet].filter { !$0.isEmpty }.joined(separator: " · "),
            title: point?.title ?? "", text: point?.text ?? "", photoFiles: point?.photoFiles ?? [], saved: point != nil)
    }

    private func handle(_ action: OwnPointAction, model: OwnPointModel) {
        let actions = actions
        let navigation = $navigation
        switch action {
        case let .save(status, title, text):
            let defect = $ownPointDefect
            Task {
                guard await actions.saveOwnPoint(
                    tradeId: model.tradeId, pointId: model.pointId, title: title, text: text, status: status) else { return }
                if status == .defect {
                    defect.wrappedValue = (title.trimmingCharacters(in: .whitespacesAndNewlines),
                                           text.trimmingCharacters(in: .whitespacesAndNewlines))
                    navigation.wrappedValue.push(.newDefect)
                } else {
                    navigation.wrappedValue.pop()
                }
            }
        case .delete:
            Task {
                if model.saved {
                    guard await actions.deleteOwnPoint(tradeId: model.tradeId, pointId: model.pointId) else { return }
                }
                navigation.wrappedValue.pop()
            }
        }
    }

    private func handle(_ action: SignOffAction, inspectionId: String) {
        switch action {
        case let .ownPoint(route):
            navigation.push(route)
        case let .finish(target, strokes, craftsman):
            reviewStrokes = (strokes, craftsman, target)
            navigation.push(.signOffReview(inspectionId: inspectionId))
        }
    }

    /// MA-16b: „Protokoll abschließen“ (screen 69) signs with the strokes of the sign-off below; a refusal (no owner signature)
    /// keeps the review open with the alert.
    private func finishReview(inspectionId: String) {
        guard let (strokes, craftsman, target) = reviewStrokes else { return }
        let actions = actions
        let navigation = $navigation
        // KO-A6: in a real project the lead roles enter the final price first.
        // docs/eigenleistung.md: an Eigenleistung has no final price.
        let asksPrice = showsCosts && data.realProject
            && data.costs.trades.contains { $0.tradeId == inspectionId && $0.kind != .selfPerformed }
        Task {
            if asksPrice {
                guard await actions.finishSignOff(inspectionId: inspectionId, strokes: strokes, craftsman: craftsman)
                else { return }
                reviewStrokes = nil
                navigation.wrappedValue.pop()
                finishTarget = target
                costTrade = inspectionId
                navigation.wrappedValue.open(.m10(.endpreis))
            } else {
                await AppShellRouting.finishSignOff(
                    inspectionId: inspectionId, target: target, strokes: strokes, craftsman: craftsman,
                    actions: actions, navigation: navigation)
            }
        }
    }

    private func handle(_ action: ProfileAction) {
        switch action {
        case .signOut:
            // docs/ux-review-2-erster-start.md ES-6: „Abmelden“ ends the example mode and shows the login.
            if let exampleMode {
                exampleMode.onEnd()
                return
            }
            // S3: with unsent captures a system dialog asks first.
            let actions = actions
            Task {
                let pending = await actions.pendingCaptures()
                if pending > 0 { unsent = pending } else { signOut() }
            }
        case let .toggle(key, on):
            run { await $0.setPreference(key, on) }
        case .appearance:
            choosingAppearance = true
        }
    }

    private func signOut() {
        let actions = actions
        let navigation = $navigation
        Task { await AppShellRouting.signOut(actions: actions, navigation: navigation) }
    }

    private func perform(_ effect: AppShellRouting.Effect, route: AppRoute) {
        AppShellRouting.run(effect, route: route, actions: actions, navigation: $navigation)
    }

    private func passStep(route: AppRoute, next: AppRoute?, values: [String: WireJSON] = [:]) {
        let actions = actions
        let navigation = $navigation
        Task {
            await AppShellRouting.passStep(route: route, next: next, values: values, actions: actions, navigation: navigation)
        }
    }

    /// The document is stored first; the form that files it follows and can be cancelled without losing it.
    private func importDocument(tradeId: String?, kind: String) {
        let actions = actions
        let filing = $filing
        Task {
            guard let id = await actions.importDocument(tradeId: tradeId, kind: kind) else { return }
            filing.wrappedValue = DocumentDraft(id: id, details: DocumentDetails(kind: kind, tradeId: tradeId), reading: true)
        }
    }

    private func filingText(_ details: DocumentDetails) -> String {
        [
            DocumentDetailsSheet.kinds.first { $0.0.rawValue == details.kind }?.1,
            details.tradeId.flatMap { data.tradeNames[$0] } ?? String(localized: "Kein Gewerk"),
            details.amount.isEmpty ? nil : details.amount,
        ].compactMap { $0 }.joined(separator: " · ")
    }

    /// The trade whose screen lies on the current stack; the trade menu and its forms act on it.
    private var currentTradeId: String? {
        navigation.currentPath.reversed().lazy.compactMap { route -> String? in
            if case let .trade(id) = route { id } else { nil }
        }.first
    }

    private static func barTab(_ tab: AppTab) -> TabBar.Tab {
        switch tab {
        case .home: return .overview
        case .schedule: return .schedule
        case .costs: return .costs
        case .inspections: return .inspections
        case .documents: return .documents
        }
    }

    private static func appTab(_ tab: TabBar.Tab) -> AppTab {
        switch tab {
        case .overview: return .home
        case .schedule: return .schedule
        case .costs: return .costs
        case .inspections: return .inspections
        case .documents: return .documents
        }
    }
}

private extension View {
    /// `.hidden()` also takes the stack's UIKit-hosted subtree out of the accessibility tree, which
    /// `accessibilityHidden` alone does not (the UI test lists every tab's `screen.*` identifier without it).
    /// It switches the view's identity, so a hidden tab's `@State` and scroll position are not kept: state that
    /// must survive a tab switch lives in the shell (`profileToggles`) or the navigation model.
    @ViewBuilder
    func hiddenUnless(_ visible: Bool) -> some View {
        if visible { self } else { hidden() }
    }
}

/// docs/ux-review-2-navigation.md NV-8 (IosProfil.dc.html:16-20): the Profil as a page sheet. The screen below moves 12
/// down, scales to 0.92 from its top centre with radius 12 and fades to 0.6 over black; the sheet starts 58 from the top
/// with r12 top corners.
/// IosProfil.dc.html:18: the Profil sheet's top edge. The sheet's stack fills the screen (clipped from here down).
/// The Profil page ignores the safe area and starts this far down; a pushed page keeps the safe area and starts under
/// the status bar (59), about where the sheet starts. (A padding on the stack moved the pages differently on a device
/// and in the snapshot host, which keeps the hidden navigation bar.)
enum ProfileSheetLayout {
    static let top: CGFloat = 58
}

private struct ProfilePresenter<Content: View, Sheet: View>: View {
    let showsProfile: Bool
    @ViewBuilder let content: () -> Content
    @ViewBuilder let sheet: () -> Sheet

    var body: some View {
        ZStack(alignment: .top) {
            if showsProfile {
                // IosProfil.dc.html:17 draws the system's black page-sheet backdrop. tokens.json has no opaque black;
                // the `scrim` token is that black at 40 %, so its colour is used fully opaque.
                ColorToken(light: Tokens.scrim.light | 0xFF, dark: Tokens.scrim.dark | 0xFF).color
                    .accessibilityHidden(true)
            }
            // Under the sheet only the screen's top 12 pt of `bg` show (its header starts at 50, under the sheet's 58).
            // So the tab content is hidden (`.hidden()` also takes its UIKit-hosted stacks out of the accessibility
            // tree, see `hiddenUnless`) and a `bg` page stands in for it; tab paths live in `AppNavigation`.
            ZStack {
                if showsProfile { Tokens.bg.color.accessibilityHidden(true) }
                content().hiddenUnless(!showsProfile)
            }
            .clipShape(RoundedRectangle(cornerRadius: showsProfile ? 12 : 0))
            .scaleEffect(showsProfile ? 0.92 : 1, anchor: .top)
            .offset(y: showsProfile ? 12 : 0)
            .opacity(showsProfile ? 0.6 : 1)
            .allowsHitTesting(!showsProfile)
            if showsProfile {
                sheet()
                    .clipShape(
                        UnevenRoundedRectangle(topLeadingRadius: 12, topTrailingRadius: 12)
                            .offset(y: ProfileSheetLayout.top))
                    .transition(.move(edge: .bottom))
            }
        }
        .ignoresSafeArea()
        .animation(.default, value: showsProfile)
    }
}

/// docs/ux-review-2-erster-start.md: the gallery states `Home_Schritte` and `Home_SyncFehler` drawn by the real shell
/// (snapshots set it; the app never does).
struct ShellStates {
    var firstSteps: FirstSteps?
    var sync: SyncStatus?
    /// docs/willkommen-und-bestaetigung.md WB-3 `Home_Bestaetigen`.
    var emailReminder: Bool?
}

private struct ShellStatesKey: EnvironmentKey {
    nonisolated(unsafe) static let defaultValue: ShellStates? = nil
}

extension EnvironmentValues {
    var shellStates: ShellStates? {
        get { self[ShellStatesKey.self] }
        set { self[ShellStatesKey.self] = newValue }
    }
}

/// docs/ux-review-feedback.md FB-17b: the `SyncBanner` over a tab's root. It colours the status bar too and moves the
/// screen down, so the header (switcher row, NV-3) starts 8 pt under it. docs/ux-review-2-erster-start.md: the failed
/// variant with „Erneut senden“ (ES-9) and, in the example mode, the `ExampleBanner` in its place (ES-6).
private struct SyncBannerSlot: ViewModifier {
    let status: SyncStatus?
    var onRetry: () -> Void = {}
    /// ES-6: the example mode's strip (`nil` outside it).
    var onCreate: (() -> Void)?
    /// docs/willkommen-und-bestaetigung.md WB-3: the e-mail reminder's „Erneut senden“ (`nil`: no reminder). A sync
    /// strip takes its place.
    var onResend: (() -> Void)?

    /// The prototype's status bar (47 pt), used where the view has no safe area (snapshots).
    private static let designStatusBar: CGFloat = 47
    /// The strip's height; starts at the one-line height (44 pt) so the first layout pass is already right.
    @State private var height: CGFloat = 44
    /// The status bar's height in this view's window (0 in snapshots, whose windows have no safe area).
    @State private var windowTop: CGFloat = 0
    /// The tab root's top on the screen.
    @State private var rootTop: CGFloat = 0

    func body(content: Content) -> some View {
        if let onCreate {
            slot(content, fill: Tokens.aSoft) { ExampleBanner(onCreate: onCreate) }
        } else if let status, let text = status.banner {
            let failed = status.showsFailed
            slot(content, fill: SyncBanner.fill(offline: status.offline, failed: failed)) {
                SyncBanner(text, offline: status.offline, onRetry: failed ? onRetry : nil)
            }
        } else if let onResend {
            slot(content, fill: Tokens.wSoft) { SyncBanner(SyncBanner.reminderText, offline: false, onRetry: onResend, warn: true) }
        } else {
            // docs/ux-review-2-farbe.md (28.12.2026, beside decision E): the status bar of a tab root is opaque in the
            // page colour, so scrolled content never shows under the clock. As high as the top safe area: nothing in
            // snapshots (no safe area), the page colour itself at scroll offset 0.
            // From the screen top, as high as the prototype's status bar (47 pt; the tab root's header starts there,
            // inside the device's larger safe area), and only in a window with a safe area (none in snapshots).
            // Only the strip itself overlays the root.
            content
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { rootTop = $0 }
                .overlay(alignment: .top) {
                    Tokens.bg.color.frame(height: min(windowTop, Self.designStatusBar))
                        .background(WindowTopInsetReader { windowTop = $0 })
                        .offset(y: -rootTop)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
        }
    }

    /// The strip fills the status bar and pushes the tab root down: its title starts 8 pt under the strip.
    private func slot(_ content: Content, fill: ColorToken, @ViewBuilder strip: () -> some View) -> some View {
        let strip = strip()
        return GeometryReader { proxy in
            let statusBar = proxy.safeAreaInsets.top > 0 ? proxy.safeAreaInsets.top : Self.designStatusBar
            ZStack(alignment: .top) {
                content.environment(\.tabRootStrip, max(0, statusBar + height + 8 - Tokens.Layout.topInsetDetail))
                strip
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
                    .padding(.top, statusBar)
                    .background(fill.color)
            }
        }
        .ignoresSafeArea()
    }
}

/// Reports the top safe-area inset of the window the view is in.
private struct WindowTopInsetReader: UIViewRepresentable {
    let onChange: (CGFloat) -> Void

    func makeUIView(context: Context) -> Probe { Probe(onChange: onChange) }
    func updateUIView(_ view: Probe, context: Context) { view.onChange = onChange }

    final class Probe: UIView {
        var onChange: (CGFloat) -> Void
        init(onChange: @escaping (CGFloat) -> Void) {
            self.onChange = onChange
            super.init(frame: .zero)
            isUserInteractionEnabled = false
        }
        required init?(coder: NSCoder) { nil }
        override func safeAreaInsetsDidChange() { report() }
        override func didMoveToWindow() { report() }
        private func report() {
            let top = window?.safeAreaInsets.top ?? 0
            DispatchQueue.main.async { [onChange] in onChange(top) }
        }
    }
}
