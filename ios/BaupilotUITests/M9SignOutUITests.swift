import XCTest

/// M9 S3 through the DEBUG probe: signing out with unsent captures asks first; discarding wipes and logs out.
/// Helpers copied per class.
@MainActor
final class M9SignOutUITests: XCTestCase {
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

    private func signOut() {
        app.buttons["tab.profile"].tap()
        let row = element("ph.Profil.row.2.2").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        for _ in 0..<4 where !app.frame.contains(row.frame) { app.swipeUpAndSettle(row) }
        tap("ph.Profil.row.2.2")
    }

    // MARK: Tests

    /// An import leaves unsent ops; „Abbrechen“ keeps the session, „Verwerfen und abmelden“ wipes and logs out.
    func testSignOutWithUnsentCapturesAsksFirst() {
        launchProbe(screen: "Dokumente")
        tap("ph.Dokumente.add")
        expectProbeLine("import dc_[A-Za-z0-9_-]+ ")
        // „Zuordnen“ follows the import and covers the tab bar.
        tap("document.details.cancel")
        XCTAssertTrue(element("document.details.cancel").waitForNonExistence(timeout: 10))
        signOut()
        expectProbeLine("pending [1-9]")
        let dialog = app.staticTexts["Nicht übertragene Erfassungen verwerfen?"]
        XCTAssertTrue(dialog.waitForExistence(timeout: 10), "question")
        app.alerts.buttons["Abbrechen"].firstMatch.tap()
        XCTAssertTrue(element("screen.profile").waitForExistence(timeout: 10), "session kept")
        tap("ph.Profil.row.2.2")
        let discard = app.alerts.buttons["Verwerfen und abmelden"].firstMatch
        XCTAssertTrue(discard.waitForExistence(timeout: 10))
        discard.tap()
        XCTAssertTrue(element("screen.login").waitForExistence(timeout: 10))
    }

    /// Without unsent captures the sign-out needs no question.
    func testSignOutWithoutUnsentCapturesGoesAhead() {
        launchProbe(screen: "Profil")
        let row = element("ph.Profil.row.2.2").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        for _ in 0..<4 where !app.frame.contains(row.frame) { app.swipeUpAndSettle(row) }
        tap("ph.Profil.row.2.2")
        expectProbeLine("pending 0")
        XCTAssertTrue(element("screen.login").waitForExistence(timeout: 10))
    }
}
