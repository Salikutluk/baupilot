import Foundation

/// Sendable stand-in for `StatusBadge.Tone`, which is not `Sendable`.
/// docs/ux-review-2-farbe.md FA-3: „Beauftragt“ is running/open (blue), „Vergleichen“ and „Anfragen“ ask for attention
/// (amber).
enum TradeTone: Sendable, Equatable {
    case ordered, attention

    var badgeTone: StatusBadge.Tone {
        switch self {
        case .ordered: return .info
        case .attention: return .warn()
        }
    }
}

/// Sendable stand-in for the `BaupilotIcon` of a document tile.
enum DocIcon: Sendable, Equatable {
    case document, contract, receipt, map

    var symbol: BaupilotIcon {
        switch self {
        case .document: return .document
        case .contract: return .contract
        case .receipt: return .receipt
        case .map: return .map
        }
    }
}

struct AppTabItem: Sendable, Equatable {
    let tab: AppTab
    let label: String
}

struct LoginModel: Sendable, Equatable {
    let features: [String]
    let title: String
    let headline: [String]
    let intro: String
    let emailLabel: String
    let emailPlaceholder: String
    let passwordLabel: String
    let forgot: String
    let submit: String
    let social: String
    let newHere: String
    let create: String
}

struct HomeModel: Sendable {
    struct TradeRow: Sendable {
        let tradeId: String
        let name: String
        let kw: String
        let when: String
        let statusLabel: String
        let tone: TradeTone
    }

    struct DocTile: Sendable {
        let label: String
        let count: String
        let icon: DocIcon
    }

    let projectLabel: String
    let notificationsAria: String
    let hasUnreadNotifications: Bool
    let phaseLabel: String
    let phaseTitle: String
    let progress: Double
    let constructionLabel: String
    let moveInLabel: String
    let trades: [TradeRow]
    let docs: [DocTile]
    let tabs: [AppTabItem]
}

struct ScheduleModel: Sendable {
    struct AskRow: Sendable {
        let name: String
        let sub: String
        let target: AppRoute?
    }

    let moveInLabel: String
    let ariaLabel: String
    let asks: [AskRow]
    /// A real project: the trades with an awarded firm („Beauftragte Firmen“).
    var awarded: [AskRow] = []
    let layout: ScheduleLayout
    let tabs: [AppTabItem]
    /// docs/ux-review-zeitplan.md ZP-1: the list view (the default).
    var list = ScheduleList()
}

struct ProfileModel: Sendable {
    struct Row: Sendable {
        let label: String
        let value: String?
        let isLink: Bool
        let isToggle: Bool
        let checked: Bool?
        /// M9 W2: the user pref a switch stores; nil for the other rows.
        var prefKey: String? = nil
    }

    struct Group: Sendable {
        let title: String
        let rows: [Row]
        /// M10 I-P2: the header link („Alle“ at Benachrichtigungen).
        var link: String?
    }

    let initials: String
    let name: String
    let contact: String
    var groups: [Group]
    /// M10 N4: the saved phone; the prototype's sample until the user saves one.
    var phone = "+49 170 1234567"
    /// M10 „Foto ändern“: the profile photo and its modification date (a new photo is a new model); none shows the initials.
    var photo: URL?
    var photoStamp: Date?
}

enum DocumentKind: String, Sendable, Equatable { case offer, contract, invoice, plan }

enum NotificationKind: String, Sendable, Equatable { case frist, geld, angebot, termin }

struct LabeledValue: Sendable, Equatable {
    let label: String
    let value: String
}

struct GewerkModel: Sendable {
    struct OfferRow: Sendable, Equatable {
        let id: String
        let firm: String
        let meta: String
        let price: String
        let best: Bool
        let pending: Bool
        let target: AppRoute?
    }

    struct Step: Sendable, Equatable {
        let label: String
        let done: Bool
    }

    let tradeId: String
    let title: String
    let statusLabel: String
    let phaseLabel: String
    let facts: [LabeledValue]
    let offersHeading: String
    let offersSummary: String
    let offers: [OfferRow]
    let bestLabel: String
    let stepsHeading: String
    let steps: [Step]
    let compareLabel: String
    let compareTarget: AppRoute?
    let addLabel: String
    let moreLabel: String
    /// A real project: the firm the trade is awarded to; the chip names it and its offer row says „Beauftragt“.
    var awardedFirm: String? = nil
    /// A real project with exactly one offer and nothing awarded yet: the offer the bottom button awards instead of
    /// opening the comparison (which needs two offers), and the question its confirmation asks.
    var awardOfferId: String? = nil
    var awardTitle: String? = nil
}

struct PendingOffer: Sendable, Equatable {
    let firm: String
    let text: String
    /// M9 W5: the offer "Erinnern" reminds the firm about.
    var offerId: String = ""
}

struct CompareModel: Sendable {
    struct Column: Sendable, Equatable {
        let offerId: String
        let name: String
        let best: Bool
        let target: AppRoute?
    }

    struct Row: Sendable, Equatable {
        let label: String
        let a: String
        let b: String
        let strong: Bool
        let highlighted: Bool
        /// One value per column; the demo's two columns are `[a, b]`.
        var values: [String] { all ?? [a, b] }
        var all: [String]? = nil
    }

    let tradeId: String
    let title: String
    let subtitle: String
    let deadlineNote: String
    let tableLabel: String
    let columns: [Column]
    let rows: [Row]
    let note: String
    let pending: PendingOffer?
    let remindLabel: String
    let askLabel: String
    let awardLabel: String
    /// M9 W7/W8: the offer the award button awards and "Rückfrage" asks about (the best column).
    var awardOfferId: String? = nil
    /// The question of the confirmation when the button is too short to name the firm.
    var awardTitle: String? = nil
    /// A real project: the owner picks the offer in an „Auswahl“ row; nothing is preselected and the award and
    /// „Rückfrage“ act on that pick (`awardOfferId` stays nil).
    var selectable = false
}

struct DocumentsModel: Sendable {
    struct Filter: Sendable, Equatable {
        let text: String
        let kind: DocumentKind?
    }

    struct Banner: Sendable, Equatable {
        let title: String
        let sub: String
        let amount: String
        /// M10 A-P5: the invoice the hint opens.
        var documentId: String?
    }

    struct Row: Sendable, Equatable {
        let id: String
        let kind: DocumentKind
        let title: String
        let meta: String
        let amount: String?
        let target: AppRoute?
        /// M9 W1: the firm the document comes from (viewer issuer or offer firm); searched with title and meta.
        var firm: String? = nil
    }

    let kicker: String
    let title: String
    let countBadge: String
    let addLabel: String
    let searchLabel: String
    let searchPlaceholder: String
    let filtersLabel: String
    let filters: [Filter]
    let initialFilter: Int
    /// `nil` for a real project (M10 A-P8): the prototype's invoice hint belongs to the demo.
    let banner: Banner?
    let recentLabel: String
    let byTradeLabel: String
    var rows: [Row]

    /// UX-7: the filter of a Home tile's category („Angebote“ → „Angebote 7“); „Alle“ when there is none.
    func filterIndex(category: String) -> Int {
        filters.firstIndex { $0.kind != nil && $0.text.hasPrefix(category + " ") } ?? 0
    }

    /// Index 0 shows all; index i >= 1 the kind of filter i; an index out of range shows all. A non-blank `query`
    /// (M9 W1) keeps the rows whose title, firm or meta contain it, ignoring case.
    func rows(filter: Int, query: String = "") -> [Row] {
        let kind = filters.indices.contains(filter) ? filters[filter].kind : nil
        let needle = query.trimmingCharacters(in: .whitespaces)
        return rows.filter { row in
            (kind == nil || row.kind == kind)
                && (needle.isEmpty || [row.title, row.firm ?? "", row.meta].contains { $0.localizedCaseInsensitiveContains(needle) })
        }
    }
}

struct DocViewerModel: Sendable {
    struct Line: Sendable, Equatable {
        let pos: String
        let text: String
        let sum: String
    }

    let id: String
    let title: String
    let subtitle: String
    let pageLabel: String
    let pageFooter: String
    let issuerName: String
    let issuerAddress: String
    let number: String
    let reference: String
    let lines: [Line]
    let totalLabel: String
    let total: String
    let facts: [LabeledValue]
    let compareLabel: String
    let compareTarget: AppRoute?
    let shareLabel: String
}

struct NotificationsModel: Sendable {
    struct Item: Sendable, Equatable {
        let id: String
        let kind: NotificationKind
        let title: String
        let text: String
        let when: String
        let unread: Bool
        let target: NavigationTarget?
    }

    struct Group: Sendable, Equatable {
        let title: String
        let items: [Item]
    }

    let title: String
    let markAllLabel: String
    let groups: [Group]
    let unreadCount: Int
}

struct AppData: Sendable {
    let login: LoginModel
    let home: HomeModel
    var schedule: ScheduleModel
    let profile: ProfileModel
    let tradeNames: [String: String]
    let routeTitles: RouteTitles
    let trades: [String: GewerkModel]
    let comparisons: [String: CompareModel]
    let documents: DocumentsModel
    let viewers: [String: DocViewerModel]
    let notifications: NotificationsModel
    let inspections: InspectionsModel
    let defectsBoard: DefectsBoardModel
    /// Elements screen by trade id (only `windows` has one).
    let inspectionElements: [String: ElementsModel]
    /// Step screen by its route (only the step of the `now` element).
    let inspectionSteps: [AppRoute: StepModel]
    let defectForm: DefectFormModel
    /// Sign-off screen by trade id (only `windows` has one).
    let signOffs: [String: SignOffModel]
    /// Protocol screen by trade id (earthworks, shell, carpentry).
    let tradeProtocols: [String: TradeProtocolModel]
    /// Electrical overview by trade id (only `electrical`).
    let electricalOverviews: [String: ElectricalOverviewModel]
    /// Check screens by their route.
    let measureChecks: [AppRoute: MeasureCheckModel]
    let roomChecks: [AppRoute: RoomCheckModel]
    let panelChecks: [AppRoute: PanelCheckModel]
    let smokeChecks: [AppRoute: SmokeCheckModel]
    /// M6 overviews by trade id (plumbing, screed, tiles, painting).
    let tradeOverviews: [String: TradeOverviewModel]
    /// M6 check screens by their route.
    let slopeChecks: [AppRoute: SlopeCheckModel]
    let pressureChecks: [AppRoute: PressureCheckModel]
    let flatnessChecks: [AppRoute: FlatnessCheckModel]
    let readinessChecks: [AppRoute: ReadinessCheckModel]
    let objectChecks: [AppRoute: ObjectCheckModel]
    let tileChecks: [AppRoute: TileCheckModel]
    let paintChecks: [AppRoute: PaintCheckModel]
    /// M10 A-P3: „light“, „dark“ or „system“; `RootView` applies it to every screen.
    var appearance = "system"
    /// The repository's clock at load (MA-22c: „Behoben am“ is refused after this day).
    var now = Date()
    /// MA-21a/b, DM-2/3: „Heute wichtig“ and the Abnahmen badge (every project).
    var important: [ImportantItem] = []
    /// FE-5: `important` with the due installments.
    var importantWithCosts: [ImportantItem] = []
    var inspectionsBadge = 0
    /// M10 A-P10: the device has no project; the logged-in app shows the empty state (the rest is the fixture).
    var noProject = false
    /// What is stored about each document, for the form that files it.
    var documentDetails: [String: DocumentDetails] = [:]
    /// The trade ids by phase.
    var tradeOrder: [String] = []
    /// docs/gewerk-erledigt.md: the done trades (menu „Wieder öffnen“) and each trade's following open trades by name.
    var doneTrades: Set<String> = []
    var followers: [String: [String]] = [:]
    /// Created project: the inspection per trade and the defect form per step; empty for the demo project.
    var projectInspections: [String: ProjectInspectionModel] = [:]
    var defectForms: [AppRoute: DefectFormModel] = [:]
    /// docs/kosten-endpreis.md: the cost overview of the active project.
    var costs = CostSummary.empty
    /// docs/eigenleistung.md: the Eigenleistung trades (screen 58) by id.
    var selfTrades: [String: SelfTradeModel] = [:]
    /// M10 A-P8: a created or synced project (KO-A6: only there the sign-off asks for the final price).
    var realProject = false
    /// docs/haus-fragen.md: the optional trades (Gewerk-Menü „Fest einplanen“).
    var optionalTrades: Set<String> = []
    /// docs/ux-review-onboarding.md OB-35a/b: the Zeitplan shows „Zeitplan an Ihr Haus anpassen“.
    var showsHausCard = false
    /// docs/ux-review-2-erster-start.md ES-1: `nil` hides the card (demo, older or joined projects, hidden, done).
    var firstSteps: FirstSteps?
    /// docs/eigene-pruefpunkte.md: the saved own points by trade, and the street for screen 59's subtitle.
    var ownPoints: [String: [OwnPoint]] = [:]
    var projectStreet = ""

