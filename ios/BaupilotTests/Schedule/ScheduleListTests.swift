import XCTest
@testable import Baupilot

/// docs/ux-review-zeitplan.md ZP-2, ZP-3, ZP-5, ZP-7: chips, firm, range, „Heute“ and the row label.
final class ScheduleListTests: XCTestCase {
    private func trade(_ id: String, _ start: Double, _ end: Double) -> Trade {
        Trade(
            id: id, name: id.capitalized, phase: 1, window: Trade.Window(startMonth: start, endMonth: end),
            scheduleState: "planned", askNow: false, weekLabel: nil, statusLabel: nil, detail: nil)
    }

    private let march2026 = 2026 * 12 + 2

    func testChipPrecedence() throws {
        let trades = ["a", "b", "c", "d", "e", "f"].enumerated().map { trade($0.element, Double($0.offset), Double($0.offset) + 1) }
        let list = ScheduleList.make(
            trades: trades,
            states: ["a": .done, "b": .running, "c": .overdue, "d": .planned, "e": .planned, "f": .planned],
            // Done and running win over optional and Eigenleistung; optional over Eigenleistung.
            optional: ["a", "b", "d"], selfPerformed: ["a", "d", "e"], firms: [:], start: march2026, today: 2)
        XCTAssertEqual(list.rows.map(\.status), [.done, .running, .running, .optional, .selfPerformed, .planned])
        XCTAssertEqual(list.rows.map(\.firm), ["Eigenleistung", "Noch keine Firma", "Noch keine Firma", "Eigenleistung", "Eigenleistung", "Noch keine Firma"])
    }

    func testRangeFirmAndLabel() throws {
        let list = ScheduleList.make(
            trades: [trade("rohbau", 1.5, 8), trade("fenster", 9.4, 10), trade("estrich", 9.8, 11)],
            states: ["rohbau": .done, "fenster": .running], optional: [], selfPerformed: [],
            firms: ["rohbau": "Bauunternehmung Keller"], start: march2026, today: 9.6)
        XCTAssertEqual(list.rows.map(\.range), ["Apr – Okt 2026", "Dez 2026", "Dez 2026 – Jan 2027"])
        XCTAssertEqual(list.rows[0].label, "Rohbau, Erledigt, Apr – Okt 2026, Bauunternehmung Keller")
        XCTAssertEqual(list.rows[1].label, "Fenster, Läuft, Dez 2026, Noch keine Firma")
    }

    func testTodayFollowsTheLastTradeEndingBeforeTodaysMonth() throws {
        let trades = [trade("a", 0, 1.5), trade("b", 1.5, 8), trade("c", 8.8, 9.5), trade("d", 9.4, 10)]
        func index(_ today: Double) -> Int? {
            ScheduleList.make(trades: trades, states: [:], optional: [], selfPerformed: [], firms: [:], start: march2026, today: today).todayIndex
        }
        XCTAssertEqual(index(9.6), 2) // c ends in month 9 (Dez), not before it
        XCTAssertEqual(index(0.5), 0) // none ended yet: at the top
        XCTAssertEqual(index(10), 4) // all ended before: at the end
        XCTAssertNil(index(10.5)) // after the plan
        XCTAssertNil(index(-1)) // before the Baubeginn
    }

    func testWithoutBaubeginnNoDateAndNoDivider() throws {
        let list = ScheduleList.make(
            trades: [trade("a", 0, 2)], states: [:], optional: [], selfPerformed: [], firms: [:], start: nil, today: 1)
        XCTAssertEqual(list.rows.map(\.range), ["Noch ohne Termin"])
        XCTAssertNil(list.todayIndex)
    }

    /// The demo: the list of IosZeitplan.dc.html.
    func testDemoMatchesThePrototype() async throws {
        let data = try await AppData.load(from: MockRepository.bundled())
        let list = data.schedule.list
        XCTAssertEqual(list.rows.map(\.label), [
            "Erdarbeiten, Erledigt, Mär – Apr 2026, Tiefbau Schäfer",
            "Rohbau, Erledigt, Apr – Okt 2026, Bauunternehmung Keller",
            "Zimmerer, Erledigt, Nov 2026, Holzbau Becker",
            "Dachdecker, Erledigt, Nov – Dez 2026, Dachdeckerei Ost",
            "Fenster & Türen, Läuft, Dez 2026, Fensterbau Weber",
            "Elektro, Geplant, Jan – Feb 2027, Elektro Schmitt",
            "Sanitär & Heizung, Geplant, Jan – Mär 2027, Noch keine Firma",
            "Estrich, Geplant, Feb – Mär 2027, Noch keine Firma",
            "Fliesen, Geplant, Mär – Apr 2027, Noch keine Firma",
            "Maler, Eigenleistung, Apr – Mai 2027, Eigenleistung",
            "Außenanlagen, Geplant, Jun – Aug 2027, Noch keine Firma",
        ])
        XCTAssertEqual(list.todayIndex, 3)
    }
}
