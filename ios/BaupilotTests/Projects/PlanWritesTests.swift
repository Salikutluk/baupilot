import XCTest
@testable import Baupilot

/// docs/gewerk-erledigt.md: „Als erledigt markieren“, „Wieder öffnen“, „Termine“ and „Plan anpassen“ (Android: PlanWritesTest).
@MainActor
final class PlanWritesTests: XCTestCase {
    private let today = PlanShift.day(2026, 12, 18)
    private let start = 2026 * 12 + 2
    private let pid = "pnew"

    private func seeded() async throws -> (LocalStore, LocalProjects, LocalRepository) {
        let data = try Data(contentsOf: XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json")))
        let store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: data)
        let stamps = StampClock(deviceId: "device", now: { Date(timeIntervalSince1970: 1_797_584_400) }, maxSeen: 0, last: 0)
        let repository = LocalRepository(store: store, fixture: data, clock: { Date(timeIntervalSince1970: 1_797_584_400) })
        let projects = LocalProjects(store: store, stamps: stamps, fixture: data)
        // The fixture's windows count from März 2026, like this project's Baubeginn.
        try await projects.create(
            projectId: pid, project: NewProject(name: "Haus", address: "Weg 1", constructionStart: "März 2026", construction: "Massiv"),
            userId: "user", role: "bauherr", owner: nil)
        return (store, projects, repository)
    }

    private func fields(_ store: LocalStore, _ tradeId: String) async throws -> [String: WireJSON] {
        let record = try await store.tradeRecord(projectId: pid, tradeId: tradeId)
        return try XCTUnwrap(record).fields
    }

    private func text(_ fields: [String: WireJSON], _ key: String) -> String? {
        if case let .string(v)? = fields[key] { v } else { nil }
    }

    private func window(_ store: LocalStore, _ tradeId: String) async throws -> Trade.Window {
        guard case let .object(w)? = try await fields(store, tradeId)["window"] else { throw XCTSkip("no window") }
        func number(_ v: WireJSON?) -> Double {
            switch v {
            case let .double(d)?: d
            case let .int(i)?: Double(i)
            default: .nan
            }
        }
        return Trade.Window(startMonth: number(w["startMonth"]), endMonth: number(w["endMonth"]))
    }

    func testMarkingDoneEarlyEndsTodayAndReportsTheShift() async throws {
        let (store, projects, repository) = try await seeded()
        let plan = try await projects.markTradeDone(projectId: pid, tradeId: "screed", today: today)

        // Estrich ended on 01.04.2027 (window 13.0): 104 days earlier.
        XCTAssertEqual(plan, PlanResult(stored: true, days: -104, end: "2026-12-18"))
        let f = try await fields(store, "screed")
        XCTAssertEqual(text(f, "scheduleState"), "done")
        XCTAssertEqual(text(f, "endDate"), "2026-12-18")
        XCTAssertNil(text(f, "startDate"))
        let w = try await window(store, "screed")
        XCTAssertEqual(PlanShift.date(start, w.endMonth), today)
        XCTAssertEqual(w.startMonth, w.endMonth)
        let trades = try await repository.trades()
        XCTAssertEqual(trades.first { $0.id == "screed" }?.statusLabel, "Erledigt")
        XCTAssertEqual(PlanShift.followers(trades, of: "screed").map(\.id), ["tiles", "painting", "landscaping"])
        let project = try await repository.project()
        XCTAssertEqual(project.phase.progressPercent, 9)
        XCTAssertEqual(project.phase.tradeId, "earthworks")
        let ops = try await store.outbox()
        XCTAssertTrue(ops.contains { $0.table == "trades" && $0.rowId == "pnew.screed" })
    }

    func testMovingShiftsWindowsAndDatesOfTheGivenTradesOnly() async throws {
        let (store, projects, _) = try await seeded()
        _ = try await projects.saveTradeDates(projectId: pid, tradeId: "tiles", dates: TradeDates(start: "2027-01-20", end: nil, acceptance: "2027-05-03"))
        var before: [String: Trade.Window] = [:]
        for id in ["tiles", "painting", "landscaping", "plumbing"] { before[id] = try await window(store, id) }

        let moved = try await projects.shiftTrades(projectId: pid, tradeIds: ["tiles", "painting", "landscaping"], days: -104)
        XCTAssertTrue(moved)

        for id in ["tiles", "painting", "landscaping"] {
            let end = try await window(store, id).endMonth
            XCTAssertEqual(PlanShift.date(start, end), PlanShift.adding(-104, to: PlanShift.date(start, before[id]!.endMonth)), id)
        }
        let tiles = try await fields(store, "tiles")
        XCTAssertEqual(text(tiles, "startDate"), "2026-10-08")
        XCTAssertEqual(text(tiles, "acceptanceDate"), "2027-01-19")
        let plumbing = try await window(store, "plumbing")
        XCTAssertEqual(plumbing.startMonth, before["plumbing"]!.startMonth)
        XCTAssertEqual(plumbing.endMonth, before["plumbing"]!.endMonth)
    }

    func testALaterEndInTermineReportsTheShift() async throws {
        let (store, projects, _) = try await seeded()
        let plan = try await projects.saveTradeDates(projectId: pid, tradeId: "electrical", dates: TradeDates(start: nil, end: "2027-03-15", acceptance: nil))

        // Elektro ended on 01.03.2027 (window 12.0); now 14 days later.
        XCTAssertEqual(plan, PlanResult(stored: true, days: 14, end: "2027-03-15"))
        let w = try await window(store, "electrical")
        XCTAssertEqual(PlanShift.date(start, w.endMonth), PlanShift.day(2027, 3, 15))
        XCTAssertEqual(w.startMonth, 10.1)
        let again = try await projects.saveTradeDates(projectId: pid, tradeId: "electrical", dates: TradeDates(start: nil, end: "2027-03-15", acceptance: nil))
        XCTAssertEqual(again.days, 0)
    }

    func testReopeningKeepsTheDates() async throws {
        let (store, projects, _) = try await seeded()
        _ = try await projects.markTradeDone(projectId: pid, tradeId: "screed", today: today)
        let reopened = try await projects.reopenTrade(projectId: pid, tradeId: "screed", today: today)
        XCTAssertTrue(reopened)
        let screed = try await fields(store, "screed")
        XCTAssertEqual(text(screed, "scheduleState"), "running")
        XCTAssertEqual(text(screed, "endDate"), "2026-12-18")
        let unknown = try await projects.markTradeDone(projectId: pid, tradeId: "nope", today: today)
        XCTAssertFalse(unknown.stored)
    }
}