    /// Fixed iOS content width of the schedule chart (not measured).
    private static let chartWidth: CGFloat = 350

    nonisolated static func load(from repo: BackendRepository) async throws -> AppData {
        let loginText = try await repo.screenText("Login", as: LoginScreenText.self)
        let homeText = try await repo.screenText("Home", as: HomeScreenText.self)
        let zeitplanText = try await repo.screenText("Zeitplan", as: ZeitplanScreenText.self)
        let profilText = try await repo.screenText("Profil", as: ProfilScreenText.self)
        let project = try await repo.project()
        let trades = try await repo.trades()
        let schedule = try await repo.schedule()
        let documents = try await repo.documents()
        let gewerkText = try await repo.screenText("Gewerk", as: GewerkScreenText.self)
        let dokumenteText = try await repo.screenText("Dokumente", as: DokumenteScreenText.self)
        _ = try await repo.screenText("DokViewer", as: EmptyScreenText.self)
        _ = try await repo.screenText("Vergleich", as: EmptyScreenText.self)
        _ = try await repo.screenText("Mitteilungen", as: EmptyScreenText.self)
        let offers = try await repo.offers(tradeId: nil)
        let notificationGroups = try await repo.notifications()
        var comparisonsByTrade: [String: Comparison] = [:]
        for trade in trades {
            if let comparison = try await repo.comparison(tradeId: trade.id) {
                comparisonsByTrade[trade.id] = comparison
            }
        }
        let viewerIds = Set(documents.items.filter { $0.viewer != nil }.map(\.id))
        // M9 W9: the drawn page of the fixture, else the real PDF; a document with neither has no link.
        var links: [String: AppRoute] = [:]
        for id in await repo.documentFiles() { links[id] = .pdf(source: .document, id: id) }
        for id in viewerIds { links[id] = .document(id: id) }

        let gewerkeText = try await repo.screenText("AbnGewerke", as: TabsScreenText.self)
        let maengelText = try await repo.screenText("AbnMaengel", as: TabsScreenText.self)
        for name in ["AbnElemente", "AbnPruefung", "AbnMangel", "AbnSignatur"] {
            _ = try await repo.screenText(name, as: EmptyScreenText.self)
        }
        for name in earlyTradeScreens {
            _ = try await repo.screenText(name, as: EmptyScreenText.self)
        }
        for name in laterTradeScreens {
            _ = try await repo.screenText(name, as: EmptyScreenText.self)
        }
        let overview = try await repo.inspectionSlice(InspectionOverview.self, at: ["overview"])
        let elementsCheck = try await repo.windowsCheck("elements", as: ElementsCheck.self)
        let stepCheck = try await repo.windowsCheck(fixtureStepKey, as: StepCheck.self)
        let formCheck = try await repo.windowsCheck("defectF2", as: DefectFormCheck.self)
        let signatureCheck = try await repo.windowsCheck("signature", as: SignatureCheck.self)
        let defects = try await repo.defects()
        let resolved = try await repo.resolvedDefects()
        let now = try await repo.now()
        let designNow = try await repo.designNow()
        let steps = try await repo.steps()
        let preferences = await repo.preferences()
        let saved = await repo.savedProfile()
        let appearance = await repo.appearance()
        let avatar = await repo.avatar()
        // M10 A-P8: a real project shows its own record and counts instead of the prototype's texts.
        let flags = await repo.planFlags()
        let real = await repo.isDemoProject()
            ? nil : RealProject(
                project: project, documents: documents, trades: trades, offers: offers, awarded: await repo.awardedFirms())
        let toggleIndex = Counter()
        let unread = notificationGroups.reduce(0) { $0 + $1.items.filter(\.unread).count }

        let tradeNames = Dictionary(trades.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        // docs/gewerke-verwalten.md: a real project without trades has no phase title.
        guard let phaseTitle = tradeNames[project.phase.tradeId] ?? (real != nil ? "" : nil) else {
            throw RepositoryError.decoding("project.phase.tradeId")
        }

        let views = [
            ScreenCopy.AbnGewerke.tradesView,
            String(format: ScreenCopy.AbnGewerke.defectsViewFormat, defects.count),
        ]
        let fixtureInspections = try inspectionsModel(overview, tabs: gewerkeText.tabs, views: views)
        let defectsBoard = try defectsBoardModel(
            defects, tabs: maengelText.tabs, views: views, resolvedCount: resolved.count, real: real != nil)
        // M9 F2: the fixture models are the baseline the captured steps are laid over.
        let (fixtureElements, stepRoute) = try elementsModel(elementsCheck)
        let step = try stepModel(
            stepCheck, route: stepRoute, statusLabels: overview.statusLabels, path: "\(checksPath).\(fixtureStepKey)",
            elementTitle: true)
        let okLabel = try statusLabel("ok", in: overview.statusLabels)
        let openLabel = try statusLabel("open", in: overview.statusLabels)
        let stepLabels = labels(of: step)
        let elements = LiveStatus.elements(
            fixtureElements, steps: steps, total: stepLabels.count, okLabel: okLabel, openLabel: openLabel)
        var stepScreens = LiveStatus.stepScreens(
            step, elements: fixtureElements, steps: steps, labels: stepLabels, okLabel: okLabel, openLabel: openLabel)
        // M10 N1 (I-D33): every other window step check (fixtures/n1-content.json) is built the same way.
        for key in try await stepCheckKeys(repo, tradeId: windowsId) where key != fixtureStepKey {
            let path = "\(checksPath).\(key)"
            let check = try await repo.windowsCheck(key, as: StepCheck.self)
            guard let number = positiveNumber(check.current.n) else { throw RepositoryError.decoding("\(path).current") }
            let elementId = key.hasPrefix("step") ? String(key.dropFirst(4)) : key
            let model = try stepModel(
                check, route: .inspectionStep(tradeId: windowsId, elementId: elementId, step: number),
                statusLabels: overview.statusLabels, path: path, elementTitle: true)
            stepScreens.merge(
                LiveStatus.stepScreens(
                    model, elements: fixtureElements, steps: steps, labels: labels(of: model), okLabel: okLabel,
                    openLabel: openLabel)
            ) { fixture, _ in fixture }
        }
        guard let berlin = TimeZone(identifier: "Europe/Berlin") else { throw RepositoryError.fixtureMissing("Europe/Berlin") }
        let designInspections = LiveStatus.inspections(
            fixtureInspections, steps: steps, elements: elements, today: CalendarDay.from(now, timeZone: berlin),
            todayLabel: try statusLabel("today", in: overview.statusLabels))
        let form = try defectFormModel(formCheck, now: now, designNow: designNow)
        let signOff = try signOffModel(signatureCheck)
        // Created project: its inspections come from the check lists and its own records.
        // docs/eigene-pruefpunkte.md: the own points by trade (screen 14, the Prüfungen of a created project, screen 59).
        let ownPoints = OwnPoint.byTrade(steps)
        let own = real == nil ? nil : ProjectInspections(
            checklists: try ProjectChecklists.bundled().hidingBasementSealing(flags.basement == "no"), project: project, trades: trades, firms: await repo.awardedFirms(), defects: defects,
            steps: steps, overview: overview, okLabel: okLabel, defectLabel: try statusLabel("defect", in: overview.statusLabels),
            openLabel: openLabel,
            today: now.formatted(Date.VerbatimFormatStyle(
                format: "\(day: .twoDigits).\(month: .twoDigits).\(year: .defaultDigits)", timeZone: berlin,
                calendar: Calendar(identifier: .gregorian))),
            documentTitles: Dictionary(documents.items.map { ($0.id, $0.title) }, uniquingKeysWith: { first, _ in first }))
        var inspectionsModel = designInspections
        if let own {
            inspectionsModel.rows = try own.rows(
                label: { try statusLabel($0, in: overview.statusLabels) }, text: { try iosText($0, "inspections.overview.rows.sub") })
        }
        let early = try await earlyTrades(repo, overview: overview, steps: steps)
        let later = try await laterTrades(
            repo, overview: overview, earlyRoutes: Set(early.checkTitles.keys).union(early.steps.keys), steps: steps)
        let windowStepRoutes = Set(stepScreens.keys)
        stepScreens.merge(early.steps) { first, _ in first }
        stepScreens.merge(later.steps) { first, _ in first }
        if let own { stepScreens = own.stepScreens() }

        let homeTabs = try tabItems(homeText.tabs, in: "Home")
        let routeTitles = RouteTitles(
            tabLabels: Dictionary(homeTabs.map { ($0.tab, $0.label) }, uniquingKeysWith: { first, _ in first }),
            tradeNames: tradeNames,
            documentTitles: Dictionary(
                documents.items.map { ($0.id, $0.title) }, uniquingKeysWith: { first, _ in first }),
            compareTitle: RouteTitles.compareTitle,
            notificationsTitle: ScreenCopy.notificationsTitle,
            inspectionTitles: own != nil ? tradeNames : Dictionary(
                overview.rows.map { ($0.tradeId, $0.name) }, uniquingKeysWith: { first, _ in first }),
            stepTitles: stepScreens.mapValues(\.title),
            newDefectTitle: ScreenCopy.AbnMangel.title,
            signOffTitles: own?.signOffs().mapValues(\.title) ?? [signOff.inspectionId: signOff.title],
            checkTitles: early.checkTitles.merging(later.checkTitles) { first, _ in first },
            inspectionBackLabels: Dictionary(
                uniqueKeysWithValues: ScreenCopy.TradeOverview.backLabels.map {
                    (AppRoute.inspection(tradeId: $0.key), $0.value)
                }))

        var data = AppData(
            login: LoginModel(
                features: loginText.features, title: loginText.title, headline: loginText.headline,
                intro: loginText.intro, emailLabel: loginText.emailLabel,
                emailPlaceholder: loginText.emailPlaceholder, passwordLabel: loginText.passwordLabel,
                forgot: loginText.forgot, submit: loginText.submit, social: loginText.social,
                newHere: loginText.newHere, create: loginText.create),
            home: HomeModel(
                projectLabel: real?.projectLabel ?? homeText.projectLabel,
                // M9 W6: the bell follows the unread notifications; the fixture text keeps its wording.
                notificationsAria: LiveStatus.withNumbers(homeText.notificationsAria, unread),
                hasUnreadNotifications: unread > 0,
                phaseLabel: real?.phaseLabel ?? homeText.phaseLabel,
                phaseTitle: phaseTitle,
                progress: Double(project.phase.progressPercent) / 100,
                constructionLabel: real?.constructionLabel ?? homeText.constructionLabel,
                moveInLabel: real?.moveInLabel ?? homeText.moveInLabel,
                trades: try real?.homeTrades() ?? homeText.trades.map { trade in
                    HomeModel.TradeRow(
                        tradeId: trade.tradeId, name: trade.name, kw: trade.kw, when: trade.when,
                        statusLabel: trade.statusLabel,
                        tone: ScreenCopy.Home.tradeTones[trade.tradeId] ?? ScreenCopy.Home.defaultTradeTone)
                },
                docs: homeText.docs.enumerated().map { index, doc in
                    HomeModel.DocTile(
                        label: doc.label, count: real?.count(of: doc.label) ?? doc.count,
                        icon: index < ScreenCopy.Home.docIcons.count ? ScreenCopy.Home.docIcons[index] : .document)
                },
                tabs: try tabItems(homeText.tabs, in: "Home")),
            schedule: ScheduleModel(
                moveInLabel: real?.moveInLabel ?? zeitplanText.moveInLabel,
                ariaLabel: real != nil ? ScreenCopy.RealProject.scheduleAria : zeitplanText.ariaLabel,
                asks: try real?.asks() ?? schedule.asks.map { ask in
                    ScheduleModel.AskRow(
                        name: ask.name, sub: ask.sub,
                        target: try RouteParser.route(ask.target, field: "schedule.asks.target"))
                },
                awarded: real?.awardedRows() ?? [],
                layout: ScheduleLayout.make(
                    trades: trades, schedule: real?.schedule(schedule, now: now) ?? schedule, chartWidth: chartWidth,
                    optional: flags.optional),
                tabs: try tabItems(zeitplanText.tabs, in: "Zeitplan")),
            profile: ProfileModel(
                initials: saved.map { SavedProfile.initials($0.name) } ?? project.owner.initials,
                name: saved?.name ?? project.owner.name,
                contact: project.owner.email + ScreenCopy.Profil.contactSeparator + project.owner.role,
                groups: profilText.groups.map { group in
                    ProfileModel.Group(
                        title: group.title,
                        rows: group.rows.map {
                            let key = $0.isToggle ? LocalRepository.preferenceKeys[safe: toggleIndex.next()] : nil
                            // M10 A-P3: the Darstellung row names a chosen appearance.
                            let chosen = $0.label == ScreenCopy.Profil.appearanceRow
                                ? ScreenCopy.Profil.appearances.first { $0.1 == appearance && appearance != "system" }?.0 : nil
                            return ProfileModel.Row(
                                label: $0.label, value: chosen ?? real?.profileValue(group.title, $0.label) ?? $0.value, isLink: $0.isLink,
                                isToggle: $0.isToggle, checked: key.flatMap { preferences[$0] } ?? $0.checked, prefKey: key)
                        } + (real != nil && group.title == ScreenCopy.RealProject.profileGroup
                            // docs/ux-review-onboarding.md OB-35c: the questions again, in every real project.
                            ? [ProfileModel.Row(label: HausCopy.profileRow, value: nil, isLink: true, isToggle: false, checked: nil)] : []),
                        link: group.link)
                },
                phone: saved?.phone ?? "+49 170 1234567",
                photo: avatar,
                photoStamp: avatar.flatMap { try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate }),
            tradeNames: tradeNames,
            routeTitles: routeTitles,
            trades: try gewerkModels(
                trades: trades, offers: offers, steps: gewerkText.steps,
                comparisonTradeIds: Set(comparisonsByTrade.keys), links: links, real: real),
            comparisons: try compareModels(
                comparisonsByTrade, offers: offers, links: links, realTradeNames: real == nil ? nil : tradeNames),
            documents: withFirms(
                try documentsModel(
                    documents, text: dokumenteText, links: links, real: real,
                    title: try tabItems(dokumenteText.tabs, in: "Dokumente").first { $0.tab == .documents }?.label),
                items: documents.items, offers: offers),
            viewers: try viewerModels(documents.items, comparisonTradeIds: Set(comparisonsByTrade.keys)),
            notifications: try notificationsModel(notificationGroups),
            inspections: inspectionsModel,
            defectsBoard: defectsBoard,
            inspectionElements: [elements.tradeId: LiveStatus.floorMore(
                elements, okLabel: okLabel, defectLabel: try statusLabel("defect", in: overview.statusLabels),
                openLabel: openLabel, stepRoutes: windowStepRoutes)],
            inspectionSteps: stepScreens,
            defectForm: form,
            signOffs: (own?.signOffs() ?? [signOff.inspectionId: signOff]).reduce(into: [:]) { out, entry in
                out[entry.key] = entry.value.adding(ownPoints[entry.key] ?? [])
            },
            tradeProtocols: early.protocols,
            electricalOverviews: early.electrical.mapValues {
                LiveStatus.electrical($0, steps: steps, tone: ScreenCopy.ElUebersicht.tone(statusLabel:))
            },
            measureChecks: early.measure,
            roomChecks: early.room,
            panelChecks: early.panel,
            smokeChecks: LiveValues.apply(early.smoke, steps, LiveValues.smoke),
            tradeOverviews: later.overviews.mapValues {
                LiveStatus.overview($0, steps: steps, tone: ScreenCopy.TradeOverview.tone(statusLabel:))
            },
            slopeChecks: later.slope,
            pressureChecks: LiveValues.apply(later.pressure, steps, LiveValues.pressure),
            flatnessChecks: later.flatness,
            readinessChecks: LiveValues.apply(later.readiness, steps, LiveValues.readiness),
            objectChecks: later.object,
            tileChecks: LiveValues.apply(later.tile, steps, LiveValues.tiles),
            paintChecks: LiveValues.apply(later.paint, steps, LiveValues.paint))
        data.appearance = appearance
        data.now = now
        // docs/ux-review-2-demo.md DM-2–4: every project, the demo included.
        data.important = TodayImportant.items(defects: defects, rows: data.inspections.rows)
        data.inspectionsBadge = TodayImportant.badge(defects: defects, rows: data.inspections.rows)
        data.projectInspections = own?.models() ?? [:]
        data.defectForms = own?.defectForms(form) ?? [:]
        data.documentDetails = Dictionary(documents.items.map { item in
            let offer = offers.first { $0.documentId == item.id }
            let price = offer?.price ?? item.amount ?? ""
            return (item.id, DocumentDetails(
                kind: item.kind, tradeId: item.tradeId, firm: offer?.firm ?? "",
                amount: price == DocumentDetails.missingPrice ? "" : price))
        }, uniquingKeysWith: { first, _ in first })
        data.tradeOrder = trades.sorted { $0.phase < $1.phase }.map(\.id)
        data.doneTrades = Set(trades.filter { $0.scheduleState == PlanShift.done }.map(\.id))
        data.followers = Dictionary(trades.map { trade in (trade.id, PlanShift.followers(trades, of: trade.id).map(\.name)) }) { first, _ in first }
        // docs/haus-fragen.md: an optional trade is not part of the forecast.
        var costInputs = try await repo.costInputs()
        let optionalCosts = CostModel.optional(costInputs, ids: flags.optional)
        costInputs.trades.removeAll { flags.optional.contains($0.id) }
        data.costs = CostModel.summary(costInputs)
        data.costs.optional = optionalCosts
        // FE-5: due installments, shown only to roles that see costs (the shell picks).
        data.importantWithCosts = TodayImportant.items(
            defects: defects, rows: data.inspections.rows,
            payments: TodayImportant.payments(data.costs.trades, today: DueLabels.isoDay(now)))
        // ZP-2: the awarded firm per trade (demo and real project), Eigenleistung from the cost inputs.
        let firms = Dictionary(
            costInputs.offers.filter { costInputs.awardedOfferIds.contains($0.id) }.map { ($0.tradeId, $0.firm) },
            uniquingKeysWith: { first, _ in first })
        data.schedule.list = ScheduleList.make(
            trades: trades, states: Dictionary(data.schedule.layout.rows.map { ($0.tradeId, $0.state) }, uniquingKeysWith: { a, _ in a }),
            optional: flags.optional, selfPerformed: Set(costInputs.selfTrades.keys), firms: firms,
            start: RealProject.month(project.constructionStart), today: real?.schedule(schedule, now: now).todayMonth ?? schedule.todayMonth)
        data.optionalTrades = flags.optional
        data.realProject = real != nil
        data.showsHausCard = await repo.hausCard()
        data.firstSteps = await repo.firstSteps()
        data.ownPoints = ownPoints
        data.projectStreet = project.address.split(separator: ",").first.map { $0.trimmingCharacters(in: .whitespaces) } ?? ""
        data.selfTrades = Dictionary(data.costs.trades.filter { $0.kind == .selfPerformed }.compactMap { cost in
            trades.first { $0.id == cost.tradeId }.map { trade in
                (cost.tradeId, SelfTradeModel(
                    tradeId: cost.tradeId, name: cost.name, phaseLabel: String(localized: "Phase \(trade.phase) · \(trade.name)"),
                    // The demo's weeks are the prototype's (EL-A2); a real project counts from its Baubeginn.
                    window: real == nil ? CostCopy.selfSampleWindow : real?.weeks(of: trade) ?? CostCopy.noValue,
                    materialCents: cost.materialCents, estimateCents: cost.estimateCents,
                    material: data.costs.expenses.filter { $0.tradeId == cost.tradeId }))
            }
        }) { first, _ in first }
        return data
    }

    // MARK: - M4 inspection models

    private nonisolated static let windowsId = "windows"
    private nonisolated static let checksPath = "inspections.byTrade.windows.checks"
    private nonisolated static let statusLabelsPath = "inspections.overview.statusLabels"

    /// The iOS side of a `PlatformText`; a null there is a decoding error at `path` (D16).
    private nonisolated static func iosText(_ text: PlatformText, _ path: String) throws -> String {
        guard let value = text.value else { throw RepositoryError.decoding(path) }
        return value
    }

    private nonisolated static func inspectionsTitle(_ tabs: [TabText], screen: String) throws -> String {
        guard let item = try tabItems(tabs, in: screen).first(where: { $0.tab == .inspections }) else {
            throw RepositoryError.decoding("screens.\(screen).ios.tabs")
        }
        return item.label
    }

    private nonisolated static func statusLabel(_ key: String, in labels: [String: PlatformText]) throws -> String {
        guard let text = labels[key] else { throw RepositoryError.decoding(statusLabelsPath) }
        return try iosText(text, statusLabelsPath)
    }

    private nonisolated static func inspectionsModel(
        _ overview: InspectionOverview, tabs: [TabText], views: [String]
    ) throws -> InspectionsModel {
        InspectionsModel(
            title: try inspectionsTitle(tabs, screen: "AbnGewerke"),
            templatesLabel: ScreenCopy.AbnGewerke.templatesLabel,
            views: views,
            viewsLabel: ScreenCopy.AbnGewerke.viewsLabel,
            rows: try overview.rows.map { row in
                guard let status = InspectionStatus(rawValue: row.status) else {
                    throw RepositoryError.decoding("inspections.overview.rows.status")
                }
                return InspectionTradeRow(
                    tradeId: row.tradeId, name: row.name,
                    subtitle: try iosText(row.sub, "inspections.overview.rows.sub"),
                    status: status,
                    statusLabel: try statusLabel(row.status, in: overview.statusLabels),
                    target: try RouteParser.route(row.route, field: "inspections.overview.rows.route"))
            })
    }

    private nonisolated static func defectsBoardModel(
        _ defects: [Defect], tabs: [TabText], views: [String], resolvedCount: String, real: Bool = false
    ) throws -> DefectsBoardModel {
        DefectsBoardModel(
            title: try inspectionsTitle(tabs, screen: "AbnMaengel"),
            templatesLabel: ScreenCopy.AbnMaengel.templatesLabel,
            views: views,
            viewsLabel: ScreenCopy.AbnMaengel.viewsLabel,
            cards: try defects.map { defect in
                guard let urgency = DefectUrgency(rawValue: defect.urgency) else {
                    throw RepositoryError.decoding("defects.urgency")
                }
                return DefectCard(
                    id: defect.id, trade: try iosText(defect.trade, "defects.trade"), title: defect.title,
                    dueLabel: defect.dueLabel, meta: defect.meta, urgency: urgency,
                    // docs/ux-review-2-demo.md DM-1: every open card, the demo included.
                    showsActions: true)
            },
            remindLabel: ScreenCopy.AbnMaengel.remindLabel,
            resolveLabel: ScreenCopy.AbnMaengel.resolveLabel,
            resolvedLabel: ScreenCopy.AbnMaengel.resolvedLabel,
            resolvedCount: resolvedCount)
    }

    /// The elements model and the route of its single `now` element (the step screen's key).
    private nonisolated static func elementsModel(_ check: ElementsCheck) throws -> (ElementsModel, AppRoute) {
        let path = "\(checksPath).elements"
        let progress: [ElementStatus] = try check.progress.map { raw in
            guard let status = ElementStatus(rawValue: raw), status != .now else {
                throw RepositoryError.decoding("\(path).progress")
            }
            return status
        }
        let legend = try check.summary.map { entry -> ElementsModel.LegendEntry in
            guard let status = ElementStatus(rawValue: entry.status), status != .now else {
                throw RepositoryError.decoding("\(path).summary.status")
            }
            return ElementsModel.LegendEntry(status: status, label: try iosText(entry.label, "\(path).summary.label"))
        }
        let floors = try check.floors.map { floor in
            ElementsModel.FloorSection(
                title: floor.title, moreLabel: floor.more,
                items: try floor.items.map { item in
                    guard let status = ElementStatus(rawValue: item.status) else {
                        throw RepositoryError.decoding("\(path).floors.items.status")
                    }
                    return ElementsModel.ElementRow(
                        id: item.id, room: item.room, type: item.type, label: item.label, status: status,
                        target: try RouteParser.route(item.route, field: "\(path).floors.items.route"))
                })
        }
        let current = floors.flatMap(\.items).filter { $0.status == .now }
        guard current.count == 1, let next = current[0].target, case .inspectionStep = next else {
            throw RepositoryError.decoding("\(path).floors")
        }
        let model = ElementsModel(
            tradeId: windowsId,
            title: check.title,
            subtitle: try iosText(check.subtitle, "\(path).subtitle"),
            counter: try iosText(check.counter, "\(path).counter"),
            guideLinkLabel: ScreenCopy.AbnElemente.guideLinkLabel,
            progress: progress,
            legend: legend,
            floors: floors,
            nextLabel: try iosText(check.nextLabel, "\(path).nextLabel"),
            nextTarget: next)
        return (model, next)
    }

    /// The window step of the prototype (F8, step 3); the N1 steps of the other windows sit beside it.
    private nonisolated static let fixtureStepKey = "stepF8"
    private nonisolated static let stepScreen = "AbnPruefung"

    /// The step screen of `check` at `path`. A window step (`elementTitle`) names its element first: "F8 · Schlafen", or
    /// "F4" alone (N1, no room in the fixture). The fixture step has two photo texts; an N1 step may have one, which
    /// then labels both tiles.
    private nonisolated static func stepModel(
        _ check: StepCheck, route: AppRoute, statusLabels: [String: PlatformText], path: String, elementTitle: Bool
    ) throws -> StepModel {
        guard case let .inspectionStep(_, elementId, stepNumber) = route,
            let currentNumber = positiveNumber(check.current.n), currentNumber == stepNumber,
            !elementTitle || check.title == elementId || check.title.hasPrefix("\(elementId) · ")
        else { throw RepositoryError.decoding(path) }
        let photoCounts = path == "\(checksPath).\(fixtureStepKey)" ? 2...2 : 1...2
        guard photoCounts.contains(check.current.photos.count), let firstPhoto = check.current.photos.first,
            let lastPhoto = check.current.photos.last
        else { throw RepositoryError.decoding("\(path).current.photos") }
        return StepModel(
            route: route,
            counter: try iosText(check.counter, "\(path).counter"),
            title: check.title,
            subtitle: try iosText(check.subtitle, "\(path).subtitle"),
            done: try check.done.map {
                StepModel.Done(label: $0.label, meta: try iosText($0.meta, "\(path).done.meta"))
            },
            current: StepModel.Current(
                n: currentNumber, title: check.current.title, text: check.current.text,
                photoCaption: firstPhoto, addPhotoLabel: lastPhoto),
            guideLabel: ScreenCopy.AbnPruefung.guideLabel,
            defectLabel: try statusLabel("defect", in: statusLabels),
            okLabel: try statusLabel("ok", in: statusLabels),
            next: try check.next.map { entry in
                guard let number = positiveNumber(entry.n) else { throw RepositoryError.decoding(path) }
                return StepModel.Next(n: number, label: try iosText(entry.label, "\(path).next.label"))
            },
            defectTarget: .newDefect)
    }

    private nonisolated static func labels(of step: StepModel) -> [String] {
        step.done.map(\.label) + [step.current.title] + step.next.map(\.label)
    }

    /// The keys of `tradeId`'s checks whose `screen` is AbnPruefung, sorted.
    private nonisolated static func stepCheckKeys(_ repo: BackendRepository, tradeId: String) async throws -> [String] {
        guard case let .object(checks) = try await repo.inspectionSlice(JSONValue.self, at: ["byTrade", tradeId, "checks"])
        else { return [] }
        return checks.keys.sorted().filter { key in
            guard case let .object(members)? = checks[key], case let .string(screen)? = members["screen"] else { return false }
            return screen == stepScreen
        }
    }

    /// M10 N1 (I-D33): a check of another trade shown on the step screen (AbnPruefung). Its steps are
    /// `inspection/<trade>/<check>/step/<n>`, so recording, photos and "In Ordnung → next step" work as for a window.
    private nonisolated static func checkStepScreens(
        _ repo: BackendRepository, tradeId: String, key: String, steps: [LiveStep], overview: InspectionOverview
    ) async throws -> [AppRoute: StepModel] {
        let path = "\(tradePath(tradeId)).checks.\(key)"
        let check = try await repo.tradeCheck(tradeId, key, as: StepCheck.self)
        guard let number = positiveNumber(check.current.n) else { throw RepositoryError.decoding("\(path).current") }
        let model = try stepModel(
            check, route: .inspectionStep(tradeId: tradeId, elementId: key, step: number),
            statusLabels: overview.statusLabels, path: path, elementTitle: false)
        return LiveStatus.stepScreens(
            model, elements: nil, steps: steps, labels: labels(of: model),
            okLabel: try statusLabel("ok", in: overview.statusLabels),
            openLabel: try statusLabel("open", in: overview.statusLabels))
    }

    /// M9 F1: the options count from `now`; the frozen default Frist is matched against the design day `designNow`.
    private nonisolated static func defectFormModel(
        _ check: DefectFormCheck, now: Date, designNow: Date
    ) throws -> DefectFormModel {
        let path = "\(checksPath).defectF2"
        guard let severity = check.severity.options.firstIndex(of: check.severity.selected) else {
            throw RepositoryError.decoding("\(path).severity")
        }
        guard let berlin = TimeZone(identifier: "Europe/Berlin") else {
            throw RepositoryError.fixtureMissing("Europe/Berlin")
        }
        let base = CalendarDay.from(now, timeZone: berlin)
        let designBase = CalendarDay.from(designNow, timeZone: berlin)
        let offsets = ScreenCopy.AbnMangel.deadlineOffsets
        let options = try check.deadlineOptions.enumerated().map { index, text in
            DefectFormModel.DeadlineOption(
                label: try iosText(text, "\(path).deadlineOptions"),
                offsetDays: index < offsets.count ? offsets[index] : nil)
        }
        let deadline = try iosText(check.deadlineLabel, "\(path).deadlineLabel")
        guard let initial = options.firstIndex(where: {
            $0.offsetDays.map { DeadlineMath.label(base: designBase, offsetDays: $0, style: .ios) } == deadline
        }) else { throw RepositoryError.decoding("\(path).deadlineLabel") }
        return DefectFormModel(
            tradeId: windowsId,
            title: ScreenCopy.AbnMangel.title,
            saveLabel: ScreenCopy.AbnMangel.saveLabel,
            cancelLabel: ScreenCopy.AbnMangel.cancelLabel,
            context: check.context,
            finding: check.title,
            descriptionLabel: ScreenCopy.AbnMangel.descriptionLabel,
            description: check.description,
            photosLabel: check.photosLabel,
            photoLabels: check.photos,
            addPhotoLabel: ScreenCopy.AbnMangel.addPhotoLabel,
            severityLabel: ScreenCopy.AbnMangel.severityLabel,
            severities: check.severity.options,
            initialSeverity: severity,
            deadlineLabel: ScreenCopy.AbnMangel.deadlineLabel,
            deadlineOptions: options,
            deadlineBase: base,
            initialDeadline: initial,
            responsibleLabel: ScreenCopy.AbnMangel.responsibleLabel,
            responsible: check.responsible,
            notifyLabel: check.notify.label,
            notifyInitial: check.notify.enabled)
    }

    private nonisolated static func signOffModel(_ check: SignatureCheck) throws -> SignOffModel {
        let path = "\(checksPath).signature"
        let tones = ScreenCopy.AbnSignatur.statTones
        guard check.stats.count == tones.count, check.stats.allSatisfy({ positiveNumber($0.n) != nil }) else {
            throw RepositoryError.decoding("\(path).stats")
        }
        return SignOffModel(
            inspectionId: windowsId,
            title: check.title,
            subtitle: try iosText(check.subtitle, "\(path).subtitle"),
            stats: zip(check.stats, tones).map { SignOffModel.Stat(value: $0.n, label: $0.label, tone: $1) },
            defects: check.defects.map {
                SignOffModel.ReservedDefect(
                    title: $0.title, meta: $0.meta, due: ScreenCopy.AbnSignatur.duePrefix + " " + $0.due)
            },
            reservation: check.reservation,
            craftsmanLabel: ScreenCopy.AbnSignatur.craftsmanLabel,
            craftsmanName: check.craftsman.name,
            craftsmanStatus: check.craftsman.signed,
            ownerLabel: ScreenCopy.AbnSignatur.ownerLabel,
            ownerName: try iosText(check.owner, "\(path).owner"),
            ownerPending: ScreenCopy.AbnSignatur.ownerPending,
            signHereLabel: ScreenCopy.AbnSignatur.signHereLabel,
            signatureLabel: ScreenCopy.AbnSignatur.signatureLabel,
            finishLabel: ScreenCopy.AbnSignatur.finishLabel,
            note: check.note)
    }

    // MARK: - M5 early trades

    /// The screens of the M5 trades; their `ios` text is `{}` and loading it proves the screen exists.
    private nonisolated static let earlyTradeScreens = [
        "Erd", "Rohbau", "RohbauMasse", "Zimmerer", "ElUebersicht", "ElRaum", "ElVerteiler", "ElRauchmelder",
    ]
    private nonisolated static let electricalId = "electrical"

    private struct EarlyTrades: Sendable {
        var protocols: [String: TradeProtocolModel] = [:]
        var electrical: [String: ElectricalOverviewModel] = [:]
        var measure: [AppRoute: MeasureCheckModel] = [:]
        var room: [AppRoute: RoomCheckModel] = [:]
        var panel: [AppRoute: PanelCheckModel] = [:]
        var smoke: [AppRoute: SmokeCheckModel] = [:]
        var checkTitles: [AppRoute: String] = [:]
        /// M10 N1: the step screens of the AbnPruefung checks.
        var steps: [AppRoute: StepModel] = [:]
    }

    private nonisolated static func tradePath(_ tradeId: String) -> String { "inspections.byTrade.\(tradeId)" }

    private nonisolated static func earlyTrades(
        _ repo: BackendRepository, overview: InspectionOverview, steps: [LiveStep]
    ) async throws -> EarlyTrades {
        var result = EarlyTrades()
        var protocolDtos: [String: TradeProtocolDto] = [:]
        for tradeId in ScreenCopy.ProtocolCopy.protocolTrades {
            let dto = try await repo.tradeSlice(TradeProtocolDto.self, tradeId: tradeId)
            protocolDtos[tradeId] = dto
            try await loadChecks(
                dto.checks, tradeId: tradeId, repo: repo, overview: overview, steps: steps, into: &result)
        }
        let electricalDto = try await repo.tradeSlice(ElectricalOverviewDto.self, tradeId: electricalId)
        try await loadChecks(
            electricalDto.checks, tradeId: electricalId, repo: repo, overview: overview, steps: steps, into: &result)

        let routes = Set(result.checkTitles.keys).union(result.steps.keys)
        for tradeId in ScreenCopy.ProtocolCopy.protocolTrades {
            // M10 A-P8: a real project without an overview row of the trade has no protocol to open.
            if let dto = protocolDtos[tradeId], overview.rows.contains(where: { $0.tradeId == tradeId }) {
                result.protocols[tradeId] = try protocolModel(
                    dto, tradeId: tradeId, overview: overview, routes: routes)
            }
        }
        result.electrical[electricalId] = try electricalModel(
            electricalDto, tradeId: electricalId, routes: routes)
        return result
    }

    /// Builds every check of a trade by the fixture `screen` value of the check.
    private nonisolated static func loadChecks(
        _ raw: JSONValue?, tradeId: String, repo: BackendRepository, overview: InspectionOverview, steps: [LiveStep],
        into result: inout EarlyTrades
    ) async throws {
        guard let raw else { return }
        let path = "\(tradePath(tradeId)).checks"
        guard case let .object(checks) = raw else { throw RepositoryError.decoding(path) }
        for key in checks.keys.sorted() {
            let checkPath = "\(path).\(key)"
            guard case let .object(members) = checks[key], case let .string(screen)? = members["screen"] else {
                throw RepositoryError.decoding("\(checkPath).screen")
            }
            switch screen {
            case "RohbauMasse":
                let dto = try await repo.tradeCheck(tradeId, key, as: MeasureCheckDto.self)
                let opening = try await repo.measurementSlice(ShellOpeningDto.self, key: dto.measurementKey)
                let route = AppRoute.inspectionCheck(tradeId: tradeId, check: key)
                let model = try measureModel(dto, opening: opening, route: route, overview: overview, path: checkPath)
                result.measure[route] = model
                result.checkTitles[route] = model.title
            case "ElRaum":
                let dto = try await repo.tradeCheck(tradeId, key, as: RoomCheckDto.self)
                let route = AppRoute.inspectionRoom(tradeId: tradeId, roomId: key)
                let model = try roomModel(dto, route: route, overview: overview, path: checkPath)
                result.room[route] = model
                result.checkTitles[route] = model.title
            case "ElVerteiler":
                let dto = try await repo.tradeCheck(tradeId, key, as: PanelCheckDto.self)
                let route = AppRoute.inspectionCheck(tradeId: tradeId, check: key)
                let model = try panelModel(dto, route: route, path: checkPath)
                result.panel[route] = model
                result.checkTitles[route] = model.title
            case "ElRauchmelder":
                let dto = try await repo.tradeCheck(tradeId, key, as: SmokeCheckDto.self)
                let route = AppRoute.inspectionCheck(tradeId: tradeId, check: key)
                let model = try smokeModel(dto, route: route, path: checkPath)
                result.smoke[route] = model
                result.checkTitles[route] = model.title
            case stepScreen:
                result.steps.merge(
                    try await checkStepScreens(repo, tradeId: tradeId, key: key, steps: steps, overview: overview)
                ) { first, _ in first }
            default:
                throw RepositoryError.decoding("\(checkPath).screen")
            }
        }
    }

    /// A check, room or check-item route read in M5 or M6 must resolve to a loaded check (D9, M6 D2).
    private nonisolated static func requireCheck(_ route: AppRoute, in routes: Set<AppRoute>, path: String) throws {
        switch route {
        case .inspectionCheck, .inspectionRoom, .inspectionStep:
            guard routes.contains(route) else { throw RepositoryError.decoding(path) }
        case .inspectionCheckItem:
            guard routes.contains(route) else { throw RepositoryError.decoding(path) }
        default:
            break
        }
    }

    private nonisolated static func protocolModel(
        _ dto: TradeProtocolDto, tradeId: String, overview: InspectionOverview, routes: Set<AppRoute>
    ) throws -> TradeProtocolModel {
        let path = tradePath(tradeId)
        guard let status = overview.rows.first(where: { $0.tradeId == tradeId })?.status,
            let tone = ScreenCopy.ProtocolCopy.bannerTone(overviewStatus: status)
        else { throw RepositoryError.decoding("\(path).banner") }
        let defectLabel = try statusLabel("defect", in: overview.statusLabels)
        let rowPath = "\(path).groups.rows"
        return TradeProtocolModel(
            tradeId: tradeId,
            title: dto.title,
            subtitle: try iosText(dto.subtitle, "\(path).subtitle"),
            banner: TradeProtocolModel.Banner(
                tone: tone, title: dto.banner.title, text: dto.banner.text,
                documentLabel: dto.banner.documentLabel, target: tone == .warn ? .defects : nil),
            groups: try dto.groups.map { group in
                TradeProtocolModel.Group(
                    title: group.title,
                    rows: try group.rows.map { row in
                        var target: NavigationTarget?
                        if let raw = row.route {
                            let link = try RouteParser.inspectionLink(raw, field: "\(rowPath).route")
                            if case let .push(route) = link {
                                try requireCheck(route, in: routes, path: "\(rowPath).route")
                            }
                            target = link
                        }
                        return TradeProtocolModel.Row(
                            label: try iosText(row.label, "\(rowPath).label"), meta: row.meta,
                            mark: ScreenCopy.ProtocolCopy.mark(meta: row.meta, defectLabel: defectLabel),
                            target: target)
                    })
            })
    }

    private nonisolated static func electricalModel(
        _ dto: ElectricalOverviewDto, tradeId: String, routes: Set<AppRoute>
    ) throws -> ElectricalOverviewModel {
        let path = tradePath(tradeId)
        let phases = try dto.phases.map { phase -> PhaseModel in
            switch (phase.statusLabel, phase.progressLabel) {
            case let (status?, nil):
                return PhaseModel(
                    title: phase.title,
                    kind: .done(
                        status: try iosText(status, "\(path).phases.statusLabel"),
                        date: try phase.dateLabel.map { try iosText($0, "\(path).phases.dateLabel") }))
            case let (nil, progress?):
                return PhaseModel(
                    title: phase.title,
                    kind: .active(progressLabel: progress, fraction: ScreenCopy.ElUebersicht.activePhaseFraction))
            default:
                throw RepositoryError.decoding("\(path).phases")
            }
        }
        let rowPath = "\(path).groups.rows"
        let groups = try dto.groups.enumerated().map { groupIndex, group in
            ElectricalOverviewModel.Group(
                title: try iosText(group.title, "\(path).groups.title"),
                moreLabel: try group.more.map { try iosText($0, "\(path).groups.more") },
                rows: try group.rows.enumerated().map { rowIndex, row in
                    guard let icon = ScreenCopy.ElUebersicht.icon(group: groupIndex, row: rowIndex) else {
                        throw RepositoryError.decoding(rowPath)
                    }
                    guard let tone = ScreenCopy.ElUebersicht.tone(statusLabel: row.statusLabel) else {
                        throw RepositoryError.decoding("\(rowPath).statusLabel")
                    }
                    let target = try RouteParser.route(row.route, field: "\(rowPath).route")
                    if let target { try requireCheck(target, in: routes, path: "\(rowPath).route") }
                    return ElectricalOverviewModel.Row(
                        name: row.name, sub: row.sub, icon: icon, statusLabel: row.statusLabel, tone: tone,
                        target: target)
                })
        }
        return ElectricalOverviewModel(
            tradeId: tradeId, title: dto.title, subtitle: try iosText(dto.subtitle, "\(path).subtitle"),
            phases: phases, groups: groups)
    }

    private nonisolated static func measureModel(
        _ dto: MeasureCheckDto, opening: ShellOpeningDto, route: AppRoute, overview: InspectionOverview, path: String
    ) throws -> MeasureCheckModel {
        MeasureCheckModel(
            route: route,
            counter: try iosText(dto.counter, "\(path).counter"),
            title: dto.title,
            instruction: ScreenCopy.RohbauMasse.instruction,
            measuredHeading: ScreenCopy.RohbauMasse.measuredHeading,
            plumbTitle: ScreenCopy.RohbauMasse.plumbTitle,
            plumbSubtitle: ScreenCopy.RohbauMasse.plumbSubtitle,
            plumbValue: ScreenCopy.RohbauMasse.plumbValue,
            saveLabel: ScreenCopy.RohbauMasse.saveLabel,
            photoLabel: ScreenCopy.RohbauMasse.photoLabel,
            defectLabel: try statusLabel("defect", in: overview.statusLabels),
            withinLabel: opening.labels.within,
            outsideLabel: opening.labels.outside,
            dimensions: [
                MeasureCheckModel.Dimension(key: .width, label: opening.dimLabels.w),
                MeasureCheckModel.Dimension(key: .height, label: opening.dimLabels.h),
            ],
            measured: opening.measured,
            initial: MeasureViewModel(
                target: .init(width: opening.target.w, height: opening.target.h),
                actual: .init(width: opening.actual.w, height: opening.actual.h),
                step: opening.stepperDelta,
                toleranceDefault: opening.parameter.default, toleranceMin: opening.parameter.min,
                toleranceMax: opening.parameter.max, unit: opening.parameter.unit))
    }

    private nonisolated static func roomModel(
        _ dto: RoomCheckDto, route: AppRoute, overview: InspectionOverview, path: String
    ) throws -> RoomCheckModel {
        guard let current = positiveNumber(dto.current.n) else { throw RepositoryError.decoding("\(path).current") }
        return RoomCheckModel(
            route: route,
            counter: try iosText(dto.counter, "\(path).counter"),
            title: dto.title,
            subtitle: try iosText(dto.subtitle, "\(path).subtitle"),
            done: try dto.done.map {
                RoomCheckModel.Done(label: $0.label, meta: try iosText($0.meta, "\(path).done.meta"))
            },
            current: RoomCheckModel.Current(n: current, title: dto.current.title, text: dto.current.text),
            sockets: try dto.sockets.map { socket in
                guard let status = SocketStatus(rawValue: socket.status) else {
                    throw RepositoryError.decoding("\(path).sockets")
                }
                return RoomCheckModel.Socket(
                    id: socket.id, label: socket.label, status: status, accessibilityLabel: socket.aria)
            },
            progressLabel: try iosText(dto.progress, "\(path).progress"),
            defectNote: dto.defectNote,
            okNote: dto.okNote,
            defectLabel: try statusLabel("defect", in: overview.statusLabels),
            next: try dto.next.map { entry in
                guard let number = positiveNumber(entry.n) else { throw RepositoryError.decoding("\(path).next") }
                return RoomCheckModel.Next(n: number, label: try iosText(entry.label, "\(path).next.label"))
            })
    }

    private nonisolated static func panelModel(_ dto: PanelCheckDto, route: AppRoute, path: String) throws -> PanelCheckModel {
        guard let current = positiveNumber(dto.current.n) else { throw RepositoryError.decoding("\(path).current") }
        guard dto.current.outcomes.count == 2 else { throw RepositoryError.decoding("\(path).current.outcomes") }
        return PanelCheckModel(
            route: route,
            counter: try iosText(dto.counter, "\(path).counter"),
            title: dto.title,
            callout: dto.subtitle,
            done: dto.done.map { PanelCheckModel.Done(label: $0.label, meta: $0.meta) },
            current: PanelCheckModel.Current(
                n: current, title: dto.current.title, steps: [dto.current.text] + dto.current.steps),
            fis: try dto.fis.map { fi in
                guard let tone = ScreenCopy.ElVerteiler.tone(statusLabel: fi.statusLabel) else {
                    throw RepositoryError.decoding("\(path).fis")
                }
                return PanelCheckModel.Fi(name: fi.name, sub: fi.sub, statusLabel: fi.statusLabel, tone: tone)
            },
            outcomes: dto.current.outcomes,
            next: try dto.next.map { entry in
                guard let number = positiveNumber(entry.n) else { throw RepositoryError.decoding("\(path).next") }
                return PanelCheckModel.Next(n: number, label: entry.label, tag: entry.tag)
            })
    }

    private nonisolated static func smokeModel(_ dto: SmokeCheckDto, route: AppRoute, path: String) throws -> SmokeCheckModel {
        let rooms = try dto.rooms.map { room in
            guard let status = ScreenCopy.ElRauchmelder.status(roomLabel: room.statusLabel) else {
                throw RepositoryError.decoding("\(path).rooms")
            }
            return SmokeCheckModel.Room(name: room.name, statusLabel: room.statusLabel, status: status)
        }
        let now = rooms.filter { $0.status == .now }
        guard now.count == 1, now[0].name == dto.current.room else {
            throw RepositoryError.decoding("\(path).current.room")
        }
        guard dto.current.outcomes.count == 2 else { throw RepositoryError.decoding("\(path).current.outcomes") }
        return SmokeCheckModel(
            route: route,
            counter: try iosText(dto.counter, "\(path).counter"),
            title: dto.title,
            subtitle: dto.subtitle,
            room: dto.current.room,
            nowLabel: dto.current.title,
            checks: dto.checks.enumerated().map { index, check in
                SmokeCheckModel.Check(label: check.label, hint: check.hint, done: index < ScreenCopy.ElRauchmelder.checksDone)
            },
            outcomes: dto.current.outcomes,
            rooms: rooms,
            reminder: dto.reminder,
            battery: dto.battery)
    }

    // MARK: - M6 later trades

    /// The screens of the M6 trades; their `ios` text is `{}` and loading it proves the screen exists.
    private nonisolated static let laterTradeScreens = [
        "SanUebersicht", "SanGefaelle", "SanDruck", "SanBad", "EsUebersicht", "EsEbenheit", "EsBelegreife",
        "FlUebersicht", "FlBad", "MaUebersicht", "MaRaum",
    ]
    private nonisolated static let drainSlopeKey = "drainSlope"
    private nonisolated static let screedFlatnessKey = "screedFlatness"
    private nonisolated static let screedHeatingKey = "screedHeating"
    private nonisolated static let tickSuffix = " ✓"

    private struct LaterTrades: Sendable {
        var overviews: [String: TradeOverviewModel] = [:]
        var slope: [AppRoute: SlopeCheckModel] = [:]
        var pressure: [AppRoute: PressureCheckModel] = [:]
        var flatness: [AppRoute: FlatnessCheckModel] = [:]
        var readiness: [AppRoute: ReadinessCheckModel] = [:]
        var object: [AppRoute: ObjectCheckModel] = [:]
        var tile: [AppRoute: TileCheckModel] = [:]
        var paint: [AppRoute: PaintCheckModel] = [:]
        var checkTitles: [AppRoute: String] = [:]
        /// M10 N1: the step screens of the AbnPruefung checks.
        var steps: [AppRoute: StepModel] = [:]
    }

    /// Loads the four M6 overviews and their checks. A row route must resolve to a check of M5 or M6 (D2, I3).
    private nonisolated static func laterTrades(
        _ repo: BackendRepository, overview: InspectionOverview, earlyRoutes: Set<AppRoute>, steps: [LiveStep]
    ) async throws -> LaterTrades {
        var result = LaterTrades()
        var dtos: [String: TradeOverviewDto] = [:]
        for tradeId in ScreenCopy.TradeOverview.trades {
            let dto = try await repo.tradeSlice(TradeOverviewDto.self, tradeId: tradeId)
            dtos[tradeId] = dto
            try await loadLaterChecks(
                dto.checks, tradeId: tradeId, repo: repo, overview: overview, steps: steps, into: &result)
        }
        let routes = earlyRoutes.union(result.checkTitles.keys).union(result.steps.keys)
        for tradeId in ScreenCopy.TradeOverview.trades {
            if let dto = dtos[tradeId] {
                result.overviews[tradeId] = try tradeOverviewModel(
                    dto, tradeId: tradeId, overview: overview, routes: routes)
            }
        }
        return result
    }

    /// Builds every check of an M6 trade by the fixture `screen` value of the check (D2).
    private nonisolated static func loadLaterChecks(
        _ raw: JSONValue?, tradeId: String, repo: BackendRepository, overview: InspectionOverview, steps: [LiveStep],
        into result: inout LaterTrades
    ) async throws {
        guard let raw else { return }
        let path = "\(tradePath(tradeId)).checks"
        guard case let .object(checks) = raw else { throw RepositoryError.decoding(path) }
        for key in checks.keys.sorted() {
            let checkPath = "\(path).\(key)"
            guard case let .object(members) = checks[key], case let .string(screen)? = members["screen"] else {
                throw RepositoryError.decoding("\(checkPath).screen")
            }
            switch screen {
            case "SanGefaelle":
                let dto = try await repo.tradeCheck(tradeId, key, as: SlopeCheckDto.self)
                guard dto.measurementKey == drainSlopeKey else {
                    throw RepositoryError.decoding("\(checkPath).measurementKey")
                }
                let drain = try await repo.measurementSlice(DrainSlopeDto.self, key: dto.measurementKey)
                let model = try slopeModel(
                    dto, drain: drain, tradeId: tradeId, key: key, overview: overview, path: checkPath)
                result.slope[model.route] = model
                result.checkTitles[model.route] = model.title
            case "SanDruck":
                let dto = try await repo.tradeCheck(tradeId, key, as: PressureCheckDto.self)
                let model = try pressureModel(
                    dto, route: .inspectionCheck(tradeId: tradeId, check: key), path: checkPath)
                result.pressure[model.route] = model
                result.checkTitles[model.route] = model.title
            case "SanBad":
                let dto = try await repo.tradeCheck(tradeId, key, as: ObjectCheckDto.self)
                let model = try objectModel(
                    dto, route: .inspectionRoom(tradeId: tradeId, roomId: key), path: checkPath)
                result.object[model.route] = model
                result.checkTitles[model.route] = model.title
            case "EsEbenheit":
                let dto = try await repo.tradeCheck(tradeId, key, as: FlatnessCheckDto.self)
                guard dto.measurementKey == screedFlatnessKey else {
                    throw RepositoryError.decoding("\(checkPath).measurementKey")
                }
                let flatness = try await repo.measurementSlice(ScreedFlatnessDto.self, key: dto.measurementKey)
                let model = try flatnessModel(
                    dto, flatness: flatness, route: .inspectionCheck(tradeId: tradeId, check: key), path: checkPath)
                result.flatness[model.route] = model
                result.checkTitles[model.route] = model.title
            case "EsBelegreife":
                let dto = try await repo.tradeCheck(tradeId, key, as: ReadinessCheckDto.self)
                guard dto.measurementKey == screedHeatingKey else {
                    throw RepositoryError.decoding("\(checkPath).measurementKey")
                }
                let heating = try await repo.measurementSlice(ScreedHeatingDto.self, key: dto.measurementKey)
                let model = try readinessModel(
                    dto, heating: heating, route: .inspectionCheck(tradeId: tradeId, check: key))
                result.readiness[model.route] = model
                result.checkTitles[model.route] = model.screenTitle
            case "FlBad":
                let dto = try await repo.tradeCheck(tradeId, key, as: TileCheckDto.self)
                let model = try tileModel(dto, route: .inspectionRoom(tradeId: tradeId, roomId: key), path: checkPath)
                result.tile[model.route] = model
                result.checkTitles[model.route] = model.title
            case "MaRaum":
                let dto = try await repo.tradeCheck(tradeId, key, as: PaintCheckDto.self)
                let model = try paintModel(
                    dto, route: .inspectionRoom(tradeId: tradeId, roomId: key), overview: overview, path: checkPath)
                result.paint[model.route] = model
                result.checkTitles[model.route] = model.title
            case stepScreen:
                result.steps.merge(
                    try await checkStepScreens(repo, tradeId: tradeId, key: key, steps: steps, overview: overview)
                ) { first, _ in first }
            default:
                throw RepositoryError.decoding("\(checkPath).screen")
            }
        }
    }

    /// The integers of a text, in order ("Abschnitt 3 von 4" gives [3, 4]).
    private nonisolated static func digitRuns(_ text: String) -> [Int] {
        text.split { !("0"..."9").contains($0) }.compactMap { Int($0) }
    }

    /// The step numbers of a step screen: `current.n` follows the done rows and `next` continues it (M5 D7 rule).
    private nonisolated static func stepNumbers(
        current: String, next: [String], doneCount: Int, path: String
    ) throws -> (current: Int, next: [Int]) {
        guard let currentNumber = positiveNumber(current) else { throw RepositoryError.decoding("\(path).current") }
        let nextNumbers = try next.map { text -> Int in
            guard let number = positiveNumber(text) else { throw RepositoryError.decoding("\(path).next") }
            return number
        }
        guard currentNumber == doneCount + 1,
            nextNumbers == (0..<nextNumbers.count).map({ currentNumber + 1 + $0 })
        else { throw RepositoryError.decoding("\(path).next") }
        return (currentNumber, nextNumbers)
    }

    /// A slope section label as tenths of a percent: `^\d+,\d %$`.
    private nonisolated static func percentTenths(_ label: String) -> Int? {
        guard label.hasSuffix(" %") else { return nil }
        let parts = label.dropLast(2).split(separator: ",", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty, parts[1].count == 1,
            parts.allSatisfy({ $0.allSatisfy { ("0"..."9").contains($0) } }),
            let whole = Int(parts[0]), let tenth = Int(parts[1])
        else { return nil }
        return whole * 10 + tenth
    }

    private nonisolated static func slopeModel(
        _ dto: SlopeCheckDto, drain: DrainSlopeDto, tradeId: String, key: String, overview: InspectionOverview,
        path: String
    ) throws -> SlopeCheckModel {
        let counter = try iosText(dto.counter, "\(path).counter")
        let initial = SlopeViewModel(
            sollDefault: drain.parameter.default, sollMin: drain.parameter.min, sollMax: drain.parameter.max,
            lenDm: drain.lengthDm, dropMm: drain.dropMm,
            lengthRange: .init(min: drain.lengthRange.min, max: drain.lengthRange.max, step: drain.lengthRange.step),
            dropRange: .init(min: drain.dropRange.min, max: drain.dropRange.max, step: drain.dropRange.step),
            labels: .init(
                sufficient: drain.labels.sufficient, tooFlat: drain.labels.tooFlat,
                sollPrefix: drain.labels.sollPrefix))
        let sections = try drain.sections.map { section -> SlopeCheckModel.Section in
            let status: SectionStatus
            switch section.label {
            case ScreenCopy.SanGefaelle.nowLabel: status = .now
            case ScreenCopy.SanGefaelle.openLabel: status = .open
            default:
                guard let tenths = percentTenths(section.label) else {
                    throw RepositoryError.decoding("measurements.\(drainSlopeKey).sections")
                }
                status = tenths >= initial.sollTenths ? .ok : .defect
            }
            return SlopeCheckModel.Section(id: section.id, label: section.label, status: status)
        }
        let now = sections.enumerated().filter { $0.element.status == .now }
        guard now.count == 1, let current = now.first,
            dto.subtitle.components(separatedBy: " · ").first == current.element.id,
            digitRuns(counter) == [current.offset + 1, sections.count]
        else { throw RepositoryError.decoding(path) }
        return SlopeCheckModel(
            route: .inspectionCheckItem(tradeId: tradeId, check: key, item: current.element.id),
            counter: counter,
            title: dto.title,
            subtitle: dto.subtitle,
            hint: dto.hint,
            warning: dto.warning,
            sections: sections,
            initial: initial,
            defectLabel: try statusLabel("defect", in: overview.statusLabels))
    }

    private nonisolated static func pressureModel(
        _ dto: PressureCheckDto, route: AppRoute, path: String
    ) throws -> PressureCheckModel {
        let steps = try stepNumbers(
            current: dto.current.n, next: dto.next.map(\.n), doneCount: dto.done.count, path: path)
        return PressureCheckModel(
            route: route,
            counter: try iosText(dto.counter, "\(path).counter"),
            title: dto.title,
            subtitle: try iosText(dto.subtitle, "\(path).subtitle"),
            done: dto.done.map { PressureCheckModel.Done(label: $0.label, meta: $0.meta) },
            current: PressureCheckModel.Current(n: steps.current, title: dto.current.title),
            timer: PressureCheckModel.Timer(
                fraction: ScreenCopy.SanDruck.ringFraction,
                remaining: dto.timer.remaining,
                accessibilityLabel: dto.timer.progressLabel,
                remainingLabel: dto.timer.remainingLabel,
                note: dto.timer.note,
                startLabel: dto.timer.start.label,
                startValue: dto.timer.start.value,
                endLabel: dto.timer.end.label,
                endPlaceholder: dto.timer.end.value),
            next: zip(dto.next, steps.next).map { PressureCheckModel.Next(n: $1, label: $0.label, tag: $0.tag) })
    }

    private nonisolated static func objectModel(
        _ dto: ObjectCheckDto, route: AppRoute, path: String
    ) throws -> ObjectCheckModel {
        let objects = try dto.objects.map { object -> ObjectCheckModel.Object in
            guard !(object.done && object.selected) else { throw RepositoryError.decoding("\(path).objects") }
            return ObjectCheckModel.Object(
                name: object.name, state: object.selected ? .now : object.done ? .done : .open)
        }
        let selected = objects.filter { $0.state == .now }
        guard selected.count == 1 else { throw RepositoryError.decoding("\(path).objects") }
        return ObjectCheckModel(
            route: route,
            trailing: try iosText(dto.subtitle, "\(path).subtitle"),
            counter: try iosText(dto.counter, "\(path).counter"),
            title: dto.title,
            objects: objects,
            heading: selected[0].name,
            checks: try dto.checks.map {
                ObjectCheckModel.Check(label: $0.label, hint: try iosText($0.hint, "\(path).checks.hint"), ok: $0.ok)
            },
            nextHint: dto.nextHint)
    }

    private nonisolated static func flatnessModel(
        _ dto: FlatnessCheckDto, flatness: ScreedFlatnessDto, route: AppRoute, path: String
    ) throws -> FlatnessCheckModel {
        FlatnessCheckModel(
            route: route,
            counter: try iosText(dto.counter, "\(path).counter"),
            title: dto.title,
            initial: FlatnessViewModel(
                limitDefault: flatness.parameter.default, limitMin: flatness.parameter.min,
                limitMax: flatness.parameter.max, gap: flatness.gap, points: flatness.points,
                gapMin: flatness.gapMin, gapMax: flatness.gapMax, gapStep: flatness.gapStep,
                labels: .init(
                    within: flatness.labels.within, outside: flatness.labels.outside, none: flatness.labels.none,
                    point: flatness.labels.point, pluralSuffix: flatness.labels.pluralSuffix,
                    overLimit: flatness.labels.overLimit)))
    }

    private nonisolated static func readinessModel(
        _ dto: ReadinessCheckDto, heating: ScreedHeatingDto, route: AppRoute
    ) throws -> ReadinessCheckModel {
        let count = heating.planCelsius.count
        guard heating.todayDay >= 1, heating.todayDay <= count,
            heating.recordedDays >= 0, heating.recordedDays < heating.todayDay
        else { throw RepositoryError.decoding("measurements.\(screedHeatingKey)") }
        let bars = heating.planCelsius.enumerated().map { index, value -> ReadinessCheckModel.Bar in
            let height = Int(
                (Double(value) / Double(ScreenCopy.EsBelegreife.barScaleValue)
                    * Double(ScreenCopy.EsBelegreife.barScaleHeight)).rounded())
            let kind: HeatingBarKind =
                index < heating.recordedDays ? .recorded : index == heating.todayDay - 1 ? .today : .planned
            return ReadinessCheckModel.Bar(height: height, kind: kind)
        }
        return ReadinessCheckModel(
            route: route,
            cardTitle: dto.title,
            counter: dto.counter,
            text: dto.subtitle,
            chart: ReadinessCheckModel.Chart(
                bars: bars, accessibilityLabel: dto.chart.label, start: dto.chart.start, max: dto.chart.max,
                end: dto.chart.end, today: dto.chart.today, plan: dto.chart.plan, action: dto.chart.action),
            cm: ReadinessCheckModel.Cm(
                title: dto.cmTitle, tag: dto.cmTag, text: dto.cmText,
                rows: dto.cm.map { ReadinessCheckModel.CmRow(label: $0.label, meta: $0.meta, done: $0.done) },
                note: dto.cmNote),
            recordedDays: heating.recordedDays,
            nextDay: heating.recordedDays + 1)
    }

    private nonisolated static func tileModel(
        _ dto: TileCheckDto, route: AppRoute, path: String
    ) throws -> TileCheckModel {
        guard dto.tiles.count == ScreenCopy.FlBad.columns * ScreenCopy.FlBad.rows else {
            throw RepositoryError.decoding("\(path).tiles")
        }
        let tiles = try dto.tiles.map { tile -> TileCheckModel.Tile in
            switch tile.status {
            case "ok":
                return TileCheckModel.Tile(
                    id: tile.id, hollow: false, label: nil, accessibilityLabel: tile.aria)
            case "defect":
                return TileCheckModel.Tile(
                    id: tile.id, hollow: true, label: tile.label, accessibilityLabel: tile.aria)
            default:
                throw RepositoryError.decoding("\(path).tiles")
            }
        }
        let steps = try stepNumbers(
            current: dto.current.n, next: dto.next.map(\.n), doneCount: dto.done.count, path: path)
        return TileCheckModel(
            route: route,
            counter: try iosText(dto.counter, "\(path).counter"),
            subtitle: try iosText(dto.subtitle, "\(path).subtitle"),
            title: dto.title,
            done: dto.done.map(\.label),
            current: TileCheckModel.Current(n: steps.current, title: dto.current.title, text: dto.current.text),
            next: zip(dto.next, steps.next).map { TileCheckModel.Next(n: $1, label: $0.label) },
            tiles: tiles,
            wallLabel: dto.wallLabel,
            markHint: dto.markHint,
            gridAccessibilityLabel: dto.gridAria,
            result: dto.result)
    }

    private nonisolated static func paintModel(
        _ dto: PaintCheckDto, route: AppRoute, overview: InspectionOverview, path: String
    ) throws -> PaintCheckModel {
        let selected = dto.walls.filter(\.selected)
        guard selected.count == 1, !selected[0].name.hasSuffix(tickSuffix) else {
            throw RepositoryError.decoding("\(path).walls")
        }
        let steps = try stepNumbers(
            current: dto.current.n, next: dto.next.map(\.n), doneCount: dto.done.count, path: path)
        return PaintCheckModel(
            route: route,
            counter: try iosText(dto.counter, "\(path).counter"),
            subtitle: try iosText(dto.subtitle, "\(path).subtitle"),
            title: dto.title,
            done: dto.done.map(\.label),
            current: PaintCheckModel.Current(n: steps.current, title: dto.current.title, text: dto.current.text),
            walls: dto.walls.map { wall in
                PaintCheckModel.Wall(
                    name: wall.name,
                    state: wall.selected ? .now : wall.name.hasSuffix(tickSuffix) ? .done : .open)
            },
            next: zip(dto.next, steps.next).map { PaintCheckModel.Next(n: $1, label: $0.label) },
            defectLabel: try statusLabel("defect", in: overview.statusLabels),
            okLabel: try statusLabel("ok", in: overview.statusLabels))
    }

    private nonisolated static func tradeOverviewModel(
        _ dto: TradeOverviewDto, tradeId: String, overview: InspectionOverview, routes: Set<AppRoute>
    ) throws -> TradeOverviewModel {
        let path = tradePath(tradeId)
        let header: OverviewHeader
        switch (dto.phases, dto.facts) {
        case let (phases?, nil):
            header = .phases(try phases.map { try laterPhase($0, tradeId: tradeId, overview: overview) })
        case let (nil, facts?):
            header = .facts(facts.map { FactModel(label: $0.label, value: $0.value) })
        default:
            throw RepositoryError.decoding(path)
        }
        if tradeId == "plumbing",
            dto.groups.map({ $0.rows.count }) != ScreenCopy.TradeOverview.plumbingIcons.map(\.count)
        {
            throw RepositoryError.decoding("\(path).groups")
        }
        let rowPath = "\(path).groups.rows"
        let groups = try dto.groups.enumerated().map { groupIndex, group in
            TradeOverviewModel.Group(
                title: group.title,
                rows: try group.rows.enumerated().map { rowIndex, row in
                    let sub = try iosText(row.sub, "\(rowPath).sub")
                    guard let tone = ScreenCopy.TradeOverview.tone(statusLabel: row.statusLabel) else {
                        throw RepositoryError.decoding("\(rowPath).statusLabel")
                    }
                    let leading: OverviewLeading
                    switch tradeId {
                    case "plumbing":
                        leading = .icon(ScreenCopy.TradeOverview.plumbingIcons[groupIndex][rowIndex])
                    case "painting":
                        let word = sub.split(separator: " ").first.map {
                            $0.trimmingCharacters(in: CharacterSet(charactersIn: ",·"))
                        }
                        guard let swatch = word.flatMap(ScreenCopy.MaUebersicht.swatch(word:)) else {
                            throw RepositoryError.decoding("\(rowPath).sub")
                        }
                        leading = .swatch(swatch)
                    default:
                        leading = .none
                    }
                    let target = try RouteParser.route(row.route, field: "\(rowPath).route")
                    if let target { try requireCheck(target, in: routes, path: "\(rowPath).route") }
                    return TradeOverviewModel.Row(
                        name: row.name, sub: sub, statusLabel: row.statusLabel, tone: tone, leading: leading,
                        target: target)
                })
        }
        return TradeOverviewModel(
            tradeId: tradeId, title: dto.title, subtitle: try iosText(dto.subtitle, "\(path).subtitle"),
            header: header, notice: dto.banner?.text, groups: groups)
    }

    /// A phase of an M6 overview: `progressLabel` is the active one, a status label starting with the "accepted"
    /// label is done, any other status label is planned (D7).
    private nonisolated static func laterPhase(
        _ phase: TradeOverviewDto.Phase, tradeId: String, overview: InspectionOverview
    ) throws -> PhaseModel {
        let path = tradePath(tradeId)
        switch (phase.statusLabel, phase.progressLabel) {
        case let (status?, nil):
            let text = try iosText(status, "\(path).phases.statusLabel")
            guard text.hasPrefix(try statusLabel("accepted", in: overview.statusLabels)) else {
                return PhaseModel(title: phase.title, kind: .planned(status: text))
            }
            return PhaseModel(
                title: phase.title,
                kind: .done(
                    status: text,
                    date: try phase.dateLabel.map { try iosText($0, "\(path).phases.dateLabel") }))
        case let (nil, progress?):
            guard let fraction = ScreenCopy.TradeOverview.activePhaseFraction[tradeId] else {
                throw RepositoryError.decoding("\(path).phases")
            }
            return PhaseModel(title: phase.title, kind: .active(progressLabel: progress, fraction: fraction))
        default:
            throw RepositoryError.decoding("\(path).phases")
        }
    }

    private nonisolated static func gewerkModels(
        trades: [Trade], offers: [Offer], steps: [GewerkScreenText.Step],
        comparisonTradeIds: Set<String>, links: [String: AppRoute], real: RealProject? = nil
    ) throws -> [String: GewerkModel] {
        var models: [String: GewerkModel] = [:]
        for trade in trades {
            guard let detail = trade.detail else { continue }
            guard let offersSummary = detail.offersSummary.value else {
                throw RepositoryError.decoding("trades.detail.offersSummary")
            }
            guard let statusLabel = trade.statusLabel else { throw RepositoryError.decoding("trades.statusLabel") }
            guard steps.count == ScreenCopy.Gewerk.stepsDone.count else {
                throw RepositoryError.decoding("screens.Gewerk.ios.steps")
            }
            let tradeOffers = offers.filter { $0.tradeId == trade.id }
            let single = tradeOffers.count == 1 && real != nil && !tradeOffers[0].pending
                && !comparisonTradeIds.contains(trade.id) && real?.awarded[trade.id] == nil ? tradeOffers[0] : nil
            models[trade.id] = GewerkModel(
                tradeId: trade.id,
                title: trade.name,
                statusLabel: statusLabel,
                phaseLabel: detail.phaseLabel,
                facts: detail.facts.map { LabeledValue(label: $0.label, value: $0.value) },
                offersHeading: ScreenCopy.Gewerk.offersHeading,
                offersSummary: offersSummary,
                offers: try offers.filter { $0.tradeId == trade.id }.map { offer in
                    guard let meta = offer.meta.value else { throw RepositoryError.decoding("offers.meta") }
                    return GewerkModel.OfferRow(
                        id: offer.id, firm: offer.firm, meta: meta, price: offer.price, best: offer.best,
                        pending: offer.pending, target: documentTarget(offer.documentId, links: links))
                },
                bestLabel: ScreenCopy.Gewerk.bestLabel,
                stepsHeading: ScreenCopy.Gewerk.stepsHeading,
                steps: real?.steps(of: trade)
                    ?? zip(steps, ScreenCopy.Gewerk.stepsDone).map { GewerkModel.Step(label: $0.label, done: $1) },
                compareLabel: ScreenCopy.Gewerk.compareLabel,
                compareTarget: comparisonTradeIds.contains(trade.id) ? .compare(tradeId: trade.id) : nil,
                addLabel: ScreenCopy.Gewerk.addLabel,
                moreLabel: ScreenCopy.Gewerk.moreLabel,
                awardedFirm: real?.awarded[trade.id],
                awardOfferId: single?.id,
                awardTitle: single.map { offer in
                    String(localized: "\(offer.firm)\(Money.parse(offer.price) != nil ? String(localized: " für \(offer.price)") : "") beauftragen?")
                })
        }
        return models
    }

    /// `.document(id)` iff the document has a viewer (D5), else `.pdf` iff its record names a file (M9 W9).
    private nonisolated static func documentTarget(_ documentId: String?, links: [String: AppRoute]) -> AppRoute? {
        documentId.flatMap { links[$0] }
    }

    private nonisolated static func compareModels(
        _ comparisons: [String: Comparison], offers: [Offer], links: [String: AppRoute],
        realTradeNames: [String: String]? = nil
    ) throws -> [String: CompareModel] {
        try comparisons.mapValues { comparison in
            let columnOffers = comparison.offerIds.compactMap { id in
                offers.first { $0.id == id && $0.tradeId == comparison.tradeId }
            }
            guard columnOffers.count == comparison.offerIds.count, comparison.columns.count == columnOffers.count else {
                throw RepositoryError.decoding("comparisons.offerIds")
            }
            guard let subtitle = comparison.hint.value else { throw RepositoryError.decoding("comparisons.hint") }
            guard let note = comparison.summary.value else { throw RepositoryError.decoding("comparisons.summary") }
            var pending: PendingOffer?
            if let offer = offers.first(where: { $0.tradeId == comparison.tradeId && $0.pending }) {
                guard let text = comparison.pending.value else { throw RepositoryError.decoding("comparisons.pending") }
                pending = PendingOffer(firm: offer.firm, text: text, offerId: offer.id)
            }
            let best = columnOffers.first(where: \.best)
            return CompareModel(
                tradeId: comparison.tradeId,
                title: ScreenCopy.Vergleich.title,
                subtitle: subtitle,
                deadlineNote: realTradeNames == nil ? ScreenCopy.Vergleich.deadlineNote : "",
                tableLabel: realTradeNames.map { String(localized: "Vergleich der Angebote für \($0[comparison.tradeId] ?? comparison.tradeId)") }
                    ?? ScreenCopy.Vergleich.tableLabel,
                columns: zip(comparison.columns, columnOffers).map { name, offer in
                    CompareModel.Column(
                        offerId: offer.id, name: name, best: offer.best, target: documentTarget(offer.documentId, links: links))
                },
                rows: comparison.rows.map {
                    let values = $0.values ?? [$0.a, $0.b]
                    return CompareModel.Row(
                        label: $0.label, a: $0.a, b: $0.b, strong: $0.strong,
                        highlighted: Set(values).count > 1 && !$0.strong, all: $0.values)
                },
                note: note,
                pending: pending,
                remindLabel: ScreenCopy.Vergleich.remindLabel,
                askLabel: ScreenCopy.Vergleich.askLabel,
                awardLabel: realTradeNames == nil ? ScreenCopy.Vergleich.awardLabel : String(localized: "Angebot auswählen"),
                awardOfferId: realTradeNames == nil ? best?.id : nil,
                selectable: realTradeNames != nil)
        }
    }

    /// M9 W1: each row's firm, the viewer's issuer or the firm of the offer that names the document.
    private nonisolated static func withFirms(_ model: DocumentsModel, items: [DocumentItem], offers: [Offer]) -> DocumentsModel {
        var out = model
        out.rows = model.rows.map { row in
            var r = row
            r.firm = items.first { $0.id == row.id }?.viewer?.issuer.name ?? offers.first { $0.documentId == row.id }?.firm
            return r
        }
        return out
    }

    private nonisolated static func documentsModel(
        _ documents: Documents, text: DokumenteScreenText, links: [String: AppRoute], real: RealProject? = nil,
        title: String?
    ) throws -> DocumentsModel {
        let filterPath = "screens.Dokumente.ios.filters"
        guard text.filters.count == documents.categories.count + 1 else { throw RepositoryError.decoding(filterPath) }
        // The chip counts follow the live counts (an import adds one); with the fixture they are the prototype text.
        let allLabel = text.filters[0].text.split(separator: " ").dropLast().joined(separator: " ")
        var filters = [DocumentsModel.Filter(text: "\(allLabel) \(documents.counts.all)", kind: nil)]
        for (category, filter) in zip(documents.categories, text.filters.dropFirst()) {
            guard filter.text.hasPrefix(category.label + " ") else { throw RepositoryError.decoding(filterPath) }
            guard let kind = DocumentKind(rawValue: category.kind) else {
                throw RepositoryError.decoding("documents.categories.kind")
            }
            filters.append(DocumentsModel.Filter(text: category.label + " " + category.count, kind: kind))
        }
        guard let title else { throw RepositoryError.decoding("screens.Dokumente.ios.tabs.route") }
        return DocumentsModel(
            kicker: real?.documentsKicker ?? text.headerLabel,
            title: title,
            countBadge: String(documents.counts.all),
            addLabel: ScreenCopy.Dokumente.addLabel,
            searchLabel: text.searchLabel,
            searchPlaceholder: text.searchPlaceholder,
            filtersLabel: ScreenCopy.Dokumente.filtersLabel,
            filters: filters,
            initialFilter: text.filters.firstIndex { $0.selected } ?? 0,
            banner: real != nil ? nil : DocumentsModel.Banner(
                title: text.banner.title, sub: text.banner.sub, amount: text.banner.amount, documentId: text.banner.documentId),
            recentLabel: text.recentLabel,
            byTradeLabel: text.byTradeLabel,
            rows: try documents.items.map { item in
                guard let kind = DocumentKind(rawValue: item.kind) else {
                    throw RepositoryError.decoding("documents.items.kind")
                }
                guard let meta = item.meta.value else { throw RepositoryError.decoding("documents.items.meta") }
                return DocumentsModel.Row(
                    id: item.id, kind: kind, title: item.title, meta: meta, amount: item.amount,
                    target: documentTarget(item.id, links: links))
            })
    }

    private nonisolated static func viewerModels(
        _ items: [DocumentItem], comparisonTradeIds: Set<String>
    ) throws -> [String: DocViewerModel] {
        var models: [String: DocViewerModel] = [:]
        for item in items {
            guard let viewer = item.viewer else { continue }
            guard let subtitle = viewer.subtitle.value else { throw RepositoryError.decoding("viewer.subtitle") }
            guard let pageFooter = viewer.pageFooter.value else { throw RepositoryError.decoding("viewer.pageFooter") }
            models[item.id] = DocViewerModel(
                id: item.id,
                title: item.title,
                subtitle: subtitle,
                pageLabel: viewer.pageLabel,
                pageFooter: pageFooter,
                issuerName: viewer.issuer.name,
                issuerAddress: viewer.issuer.address,
                number: viewer.number,
                reference: viewer.reference,
                lines: viewer.lines.map { DocViewerModel.Line(pos: $0.pos, text: $0.text, sum: $0.sum) },
                totalLabel: ScreenCopy.DokViewer.totalLabel,
                total: viewer.total,
                facts: viewer.facts.map { LabeledValue(label: $0.label, value: $0.value) },
                compareLabel: ScreenCopy.DokViewer.compareLabel,
                compareTarget: item.tradeId.flatMap { comparisonTradeIds.contains($0) ? .compare(tradeId: $0) : nil },
                shareLabel: ScreenCopy.DokViewer.shareLabel)
        }
        return models
    }

    private nonisolated static func notificationsModel(_ groups: [NotificationGroup]) throws -> NotificationsModel {
        let mapped = try groups.map { group in
            NotificationsModel.Group(
                title: group.title,
                items: try group.items.map { item in
                    guard let kind = NotificationKind(rawValue: item.kind) else {
                        throw RepositoryError.decoding("notifications.items.kind")
                    }
                    return NotificationsModel.Item(
                        id: item.id, kind: kind, title: item.title, text: item.text, when: item.when,
                        unread: item.unread,
                        target: try RouteParser.target(item.target, field: "notifications.items.target"))
                })
        }
        return NotificationsModel(
            title: ScreenCopy.notificationsTitle,
            markAllLabel: ScreenCopy.Mitteilungen.markAllLabel,
            groups: mapped,
            unreadCount: mapped.flatMap(\.items).filter(\.unread).count)
    }

    private nonisolated static func tabItems(_ tabs: [TabText], in screen: String) throws -> [AppTabItem] {
        try tabs.map { item in
            guard let tab = AppTab(rawValue: item.route) else {
                throw RepositoryError.decoding("screens.\(screen).ios.tabs.route")
            }
            return AppTabItem(tab: tab, label: item.label)
        }
    }
}


/// M9 W2: numbers the switches of the Profil groups in order while the rows are mapped.
private final class Counter: @unchecked Sendable {
    private var value = 0
    func next() -> Int {
        defer { value += 1 }
        return value
    }
}

extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}

/// M10 A-P8: the texts of a real (created or synced) project, built from its record and documents instead of the
/// prototype's „Musterweg 12“ texts; the wording follows the prototype.
nonisolated struct RealProject: Sendable {
    let project: Project
    let documents: Documents
    let trades: [Trade]
    let offers: [Offer]
    /// Trade id → the firm of its awarded offer.
    var awarded: [String: String] = [:]

    /// The trades to look at next: not done and not awarded, those with offers first, then by phase.
    private var next: [(trade: Trade, offers: Int)] {
        trades.filter { $0.scheduleState != "done" && $0.statusLabel != DocumentDetails.awarded }
            .map { trade in (trade, offers.filter { $0.tradeId == trade.id }.count) }
            .sorted { ($0.1 == 0 ? 1 : 0, $0.0.phase) < ($1.1 == 0 ? 1 : 0, $1.0.phase) }
            .prefix(3).map { $0 }
    }

    private static func offersText(_ count: Int) -> String {
        count == 0 ? String(localized: "Noch keine Angebote") : count == 1 ? String(localized: "1 Angebot da") : String(localized: "\(count) Angebote da")
    }

    /// „KW 8“: the week the trade starts in, counted from the Baubeginn; `nil` without a readable one.
    private func week(of trade: Trade) -> String? {
        guard let start = Self.month(project.constructionStart) else { return nil }
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .current
        let months = Int(trade.window.startMonth)
        let day = 1 + Int((trade.window.startMonth - Double(months)) * 30)
        let index = start + months
        return calendar.date(from: DateComponents(year: index / 12, month: index % 12 + 1, day: day))
            .map { "KW \(calendar.component(.weekOfYear, from: $0))" }
    }

    /// docs/eigenleistung.md „Zeitfenster“: „KW 15–22“ from the trade's window, counted from the Baubeginn.
    func weeks(of trade: Trade) -> String? {
        guard let start = Self.month(project.constructionStart) else { return nil }
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .current
        func week(_ months: Double) -> Int? {
            let whole = Int(months)
            let index = start + whole
            return calendar.date(from: DateComponents(year: index / 12, month: index % 12 + 1, day: 1 + Int((months - Double(whole)) * 30)))
                .map { calendar.component(.weekOfYear, from: $0) }
        }
        guard let from = week(trade.window.startMonth), let to = week(trade.window.endMonth) else { return nil }
        return from == to ? "KW \(from)" : "KW \(from)–\(to)"
    }

    /// Awarded trades that are not done yet, by phase.
    private var awardedTrades: [(trade: Trade, firm: String)] {
        trades.filter { $0.scheduleState != "done" }.sorted { $0.phase < $1.phase }
            .compactMap { trade in awarded[trade.id].map { (trade, $0) } }
    }

    /// Übersicht → „Als Nächstes benötigt“, then the awarded trades with their firm.
    func homeTrades() -> [HomeModel.TradeRow] {
        next.map { trade, count in
            HomeModel.TradeRow(
                tradeId: trade.id, name: trade.name, kw: week(of: trade) ?? "Ph. \(trade.phase)",
                when: Self.offersText(count), statusLabel: count >= 2 ? String(localized: "Vergleichen") : String(localized: "Anfragen"),
                tone: .attention)
        } + awardedTrades.prefix(3).map { trade, firm in
            HomeModel.TradeRow(
                tradeId: trade.id, name: trade.name, kw: week(of: trade) ?? "Ph. \(trade.phase)",
                when: firm, statusLabel: DocumentDetails.awarded, tone: .ordered)
        }
    }

    /// Zeitplan → „Beauftragte Firmen“.
    func awardedRows() -> [ScheduleModel.AskRow] {
        awardedTrades.map { trade, firm in
            ScheduleModel.AskRow(
                name: trade.name,
                sub: ["✓ " + firm, week(of: trade).map { String(localized: "Start ") + $0 }].compactMap { $0 }
                    .joined(separator: ScreenCopy.RealProject.separator),
                target: .trade(id: trade.id))
        }
    }

    /// Zeitplan → „Jetzt Handwerker anfragen“.
    func asks() -> [ScheduleModel.AskRow] {
        next.map { trade, count in
            ScheduleModel.AskRow(
                name: trade.name,
                sub: [week(of: trade).map { String(localized: "Start ") + $0 }, Self.offersText(count)].compactMap { $0 }
                    .joined(separator: ScreenCopy.RealProject.separator),
                target: .trade(id: trade.id))
        }
    }

    /// Gewerk → „Nächste Schritte“.
    func steps(of trade: Trade) -> [GewerkModel.Step] {
        let awarded = trade.statusLabel == DocumentDetails.awarded
        let count = offers.filter { $0.tradeId == trade.id }.count
        return [
            GewerkModel.Step(label: String(localized: "Angebote einholen"), done: awarded || count >= 2),
            GewerkModel.Step(label: String(localized: "Angebote vergleichen"), done: awarded),
            GewerkModel.Step(label: String(localized: "Auftrag vergeben, Termin fixieren"), done: awarded),
        ]
    }

    var projectLabel: String {
        [project.buildingType, project.address].filter { !$0.isEmpty }.joined(separator: ScreenCopy.RealProject.separator)
    }
    var phaseLabel: String { String(localized: "Phase \(project.phase.current) von \(project.phase.total)") }
    var constructionLabel: String { project.constructionStart.isEmpty ? "" : String(localized: "Baubeginn \(project.constructionStart)") }
    var moveInLabel: String { project.moveIn.isEmpty ? "" : String(localized: "Einzug geplant \(project.moveIn)") }
    var documentsKicker: String { String(localized: "\(documents.counts.all) Dokumente · \(documents.counts.trades) Gewerke") }

    /// Zeitplan: the axis starts at the project's Baubeginn („Mai 2027“, „05.2027“) and today is counted from it; a
    /// Baubeginn that does not parse gives no axis labels and no today line. No asks.
    func schedule(_ base: Schedule, now: Date) -> Schedule {
        guard let start = Self.month(project.constructionStart) else {
            return Schedule(originLabel: project.constructionStart, spanMonths: base.spanMonths, todayMonth: -1, axis: [], asks: [])
        }
        var berlin = Calendar(identifier: .gregorian)
        berlin.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .current
        let parts = berlin.dateComponents([.year, .month, .day], from: now)
        let days = Double(berlin.range(of: .day, in: .month, for: now)?.count ?? 30)
        let elapsed = Double((parts.year ?? 0) * 12 + (parts.month ?? 1) - 1 - start) + Double((parts.day ?? 1) - 1) / days
        let axis = base.axis.map { label -> Schedule.AxisLabel in
            let index = start + label.month
            let name = Self.monthNames[index % 12]
            return Schedule.AxisLabel(month: label.month, label: label.month % 12 == 0 ? "\(name) \(String(format: "%02d", (index / 12) % 100))" : name)
        }
        return Schedule(originLabel: project.constructionStart, spanMonths: base.spanMonths, todayMonth: elapsed, axis: axis, asks: [])
    }

    static let monthNames = [String(localized: "Jan"), String(localized: "Feb"), String(localized: "Mär"), String(localized: "Apr"), String(localized: "Mai"), String(localized: "Jun"), String(localized: "Jul"), String(localized: "Aug"), String(localized: "Sep"), String(localized: "Okt"), String(localized: "Nov"), String(localized: "Dez")]

    /// „März 2026“, „Mär 2026“, „3.2026“, „03/2026“, „01.03.2026“ → months since year 0 (year·12 + month−1); anything else `nil`.
    static func month(_ text: String) -> Int? {
        var parts = text.lowercased().split(whereSeparator: { " ./-".contains($0) }).map(String.init)
        if parts.count == 3, let day = Int(parts[0]), (1...31).contains(day) { parts.removeFirst() }
        guard parts.count == 2, let year = Int(parts[1]), year >= 1900 else { return nil }
        let month: Int?
        if let number = Int(parts[0]) {
            month = (1...12).contains(number) ? number : nil
        } else {
            let word = parts[0].replacingOccurrences(of: "ä", with: "a").replacingOccurrences(of: "ae", with: "a")
            month = ["jan", "feb", "mar", "apr", "mai", "jun", "jul", "aug", "sep", "okt", "nov", "dez"]
                .firstIndex { word.hasPrefix($0) }.map { $0 + 1 }
        }
        return month.map { year * 12 + $0 - 1 }
    }

    /// The count of the document category labelled `label` („Angebote“ …).
    func count(of label: String) -> String? { documents.categories.first { $0.label == label }?.count }

    /// Profil → Bauvorhaben: Projekt, Baubeginn and Beteiligte follow the project; other rows keep their text.
    func profileValue(_ group: String, _ label: String) -> String? {
        guard group == ScreenCopy.RealProject.profileGroup else { return nil }
        switch label {
        case "Projekt": return project.address.isEmpty ? project.buildingType : project.address
        case "Baubeginn": return project.constructionStart
        case "Beteiligte": return ""
        default: return nil
        }
    }
}
