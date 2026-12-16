import XCTest
@testable import Baupilot

/// M10 N1 (I-D32 ff.): the provisional `fixtures/n1-content.json` laid over the fixture (Android: `N1ContentTest`).
final class N1ContentTests: XCTestCase {
    /// The fixture with the N1 overlay and the given captured steps, as `LocalRepository` reads it.
    private struct WithN1: BackendRepository {
        let mock: MockRepository
        let n1: JSONValue
        var recorded: [LiveStep] = []

        func now() async throws -> Date { try await mock.now() }
        func project() async throws -> Project { try await mock.project() }
        func trades() async throws -> [Trade] { try await mock.trades() }
        func schedule() async throws -> Schedule { try await mock.schedule() }
        func offers(tradeId: String?) async throws -> [Offer] { try await mock.offers(tradeId: tradeId) }
        func comparison(tradeId: String) async throws -> Comparison? { try await mock.comparison(tradeId: tradeId) }
        func documents() async throws -> Documents { try await mock.documents() }
        func defects() async throws -> [Defect] { try await mock.defects() }
        func resolvedDefects() async throws -> ResolvedDefects { try await mock.resolvedDefects() }
        func notifications() async throws -> [NotificationGroup] { try await mock.notifications() }
        func inspections() async throws -> JSONValue { try N1Content.overlay(try await mock.inspections(), n1) }
        func measurements() async throws -> JSONValue { try await mock.measurements() }
        func screen(_ name: String) async throws -> JSONValue? { try await mock.screen(name) }
        func costInputs() async throws -> CostInputs { try await mock.costInputs() }
        func steps() async throws -> [LiveStep] { recorded }
    }

    private var mock: MockRepository!
    private var n1Data: Data!
    private var n1: JSONValue!

    override func setUp() async throws {
        mock = try MockRepository.bundled()
        n1Data = try XCTUnwrap(N1Content.bundled(), "n1-content.json is bundled")
        n1 = N1Content.parse(n1Data)
    }

    private func withN1(_ steps: [LiveStep] = []) -> WithN1 { WithN1(mock: mock, n1: n1, recorded: steps) }

    private func object(_ value: JSONValue?, _ key: String) -> JSONValue? {
        guard case let .object(members)? = value else { return nil }
        return members[key]
    }

    /// Guide key → (route, fixtureRow) of every guide with a route.
    private var guides: [String: (route: String, row: String?)] {
        guard case let .object(all)? = object(n1, "inspectionGuides") else { return [:] }
        var out: [String: (route: String, row: String?)] = [:]
        for (key, guide) in all {
            guard case let .string(route)? = object(guide, "route") else { continue }
            var row: String?
            if case let .string(text)? = object(guide, "fixtureRow") { row = text }
            out[key] = (route, row)
        }
        return out
    }

    private func opens(_ data: AppData, _ route: AppRoute) -> Bool {
        data.inspectionSteps[route] != nil || data.roomChecks[route] != nil || data.objectChecks[route] != nil
            || data.tileChecks[route] != nil || data.paintChecks[route] != nil || data.readinessChecks[route] != nil
    }

    func testFileIsMarkedProvisional() {
        let review = object(n1, "review")
        XCTAssertEqual(object(review, "status"), .string("Entwurf – fachliche Prüfung ausstehend"))
        XCTAssertEqual(object(review, "checkedOn"), .null)
    }

    func testEveryGuideRouteParsesAndOpensItsScreen() async throws {
        let data = try await AppData.load(from: withN1())
        for (key, guide) in guides {
            let route = try XCTUnwrap(RouteParser.route(guide.route, field: key), key)
            XCTAssertTrue(opens(data, route), "\(key): \(guide.route)")
        }
        // 33 fixture rows gain a target; the bath objects (chips, not rows) and the CM proposal do not.
        XCTAssertEqual(guides.values.filter { $0.row != nil }.count, 33)
        XCTAssertFalse(guides.keys.contains { $0.hasPrefix("plumbing/bathUpper") })
    }

    func testRowsWithoutRouteOpenTheirChecks() async throws {
        let data = try await AppData.load(from: withN1())
        let shell = try XCTUnwrap(data.tradeProtocols["shell"]).groups.flatMap(\.rows)
        XCTAssertEqual(shell.first?.target, .push(.inspectionStep(tradeId: "shell", elementId: "earthElectrode", step: 1)))
        let electrical = try XCTUnwrap(data.electricalOverviews["electrical"]).groups
        XCTAssertEqual(electrical[1].rows[1].target, .inspectionRoom(tradeId: "electrical", roomId: "living"))
        XCTAssertEqual(electrical[2].rows[0].target, .inspectionStep(tradeId: "electrical", elementId: "protocol", step: 1))
        let painting = try XCTUnwrap(data.tradeOverviews["painting"]).groups
        XCTAssertEqual(painting[0].rows[1].target, .inspectionRoom(tradeId: "painting", roomId: "kitchen"))
        let floors = try XCTUnwrap(data.inspectionElements["windows"]).floors
        XCTAssertEqual(floors[0].items[0].target, .inspectionStep(tradeId: "windows", elementId: "F1", step: 1))
        XCTAssertEqual(
            floors[0].more.first { $0.id == "F4" }?.target, .inspectionStep(tradeId: "windows", elementId: "F4", step: 1))
        // Dachdecker stays without a target.
        XCTAssertNil(data.inspections.rows.first { $0.tradeId == "roofing" }?.target)
    }

