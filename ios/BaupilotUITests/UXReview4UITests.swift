import XCTest

/// docs/ux-review-4.md UX4-A in a created Fertighaus (`-BaupilotOwnProject -BaupilotPrefab`, Baubeginn 01.01.2027):
/// question 9 first, Bodenplatte and „Hausmontage“ on screen 66, „Zeitplan übernehmen“ awards the Hausanbieter, the
/// Gewerk-Menü edits it and its name reaches the trades.
@MainActor
final class UXReview4UITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-BaupilotProbe", "-BaupilotOwnProject", "-BaupilotPrefab", "-BaupilotScreen", "Zeitplan"]
        app.launch()
    }

    private func element(_ identifier: String) -> XCUIElement { app.descendants(matching: .any)[identifier].firstMatch }

    private func expect(_ identifier: String, line: UInt = #line) {
        XCTAssertTrue(element(identifier).waitForExistence(timeout: 10), identifier, line: line)
    }

    private func tap(_ identifier: String, line: UInt = #line) {
        expect(identifier, line: line)
        element(identifier).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    private func text(_ value: String, line: UInt = #line) {
        XCTAssertTrue(app.staticTexts[value].waitForExistence(timeout: 10), value, line: line)
    }

    private func expectLabel(_ identifier: String, contains text: String, line: UInt = #line) {
        let found = NSPredicate(format: "label CONTAINS %@", text)
        let result = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: found, object: element(identifier))], timeout: 10)
        XCTAssertEqual(result, .completed, "\(identifier): \(element(identifier).label)", line: line)
    }

    func testAFertighausGoesToTheHausanbieterAndItsNameReachesTheTrades() {
        tap("schedule.haus.answer")
        expect("screen.m10.hausFragen")
        text("Frage 1 von 9")
        text("Wie weit baut Ihr Hausanbieter aus?")
        expectLabel("nav.back", contains: "Später")
        tap("haus.option.1")
        tap("haus.next")
        text("Frage 2 von 9")
        expectLabel("nav.back", contains: "Zurück")
        tap("haus.option.1") // Nein, auf Bodenplatte
        tap("haus.next")
        tap("haus.option.0") // eigene Firma
        tap("haus.next")
        tap("haus.option.0") // Steildach
        tap("haus.next")
        tap("haus.option.1") // keine PV
        tap("haus.next")
        text("Frage 6 von 9")
        expect("haus.extra.8.0")
        tap("haus.next")
        tap("haus.next")
        tap("haus.next")
        text("Frage 9 von 9")
        tap("haus.next")
        expect("screen.m10.zeitplanVorschau")
        expectLabel("haus.plan.1", contains: "Bodenplatte")
        expectLabel("haus.plan.2", contains: "Rohbau")
        expectLabel("haus.plan.2", contains: "Hausmontage · über Hausanbieter")
        expectLabel("haus.plan.6", contains: "Elektro")
        expectLabel("haus.plan.6", contains: "über Hausanbieter")
        tap("haus.apply")
        expect("screen.m10.planSteht")
        // Erdarbeiten are the first open trade; the awarded house trades are not offered.
        XCTAssertEqual(element("m10.primary").label, "Angebote für Erdarbeiten einholen")
        tap("m10.secondary")
        expect("screen.home")
        tap("tab.schedule")
        expect("screen.schedule")
        expectLabel("schedule.row.2", contains: "Hausanbieter")
        tap("schedule.row.2")
        expect("screen.trade.shell")
        tap("ph.Gewerk.more")
        expect("screen.m10.gewerkMenue")
        expectLabel("trade.menu.firmaHinzufuegen", contains: "Hausanbieter bearbeiten")
        tap("trade.menu.firmaHinzufuegen")
        expect("screen.m10.firmaHinzufuegen")
        text("Gilt für alle Gewerke über den Hausanbieter. Tragen Sie den Namen Ihres Anbieters ein, er erscheint dann in diesen Gewerken.")
        XCTAssertFalse(app.staticTexts["Gewerk"].exists)
        let name = element("trade.firm.0")
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        XCTAssertEqual(name.value as? String, "Hausanbieter")
        name.tap()
        name.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12) + "Musterhaus")
        tap("trade.firm.save")
        expect("screen.trade.shell")
        // The name is in every trade over the Hausanbieter.
        tap("nav.back")
        expect("screen.schedule")
        expectLabel("schedule.row.6", contains: "Musterhaus")
        expectLabel("schedule.row.2", contains: "Musterhaus")
    }
}
