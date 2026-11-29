import Foundation

/// The read side of the local store: every read assembles (or reuses) the fixture-shaped snapshot and hands it to
/// `MockRepository`, so the fixture models do all the decoding.
final class LocalRepository: BackendRepository {
    let store: LocalStore
    let fixture: Data

    init(store: LocalStore, fixture: Data) {
        self.store = store
        self.fixture = fixture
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

    func now() async throws -> Date { try await snapshot().now() }
    func project() async throws -> Project { try await snapshot().project() }
    func trades() async throws -> [Trade] { try await snapshot().trades() }
    func schedule() async throws -> Schedule { try await snapshot().schedule() }
    func offers(tradeId: String?) async throws -> [Offer] { try await snapshot().offers(tradeId: tradeId) }
    func comparison(tradeId: String) async throws -> Comparison? { try await snapshot().comparison(tradeId: tradeId) }
    func documents() async throws -> Documents { try await snapshot().documents() }
    func defects() async throws -> [Defect] { try await snapshot().defects() }
    func resolvedDefects() async throws -> ResolvedDefects { try await snapshot().resolvedDefects() }
    func notifications() async throws -> [NotificationGroup] { try await snapshot().notifications() }
    func inspections() async throws -> JSONValue { try await snapshot().inspections() }
    func measurements() async throws -> JSONValue { try await snapshot().measurements() }
    func screen(_ name: String) async throws -> JSONValue? { try await snapshot().screen(name) }

    private func snapshot() async throws -> MockRepository {
        try await store.snapshotRepository(fixture: fixture)
    }
}
