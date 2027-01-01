import XCTest
@testable import Baupilot

/// docs/gewerke-verwalten.md: „Gewerk hinzufügen“, deleting any trade of a real project, and bringing one back
/// (Android: TradeWritesTest).
final class TradeWritesTests: XCTestCase {
    private var store: LocalStore!
    private var projects: LocalProjects!
    private var repository: LocalRepository!

    override func setUp() async throws {
        let data = try Data(contentsOf: XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json")))
        store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: data)
        let stamps = StampClock(deviceId: "device", now: { Date(timeIntervalSince1970: 1_797_584_400) }, maxSeen: 0, last: 0)
        repository = LocalRepository(store: store, fixture: data, clock: { Date(timeIntervalSince1970: 1_797_584_400) })
        projects = LocalProjects(store: store, stamps: stamps, fixture: data)
        try await projects.create(
            projectId: "pnew", project: NewProject(name: "Haus", address: "Weg 1", constructionStart: "März 2026", construction: "Massiv"),
            userId: "user", role: "bauherr")
    }

    private func names() async throws -> [String] { try await repository.trades().map(\.name) }

    func testANewTradeGoesAfterTheChosenOneAndTheFollowersMoveOn() async throws {
        let result = try await projects.addTrade(projectId: "pnew", name: "Photovoltaik", after: "roofing", start: nil, end: nil)
        guard case let .added(id) = result else { return XCTFail("\(result)") }
        XCTAssertTrue(id.hasPrefix("t_"))
        let trades = try await repository.trades()
        XCTAssertEqual(trades.map(\.phase), Array(1...12))
        XCTAssertEqual(trades[4].name, "Photovoltaik")
        XCTAssertEqual(trades[4].scheduleState, "planned")
        XCTAssertEqual(trades[4].window.startMonth, 9.5)
        XCTAssertEqual(trades[4].window.endMonth, 10.5)
        XCTAssertEqual(trades[5].id, "windows")
        let ops = try await store.outbox()
        XCTAssertTrue(ops.contains { $0.table == "trades" && $0.rowId == RemoteIds.composite(projectId: "pnew", id) })
        XCTAssertTrue(ops.contains { $0.table == "trades" && $0.rowId == "pnew.windows" })
    }

    func testADuplicateNameIsRefused() async throws {
        let result = try await projects.addTrade(projectId: "pnew", name: " estrich ", after: nil, start: nil, end: nil)
        XCTAssertEqual(result, .duplicate)
        let count = try await repository.trades().count
        XCTAssertEqual(count, 11)
    }

    func testDeletingThePhaseTradeMovesThePhaseOn() async throws {
        let deleted = try await projects.deleteTrade(projectId: "pnew", tradeId: "earthworks", renumber: true)
        XCTAssertTrue(deleted)
        let project = try await repository.project()
        XCTAssertEqual(project.phase.tradeId, "shell")
        XCTAssertEqual(project.phase.total, 10)
        let phases = try await repository.trades().map(\.phase)
        XCTAssertEqual(phases, Array(1...10))
    }

    func testTheNameOfADeletedTradeBringsItBack() async throws {
        _ = try await projects.deleteTrade(projectId: "pnew", tradeId: "screed", renumber: true)
        let suggestions = try await projects.tradeSuggestions(projectId: "pnew")
        XCTAssertEqual(suggestions.first, "Estrich")
        XCTAssertTrue(suggestions.contains("Photovoltaik"))
        XCTAssertFalse(suggestions.contains("Rohbau"))
        let result = try await projects.addTrade(projectId: "pnew", name: "Estrich", after: "plumbing", start: "2027-01-04", end: nil)
        XCTAssertEqual(result, .restored("screed"))
        let trades = try await repository.trades()
        XCTAssertEqual(trades.first { $0.id == "screed" }?.phase, 8)
        let gone = try await projects.deletedTrades(projectId: "pnew")
        XCTAssertTrue(gone.isEmpty)
    }

    func testADeletedTradeLeavesTheCosts() async throws {
        _ = try await projects.setFinalPrice(projectId: "pnew", tradeId: "tiles", cents: 1_200_000, today: "2026-12-18")
        let before = try await repository.costInputs().finalPrices
        XCTAssertEqual(before["tiles"], 1_200_000)
        _ = try await projects.deleteTrade(projectId: "pnew", tradeId: "tiles", renumber: true)
        let after = try await repository.costInputs()
        XCTAssertNil(after.finalPrices["tiles"])
        XCTAssertFalse(after.trades.contains { $0.id == "tiles" })
    }
}
