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
        // MA-16a: the craftsman signs on the same device (optional).
        expect("sign.craftsman")
        for pad in ["sign.owner", "sign.craftsman"] {
            let card = element(pad)
            card.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5))
                .press(forDuration: 0.1, thenDragTo: card.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.6)))
        }
        tap("sign.finish")
        expect("screen.inspection.earthworks.review")
        XCTAssertTrue(element("review.signature.0").label.contains("vorhanden"))
        XCTAssertTrue(element("review.signature.1").label.contains("vorhanden"))
        tap("review.finish")
        // docs/kosten-endpreis.md (KO-A6): the final price sheet comes first in a created project.
        tap("costs.finalPrice.later")
        tap("project.inspection.protocol")
        expect("pdf.page")
    }

    /// docs/ux-review-2-messschritte.md MS-3–MS-6, MS-D2: a wrong format blocks „In Ordnung“; a value and a „Soll“ are
    /// stored with the status and shown in the done row; after the sign-off the value only shows. MS-4: a daily reading.
    func testAMeasuredStepIsCheckedStoredShownAndLockedAfterTheSignOff() {
        launch(screen: "AbnGewerke")
        tap("inspections.trade.plumbing")
        tap("project.inspection.slope")
        expect("screen.inspection.plumbing.slope.step.1")
        let value = app.textFields["step.measure.value"]
        tap("step.measure.value")
        value.typeText("1.45")
        tap("ph.AbnPruefung.ok")
        XCTAssertTrue(app.staticTexts["Höchstens 1 Nachkommastelle."].waitForExistence(timeout: 10))
        XCTAssertTrue(element("screen.inspection.plumbing.slope.step.1").exists)
        value.typeText(XCUIKeyboardKey.delete.rawValue)
        tap("step.measure.target")
        app.textFields["step.measure.target"].typeText("1")
        tap("ph.AbnPruefung.ok")
        expect("screen.inspection.plumbing.slope.step.2")
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '1,4 %'")).firstMatch
            .waitForExistence(timeout: 10))
        tap("ph.AbnPruefung.ok")
        expect("project.inspection.sign")
        for _ in 0..<4 where !element("project.inspection.sign").isHittable {
            app.swipeUpAndSettle(element("project.inspection.sign"))
        }
        tap("project.inspection.sign")
        let owner = element("sign.owner")
        XCTAssertTrue(owner.waitForExistence(timeout: 10))
        owner.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5))
            .press(forDuration: 0.1, thenDragTo: owner.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.6)))
        tap("sign.finish")
        tap("review.finish")
        tap("costs.finalPrice.later")
        for _ in 0..<4 where !element("project.inspection.slope").isHittable { app.swipeDown() }
        tap("project.inspection.slope")
        expect("screen.inspection.plumbing.slope.step.1")
        expect("step.measure.value")
        XCTAssertFalse(app.textFields["step.measure.value"].exists)
        XCTAssertTrue(element("step.measure.value").label.contains("1,4"))

        // MS-4: „Tag 1 eintragen“ stores the reading at once and shows the row.
        for _ in 0..<5 where !element("tab.inspections").exists { tap("nav.back") }
        tap("tab.inspections")
        tap("inspections.trade.screed")
        tap("project.inspection.heating")
        tap("ph.AbnPruefung.ok")
        expect("screen.inspection.screed.heating.step.2")
        tap("step.measure.addDay")
        let reading = app.alerts.textFields.firstMatch
        XCTAssertTrue(reading.waitForExistence(timeout: 10))
        reading.typeText("25")
        app.alerts.buttons["readiness.save"].firstMatch.tap()
        XCTAssertTrue(element("step.measure.day.1").waitForExistence(timeout: 10))
        XCTAssertTrue(element("step.measure.addDay").label.contains("Tag 2 eintragen"))
    }

    /// docs/ux-review-maengel.md MA-21a/b, MA-22a/b/c: a checked step makes the inspection due („Heute wichtig“, badge);
    /// a template fills the description; the open defect has its card actions and is resolved after the question.
    func testHeuteWichtigBadgeTemplateAndResolve() {
        launch(screen: "AbnGewerke")
        tap("inspections.trade.earthworks")
        tap("project.inspection.pit")
        tap("ph.AbnPruefung.ok")
        expect("screen.inspection.earthworks.pit.step.2")
        tap("step.defect")
        expect("screen.defect.new")
        tap("defect.template")
        let template = app.buttons["Riss im Putz"].firstMatch
        XCTAssertTrue(template.waitForExistence(timeout: 10))
        template.tap()
        let filled = app.descendants(matching: .any).matching(NSPredicate(format: "value BEGINSWITH %@", "Rohbau · Haarriss"))
        XCTAssertTrue(filled.firstMatch.waitForExistence(timeout: 10))
        tap("defect.save")
        expect("project.inspection.pit")
        for _ in 0..<5 where !element("tab.home").isHittable { tap("nav.back") }
        XCTAssertEqual(element("tab.inspections").label, "Prüfungen, 1 fällig")
        tap("tab.home")
        expect("home.important.0")
        XCTAssertTrue(element("home.important.0").label.contains("Prüfung fällig: Erdarbeiten"))
        tap("home.important.0")
        expect("project.inspection.pit")
        for _ in 0..<5 where !element("tab.home").isHittable { tap("nav.back") }
        tap("tab.inspections")
        tap("inspections.segment.defects")
        let resolve = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'ph.AbnMaengel.resolve.'")).firstMatch
        XCTAssertTrue(resolve.waitForExistence(timeout: 10))
        resolve.tap()
        XCTAssertTrue(app.staticTexts["Mangel als behoben markieren?"].waitForExistence(timeout: 10))
        tap("defect.resolve.confirm")
        let gone = NSPredicate(format: "exists == false")
        XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: gone, object: resolve)], timeout: 10), .completed)
    }

    /// docs/eigene-pruefpunkte.md: an own point with a photo, its count, the defect of a second one, then deleting.
    func testOwnPointsAreAddedCountedAndDeleted() {
        launch(screen: "AbnGewerke")
        tap("inspections.trade.earthworks")
        let subtitle = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH 'geprüft'")).firstMatch
        XCTAssertTrue(subtitle.waitForExistence(timeout: 10))
        XCTAssertEqual(subtitle.label, "0 von 9 geprüft")
        tap("ownPoints.add")
        expect("screen.ownPoint")
        // Without a title neither button saves.
        tap("ownPoint.ok")
        XCTAssertTrue(app.alerts.staticTexts["Bitte eingeben, was geprüft wurde."].waitForExistence(timeout: 10))
        app.alerts.buttons["OK"].tap()
        tap("ownPoint.photo.add")
        XCTAssertTrue(app.staticTexts["Fotos (1)"].waitForExistence(timeout: 10))
        tap("ownPoint.title")
        element("ownPoint.title").typeText("Kellerfenster dicht\n")  // Return closes the keyboard over the bottom bar.
        tap("ownPoint.ok")
        expect("ownPoints.row.0")
        XCTAssertTrue(element("ownPoints.row.0").label.contains("In Ordnung · 1 Foto"), element("ownPoints.row.0").label)
        XCTAssertEqual(subtitle.label, "1 von 10 geprüft")

        tap("ownPoints.add")
        tap("ownPoint.title")
        element("ownPoint.title").typeText("Drainage verstopft\n")
        tap("ownPoint.defect")
        expect("screen.defect.new")
        XCTAssertTrue(app.staticTexts["Erdarbeiten · Eigener Prüfpunkt"].exists)
        tap("defect.save")
        expect("ownPoints.row.1")
        XCTAssertTrue(element("ownPoints.row.1").label.contains("Mangel"))

        tap("ownPoints.row.0")
        tap("ownPoint.delete")
        app.buttons["ownPoint.delete.confirm"].firstMatch.tap()
        expect("ownPoints.row.0")
        XCTAssertTrue(element("ownPoints.row.1").waitForNonExistence(timeout: 10))
        XCTAssertTrue(element("ownPoints.row.0").label.contains("Drainage verstopft"))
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
        // docs/ux-review-zeitplan.md ZP-2, ZP-6: the Zeitplan names the firm; „Beauftragte Firmen“ and „+“ in both views.
        for _ in 0..<5 where !element("screen.documents").exists {
            tap("nav.back")
            _ = element("screen.documents").waitForExistence(timeout: 2)
        }
        expect("screen.documents")
        tap("tab.schedule")
        expect("schedule.awarded.0")
        let estrich = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'schedule.row.' AND label BEGINSWITH 'Estrich,'")).firstMatch
        XCTAssertTrue(estrich.waitForExistence(timeout: 10))
        XCTAssertTrue(estrich.label.hasSuffix(", Hahn"), estrich.label)
        tap("schedule.segment.bars")
        expect("schedule.awarded.0")
        tap("schedule.add")
        expect("screen.m10.gewerkHinzufuegen")
    }
}
