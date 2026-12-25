import XCTest

/// docs/ux-review-maengel.md MA-16b: screen 69 is a DebugScreens.extra screen outside the 34 of the audit list; it
/// gets the same audit here, light and dark.
@MainActor
final class MaengelUITests: XCTestCase {
    func testProtocolReviewPassesTheAudit() throws {
        for dark in [false, true] {
            let app = XCUIApplication()
            app.launchArguments = ["-BaupilotStore", "memory", "-BaupilotScreen", "ProtokollPruefen"]
                + (dark ? ["-AppleInterfaceStyle", "Dark"] : [])
            app.launch()
            XCTAssertTrue(app.descendants(matching: .any)["screen.inspection.windows.review"].waitForExistence(timeout: 10))
            try app.performAccessibilityAudit(for: .all)
            app.terminate()
        }
    }
}
