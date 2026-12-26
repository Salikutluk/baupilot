import Foundation

enum AppTab: String, CaseIterable, Sendable { case home, schedule, inspections, documents, profile }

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
enum PdfSource: String, Hashable, Sendable { case document, signedProtocol = "protocol" }

/// The two views of the Abnahmen tab root (the "Ansicht" tablist of IosAbnGewerke / IosAbnMaengel).
enum InspectionsView: String, CaseIterable, Sendable { case trades, defects }

/// What a target string from the fixture opens: a pushed route or a whole tab.
enum NavigationTarget: Equatable, Sendable {
    case push(AppRoute)
    case tab(AppTab)
    /// The open-defects view of the Abnahmen tab root.
    case defects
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

    mutating func logIn() {
        isLoggedIn = true
        registering = false
        selectedTab = .home
        paths = [:]
        inspectionsView = .trades
    }

    /// Signing out: back to the initial logged-out state (home tab, no stacks, trades view).
    mutating func logOut() {
        self = AppNavigation()
    }

    /// Another tab: switch only. The same tab: pop to its root.
    mutating func select(_ tab: AppTab) {
        if tab == selectedTab {
            paths[tab] = nil
        } else {
            selectedTab = tab
        }
    }

    mutating func push(_ route: AppRoute) {
        guard isLoggedIn else { return }
        paths[selectedTab, default: []].append(route)
    }

    /// Pushes `route` on the selected tab. A route already on that stack is not added again: the stack is
    /// truncated after it, so a path built here never holds a route twice.
    mutating func open(_ route: AppRoute) {
        guard isLoggedIn else { return }
        let path = path(for: selectedTab)
        if let index = path.firstIndex(of: route) {
            paths[selectedTab] = Array(path[...index])
        } else {
            paths[selectedTab] = path + [route]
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
        selectedTab = .inspections
        paths[.inspections] = nil
        inspectionsView = .defects
    }

    mutating func go(_ target: NavigationTarget) {
        switch target {
        case let .push(route): open(route)
        case let .tab(tab): select(tab)
        case .defects: showDefects()
        }
    }

    mutating func pop() {
        guard isLoggedIn, var path = paths[selectedTab], !path.isEmpty else { return }
        path.removeLast()
        paths[selectedTab] = path.isEmpty ? nil : path
    }

    /// Saving the defect form: pops it. Opened from the element list or a step of `formTradeId`, the M4 flow
    /// continues instead (sign-off above the list when the trade has one, else the list). No-op unless
    /// `.newDefect` is on top of the selected tab's stack.
    mutating func saveDefect(formTradeId: String, hasSignOff: Bool) {
        guard isLoggedIn, let path = paths[selectedTab], path.last == .newDefect else { return }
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

    func path(for tab: AppTab) -> [AppRoute] { paths[tab] ?? [] }

    var showsTabBar: Bool { path(for: selectedTab).isEmpty }
}
