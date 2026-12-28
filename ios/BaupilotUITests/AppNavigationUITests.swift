import XCTest

@MainActor
final class AppNavigationUITests: XCTestCase {
    /// docs/ux-review-2-navigation.md NV-1.
    private static let tabs = ["home", "schedule", "costs", "inspections", "documents"]

    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        if !name.contains("testLaunchHookOpensScreenDirectly") {
            app.launchArguments += ["-BaupilotStore", "memory"]
            app.launch()
        }
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    private func screenIdentifiers() -> [String] {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'screen.'"))
            .allElementsBoundByIndex
            .map(\.identifier)
    }

    private func logIn() {
        XCTAssertTrue(element("screen.login").waitForExistence(timeout: 10))
        let submit = app.buttons["login.submit"]
        XCTAssertTrue(submit.waitForExistence(timeout: 5))
        submit.tap()
        XCTAssertTrue(element("screen.home").waitForExistence(timeout: 10))
    }

    func testLoginLeadsToOverview() {
        logIn()
    }

    func testTabBarSwitchesAllFiveTabs() {
        logIn()
        for tab in Self.tabs {
            let button = app.buttons["tab.\(tab)"]
            XCTAssertTrue(button.waitForExistence(timeout: 5), "tab.\(tab)")
            button.tap()
            XCTAssertTrue(element("screen.\(tab)").waitForExistence(timeout: 5), "screen.\(tab)")
        }
    }

    func testPushHidesTabBarAndBackReturnsToRoot() {
        logIn()
        let bell = app.buttons["Mitteilungen, 2 neu"]
        XCTAssertTrue(bell.waitForExistence(timeout: 5))
        bell.tap()
        XCTAssertTrue(element("screen.notifications").waitForExistence(timeout: 5))
        for tab in Self.tabs {
            XCTAssertFalse(element("tab.\(tab)").exists, "tab.\(tab) must be hidden on a pushed route")
        }
        let back = app.buttons["nav.back"]
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        back.tap()
        XCTAssertTrue(element("screen.home").waitForExistence(timeout: 5))
        for tab in Self.tabs {
            XCTAssertTrue(element("tab.\(tab)").waitForExistence(timeout: 5), "tab.\(tab)")
        }
    }

    func testDocumentTileOpensDocumentsTab() {
        logIn()
        let tile = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Angebote'")).firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 5))
        if !tile.isHittable { app.swipeUpAndSettle(tile) }
        tile.tap()
        XCTAssertTrue(element("screen.documents").waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["tab.documents"].isSelected)
    }

    /// NV-8: the avatar opens the Profil sheet; „Fertig“ closes it and the switch keeps its state.
    func testProfileSwitchSurvivesClosingTheSheet() {
        logIn()
        app.buttons["nav.avatar"].tap()
        XCTAssertTrue(element("screen.profile").waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["nav.avatar"].firstMatch.exists, false, "the tab root is hidden under the sheet")
        let toggle = app.switches["Wochenrückblick"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        if !toggle.isHittable { app.swipeUpAndSettle(toggle) }
        XCTAssertEqual(toggle.value as? String, "0")
        toggle.tap()
        XCTAssertEqual(toggle.value as? String, "1")
        app.buttons["profile.done"].tap()
        XCTAssertTrue(element("screen.home").waitForExistence(timeout: 5))
        XCTAssertFalse(element("screen.profile").exists)
        app.buttons["tab.schedule"].tap()
        app.buttons["nav.avatar"].tap()
        XCTAssertTrue(element("screen.profile").waitForExistence(timeout: 5))
        let again = app.switches["Wochenrückblick"]
        XCTAssertTrue(again.waitForExistence(timeout: 5))
        XCTAssertEqual(again.value as? String, "1")
    }

    func testOnlySelectedTabIsInAccessibilityTree() {
        logIn()
        XCTAssertEqual(screenIdentifiers(), ["screen.home"])
        app.buttons["tab.costs"].tap()
        XCTAssertTrue(element("screen.costs").waitForExistence(timeout: 5))
        XCTAssertEqual(screenIdentifiers(), ["screen.costs"])
        app.buttons["nav.avatar"].tap()
        XCTAssertTrue(element("screen.profile").waitForExistence(timeout: 5))
        XCTAssertEqual(screenIdentifiers(), ["screen.profile"])
    }

    /// NV-3/NV-7: every tab root has the switcher and the avatar; the switcher opens the sheet, „Fertig“ closes it.
    func testEveryTabRootHasSwitcherAndAvatar() {
        logIn()
        for tab in Self.tabs {
            app.buttons["tab.\(tab)"].tap()
            XCTAssertTrue(element("screen.\(tab)").waitForExistence(timeout: 5), "screen.\(tab)")
            let project = app.buttons["nav.project"]
            XCTAssertTrue(project.waitForExistence(timeout: 5), "nav.project on \(tab)")
            XCTAssertEqual(project.label, "Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12")
            XCTAssertEqual(app.buttons["nav.avatar"].label, "Profil, Max Mustermann", tab)
            // NV-8: the avatar opens Profil as a sheet; „Fertig“ returns to the same tab root.
            app.buttons["nav.avatar"].tap()
            XCTAssertTrue(element("screen.profile").waitForExistence(timeout: 5), "screen.profile from \(tab)")
            app.buttons["profile.done"].tap()
            XCTAssertTrue(element("screen.\(tab)").waitForExistence(timeout: 5), "back on \(tab)")
        }
        app.buttons["nav.project"].tap()
        XCTAssertTrue(element("projects.sheet").waitForExistence(timeout: 5))
        app.buttons["projects.done"].tap()
        XCTAssertFalse(element("projects.sheet").waitForExistence(timeout: 2))
        XCTAssertTrue(element("screen.documents").exists)
    }

    /// NV-10: the Kosten row of the phase card selects the Kosten tab (no back, the tab bar stays).
    func testCostsRowSwitchesToTheCostsTab() {
        logIn()
        app.buttons["home.costs"].tap()
        XCTAssertTrue(element("screen.costs").waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["tab.costs"].isSelected)
        XCTAssertFalse(app.buttons["nav.back"].exists)
        XCTAssertEqual(app.buttons["costs.add"].label, "Ausgabe hinzufügen")
    }

    func testPlaceholderLinkHasNoAction() {
        XCTAssertTrue(element("screen.login").waitForExistence(timeout: 10))
        let link = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Vergessen?'")).firstMatch
        XCTAssertTrue(link.waitForExistence(timeout: 5))
        link.tap()
        XCTAssertTrue(element("screen.login").exists)
        XCTAssertFalse(element("screen.home").exists)
    }

    func testLaunchHookOpensScreenDirectly() {
        app.launchArguments += ["-BaupilotScreen", "SanGefaelle"]
        app.launch()
        XCTAssertTrue(element("screen.inspection.plumbing.slope.A3").waitForExistence(timeout: 10))
        let back = app.buttons["nav.back"]
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        back.tap()
        XCTAssertTrue(element("screen.inspection.plumbing").waitForExistence(timeout: 5))
    }
}
