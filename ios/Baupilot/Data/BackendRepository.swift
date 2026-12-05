import Foundation

protocol BackendRepository: Sendable {
    func now() async throws -> Date
    func project() async throws -> Project
    func trades() async throws -> [Trade]
    func schedule() async throws -> Schedule
    func offers(tradeId: String?) async throws -> [Offer]
    func comparison(tradeId: String) async throws -> Comparison?
    func documents() async throws -> Documents
    func defects() async throws -> [Defect]
    func resolvedDefects() async throws -> ResolvedDefects
    func notifications() async throws -> [NotificationGroup]
    func inspections() async throws -> JSONValue
    func measurements() async throws -> JSONValue
    func screen(_ name: String) async throws -> JSONValue?
    /// M9: the day the fixture was designed on (`meta.now`); frozen design texts such as the default Frist are relative to it.
    func designNow() async throws -> Date
    /// M9 F2: the captured steps; none means the read models show exactly the fixture.
    func steps() async throws -> [LiveStep]
    /// M9 W2: the stored settings switches by prefs key; none means the fixture's `checked`.
    func preferences() async -> [String: Bool]
    /// M9 W9: ids of the documents whose record names a PDF file (imported or synced); none for the fixture.
    func documentFiles() async -> Set<String>
}

extension BackendRepository {
    func designNow() async throws -> Date { try await now() }
    func steps() async throws -> [LiveStep] { [] }
    func preferences() async -> [String: Bool] { [:] }
    func documentFiles() async -> Set<String> { [] }
}
