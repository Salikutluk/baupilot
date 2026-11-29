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

    init(makeId: @escaping () -> String = { DefectDraftTracker.randomId() }) {
        self.makeId = makeId
    }

    /// `df_` + a random UUID without dashes, lowercase (D10).
    static func randomId() -> String {
        "df_" + UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: "")
    }

    mutating func update(paths: [AppTab: [AppRoute]], saved: Bool) -> DraftEvent {
        let present = paths.values.contains { $0.contains(.newDefect) }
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
