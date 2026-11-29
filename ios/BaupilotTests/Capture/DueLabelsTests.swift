import XCTest
@testable import Baupilot

final class DueLabelsTests: XCTestCase {
    func testDueLabelAndUrgencyByDays() {
        let expected: [(Int, String, String)] = [
            (-3, "3 Tage überfällig", "late"),
            (-1, "1 Tag überfällig", "late"),
            (0, "heute fällig", "soon"),
            (1, "noch 1 Tag", "soon"),
            (21, "noch 21 Tage", "soon"),
            (22, "noch 22 Tage", "later"),
            (28, "noch 28 Tage", "later"),
        ]
        for (days, label, urgency) in expected {
            XCTAssertEqual(DueLabels.dueLabel(days: days), label, "days \(days)")
            XCTAssertEqual(DueLabels.urgency(days: days), urgency, "days \(days)")
        }
    }

    func testDaysCountFromTheFixtureDate() {
        XCTAssertEqual(DueLabels.now, "2026-12-18")
        XCTAssertEqual(DueLabels.days(until: "2026-12-18"), 0)
        XCTAssertEqual(DueLabels.days(until: "2026-12-15"), -3)
        XCTAssertEqual(DueLabels.days(until: "2027-01-15"), 28)
        XCTAssertEqual(DueLabels.days(until: "2027-01-08", from: "2026-12-18"), 21)
        XCTAssertNil(DueLabels.days(until: "18.12.2026"))
    }

    func testDeadlineFormats() {
        XCTAssertEqual(DueLabels.deadlineLabel("2027-01-15"), "Frist 15.01.2027")
        XCTAssertEqual(DueLabels.deadlineLabel("2026-12-05"), "Frist 05.12.2026")
        XCTAssertNil(DueLabels.deadlineLabel("nope"))
        XCTAssertEqual(DueLabels.deadline(daysFrom: "2026-12-18", offset: 28), "2027-01-15")
        XCTAssertEqual(DueLabels.deadline(daysFrom: "2026-12-18", offset: -18), "2026-11-30")
    }
}
