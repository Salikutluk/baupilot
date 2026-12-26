import XCTest

/// M8 actions (plan Step 13, §10): the real action wiring, driven through the DEBUG probe. `-BaupilotProbe` wins over
/// `-BaupilotScreen` (D14), which then only sets the start navigation. The probe overlay `probe.log` lists one line per
/// outcome; the probe's fake camera and fake PDF picker answer at once, so nothing is presented. The helpers are
/// copied per class like in the other UI-test classes (project convention).
@MainActor
final class M8ActionsUITests: XCTestCase {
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

    // MARK: Tests

    /// "OK" of the step F8/3 records the step with the D10 step key and the status.
    func testStepOkRecordsInProbe() {
        launchProbe(screen: "AbnPruefung")
        XCTAssertTrue(element("screen.inspection.windows.F8.step.3").waitForExistence(timeout: 10))
        tap("ph.AbnPruefung.ok")
        expectProbeLine("step windows/element/F8/step/3 ok")
    }

    /// M9 F4: after a stored "In Ordnung" the next open step opens; after the last one the element list.
    func testStepOkOpensTheNextOpenStep() {
        launchProbe(screen: "AbnPruefung")
        XCTAssertTrue(element("screen.inspection.windows.F8.step.3").waitForExistence(timeout: 10))
        tap("ph.AbnPruefung.ok")
        expectProbeLine("step windows/element/F8/step/3 ok")
        XCTAssertTrue(element("screen.inspection.windows.F8.step.4").waitForExistence(timeout: 10))
    }

    /// Finishing the sign-off without a signature raises the alert and stays on „Protokoll prüfen“ (MA-16b: never
    /// disabled).
    func testSignOffWithoutSignatureShowsAlert() {
        launchProbe(screen: "AbnSignatur")
        XCTAssertTrue(element("screen.inspection.windows.sign").waitForExistence(timeout: 10))
        tap("sign.finish")
        let screen = "screen.inspection.windows.review"
        XCTAssertTrue(element(screen).waitForExistence(timeout: 10))
        XCTAssertTrue(element("review.signature.1").label.contains("fehlt"))
        tap("review.finish")
        XCTAssertTrue(app.alerts.staticTexts["Bitte zuerst unterschreiben."].waitForExistence(timeout: 5))
        app.alerts.buttons["OK"].tap()
        XCTAssertTrue(element(screen).exists)
    }

    /// "Abmelden" (Profil row 2.2) returns to the login screen.
    func testSignOutReturnsToLogin() {
        launchProbe(screen: "Profil")
        XCTAssertTrue(element("screen.profile").waitForExistence(timeout: 10))
        let row = element("ph.Profil.row.2.2").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        var attempts = 0
        while !app.frame.contains(row.frame), attempts < 4 {
            app.swipeUpAndSettle(row)
            attempts += 1
        }
        tap("ph.Profil.row.2.2")
        XCTAssertTrue(element("screen.login").waitForExistence(timeout: 10))
    }

    /// UX-1: the default build has no „Mit Apple anmelden“; `DemoAuth` (in-memory mode) enters the home by e-mail.
    func testAppleLoginHiddenAndDemoEntersHome() {
        launch(["-BaupilotStore", "memory"])
        XCTAssertTrue(element("screen.login").waitForExistence(timeout: 10))
        XCTAssertFalse(element("ph.Login.apple").exists)
        tap("login.submit")
        XCTAssertTrue(element("screen.home").waitForExistence(timeout: 10))
    }

    /// The add button of the Dokumente tab runs the import; the probe picker returns a PDF at once.
    func testDocumentsAddOpensPicker() {
        launchProbe(screen: "Dokumente")
        XCTAssertTrue(element("screen.documents").waitForExistence(timeout: 10))
        tap("ph.Dokumente.add")
        expectProbeLine("import dc_[A-Za-z0-9_-]+ plan")
    }

    /// The photo tile of the step F8/3 runs the camera; the probe camera answers at once.
    func testStepPhotoInProbe() {
        launchProbe(screen: "AbnPruefung")
        XCTAssertTrue(element("screen.inspection.windows.F8.step.3").waitForExistence(timeout: 10))
        tap("step.photo.add")
        expectProbeLine("photo windows/element/F8/step/3 ph_[A-Za-z0-9_-]+")
    }
}
