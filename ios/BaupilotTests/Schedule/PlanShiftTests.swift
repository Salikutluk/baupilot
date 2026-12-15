import XCTest
@testable import Baupilot

final class PlanShiftTests: XCTestCase {
    private let march2026 = 2026 * 12 + 2

    func testMonthsAndDatesRoundTrip() {
        XCTAssertEqual(PlanShift.date(march2026, 0), PlanShift.day(2026, 3, 1))
        XCTAssertEqual(PlanShift.date(march2026, 13), PlanShift.day(2027, 4, 1))
        XCTAssertEqual(PlanShift.date(march2026, 11.6), PlanShift.day(2027, 2, 18)) // 0.6 · 28 = 16.8 → 17 days
        var day = PlanShift.day(2026, 3, 1)
        for _ in 0..<800 {
            XCTAssertEqual(PlanShift.date(march2026, PlanShift.month(march2026, day)), day)
            day = PlanShift.adding(1, to: day)
        }
    }

    func testShiftMovesTheWindowByDaysAndNeverBeforeTheStart() {
        let moved = PlanShift.shift(march2026, Trade.Window(startMonth: 12.6, endMonth: 14), -28)
        XCTAssertEqual(PlanShift.date(march2026, moved.endMonth), PlanShift.adding(-28, to: PlanShift.date(march2026, 14)))
        XCTAssertEqual(PlanShift.date(march2026, moved.startMonth), PlanShift.adding(-28, to: PlanShift.date(march2026, 12.6)))
        XCTAssertEqual(PlanShift.shift(march2026, Trade.Window(startMonth: 0.2, endMonth: 1), -30).startMonth, 0)
    }

    func testEndPrefersTheStoredDate() {
        XCTAssertEqual(PlanShift.end(march2026, Trade.Window(startMonth: 11.6, endMonth: 13), nil), PlanShift.day(2027, 4, 1))
        XCTAssertEqual(PlanShift.end(march2026, Trade.Window(startMonth: 11.6, endMonth: 13), "2027-03-10"), PlanShift.day(2027, 3, 10))
        XCTAssertNil(PlanShift.parse("2027-02-30"))
        XCTAssertEqual(PlanShift.iso(PlanShift.day(2027, 3, 10)), "2027-03-10")
    }

    func testFollowersAreLaterOpenTrades() {
        func t(_ id: String, _ phase: Int, _ state: String = "planned", _ label: String? = nil) -> Trade {
            Trade(
                id: id, name: id, phase: phase, window: Trade.Window(startMonth: 0, endMonth: 1), scheduleState: state,
                askNow: false, weekLabel: nil, statusLabel: label, detail: nil)
        }
        let trades = [t("a", 1), t("b", 2), t("c", 3, "done"), t("d", 4, "planned", "Abgenommen"), t("e", 5), t("f", 0)]
        XCTAssertEqual(PlanShift.followers(trades, of: "b").map(\.id), ["e"])
        XCTAssertTrue(PlanShift.followers(trades, of: "x").isEmpty)
    }

    func testDurationsAndNames() {
        XCTAssertEqual(PlanShift.duration(-1), "1 Tag")
        XCTAssertEqual(PlanShift.duration(6), "6 Tage")
        XCTAssertEqual(PlanShift.duration(7), "1 Woche")
        XCTAssertEqual(PlanShift.duration(-10), "1 Woche")
        XCTAssertEqual(PlanShift.duration(11), "2 Wochen")
        XCTAssertEqual(PlanShift.duration(-28), "4 Wochen")
        XCTAssertEqual(PlanShift.names(["A"]), "A")
        XCTAssertEqual(PlanShift.names(["A", "B"]), "A und B")
        XCTAssertEqual(PlanShift.names(["A", "B", "C"]), "A, B und C")
        XCTAssertEqual(PlanShift.names(["A", "B", "C", "D", "E"]), "A, B und 3 weitere Gewerke")
    }

    /// The prototype's texts (IosPlanAnpassen.dc.html), earlier and later.
    func testDialogTexts() {
        let names = ["Fliesen", "Maler", "Außenanlagen"]
        XCTAssertEqual(
            PlanShift.dialog(trade: "Estrich", end: PlanShift.day(2026, 12, 15), days: -28, followers: names),
            PlanShift.Dialog(
                title: "Folgende Gewerke vorziehen?",
                body: "Estrich ist am 15.12.2026 fertig, 4 Wochen früher als geplant. Fliesen, Maler und Außenanlagen auch 4 Wochen früher einplanen?",
                keep: "Plan lassen", move: "Vorziehen"))
        XCTAssertEqual(
            PlanShift.dialog(trade: "Estrich", end: PlanShift.day(2027, 4, 29), days: 14, followers: names),
            PlanShift.Dialog(
                title: "Folgende Gewerke verschieben?",
                body: "Estrich endet jetzt am 29.04.2027, 2 Wochen später als geplant. Fliesen, Maler und Außenanlagen auch 2 Wochen später einplanen?",
                keep: "Plan lassen", move: "Verschieben"))
    }
}
