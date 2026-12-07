import XCTest

/// M10 N1 (I-D32 ff.): with the provisional `fixtures/n1-content.json` the rows without a fixture route open their
/// checks, through the real shell, `RootActions` and the in-memory store (Android: `N1InspectionUiTest`).
@MainActor
final class N1InspectionUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += ["-BaupilotStore", "memory"]
        app.launch()
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    private func expectScreen(_ identifier: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element(identifier).waitForExistence(timeout: 10), identifier, file: file, line: line)
    }

    /// Scrolls until `identifier` can be tapped, then taps its centre (a row's greedy text must not swallow the tap).
    private func tap(_ identifier: String, file: StaticString = #filePath, line: UInt = #line) {
        let target = element(identifier).firstMatch
        XCTAssertTrue(target.waitForExistence(timeout: 10), identifier, file: file, line: line)
        for _ in 0..<6 where !(target.isHittable && app.frame.contains(target.frame)) { app.swipeUpAndSettle(target) }
        target.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    private func back(to identifier: String, file: StaticString = #filePath, line: UInt = #line) {
        tap("nav.back", file: file, line: line)
        expectScreen(identifier, file: file, line: line)
    }

    private func openInspections() {
        expectScreen("screen.login")
        let submit = app.buttons["login.submit"]
        XCTAssertTrue(submit.waitForExistence(timeout: 5))
        submit.tap()
        expectScreen("screen.home")
        tap("tab.inspections")
        expectScreen("inspections.view.trades")
    }

    /// A plain-style trade row only hits on drawn content, so tap on its title line.
    private func openTrade(_ tradeId: String, file: StaticString = #filePath, line: UInt = #line) {
        expectScreen("inspections.view.trades", file: file, line: line)
        let row = element("inspections.trade.\(tradeId)")
        XCTAssertTrue(row.waitForExistence(timeout: 5), tradeId, file: file, line: line)
        for _ in 0..<6 where !app.frame.contains(row.frame) { app.swipeUpAndSettle(row) }
        row.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.2)).tap()
        expectScreen("screen.inspection.\(tradeId)", file: file, line: line)
    }

    /// „In Ordnung“ moves on only after the step was stored (`AppShellRouting.passStep`), so step 2 proves the record.
    func testRohbauRowOpensItsCheckStepAndOkMovesOn() {
        openInspections()
        openTrade("shell")
        tap("protocol.row.0.0")
        expectScreen("screen.inspection.shell.earthElectrode.step.1")
        tap("ph.AbnPruefung.ok")
        expectScreen("screen.inspection.shell.earthElectrode.step.2")
    }

    func testWindowF1OpensItsStep1() {
        openInspections()
        openTrade("windows")
        tap("inspection.element.F1")
        expectScreen("screen.inspection.windows.F1.step.1")
    }

    func testElectricalRoomOpensElRaum() {
        openInspections()
        openTrade("electrical")
        tap("electrical.row.1.1")
        expectScreen("screen.inspection.electrical.room.living")
    }

    /// Every row that gains a target from N1 (scripts/link-coverage.json), trade by trade, then back.
    func testEveryN1RowOpensItsCheck() {
        let rows: [(trade: String, links: [(row: String, screen: String)])] = [
            ("shell", [
                ("protocol.row.0.0", "shell.earthElectrode.step.1"),
                ("protocol.row.0.1", "shell.basementSealing.step.1"),
                ("protocol.row.1.1", "shell.masonry.step.1"),
                ("protocol.row.1.2", "shell.openings.step.1"),
                ("protocol.row.1.3", "shell.lintels.step.1"),
                ("protocol.row.2.0", "shell.reinforcement.step.1"),
                ("protocol.row.2.1", "shell.deliveryNotes.step.1"),
            ]),
            ("electrical", [
                ("electrical.row.1.1", "electrical.room.living"),
                ("electrical.row.1.2", "electrical.room.bath"),
                ("electrical.row.2.0", "electrical.protocol.step.1"),
                ("electrical.row.2.1", "electrical.circuitList.step.1"),
            ]),
            ("plumbing", [
                ("overview.row.0.2", "plumbing.insulation.step.1"),
                ("overview.row.1.0", "plumbing.floorHeating.step.1"),
                ("overview.row.1.1", "plumbing.heatPump.step.1"),
                ("overview.row.2.1", "plumbing.room.guestWcKitchen"),
            ]),
            ("screed", [
                ("overview.row.0.0", "screed.height.step.1"),
                ("overview.row.0.1", "screed.edgeStrip.step.1"),
                ("overview.row.0.3", "screed.cracks.step.1"),
            ]),
            ("tiles", [
                ("overview.row.0.0", "tiles.showerSealing.step.1"),
                ("overview.row.0.1", "tiles.wallSealing.step.1"),
                ("overview.row.1.1", "tiles.room.guestWc"),
                ("overview.row.1.2", "tiles.room.kitchen"),
                ("overview.row.1.3", "tiles.room.hall"),
                ("overview.row.2.0", "tiles.spareTiles.step.1"),
            ]),
            ("painting", [
                ("overview.row.0.1", "painting.room.kitchen"),
                ("overview.row.0.2", "painting.room.hall"),
                ("overview.row.1.0", "painting.room.bedroom"),
                ("overview.row.1.1", "painting.room.children"),
                ("overview.row.1.2", "painting.room.bath"),
            ]),
            ("windows", ["F1", "F3", "F7", "F9"].map { ("inspection.element.\($0)", "windows.\($0).step.1") }),
        ]
        openInspections()
        for (tradeId, links) in rows {
            openTrade(tradeId)
            for (row, screen) in links {
                tap(row)
                expectScreen("screen.inspection.\(screen)")
                back(to: "screen.inspection.\(tradeId)")
            }
            if tradeId == "windows" {
                // F4–F6 are behind „Alle 6“ (M9 W17).
                tap("ph.AbnElemente.more.0")
                for id in ["F4", "F5", "F6"] {
                    tap("inspection.element.\(id)")
                    expectScreen("screen.inspection.windows.\(id).step.1")
                    back(to: "screen.inspection.windows")
                }
            }
            back(to: "inspections.view.trades")
        }
    }
}
