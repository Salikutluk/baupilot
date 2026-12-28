import XCTest

/// docs/ux-review-onboarding.md: the questions again in a created project (`-BaupilotOwnProject`, Baubeginn 01.01.2027):
/// the Zeitplan card → questions 1–6 → „Ihr Zeitplan“ (months, a choice, „Gewerk hinzufügen“) → „Zeitplan übernehmen“ →
/// „Ihr Plan steht“ → the trade; „Nicht mehr anzeigen“; the Profil row; the answers after a relaunch.
@MainActor
final class OnboardingUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(screen: String, keep: Bool = false) {
        app.launchArguments = ["-BaupilotProbe", "-BaupilotOwnProject", "-BaupilotScreen", screen]
        app.launch()
    }

    private func element(_ identifier: String) -> XCUIElement { app.descendants(matching: .any)[identifier].firstMatch }

    private func expect(_ identifier: String, timeout: TimeInterval = 10, line: UInt = #line) {
        XCTAssertTrue(element(identifier).waitForExistence(timeout: timeout), identifier, line: line)
    }

    private func tap(_ identifier: String, line: UInt = #line) {
        expect(identifier, line: line)
        element(identifier).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    private func text(_ value: String, line: UInt = #line) {
        XCTAssertTrue(app.staticTexts[value].waitForExistence(timeout: 10), value, line: line)
    }

    /// The plan is made again asynchronously after a choice, so the row's label is waited for.
    private func expectLabel(_ identifier: String, contains text: String, line: UInt = #line) {
        let found = NSPredicate(format: "label CONTAINS %@", text)
        let result = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: found, object: element(identifier))], timeout: 10)
        XCTAssertEqual(result, .completed, "\(identifier): \(element(identifier).label)", line: line)
    }

    /// Questions 1–7: no basement, own earthworks firm, Steildach, no PV, the defaults of question 5, no months.
    private func answerToQuestionSix() {
        expect("screen.m10.hausFragen")
        text("Frage 1 von 8")
        tap("haus.option.1")
        tap("haus.next")
        text("Frage 2 von 8")
        tap("haus.option.0")
        tap("haus.next")
        tap("haus.option.0")
        tap("haus.next")
        tap("haus.option.1")
        tap("haus.next")
        text("Frage 5 von 8")
        tap("haus.next")
        // FE-1/FE-2: Baubeginn and Einzug are optional; „Weiter“ keeps them untouched.
        text("Frage 6 von 8")
        text("Wann soll es losgehen?")
        tap("haus.next")
        text("Frage 7 von 8")
        text("Wann möchten Sie einziehen?")
        tap("haus.next")
        text("Frage 8 von 8")
        text("Wie weit sind Sie?")
        text("Aktuell läuft:")
    }

    func testTheCardLeadsThroughTheQuestionsToTheTrade() {
        launch(screen: "Zeitplan")
        expect("schedule.haus")
        text("Zeitplan an Ihr Haus anpassen")
        tap("schedule.haus.answer")
        answerToQuestionSix()
        // OB-36: Rohbau is running, so Erdarbeiten become done.
        tap("haus.running.1")
        XCTAssertTrue(element("haus.running.1").isSelected)
        tap("haus.next")
        expect("screen.m10.zeitplanVorschau")
        // OB-38: Baubeginn Januar 2027, Erdarbeiten 0–1.5 months.
        expectLabel("haus.plan.0", contains: "Jan – Feb 2027")
        XCTAssertTrue(app.staticTexts["Letztes Gewerk endet voraussichtlich Juni 2028"].waitForExistence(timeout: 5))
        // OB-39: Maler optional, then back and forth keeps it.
        tap("haus.plan.9")
        tap("haus.choice.optional")
        expectLabel("haus.plan.9", contains: "Optional")
        tap("nav.back")
        text("Frage 8 von 8")
        tap("haus.next")
        expect("screen.m10.zeitplanVorschau")
        expectLabel("haus.plan.9", contains: "Optional")
        // „Gewerk hinzufügen“: Gerüstbau goes to the end.
        tap("haus.plan.add")
        let scaffold = app.buttons["Gerüstbau"]
        XCTAssertTrue(scaffold.waitForExistence(timeout: 10))
        scaffold.tap()
        expect("haus.plan.11")
        expectLabel("haus.plan.11", contains: "Gerüstbau")
        tap("haus.apply")
        expect("screen.m10.planSteht")
        text("Ihr Plan steht")
        text("Als Nächstes holen Sie Angebote für das erste offene Gewerk ein.")
        XCTAssertEqual(element("m10.primary").label, "Angebote für Rohbau einholen")
        tap("m10.primary")
        expect("screen.trade.shell")
        // The card is gone once the plan is applied (the tab bar shows again on Home, below the trade).
        tap("nav.back")
        expect("screen.home")
        tap("tab.schedule")
        expect("screen.schedule")
        XCTAssertFalse(element("schedule.haus").exists)
    }

    func testNotShowingAgainRemovesTheCardAndProfilStillOffersTheQuestions() {
        launch(screen: "Zeitplan")
        tap("schedule.haus.dismiss")
        let gone = NSPredicate(format: "exists == false")
        expectation(for: gone, evaluatedWith: element("schedule.haus"))
        waitForExpectations(timeout: 10)
        tap("nav.avatar")
        // Profil rows are one element each (StaticText, `ph.Profil.row.<group>.<row>`); this one is the last of „Bauvorhaben“.
        let row = app.staticTexts["Fragen zum Bauvorhaben"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        expect("screen.m10.hausFragen")
        // „Später“ returns to Profil.
        tap("nav.back")
        expect("screen.profile")
    }

    func testTheAnswersSurviveARelaunch() {
        launch(screen: "Zeitplan")
        tap("schedule.haus.answer")
        expect("screen.m10.hausFragen")
        tap("haus.option.0")
        tap("haus.next")
        text("Frage 2 von 7")
        app.terminate()
        // The same simulator keeps the draft; the probe's store is new, the flags of the device stay for this run only.
        app.launchArguments = ["-BaupilotProbe", "-BaupilotOwnProject", "-BaupilotScreen", "Zeitplan", "-BaupilotKeepHausPrefs"]
        app.launch()
        tap("schedule.haus.answer")
        text("Frage 2 von 7")
        tap("nav.back")
        XCTAssertTrue(element("haus.option.0").waitForExistence(timeout: 10))
        XCTAssertTrue(element("haus.option.0").isSelected)
    }
}
