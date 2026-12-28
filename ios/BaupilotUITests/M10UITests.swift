import XCTest

/// M10: the new screens open from the existing controls (the probe build; the same with `NoAppActions`).
/// Helpers copied per class.
@MainActor
final class M10UITests: XCTestCase {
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

    private func expectScreen(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element(id).waitForExistence(timeout: 10), id, file: file, line: line)
    }

    private func scrollAndTap(_ identifier: String) {
        let target = element(identifier).firstMatch
        XCTAssertTrue(target.waitForExistence(timeout: 10), identifier)
        for _ in 0..<6 where !target.isHittable { app.swipeUpAndSettle(target) }
        tap(identifier)
    }

    // MARK: Tests

    func testProfileCardOpensEditAndTheNoteOpensAccount() {
        launchProbe(screen: "Profil")
        tap("ph.Profil.card")
        expectScreen("screen.m10.profilBearbeiten")
        scrollAndTap("profile.edit.account")
        expectScreen("screen.m10.konto")
    }

    /// Screen 51: the login link opens „Konto erstellen“. iOS offers a strong password on this sign-up form; the test
    /// takes it, ticks the privacy box and submits. The probe build has no backend; „Abbrechen“ returns to the login.
    /// The local checks (name, e-mail, password ≥ 8) are covered by `RootActionsTests`.
    func testRegistrationWithoutBackendSaysSoAndAbbrechenReturns() {
        launchProbe(screen: "Login")
        tap("ph.Login.create")
        expectScreen("screen.m10.registrieren")
        for (id, text) in [("register.first", "Erika"), ("register.last", "Muster"), ("register.email", "erika@beispiel.de")] {
            let field = element(id).firstMatch
            field.tap()
            field.typeText(text)
        }
        app.secureTextFields["register.password"].tap()
        let strong = app.buttons["GenerateStrongPasswordButton"]
        if strong.waitForExistence(timeout: 5) {
            strong.tap()
        } else {
            app.secureTextFields["register.password"].typeText("sicheres-pw-1")
        }
        // Return closes the keyboard, which covers the bottom bar.
        if app.keyboards.count > 0, app.secureTextFields["register.password"].hasFocus {
            app.secureTextFields["register.password"].typeText("\n")
        }
        tap("register.privacy")
        tap("register.submit")
        expectAlert("Backend nicht eingerichtet.")
        tap("m10.cancel")
        XCTAssertTrue(element("ph.Login.create").waitForExistence(timeout: 10), "back at the login")
    }

    /// docs/ux-review-2-erster-start.md ES-5/ES-6: „Beispiel ansehen“ (Login and Konto erstellen) opens the example's
    /// overview with the strip; „Eigenes Bauvorhaben anlegen“ ends it in „Konto erstellen“, whose „Abbrechen“ shows the
    /// login.
    func testTheExampleOpensFromLoginAndRegistrationAndEndsInRegistration() {
        launchProbe(screen: "Login")
        tap("login.example")
        expectScreen("screen.home")
        XCTAssertTrue(element("example.banner").waitForExistence(timeout: 10), "example strip")
        XCTAssertFalse(element("sync.banner").exists, "no sync banner in the example")
        tap("example.create")
        expectScreen("screen.m10.registrieren")
        tap("register.example")
        expectScreen("screen.home")
        tap("example.create")
        expectScreen("screen.m10.registrieren")
        tap("m10.cancel")
        XCTAssertTrue(element("login.example").waitForExistence(timeout: 10), "back at the login")
    }

    /// I-P2: „Alle“ at Benachrichtigungen and „Hilfe“ beside the title open their pages.
    func testProfileAllAndHelpOpenTheirPages() {
        launchProbe(screen: "Profil")
        tap("profile.notifications.all")
        expectScreen("screen.m10.benachrichtigungen")
        tap("nav.back")
        tap("profile.help")
        expectScreen("screen.m10.hilfe")
    }

    func testProfileRowsOpenProjectsInviteAndExport() {
        launchProbe(screen: "Profil")
        // NV-7b: Projekt opens the „Bauvorhaben wechseln“ sheet; its last row opens screen 35 inside the Profil.
        tap("ph.Profil.row.0.0")
        expectScreen("projects.sheet")
        tap("projects.new")
        expectScreen("screen.m10.projektAnlegen")
        XCTAssertFalse(element("projects.sheet").exists)
        tap("m10.cancel")
        expectScreen("screen.profile")
        tap("ph.Profil.row.0.2")
        expectScreen("screen.m10.mitgliedEinladen")
        tap("m10.cancel")
        scrollAndTap("ph.Profil.row.2.1")
        expectScreen("screen.m10.datenexport")
    }

    func testTemplatesAndResolvedDefects() {
        launchProbe(screen: "AbnGewerke")
        tap("ph.AbnGewerke.vorlagen")
        expectScreen("screen.m10.vorlagen")
        launchProbe(screen: "AbnMaengel")
        scrollAndTap("ph.AbnMaengel.resolved")
        expectScreen("screen.m10.behobeneMaengel")
    }

    func testGuideFromElementsAndByTradeFromDocuments() {
        launchProbe(screen: "AbnElemente")
        tap("ph.AbnElemente.guide")
        expectScreen("screen.m10.anleitung")
        launchProbe(screen: "Dokumente")
        scrollAndTap("ph.Dokumente.bytrade")
        expectScreen("screen.m10.dokumenteNachGewerk")
    }

    /// „…“ opens the menu; „Termine bearbeiten“ opens the form, and „Abbrechen“ returns to the Gewerk.
    func testTradeMenuOpensDatesAndFirm() {
        launchProbe(screen: "Gewerk")
        tap("ph.Gewerk.more")
        expectScreen("screen.m10.gewerkMenue")
        tap("trade.menu.termineBearbeiten")
        expectScreen("screen.m10.termineBearbeiten")
        tap("m10.cancel")
        expectScreen("screen.trade.screed")
        tap("ph.Gewerk.more")
        tap("trade.menu.firmaHinzufuegen")
        expectScreen("screen.m10.firmaHinzufuegen")
    }
}