    func testFixtureStepAndRowsAreUnchanged() async throws {
        let plain = try await AppData.load(from: mock)
        let data = try await AppData.load(from: withN1())
        let f8 = AppRoute.inspectionStep(tradeId: "windows", elementId: "F8", step: 3)
        XCTAssertEqual(plain.inspectionSteps[f8], data.inspectionSteps[f8])
        XCTAssertEqual(plain.roomChecks, data.roomChecks.filter { plain.roomChecks[$0.key] != nil })
        // Without N1 the rows keep no target (placeholders, as before).
        XCTAssertNil(plain.inspectionElements["windows"]?.floors[0].items[0].target)
        XCTAssertNil(plain.tradeProtocols["shell"]?.groups[0].rows[0].target)
    }

    func testCheckStepsFollowTheirRecords() async throws {
        let step1 = AppRoute.inspectionStep(tradeId: "shell", elementId: "masonry", step: 1)
        let key = try XCTUnwrap(StepKeys.of(step1))
        XCTAssertEqual(key, "shell/element/masonry/step/1")
        let day = CalendarDay(year: 2026, month: 12, day: 18)
        let recorded = LiveStep(key: key, tradeId: "shell", status: .ok, capturedOn: day, photos: 1)
        let data = try await AppData.load(from: withN1([recorded]))
        let first = try XCTUnwrap(data.inspectionSteps[step1])
        XCTAssertEqual(first.title, "Mauerwerk")
        XCTAssertEqual(first.counter, "Schritt 1 von 5")
        XCTAssertEqual(first.nextOpen, .inspectionStep(tradeId: "shell", elementId: "masonry", step: 2))
        let second = try XCTUnwrap(data.inspectionSteps[.inspectionStep(tradeId: "shell", elementId: "masonry", step: 2)])
        XCTAssertEqual(second.counter, "Schritt 2 von 5")
        XCTAssertEqual(second.done.map(\.meta), ["1 Foto"])
        // The Rohbau protocol has no live badges; the Sanitär overview counts every step of a check.
        let insulation = AppRoute.inspectionStep(tradeId: "plumbing", elementId: "insulation", step: 2)
        let defect = LiveStep(key: try XCTUnwrap(StepKeys.of(insulation)), tradeId: "plumbing", status: .defect, capturedOn: day)
        let row = try await AppData.load(from: withN1([defect])).tradeOverviews["plumbing"]?.groups[0].rows[2]
        XCTAssertEqual(row?.statusLabel, "1 Mangel")
    }

    func testARowThatAlreadyHasARouteIsAnError() async throws {
        let text = try XCTUnwrap(String(data: n1Data, encoding: .utf8)).replacingOccurrences(
            of: "\"fixtureRow\": \"byTrade.shell.groups.0.rows.0\"", with: "\"fixtureRow\": \"byTrade.shell.groups.0.rows.2\"")
        let bad = N1Content.parse(Data(text.utf8))
        XCTAssertNotEqual(bad, n1)
        let inspections = try await mock.inspections()
        XCTAssertThrowsError(try N1Content.overlay(inspections, bad)) { error in
            XCTAssertEqual(error as? RepositoryError, .decoding("n1.inspectionGuides.shell/earthElectrode.fixtureRow"))
        }
        XCTAssertThrowsError(try N1Content.overlay(inspections, N1Content.parse(Data("{".utf8)))) { error in
            XCTAssertEqual(error as? RepositoryError, .decoding("n1"))
        }
    }

    func testFixtureChecksWin() async throws {
        let inspections = try await mock.inspections()
        let merged = try N1Content.overlay(inspections, n1)
        func windows(_ root: JSONValue) -> JSONValue? { object(object(object(root, "byTrade"), "windows"), "checks") }
        XCTAssertEqual(object(windows(merged), "stepF8"), object(windows(inspections), "stepF8"))
        XCTAssertNotNil(object(windows(merged), "stepF1"))
    }

    /// Only the live app lays N1 over the fixture: `LocalRepository` with the file, never without it.
    func testLocalRepositoryAppliesTheFileOnlyWhenGiven() async throws {
        let fixture = try Data(contentsOf: XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json")))
        let store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: fixture)
        let plain = try await LocalRepository(store: store, fixture: fixture).inspections()
        let live = try await LocalRepository(store: store, fixture: fixture, n1: n1Data).inspections()
        XCTAssertEqual(live, try N1Content.overlay(plain, n1))
        XCTAssertNotEqual(live, plain)
    }
}
