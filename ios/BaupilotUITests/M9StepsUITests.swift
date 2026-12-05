import XCTest

/// M9 W3, W12–W15, W17, W18 through the DEBUG probe (the real `RootActions` on the seeded store); one probe line per
/// call (`step <key> <status> <value keys>`). With `NoAppActions` the same controls stay without action
/// (`PlaceholderUITests`). Helpers copied per class.
@MainActor
final class M9StepsUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    // MARK: Helpers

    private func launch(
        _ arguments: [String], file: StaticString = #filePath, line: UInt = #line
    ) {
        if app.state != .notRunning { app.terminate() }
        app.launchArguments = arguments
        app.launch()
        XCTAssertTrue(
            app.wait(for: .runningForeground, timeout: 10), arguments.joined(separator: " "), file: file, line: line)
    }

    private func launchProbe(
        screen: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        launch(["-BaupilotProbe", "-BaupilotScreen", screen], file: file, line: line)
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    private var probeLog: XCUIElement { element("probe.log").firstMatch }

    /// Waits until the probe log has a line that matches `pattern` (an `NSPredicate` MATCHES regular expression
    /// against the whole label, so the pattern is wrapped in `(?s).*…*`).
    private func expectProbeLine(
        _ pattern: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        XCTAssertTrue(probeLog.waitForExistence(timeout: 10), "probe.log", file: file, line: line)
        let matching = NSPredicate(format: "label MATCHES %@", "(?s).*\(pattern).*")
        let met = XCTNSPredicateExpectation(predicate: matching, object: probeLog)
        XCTAssertEqual(
            XCTWaiter().wait(for: [met], timeout: 10), .completed,
            "probe.log \(probeLog.label) does not match \(pattern)", file: file, line: line)
    }

    private func tap(
        _ identifier: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        let target = element(identifier).firstMatch
        XCTAssertTrue(target.waitForExistence(timeout: 10), identifier, file: file, line: line)
        target.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    private func expectAlert(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        let alert = app.alerts[text]
        XCTAssertTrue(alert.waitForExistence(timeout: 10), text, file: file, line: line)
        alert.buttons.firstMatch.tap()
    }

    /// Scrolls until `identifier` can be tapped, then taps it.
    private func scrollAndTap(_ identifier: String, file: StaticString = #filePath, line: UInt = #line) {
        let target = element(identifier).firstMatch
        XCTAssertTrue(target.waitForExistence(timeout: 10), identifier, file: file, line: line)
        for _ in 0..<6 where !target.isHittable { app.swipeUpAndSettle(target) }
        tap(identifier, file: file, line: line)
    }

    // MARK: Tests

    /// W3: the reminder switch is stored at the step and plans the reminder a year after the design day, 09:00 Berlin.
    func testW3ReminderIsStoredAndPlansTheYearlyReminder() {
        launchProbe(screen: "ElRauchmelder")
        let toggle = app.switches["Jährlich an Test erinnern"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "reminder switch")
        for _ in 0..<6 where !toggle.isHittable { app.swipeUpAndSettle(toggle) }
        toggle.tap()
        expectProbeLine("step electrical/check/smoke - reminder")
        expectProbeLine("reminderAt none")
        toggle.tap()
        expectProbeLine("reminderAt 2027-12-18 09:00")
    }

    /// W12: opening stores the start; the end reading is stored when entered.
    func testW12TheStartIsStoredOnOpeningAndTheEndReadingAsEntered() {
        launchProbe(screen: "SanDruck")
        expectProbeLine("step plumbing/check/pressure - startedAt")
        let field = element("pressure.end").firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        for _ in 0..<6 where !field.isHittable { app.swipeUpAndSettle(field) }
        let input = field.descendants(matching: .textField).firstMatch.exists
            ? field.descendants(matching: .textField).firstMatch : app.textFields.firstMatch
        input.tap()
        app.typeText("9,9\n")
        expectProbeLine("step plumbing/check/pressure - endBar")
    }

    /// W13: a tile toggles „hohl“; the result line counts the stored tiles.
    func testW13TilesToggleHollowAndTheResultCounts() {
        launchProbe(screen: "FlBad")
        scrollAndTap("tiles.tile.tile-5")
        expectProbeLine("step tiles/room/bath - hollow")
        XCTAssertTrue(app.staticTexts["3 Fliesen klingen hohl"].waitForExistence(timeout: 10), "result line")
        scrollAndTap("tiles.tile.tile-5")
        scrollAndTap("tiles.tile.tile-3")
        XCTAssertTrue(app.staticTexts["1 Fliese klingt hohl"].waitForExistence(timeout: 10), "one tile")
    }

    /// W14: a wall chip picks the wall; „In Ordnung“ records the step.
    func testW14AWallChipPicksTheWallAndOkRecords() {
        launchProbe(screen: "MaRaum")
        scrollAndTap("paint.wall.3")
        expectProbeLine("step painting/room/living - wall")
        scrollAndTap("step.ok")
        expectProbeLine("step painting/room/living ok")
    }

    /// W15: „Tag 6 eintragen“ asks for the reading, stores it and the button moves on to day 7.
    func testW15DaySixIsAskedStoredAndTheButtonMovesOn() {
        launchProbe(screen: "EsBelegreife")
        scrollAndTap("readiness.action")
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10), "reading field")
        field.typeText("38")
        app.alerts.buttons["Speichern"].firstMatch.tap()
        expectProbeLine("step screed/check/readiness - days")
        XCTAssertTrue(app.buttons["Tag 7 eintragen"].waitForExistence(timeout: 10), "next day")
    }

    /// W17: „Alle 6“ opens the floor's other elements.
    func testW17AlleSixOpensTheFloor() {
        launchProbe(screen: "AbnElemente")
        XCTAssertFalse(element("inspection.element.F4").exists)
        scrollAndTap("ph.AbnElemente.more.0")
        XCTAssertTrue(element("inspection.element.F4").waitForExistence(timeout: 10), "F4 shown")
        scrollAndTap("ph.AbnElemente.more.0")
        let gone = NSPredicate(format: "exists == false")
        XCTAssertEqual(
            XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: gone, object: element("inspection.element.F4").firstMatch)], timeout: 10),
            .completed)
    }

    /// W18: „Vergessen?“ asks for the email; the probe build has no reset page, so it says the backend is missing.
    func testW18ForgotAsksForTheEmailAndNeedsTheResetPage() {
        launchProbe(screen: "Login")
        tap("login.forgot")
        let field = app.textFields["login.recovery.email"].exists ? app.textFields["login.recovery.email"] : app.alerts.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10), "email field")
        field.typeText("bauherr@example.com")
        app.alerts.buttons["OK"].firstMatch.tap()
        expectAlert("Backend nicht eingerichtet.")
        expectProbeLine("reset refused")
    }
}
