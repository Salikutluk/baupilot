import Foundation

/// docs/ux-review-2-navigation.md NV-1: Übersicht · Zeitplan · Kosten · Abnahmen · Dokumente. Profil is a sheet (NV-8).
enum AppTab: String, CaseIterable, Sendable { case home, schedule, costs, inspections, documents }

enum AppRoute: Hashable, Sendable {
    case trade(id: String)
    case compare(tradeId: String)
    case document(id: String)
    case notifications
    case inspection(tradeId: String)
    case inspectionStep(tradeId: String, elementId: String, step: Int)
    case newDefect
    case signOff(inspectionId: String)
    /// docs/ux-review-maengel.md MA-16b, screen 69: „Protokoll prüfen“ above the sign-off.
    case signOffReview(inspectionId: String)
    case inspectionCheck(tradeId: String, check: String)
    case inspectionRoom(tradeId: String, roomId: String)
    case inspectionCheckItem(tradeId: String, check: String, item: String)
    /// docs/eigene-pruefpunkte.md screen 59: `inspection/{tradeId}/own/{pointId}`.
    case ownPoint(tradeId: String, pointId: String)
    /// M9 W9/W10: a PDF on the device or in the `pdfs` bucket; `id` is the document id or, for a protocol, the trade.
    case pdf(source: PdfSource, id: String)
    /// M10: one of the 16 new screens (design/screens.md rows 35–50).
    case m10(M10Screen)
    /// docs/rechnungen.md screen 71: `document/{id}/invoice`, the check of an invoice document.
    case invoice(documentId: String)
}

/// M9 W9/W10: an imported or synced document, or the signed protocol of an inspection.
/// docs/ux-review-3.md UX3-2: `resolvedReport` is the report „Behobene Mängel“ of a trade (`id`), made on the device.
enum PdfSource: String, Hashable, Sendable { case document, signedProtocol = "protocol", resolvedReport = "report" }

/// The two views of the Abnahmen tab root (the "Ansicht" tablist of IosAbnGewerke / IosAbnMaengel).
enum InspectionsView: String, CaseIterable, Sendable { case trades, defects }

/// What a target string from the fixture opens: a pushed route or a whole tab.
enum NavigationTarget: Equatable, Sendable {
    case push(AppRoute)
    case tab(AppTab)
    /// The open-defects view of the Abnahmen tab root.
    case defects
    /// docs/ux-review-2-felder.md FE-5: the trade's Abschläge (the shell keeps the trade, so it opens them itself).
    case payments(tradeId: String)
    /// NV-13: `profile` opens the Profil sheet; NV-7b: `projects` opens „Bauvorhaben wechseln“.
    case profile, projects
}

struct AppNavigation: Equatable, Sendable {
    var isLoggedIn: Bool = false
    var selectedTab: AppTab = .home
    var paths: [AppTab: [AppRoute]] = [:]
    var inspectionsView: InspectionsView = .trades
    /// docs/ux-review-zeitplan.md ZP-1: „Balken“ instead of the list, for the session (not saved).
    var scheduleBars = false
    /// „Konto erstellen“ (screen 51) over the login.
    var registering = false
    /// docs/ux-review-2-erster-start.md ES-6: after „Eigenes Bauvorhaben anlegen“ → Konto erstellen, the empty state
    /// opens „Bauvorhaben anlegen“ once.
    var createsProject = false
    /// NV-8: the Profil page sheet and its own stack (its pages push inside the sheet, NV-8a).
    var showsProfile = false
    var profilePath: [AppRoute] = []
    /// NV-7: the „Bauvorhaben wechseln“ sheet over the current screen.
    var showsProjects = false

    mutating func logIn() {
        isLoggedIn = true
        registering = false
        selectedTab = .home
        paths = [:]
        inspectionsView = .trades
        closeProfile()
        showsProjects = false
    }

    /// Signing out: back to the initial logged-out state (home tab, no stacks, trades view).
    mutating func logOut() {
        self = AppNavigation()
    }

