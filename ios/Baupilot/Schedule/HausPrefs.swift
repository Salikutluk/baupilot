import Foundation

/// docs/ux-review-onboarding.md OB-35e: the questions as far as they were answered (answers, question shown, preview).
struct HausDraft: Codable, Equatable, Sendable {
    var answers: HausAnswers
    /// The index into `answers.questions`.
    var step: Int
    /// „Ihr Zeitplan“ was showing.
    var preview: Bool
}

/// OB-35b/OB-35e: what the device keeps per project, outside the synced data (no schema field): the Zeitplan card is
/// settled (the questions were applied or „Nicht mehr anzeigen“ chosen) and the draft of the questions.
final class HausPrefs: @unchecked Sendable {
    private let defaults: UserDefaults

    init(defaults: UserDefaults) { self.defaults = defaults }

    static let shared = HausPrefs(defaults: .standard)

    /// The probe's and UI tests' own defaults: new on every launch unless `keep` (a relaunch within one UI test, OB-35e).
    static func probe(keep: Bool) -> HausPrefs {
        let suite = "de.baupilot.probe.haus"
        return keep ? HausPrefs(defaults: UserDefaults(suiteName: suite) ?? .standard) : volatile(suite)
    }

    /// UI tests and the probe start without what an earlier run kept.
    static func volatile(_ suite: String) -> HausPrefs {
        UserDefaults().removePersistentDomain(forName: suite)
        return HausPrefs(defaults: UserDefaults(suiteName: suite) ?? .standard)
    }

    private static func settledKey(_ projectId: String) -> String { "hausFragen.settled.\(projectId)" }
    private static func draftKey(_ projectId: String) -> String { "hausFragen.draft.\(projectId)" }

    func isSettled(_ projectId: String) -> Bool { defaults.bool(forKey: Self.settledKey(projectId)) }

    func settle(_ projectId: String) { defaults.set(true, forKey: Self.settledKey(projectId)) }

    /// docs/ux-review-2-erster-start.md ES-3: „Erste Schritte“ of a project created on this device (`nil`: never shown).
    enum FirstSteps: String { case open, hidden, done }

    private static func firstStepsKey(_ projectId: String) -> String { "firstSteps.\(projectId)" }
    private static func invitedKey(_ projectId: String) -> String { "firstSteps.invited.\(projectId)" }

    func firstSteps(_ projectId: String) -> FirstSteps? {
        defaults.string(forKey: Self.firstStepsKey(projectId)).flatMap(FirstSteps.init(rawValue:))
    }

    func setFirstSteps(_ state: FirstSteps, projectId: String) {
        defaults.set(state.rawValue, forKey: Self.firstStepsKey(projectId))
    }

    /// ES-2 step 3: an invitation was sent from this device.
    func invited(_ projectId: String) -> Bool { defaults.bool(forKey: Self.invitedKey(projectId)) }

    func markInvited(_ projectId: String) { defaults.set(true, forKey: Self.invitedKey(projectId)) }

    func draft(_ projectId: String) -> HausDraft? {
        defaults.data(forKey: Self.draftKey(projectId)).flatMap { try? JSONDecoder().decode(HausDraft.self, from: $0) }
    }

    /// `nil` forgets the draft.
    func save(_ draft: HausDraft?, projectId: String) {
        if let draft, let data = try? JSONEncoder().encode(draft) {
            defaults.set(data, forKey: Self.draftKey(projectId))
        } else {
            defaults.removeObject(forKey: Self.draftKey(projectId))
        }
    }
}
