import XCTest

/// A created project (`-BaupilotOwnProject`) offers the flows of the demo project with its own data, through the real
/// `RootActions` with the probe's camera and file picker.
@MainActor
final class OwnProjectUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(screen: String) {
        app.launchArguments = ["-BaupilotProbe", "-BaupilotOwnProject", "-BaupilotScreen", screen]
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

    /// Steps → photo → defect → signature → protocol PDF.
    func testATradeIsInspectedAndSignedOff() {
        launch(screen: "AbnGewerke")
        tap("inspections.trade.earthworks")
        tap("project.inspection.pit")
        expect("screen.inspection.earthworks.pit.step.1")
        tap("step.photo.add")
        XCTAssertTrue(app.descendants(matching: .any)["Foto 1 von 1"].waitForExistence(timeout: 10))
        tap("ph.AbnPruefung.ok")
        expect("screen.inspection.earthworks.pit.step.2")
        tap("step.defect")
        expect("screen.defect.new")
        XCTAssertTrue(app.staticTexts["Erdarbeiten · Baugrube"].exists)
        tap("defect.photo.add")
        XCTAssertTrue(app.staticTexts["Fotos (1)"].waitForExistence(timeout: 10))
        tap("defect.save")
        expect("project.inspection.pit")
        XCTAssertTrue(element("project.inspection.pit").label.contains("1 Mangel"))
        tap("project.inspection.sign")
        expect("sign.owner")
        XCTAssertFalse(element("sign.craftsman").exists)
        let owner = element("sign.owner")
        owner.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5))
            .press(forDuration: 0.1, thenDragTo: owner.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.6)))
        tap("sign.finish")
        // docs/kosten-endpreis.md (KO-A6): the final price sheet comes first in a created project.
        tap("costs.finalPrice.later")
        tap("project.inspection.protocol")
        expect("pdf.page")
    }

    /// Import → trade, firm and price → comparison → order.
    func testTwoOffersAreFiledAndCompared() {
        launch(screen: "Dokumente")
        for (firm, amount) in [("Wagner", "9.800"), ("Hahn", "11.250,50")] {
            tap("ph.Dokumente.add")
            expect("document.details.save")
            app.buttons["Angebot"].firstMatch.tap()
            tap("document.details.trade")
            app.buttons["Estrich"].firstMatch.tap()
            tap("document.details.firm")
            element("document.details.firm").typeText(firm)
            tap("document.details.amount")
            element("document.details.amount").typeText(amount)
            tap("document.details.save")
            XCTAssertTrue(element("document.details.save").waitForNonExistence(timeout: 10))
        }
        tap("ph.Dokumente.bytrade")
        let trade = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'bytrade.' AND label BEGINSWITH 'Estrich'")).firstMatch
        XCTAssertTrue(trade.waitForExistence(timeout: 10))
        trade.tap()
        expect("screen.trade.screed")
        app.buttons["Angebote vergleichen"].firstMatch.tap()
        expect("screen.compare.screed")
        XCTAssertTrue(app.staticTexts["9.800 €"].exists)
        // Nothing is preselected; the owner picks the dearer offer.
        XCTAssertTrue(app.buttons["Angebot auswählen"].exists)
        tap("compare.select.Hahn")
        XCTAssertTrue(app.buttons["Hahn beauftragen"].isEnabled)
        app.buttons["Hahn beauftragen"].tap()
        tap("compare.award.confirm")
        // The firm has no contact yet, so the app says that no mail goes out.
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        alert.buttons.firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["Status, Offen, Beauftragt"].waitForExistence(timeout: 10))
    }
}
