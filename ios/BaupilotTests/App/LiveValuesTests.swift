import XCTest
@testable import Baupilot

/// M9 W3, W12–W15, W17: the check models laid over stored step values.
final class LiveValuesTests: XCTestCase {
    private let pressure = AppRoute.inspectionCheck(tradeId: "plumbing", check: "pressure")
    private let readiness = AppRoute.inspectionCheck(tradeId: "screed", check: "readiness")
    private let tiles = AppRoute.inspectionRoom(tradeId: "tiles", roomId: "bath")
    private let paint = AppRoute.inspectionRoom(tradeId: "painting", roomId: "living")
    private let smoke = AppRoute.inspectionCheck(tradeId: "electrical", check: "smoke")

    private func data() async throws -> AppData {
        try await AppData.load(from: MockRepository.bundled())
    }

    private func step(_ route: AppRoute, _ values: [String: WireJSON]) -> LiveStep {
        LiveStep(key: StepKeys.of(route)!, tradeId: "x", status: nil, capturedOn: nil, values: values)
    }

    func testWithoutValuesEveryModelIsTheFixture() async throws {
        let d = try await data()
        XCTAssertEqual(LiveValues.apply(d.tileChecks, [], LiveValues.tiles), d.tileChecks)
        let unrelated = [step(.inspectionCheck(tradeId: "shell", check: "measure"), ["a": .int(1)])]
        XCTAssertEqual(LiveValues.apply(d.paintChecks, unrelated, LiveValues.paint), d.paintChecks)
        XCTAssertEqual(LiveValues.apply(d.readinessChecks, unrelated, LiveValues.readiness), d.readinessChecks)
    }

    func testTilesCountTheStoredHollowOnes() async throws {
        let all = try await data()
        let model = try XCTUnwrap(all.tileChecks[tiles])
        let one = LiveValues.tiles(model, ["hollow": .array([.string("tile-3")])])
        XCTAssertEqual(one.result, "1 Fliese klingt hohl")
        XCTAssertEqual(one.tiles.filter(\.hollow).map(\.id), ["tile-3"])
        XCTAssertEqual(one.tiles.first { $0.id == "tile-3" }?.accessibilityLabel, "Fliese 3: hohl")
        XCTAssertEqual(one.tiles.first { $0.id == "tile-4" }?.accessibilityLabel, "Fliese 4")
        let three = LiveValues.tiles(model, ["hollow": .array(["tile-3", "tile-4", "tile-5"].map { .string($0) })])
        XCTAssertEqual(three.result, "3 Fliesen klingen hohl")
        let same = LiveValues.tiles(model, ["hollow": .array(["tile-3", "tile-4"].map { .string($0) })])
        XCTAssertEqual(same, model, "the fixture's own tiles keep the fixture text")
    }

    func testPaintMovesTheCurrentWall() async throws {
        let all = try await data()
        let model = try XCTUnwrap(all.paintChecks[paint])
        let west = LiveValues.paint(model, ["wall": .string("West")])
        XCTAssertEqual(west.walls.map(\.state), [.done, .done, .open, .now, .open])
        XCTAssertEqual(LiveValues.paint(model, ["wall": .string("Nord ✓")]).walls.first?.state, .now)
    }

    func testReadinessDrawsStoredDaysAndNamesTheNextDay() async throws {
        let all = try await data()
        let model = try XCTUnwrap(all.readinessChecks[readiness])
        XCTAssertEqual(model.nextDay, 6)
        let six = LiveValues.readiness(model, ["days": .object(["6": .int(45)])])
        XCTAssertEqual(six.chart.action, "Tag 7 eintragen")
        XCTAssertEqual(six.nextDay, 7)
        XCTAssertEqual(six.storedDays, [6: 45])
        XCTAssertEqual(six.chart.bars[5].kind, .recorded)
        XCTAssertEqual(six.chart.bars[5].height, ScreenCopy.EsBelegreife.barScaleHeight)
    }

    func testPressureTimerCountsFromTheStart() async throws {
        let all = try await data()
        let model = try XCTUnwrap(all.pressureChecks[pressure])
        let start = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-18T09:00:00Z"))
        let live = LiveValues.pressure(model, ["startedAt": .string("2026-12-18T09:00:00Z"), "endBar": .string("9,9")])
        XCTAssertEqual(live.startedAt, start)
        XCTAssertEqual(live.endReading, "9,9")
        let timer = LiveValues.pressureTimer(model.timer, start: start, now: start.addingTimeInterval(15 * 60))
        XCTAssertEqual(timer.remaining, "15:00")
        XCTAssertEqual(timer.remainingLabel, "Noch 15:00 Min. Prüfzeit")
        XCTAssertEqual(timer.fraction, 0.5, accuracy: 0.0001)
        XCTAssertEqual(timer.accessibilityLabel, "Prüfzeit zu 50 Prozent abgelaufen")
        XCTAssertEqual(timer.startLabel, "Start (10:00)")
        let over = LiveValues.pressureTimer(model.timer, start: start, now: start.addingTimeInterval(3600))
        XCTAssertEqual(over.remaining, "00:00")
    }

    func testSmokeReminderFollowsTheStoredSwitch() async throws {
        let all = try await data()
        let model = try XCTUnwrap(all.smokeChecks[smoke])
        XCTAssertTrue(model.reminderInitiallyOn)
        XCTAssertFalse(LiveValues.smoke(model, ["reminder": .bool(false)]).reminderInitiallyOn)
    }

    func testFloorMoreAddsTheOtherElementsOfEachFloor() async throws {
        let all = try await data()
        let model = try XCTUnwrap(all.inspectionElements["windows"])
        XCTAssertEqual(model.floors.map { $0.more.map(\.id) }, [["F4", "F5", "F6"], ["F10", "F11", "F12"]])
        XCTAssertEqual(model.floors[0].more.first?.type, "")
    }

    @MainActor
    func testReminderDateIsAYearLaterAtNineInBerlin() throws {
        let now = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-18T09:00:00Z"))
        let date = try XCTUnwrap(RootActions.reminderDate(after: now))
        XCTAssertEqual(ISO8601DateFormatter().string(from: date), "2027-12-18T08:00:00Z")
    }
}
