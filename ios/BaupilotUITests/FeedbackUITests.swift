import XCTest

/// docs/ux-review-feedback.md (iOS): field errors without saving, the empty lists of a created project, the sync banner
/// and the Profil line (`-BaupilotSyncStatus` stands in for a backend); the demo shows neither.
@MainActor
final class FeedbackUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(_ screen: String, own: Bool = true, extra: [String] = []) {
        app.launchArguments = ["-BaupilotProbe"] + (own ? ["-BaupilotOwnProject"] : []) + ["-BaupilotScreen", screen] + extra
        app.launch()
    }

    private func element(_ identifier: String) -> XCUIElement { app.descendants(matching: .any)[identifier].firstMatch }

    private func expect(_ identifier: String, line: UInt = #line) {
        XCTAssertTrue(element(identifier).waitForExistence(timeout: 20), identifier, line: line)
    }

    /// Waits for `element` to go away; the machine can be slow, so a check right after typing races the redraw.
    private func gone(_ element: XCUIElement, line: UInt = #line) {
        let done = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: element)
        XCTAssertEqual(XCTWaiter().wait(for: [done], timeout: 10), .completed, line: line)
    }

    private func tap(_ identifier: String, line: UInt = #line) {
        expect(identifier, line: line)
        element(identifier).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    private func text(_ text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", text)).firstMatch
    }

    private func focused(_ identifier: String) -> Bool { (element(identifier).value(forKey: "hasKeyboardFocus") as? Bool) ?? false }

    /// FB-18b: „Sichern“ with empty required fields names each under its field, focuses the first one, shows no alert
    /// and saves nothing; a valid input clears its error.
    func testAnEmptyExpenseIsNotSaved() {
        launch("Home")
        tap("home.costs")
        tap("costs.add")
        tap("costs.expense.save")
        XCTAssertTrue(text("Bitte geben Sie ein, was gekauft wurde.").waitForExistence(timeout: 10))
        XCTAssertTrue(text("Bitte geben Sie einen Betrag ein.").exists)
        XCTAssertFalse(app.alerts.firstMatch.exists)
        XCTAssertTrue(focused("costs.expense.field.0"))
        XCTAssertTrue(element("screen.m10.ausgabe").exists, "nothing was saved: the form stays")

        element("costs.expense.field.0").typeText("Silikon")
        gone(text("Bitte geben Sie ein, was gekauft wurde."))
        tap("costs.expense.field.2")
        element("costs.expense.field.2").typeText("12,3,4")
        XCTAssertTrue(text("Bitte geben Sie einen Betrag wie 1.250,00 ein.").waitForExistence(timeout: 10))
        tap("costs.expense.save")
        XCTAssertTrue(focused("costs.expense.field.2"))
        XCTAssertFalse(app.alerts.firstMatch.exists)
    }

    /// FB-18b: an error shows once the field is left, not while typing.
    func testTheEmailErrorShowsAfterLeavingTheField() {
        launch("Home")
        tap("nav.avatar")
        tap("ph.Profil.row.0.2")
        tap("invite.email")
        element("invite.email").typeText("anna")
        XCTAssertFalse(text("Bitte geben Sie eine gültige E-Mail-Adresse ein.").exists)
        tap("invite.send")
        XCTAssertTrue(text("Bitte geben Sie eine gültige E-Mail-Adresse ein.").waitForExistence(timeout: 10))
        XCTAssertFalse(app.alerts.firstMatch.exists)
    }

    /// FB-19b–e in a created project: each empty list says what will appear and offers the next step.
    func testEmptyListsOfACreatedProject() {
        launch("Dokumente")
        expect("documents.empty")
        XCTAssertTrue(text("Hier erscheinen Angebote, Rechnungen, Pläne und Fotos zu Ihrem Bauvorhaben.").exists)
        XCTAssertTrue(element("documents.empty.action").label.contains("Erstes Dokument hinzufügen"))

        tap("tab.inspections")
        tap("inspections.segment.defects")
        expect("defects.empty")
        tap("defects.empty.action")
        expect("inspections.view.trades")

        tap("tab.home")
        tap("home.costs")
        expect("costs.empty")
        XCTAssertTrue(text("Hier sehen Sie Budget, Angebote und Zahlungen. Legen Sie zuerst eine Geldquelle an.").exists)
        expect("costs.add")
        tap("costs.empty.action")
        expect("screen.m10.budget")
    }

    func testEmptyNotificationsLeadToTheSchedule() {
        launch("Mitteilungen")
        expect("notifications.empty")
        tap("notifications.empty.action")
        expect("screen.schedule")
    }

    /// FB-17: offline the banner stands over the tab roots (not over a pushed screen); Profil names the last sync.
    func testTheBannerAndTheProfileLineInACreatedProject() {
        launch("Home", extra: ["-BaupilotSyncStatus", "-BaupilotOffline"])
        expect("sync.banner")
        XCTAssertTrue(element("sync.banner").label.hasPrefix("Offline."), element("sync.banner").label)
        XCTAssertTrue(element("sync.banner").label.hasSuffix("sobald Sie wieder Netz haben."))
        // docs/ux-review-2-navigation.md NV-9: Kosten is a tab root, so the banner stays; a pushed page has none.
        tap("home.costs")
        expect("screen.costs")
        expect("sync.banner")
        tap("costs.add")
        expect("screen.m10.ausgabe")
        XCTAssertFalse(element("sync.banner").exists && element("sync.banner").isHittable, "only at a tab's root")
        tap("m10.cancel")
        tap("nav.avatar")
        expect("profile.sync")
        XCTAssertEqual(element("profile.sync").label, "Noch nicht synchronisiert")
    }

    /// FB-17b online: the waiting changes of the probe (it has no server) are counted.
    func testWaitingChangesAreCountedOnline() {
        launch("Home", extra: ["-BaupilotSyncStatus"])
        tap("home.costs")
        tap("costs.add")
        tap("costs.expense.field.0")
        element("costs.expense.field.0").typeText("Kies")
        tap("costs.expense.field.2")
        element("costs.expense.field.2").typeText("12,00")
        tap("costs.expense.save")
        expect("screen.costs")
        expect("sync.banner")
        let label = element("sync.banner").label
        XCTAssertTrue(label.hasSuffix("gesendet …") && !label.hasPrefix("Offline"), label)
    }

    /// FB-17c: the demo project never shows the banner or the Profil line.
    func testTheDemoShowsNoSyncState() {
        launch("Profil", own: false, extra: ["-BaupilotSyncStatus", "-BaupilotOffline"])
        expect("screen.profile")
        XCTAssertFalse(element("profile.sync").exists)
        XCTAssertFalse(element("sync.banner").exists)
        tap("profile.done")
        expect("screen.home")
        XCTAssertFalse(element("sync.banner").exists)
    }
}
