import XCTest

/// docs/ux-review-rollen.md RO-24 (iOS RO-I…): a Handwerker in a created project (`-BaupilotRole handwerker`) sees the
/// lead controls locked or hidden; `-BaupilotMembers` stands in for the server's team list (Android: RoleGatingUiTest).
@MainActor
final class RoleGatingUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(_ screen: String, role: String? = "handwerker", own: Bool = true, members: String? = nil) {
        app.launchArguments = ["-BaupilotProbe"] + (own ? ["-BaupilotOwnProject"] : []) + ["-BaupilotScreen", screen]
            + (role.map { ["-BaupilotRole", $0] } ?? []) + (members.map { ["-BaupilotMembers", $0] } ?? [])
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

    /// RO-24b: the Zeitplan „+“ is locked, the hint stands under the header; a tap opens nothing.
    func testTheAddButtonIsLockedForACraftsman() {
        launch("Zeitplan")
        // The role is read once the shell shows; the line appears with the lock.
        expect("schedule.add.locked")
        XCTAssertFalse(element("schedule.add").isEnabled)
        XCTAssertEqual(element("schedule.add.locked").label, "Gewerke hinzufügen können Bauherr und Bauleitung.")
        element("schedule.add").tap()
        XCTAssertFalse(element("screen.m10.gewerkHinzufuegen").waitForExistence(timeout: 2))
    }

    /// docs/ux-review-2-navigation.md NV-2: the Kosten tab follows the cost view; a Handwerker has four tabs, a lead five.
    func testTheCostsTabFollowsTheRole() {
        for (role, shows) in [("handwerker", false), ("architekt", true)] {
            launch("Home", role: role)
            expect("tab.documents")
            XCTAssertEqual(element("tab.costs").waitForExistence(timeout: 3), shows, role)
            XCTAssertEqual(element("home.costs").exists, shows, role)
            app.terminate()
        }
    }

    /// RO-24a: Bauleitung, the demo and an unknown role keep the „+“ as before.
    func testLeadsTheDemoAndAnUnknownRoleKeepTheAddButton() {
        for (role, own) in [("architekt", true), (nil, true), ("handwerker", false)] as [(String?, Bool)] {
            launch("Zeitplan", role: role, own: own)
            expect("schedule.add")
            XCTAssertTrue(element("schedule.add").isEnabled, "\(role ?? "none") own \(own)")
            XCTAssertFalse(element("schedule.add.locked").exists, "\(role ?? "none") own \(own)")
        }
    }

    /// RO-24c, docs/ux-review-2-demo.md DM-6 (Entscheidung G): a Handwerker has no Gewerk menu, so no ⋯; opening the
    /// menu directly shows the trade without it. A lead keeps the ⋯ and the full menu.
    func testACraftsmanHasNoTradeMenu() {
        launch("Gewerk")
        expect("trade.compare")
        // The role arrives after the first frame (AppShell asks the server), so ⋯ goes away a moment later.
        let more = element("ph.Gewerk.more")
        expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: more)
        waitForExpectations(timeout: 10)
        launch("Gewerk", role: "architekt")
        tap("ph.Gewerk.more")
        expect("trade.menu.firmaHinzufuegen")
        expect("trade.menu.done")
    }

    /// RO-24d: a member who did not create the project sees the line instead of the form; the members stay listed.
    func testOnlyTheCreatorInvites() {
        launch("Profil", members: "member")
        tap("ph.Profil.row.0.2")
        expect("invite.forbidden")
        XCTAssertEqual(element("invite.forbidden").label, "Einladen kann nur, wer das Bauvorhaben angelegt hat.")
        XCTAssertFalse(element("invite.email").exists)
        XCTAssertFalse(element("invite.send").exists)
        XCTAssertTrue(app.staticTexts["Max Mustermann"].exists)
    }

    /// RO-24d: the creator, and members not known (no server), keep the form; RO-24f: the role line follows the choice.
    func testTheCreatorAndUnknownMembersKeepTheFormWithTheRoleLine() {
        for members in ["owner", nil] as [String?] {
            launch("Profil", members: members)
            tap("ph.Profil.row.0.2")
            expect("invite.email")
            XCTAssertFalse(element("invite.forbidden").exists)
            XCTAssertEqual(element("invite.roleLine").label, "Sieht Zeitplan, Dokumente und Mängel, aber keine Kosten.")
        }
        app.buttons["Bauherr"].firstMatch.tap()
        XCTAssertEqual(element("invite.roleLine").label, "Plant mit Ihnen Gewerke, Kosten und Budget.")
        app.buttons["Bauleitung"].firstMatch.tap()
        XCTAssertEqual(element("invite.roleLine").label, "Plant Gewerke und Termine, trägt Kosten und Angebote ein.")
    }
}