    /// The stack pushes and pops act on: the Profil sheet's while it shows, else the selected tab's.
    var currentPath: [AppRoute] {
        get { showsProfile ? profilePath : path(for: selectedTab) }
        set {
            if showsProfile {
                profilePath = newValue
            } else {
                paths[selectedTab] = newValue.isEmpty ? nil : newValue
            }
        }
    }

    mutating func openProfile() {
        guard isLoggedIn else { return }
        showsProjects = false
        showsProfile = true
        profilePath = []
    }

    mutating func closeProfile() {
        showsProfile = false
        profilePath = []
    }

    mutating func openProjects() {
        guard isLoggedIn else { return }
        showsProjects = true
    }

    /// Another tab: switch only. The same tab: pop to its root. The sheets close.
    mutating func select(_ tab: AppTab) {
        closeProfile()
        showsProjects = false
        if tab == selectedTab {
            paths[tab] = nil
        } else {
            selectedTab = tab
        }
    }

    mutating func push(_ route: AppRoute) {
        guard isLoggedIn else { return }
        currentPath.append(route)
    }

    /// Pushes `route` on the current stack. A route already on that stack is not added again: the stack is
    /// truncated after it, so a path built here never holds a route twice.
    mutating func open(_ route: AppRoute) {
        guard isLoggedIn else { return }
        let path = currentPath
        if let index = path.firstIndex(of: route) {
            currentPath = Array(path[...index])
        } else {
            currentPath = path + [route]
        }
    }

    /// Pushes `anchor`, then `route` on top of it, in one state change (each through `open`, so no duplicates).
    mutating func open(_ route: AppRoute, above anchor: AppRoute) {
        guard isLoggedIn else { return }
        open(anchor)
        open(route)
    }

    /// Changes the view of the Abnahmen root only; tab and stacks stay.
    mutating func selectInspectionsView(_ view: InspectionsView) {
        guard isLoggedIn else { return }
        inspectionsView = view
    }

    /// The open-defects list is a root view: selects the Abnahmen tab, clears its stack and shows that view.
    mutating func showDefects() {
        guard isLoggedIn else { return }
        closeProfile()
        showsProjects = false
        selectedTab = .inspections
        paths[.inspections] = nil
        inspectionsView = .defects
    }

    mutating func go(_ target: NavigationTarget) {
        switch target {
        case let .push(route): open(route)
        case let .tab(tab): select(tab)
        case .defects: showDefects()
        case .profile: openProfile()
        case .projects: openProjects()
        case .payments: break
        }
    }

    mutating func pop() {
        guard isLoggedIn, !currentPath.isEmpty else { return }
        currentPath.removeLast()
    }

    /// Saving the defect form: pops it. Opened from the element list or a step of `formTradeId`, the M4 flow
    /// continues instead (sign-off above the list when the trade has one, else the list). No-op unless
    /// `.newDefect` is on top of the selected tab's stack.
    mutating func saveDefect(formTradeId: String, hasSignOff: Bool) {
        let path = currentPath
        guard isLoggedIn, path.last == .newDefect else { return }
        let below = path.count >= 2 ? path[path.count - 2] : nil
        switch below {
        case .inspection(formTradeId), .inspectionStep(formTradeId, _, _):
            let list = AppRoute.inspection(tradeId: formTradeId)
            if hasSignOff {
                open(.signOff(inspectionId: formTradeId), above: list)
            } else {
                open(list)
            }
        case .ownPoint:
            // docs/eigene-pruefpunkte.md: the defect of an own point goes back to the sign-off (screen 14).
            pop()
            pop()
        default:
            pop()
        }
    }

    /// `NavigationStack(path:)` binding writes. Logged out: no-op.
    mutating func setPath(_ path: [AppRoute], for tab: AppTab) {
        guard isLoggedIn else { return }
        paths[tab] = path.isEmpty ? nil : path
    }

    /// The Profil sheet's `NavigationStack(path:)` binding writes.
    mutating func setProfilePath(_ path: [AppRoute]) {
        guard isLoggedIn else { return }
        profilePath = path
    }

    func path(for tab: AppTab) -> [AppRoute] { paths[tab] ?? [] }

    var showsTabBar: Bool { path(for: selectedTab).isEmpty }
}
