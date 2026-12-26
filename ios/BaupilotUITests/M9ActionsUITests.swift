import XCTest

/// M9 W1, W2, W4–W8 through the DEBUG probe (the real `RootActions` on the seeded store); one probe line per call.
/// With `NoAppActions` the same controls stay without action (`PlaceholderUITests`). Helpers copied per class.
@MainActor
final class M9ActionsUITests: XCTestCase {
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

    // MARK: Tests

    /// W1: the search keeps the rows whose title, firm or meta contain the text.
    func testW1SearchFiltersTheDocuments() {
        launchProbe(screen: "Dokumente")
        let field = element("documents.search").firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        app.typeText("schmitt")
        XCTAssertTrue(element("documents.row.doc-contract-electrical").waitForExistence(timeout: 10))
        let gone = NSPredicate(format: "exists == false")
        XCTAssertEqual(
            XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: gone, object: element("documents.row.doc-offer-hahn").firstMatch)], timeout: 10),
            .completed)
    }

    /// W2: a switch is stored (and sent to the user prefs when signed in).
    func testW2SwitchIsStored() {
        launchProbe(screen: "Profil")
        let toggle = app.switches["Wochenrückblick"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        toggle.tap()
        expectProbeLine("pref weeklyDigest true")
    }

    /// W4: "Behoben" resolves the late defect; it leaves the list.
    func testW4ResolveRemovesTheDefect() {
        launchProbe(screen: "AbnMaengel")
        tap("ph.AbnMaengel.resolve.defect-shell-crack")
        // MA-22c: the question with „Behoben am“ first.
        XCTAssertTrue(app.staticTexts["Mangel als behoben markieren?"].waitForExistence(timeout: 10))
        tap("defect.resolve.confirm")
        expectProbeLine("resolve defect-shell-crack")
        let gone = NSPredicate(format: "exists == false")
        XCTAssertEqual(
            XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: gone, object: element("defect.defect-shell-crack").firstMatch)], timeout: 10),
            .completed)
    }

    /// W5: the late defect has no firm with an address: a hint instead of a mail.
    func testW5DefectReminderWithoutFirmAddressHints() {
        launchProbe(screen: "AbnMaengel")
        tap("ph.AbnMaengel.remind.defect-shell-crack")
        expectAlert("Für diese Firma ist keine E-Mail-Adresse hinterlegt.")
        expectProbeLine("mail none")
    }

    /// W5, MA-23a: "Erinnern" on the pending offer shows the preview first (the text of `composeMail`); only
    /// „Senden“ queues the reminder for Lorenz.
    func testW5OfferReminderQueuesAMail() {
        launchProbe(screen: "Vergleich")
        tap("ph.Vergleich.remind")
        XCTAssertTrue(element("screen.mailPreview").firstMatch.waitForExistence(timeout: 10))
        XCTAssertEqual(element("mail.subject").firstMatch.label, "Erinnerung: Angebot")
        XCTAssertTrue(element("mail.content").firstMatch.label.hasPrefix("Guten Tag Bodenbau Lorenz,"))
        expectProbeLine("preview offer-reminder offer-lorenz firm-lorenz")
        XCTAssertFalse(probeLog.label.contains("\nmail offer-reminder"))
        tap("mail.send")
        // UX-4: a success message is a toast (gone after 3 s), not an alert.
        XCTAssertTrue(app.staticTexts["Die Erinnerung an die Firma wird gesendet."].waitForExistence(timeout: 10))
        XCTAssertFalse(app.alerts.firstMatch.exists)
        expectProbeLine("mail offer-reminder offer-lorenz firm-lorenz")
    }

    /// MA-23a: „Abbrechen“ in the preview writes nothing (reminder and award).
    func testCancelledPreviewWritesNothing() {
        launchProbe(screen: "Vergleich")
        tap("ph.Vergleich.remind")
        tap("mail.cancel")
        tap("ph.Vergleich.award")
        let confirm = app.buttons["compare.award.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 10))
        confirm.tap()
        expectProbeLine("preview award offer-wagner firm-wagner")
        tap("mail.cancel")
        let gone = NSPredicate(format: "exists == false")
        XCTAssertEqual(
            XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: gone, object: element("screen.mailPreview").firstMatch)], timeout: 10),
            .completed)
        XCTAssertFalse(probeLog.label.contains("\nmail offer-reminder"))
        XCTAssertFalse(probeLog.label.contains("\naward offer-wagner"))
    }

    /// W6: opening a row marks it read; "Alle gelesen" the rest.
    func testW6ReadState() {
        launchProbe(screen: "Mitteilungen")
        tap("notification.notif-electrical-confirmed")
        tap("ph.Mitteilungen.markall")
        expectProbeLine("read notif-defect-overdue,notif-invoice-due")
    }

    /// W7: the award asks first, then shows the preview, then awards Wagner.
    func testW7AwardAfterConfirmation() {
        launchProbe(screen: "Vergleich")
        tap("ph.Vergleich.award")
        let confirm = app.buttons["compare.award.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 10))
        confirm.tap()
        // MA-23a: the preview comes after the confirmation; the award waits for „Senden“.
        expectProbeLine("preview award offer-wagner firm-wagner")
        XCTAssertEqual(element("mail.subject").firstMatch.label, "Auftragserteilung")
        XCTAssertFalse(probeLog.label.contains("\naward offer-wagner"))
        tap("mail.send")
        expectProbeLine("\naward offer-wagner")
    }

    /// W8: "Rückfrage" opens the mail app to Wagner (the simulator may have none: then the hint).
    func testW8AskOpensMail() {
        launchProbe(screen: "Vergleich")
        tap("ph.Vergleich.ask")
        expectProbeLine("ask offer-wagner")
    }
}
