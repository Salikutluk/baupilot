import Foundation

/// What the draft defect (photos taken before "Sichern") needs after a navigation change (I11).
enum DraftEvent: Equatable, Sendable {
    case started(String)
    case discarded(String)
    case none
}

/// Fed with the navigation `paths` after every change. `.newDefect` appearing in any tab's stack starts a draft; it
/// vanishing from all stacks without a save discards it (pop, re-selecting the tab, logout, `open` replacing the
/// stack); a save keeps it. The form stays alive on a background tab, so every stack counts. The tracker only reports
/// events; the caller decides what to do with the store.
struct DefectDraftTracker {
    private(set) var draftId: String?
    private let makeId: () -> String
    /// The route whose presence holds the draft: the defect form, or (docs/eigene-pruefpunkte.md) an own point.
    private let isDraftRoute: (AppRoute) -> Bool

    init(
        makeId: @escaping () -> String = { DefectDraftTracker.randomId() },
        isDraftRoute: @escaping (AppRoute) -> Bool = { $0 == .newDefect }
    ) {
        self.makeId = makeId
        self.isDraftRoute = isDraftRoute
    }

    /// docs/eigene-pruefpunkte.md: the photos taken on screen 59 before „In Ordnung“ / „Mangel“; leaving discards them.
    static func ownPoint() -> DefectDraftTracker {
        DefectDraftTracker(makeId: { "dp_" + UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: "") }) {
            if case .ownPoint = $0 { return true }
            return false
        }
    }

    /// `df_` + a random UUID without dashes, lowercase (D10).
    static func randomId() -> String {
        "df_" + UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: "")
    }

    mutating func update(paths: [AppTab: [AppRoute]], saved: Bool) -> DraftEvent {
        let present = paths.values.contains { $0.contains(where: isDraftRoute) }
        switch (draftId, present) {
        case (nil, true):
            let id = makeId()
            draftId = id
            return .started(id)
        case let (id?, false):
            draftId = nil
            return saved ? .none : .discarded(id)
        default:
            return .none
        }
    }
}
