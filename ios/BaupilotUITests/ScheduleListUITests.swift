import XCTest

/// docs/ux-review-zeitplan.md (demo project): the list is the default, a row is one VoiceOver element and opens its
/// Gewerk; „Liste | Balken“ switches the view and keeps it for the session; ask card and „+“ stay in both views.
@MainActor
final class ScheduleListUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-BaupilotProbe", "-BaupilotScreen", "Zeitplan"]
        app.launch()
    }

    private func element(_ identifier: String) -> XCUIElement { app.descendants(matching: .any)[identifier].firstMatch }

    private func expect(_ identifier: String, line: UInt = #line) {
        XCTAssertTrue(element(identifier).waitForExistence(timeout: 10), identifier, line: line)
    }

    private func tap(_ identifier: String, line: UInt = #line) {
        expect(identifier, line: line)
        if !element(identifier).isHittable { app.swipeUpAndSettle(element(identifier)) }
        element(identifier).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    private var rows: XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'schedule.row.'"))
    }

    private let chart = "Zeitplan aller Gewerke von März 2026 bis September 2027, heute Mitte Dezember 2026"

    /// ZP-7: one element per trade with „<Gewerk>, <Status>, <Monatsbereich>, <Firma>“; „Heute“ is a header.
    func testEveryRowIsOneElementWithItsLabel() {
        expect("screen.schedule")
        expect("schedule.row.0")
        XCTAssertEqual(rows.count, 11)
        XCTAssertEqual(element("schedule.row.0").label, "Erdarbeiten, Erledigt, Mär – Apr 2026, Tiefbau Schäfer")
        XCTAssertEqual(element("schedule.row.4").label, "Fenster & Türen, Läuft, Dez 2026, Fensterbau Weber")
        XCTAssertEqual(element("schedule.row.9").label, "Maler, Eigenleistung, Apr – Mai 2027, Eigenleistung")
        XCTAssertEqual(element("schedule.row.0").elementType, .button)
        // The row's texts are not elements of their own.
        XCTAssertFalse(app.staticTexts["Tiefbau Schäfer"].exists)
        XCTAssertFalse(app.staticTexts["Erdarbeiten"].exists)
        XCTAssertFalse(app.staticTexts["Erledigt"].exists)
        XCTAssertFalse(app.staticTexts["Mär – Apr 2026 · Tiefbau Schäfer"].exists)
        XCTAssertEqual(element("schedule.today").label, "Heute")
        XCTAssertEqual(app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", chart)).count, 0)
    }

    func testRowOpensItsGewerk() {
        tap("schedule.row.4")
        expect("screen.trade.windows")
        tap("nav.back")
        expect("schedule.row.4")
    }

    /// ZP-1, ZP-6: „Balken“ shows the chart, ask card and „+“ stay; the choice survives a Gewerk and another tab.
    func testSegmentSwitchesAndKeepsTheView() {
        expect("schedule.row.0")
        expect("schedule.ask.0")
        expect("schedule.add")
        tap("schedule.segment.bars")
        XCTAssertTrue(app.images[chart].waitForExistence(timeout: 5))
        XCTAssertEqual(rows.count, 0)
        expect("schedule.ask.0")
        expect("schedule.add")
        tap("schedule.ask.0")
        expect("screen.trade.screed")
        tap("nav.back")
        XCTAssertTrue(app.images[chart].waitForExistence(timeout: 5))
        tap("tab.home")
        expect("screen.home")
        tap("tab.schedule")
        XCTAssertTrue(app.images[chart].waitForExistence(timeout: 5))
        tap("schedule.segment.list")
        expect("schedule.row.0")
        XCTAssertFalse(app.images[chart].exists)
    }
}
