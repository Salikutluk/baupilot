import Foundation

/// Titles of the pushed screens and the back-button labels derived from them.
struct RouteTitles: Sendable, Equatable {
    /// IosGewerk.dc.html:94 (title of the comparison screen; the fixture carries no text for it)
    static let compareTitle = String(localized: "Angebote vergleichen")

    let tabLabels: [AppTab: String]
    let tradeNames: [String: String]
    let documentTitles: [String: String]
    let compareTitle: String
    let notificationsTitle: String
    /// Overview row names by trade id ("Fenster & Türen").
    var inspectionTitles: [String: String] = [:]
    /// Step model titles by their route ("F8 · Schlafen").
    var stepTitles: [AppRoute: String] = [:]
    var newDefectTitle: String = ""
    /// Sign-off titles by inspection id ("Abnahme abschließen").
    var signOffTitles: [String: String] = [:]
    /// Titles of the check and room screens by their route; a missing one falls back to the check key or room id.
    var checkTitles: [AppRoute: String] = [:]
    /// Back-button labels of a screen pushed on the key route, where they differ from its title ("Sanitär").
    var inspectionBackLabels: [AppRoute: String] = [:]

    /// A missing name falls back to the id, so a title is never empty.
    func title(_ route: AppRoute) -> String {
        switch route {
        case let .trade(id): return tradeNames[id] ?? id
        case .compare: return compareTitle
        case let .document(id): return documentTitles[id] ?? id
        case .notifications: return notificationsTitle
        case let .inspection(tradeId): return inspectionTitles[tradeId] ?? tradeId
        case let .inspectionStep(_, elementId, _): return stepTitles[route] ?? elementId
        case .newDefect: return newDefectTitle
        case let .signOff(inspectionId): return signOffTitles[inspectionId] ?? inspectionId
        case .signOffReview: return ProtocolReviewModel.title
        case let .inspectionCheck(_, check): return checkTitles[route] ?? check
        case let .inspectionRoom(_, roomId): return checkTitles[route] ?? roomId
        case let .inspectionCheckItem(_, check, _): return checkTitles[route] ?? check
        case .ownPoint: return OwnPointCopy.title
        case let .pdf(.document, id): return documentTitles[id] ?? id
        case let .pdf(.signedProtocol, id): return tradeNames[id] ?? id
        case let .pdf(.resolvedReport, id): return String(localized: "Behobene Mängel · \(tradeNames[id] ?? id)")
        case let .m10(screen): return M10Screen.titles[screen] ?? screen.name
        case .invoice: return M10Screen.titles[.rechnungPruefen] ?? ""
        }
    }

    /// The first entry of a stack goes back to its tab; every other one to the title of the screen below it.
    func backLabel(path: [AppRoute], index: Int, tab: AppTab) -> String {
        guard index > 0, index < path.count else { return tabLabels[tab] ?? "" }
        let parent = path[index - 1]
        return inspectionBackLabels[parent] ?? title(parent)
    }
}
