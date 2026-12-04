import Foundation

/// The read side of the local store: every read assembles (or reuses) the fixture-shaped snapshot and hands it to
/// `MockRepository`, so the fixture models do all the decoding.
final class LocalRepository: BackendRepository {
    let store: LocalStore
    let fixture: Data
    /// The wall clock (M9 F1); tests pass a fixed one.
    let clock: @Sendable () -> Date

    init(store: LocalStore, fixture: Data, clock: @escaping @Sendable () -> Date = { Date() }) {
        self.store = store
        self.fixture = fixture
        self.clock = clock
    }

    /// Bumped whenever the stored data changes; the UI reloads on a new value.
    func dataVersion() async -> Int64 {
        await store.dataVersion()
    }

    /// Number of records the reads currently leave out because they fail strict decoding (D23).
    func skippedRecords() async -> Int {
        _ = try? await snapshot()
        return await store.skippedRecords()
    }

    /// M9 F1 (R21): the start of today in Europe/Berlin; the fixture's `meta.now` stays available as `designNow()`.
    func now() async throws -> Date {
        var berlin = Calendar(identifier: .gregorian)
        guard let zone = TimeZone(identifier: "Europe/Berlin") else { throw RepositoryError.fixtureMissing("Europe/Berlin") }
        berlin.timeZone = zone
        return berlin.startOfDay(for: clock())
    }

    func designNow() async throws -> Date { try await snapshot().now() }

    /// M9 F2: the step records of the active project with the photos each owns.
    func steps() async throws -> [LiveStep] {
        try await store.liveSteps()
    }
    func project() async throws -> Project { try await snapshot().project() }
    func trades() async throws -> [Trade] { try await snapshot().trades() }
    func schedule() async throws -> Schedule { try await snapshot().schedule() }
    func offers(tradeId: String?) async throws -> [Offer] { try await snapshot().offers(tradeId: tradeId) }
    func comparison(tradeId: String) async throws -> Comparison? { try await snapshot().comparison(tradeId: tradeId) }
    func documents() async throws -> Documents { try await snapshot().documents() }
    /// M9 F1: due text and urgency count from today; a defect whose deadline does not parse keeps its stored texts.
    func defects() async throws -> [Defect] {
        let today = DueLabels.isoDay(clock())
        return try await snapshot().defects().map { d in
            guard let days = DueLabels.days(until: d.deadline, from: today) else { return d }
            return Defect(
                id: d.id, tradeId: d.tradeId, trade: d.trade, title: d.title, deadline: d.deadline,
                deadlineLabel: d.deadlineLabel, dueLabel: DueLabels.dueLabel(days: days),
                urgency: DueLabels.urgency(days: days), meta: d.meta, photos: d.photos, severity: d.severity,
                description: d.description, elementId: d.elementId, responsible: d.responsible,
                notifyByEmail: d.notifyByEmail)
        }
    }
    func resolvedDefects() async throws -> ResolvedDefects { try await snapshot().resolvedDefects() }
    func notifications() async throws -> [NotificationGroup] { try await snapshot().notifications() }
    func inspections() async throws -> JSONValue { try await snapshot().inspections() }
    func measurements() async throws -> JSONValue { try await snapshot().measurements() }
    func screen(_ name: String) async throws -> JSONValue? { try await snapshot().screen(name) }

    private func snapshot() async throws -> MockRepository {
        try await store.snapshotRepository(fixture: fixture)
    }
}
