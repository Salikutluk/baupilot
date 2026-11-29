import XCTest
@testable import Baupilot

final class ComparisonLayoutTests: XCTestCase {
    func testColumnsIOS() {
        let widths = ComparisonLayout.columns(cardWidth: 350, padding: 14, gap: 10, labelColumn: 104)
        XCTAssertEqual(widths, ComparisonLayout.Widths(label: 104, value: 99))
    }

    func testColumnsAreNonNegative() {
        let widths = ComparisonLayout.columns(cardWidth: 100, padding: 14, gap: 10, labelColumn: 104)
        XCTAssertEqual(widths.value, 0)
        XCTAssertEqual(widths.label, 104)
    }

    func testColumnsFollowANarrowerCard() {
        // A 375 pt screen: 375 - 2 x 20 gutter = 335 pt card, (335 - 28 - 104 - 20) / 2 = 91.5.
        let widths = ComparisonLayout.columns(cardWidth: 335, padding: 14, gap: 10, labelColumn: 104)
        XCTAssertEqual(widths, ComparisonLayout.Widths(label: 104, value: 91.5))
    }

    func testBarButtonsAt350MatchTheFormerConstants() {
        let buttons = ComparisonLayout.barButtons(contentWidth: 350, gap: 10, ratio: 1.4)
        XCTAssertEqual(buttons.ask, CGFloat(340) / 2.4)
        XCTAssertEqual(buttons.award, CGFloat(340) * 1.4 / 2.4)
    }

    func testBarButtonsFollowContentWidth() {
        let buttons = ComparisonLayout.barButtons(contentWidth: 335, gap: 10, ratio: 1.4)
        XCTAssertEqual(buttons.ask, CGFloat(325) / 2.4, accuracy: 1e-9)
        XCTAssertEqual(buttons.award, CGFloat(325) * 1.4 / 2.4, accuracy: 1e-9)
        XCTAssertEqual(buttons.ask + buttons.award, 325, accuracy: 1e-9)
    }

    func testBarButtonsAreNonNegative() {
        let buttons = ComparisonLayout.barButtons(contentWidth: 5, gap: 10, ratio: 1.4)
        XCTAssertEqual(buttons.ask, 0)
        XCTAssertEqual(buttons.award, 0)
    }
}
