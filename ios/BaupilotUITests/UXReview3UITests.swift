import XCTest

/// docs/ux-review-3.md (iOS): the report of fixed defects (UX3-2), the heating plan (UX3-5), „Foto ansehen“ (UX3-11) and
/// „Beispiel ansehen“ in the empty state (UX3-12), through the probe build. Helpers copied per class.
@MainActor
final class UXReview3UITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(_ arguments: [String], line: UInt = #line) {
        if app.state != .notRunning { app.terminate() }
        app.launchArguments = ["-BaupilotProbe"] + arguments
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10), line: line)
    }

    private func element(_ identifier: String) -> XCUIElement { app.descendants(matching: .any)[identifier].firstMatch }

    private func expect(_ identifier: String, line: UInt = #line) {
        XCTAssertTrue(element(identifier).waitForExistence(timeout: 10), identifier, line: line)
    }

    private func tap(_ identifier: String, line: UInt = #line) {
        expect(identifier, line: line)
        element(identifier).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    private func scrollAndTap(_ identifier: String, line: UInt = #line) {
        expect(identifier, line: line)
        for _ in 0..<6 where !element(identifier).isHittable { app.swipeUpAndSettle(element(identifier)) }
        tap(identifier, line: line)
    }

    private func expectGone(_ identifier: String, line: UInt = #line) {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element(identifier))
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 10), .completed, identifier, line: line)
    }

    private func expectProbeLine(_ pattern: String, line: UInt = #line) {
        let log = element("probe.log")
        XCTAssertTrue(log.waitForExistence(timeout: 10), "probe.log", line: line)
        let met = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label MATCHES %@", "(?s).*\(pattern).*"), object: log)
        XCTAssertEqual(XCTWaiter().wait(for: [met], timeout: 10), .completed, "probe.log \(log.label)", line: line)
    }

    // MARK: UX3-12

    /// „Beispiel ansehen“ opens the example with the account; „Eigenes Bauvorhaben anlegen“ opens „Bauvorhaben anlegen“
    /// over the empty state and „Abbrechen“ returns there; „Abmelden“ in the example signs out; a restart shows the
    /// empty state again (nothing was stored).
    func testTheEmptyStateOpensTheExampleWithTheAccount() {
        launch(["-BaupilotNoProject", "-BaupilotScreen", "Home"])
        expect("screen.m10.leerzustand")
        XCTAssertEqual(element("empty.example").label, "Beispiel ansehen")
        tap("empty.example")
        expect("example.banner")
        expect("screen.home")
        tap("example.create")
        expect("screen.m10.projektAnlegen")
        tap("m10.cancel")
        expect("screen.m10.leerzustand")
        XCTAssertFalse(element("example.banner").exists)

        tap("empty.example")
        expect("example.banner")
        app.buttons["nav.avatar"].tap()
        let row = element("ph.Profil.row.2.2")
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        for _ in 0..<4 where !app.frame.contains(row.frame) { app.swipeUpAndSettle(row) }
        tap("ph.Profil.row.2.2")
        expect("screen.login")
        launch(["-BaupilotNoProject", "-BaupilotScreen", "Home"])
        expect("screen.m10.leerzustand")
    }

    // MARK: UX3-2

    /// One trade with fixed defects: „Bericht“ opens its PDF directly.
    func testTheReportOfOneTradeOpensDirectly() {
        launch(["-BaupilotScreen", "AbnMaengel"])
        tap("ph.AbnMaengel.resolve.defect-shell-crack")
        tap("defect.resolve.confirm")
        expectProbeLine("resolve defect-shell-crack")
        scrollAndTap("ph.AbnMaengel.resolved")
        expect("screen.m10.behobeneMaengel")
        XCTAssertEqual(element("resolved.report").label, "Bericht Behobene Mängel als PDF")
        tap("resolved.report")
        expect("pdf.page")
        expect("pdf.share")
    }

    /// Two trades with fixed defects: „Bericht für welches Gewerk?“ lists them in phase order; a trade opens its PDF.
    func testTwoTradesAskWhichReport() {
        launch(["-BaupilotScreen", "AbnMaengel"])
        for id in ["defect-roof-verge", "defect-shell-crack"] {
            tap("ph.AbnMaengel.resolve.\(id)")
            tap("defect.resolve.confirm")
            expectProbeLine("resolve \(id)")
        }
        scrollAndTap("ph.AbnMaengel.resolved")
        tap("resolved.report")
        XCTAssertTrue(app.staticTexts["Bericht für welches Gewerk?"].waitForExistence(timeout: 10))
        let rohbau = app.buttons["Rohbau"], dach = app.buttons["Dachdecker"]
        // „Abbrechen“ (role cancel) is not reported to XCUITest in the iPhone action sheet.
        XCTAssertTrue(rohbau.exists && dach.exists, app.buttons.allElementsBoundByIndex.map(\.label).joined(separator: "|"))
        XCTAssertLessThan(rohbau.frame.minY, dach.frame.minY, "phase order")
        dach.tap()
        expect("pdf.page")
    }

    /// Without fixed defects of the trade the Gewerk-Menü has no report row, and 44 shows no „Bericht“.
    func testWithoutFixedDefectsThereIsNoReport() {
        launch(["-BaupilotScreen", "Gewerk"])
        tap("ph.Gewerk.more")
        expect("screen.m10.gewerkMenue")
        XCTAssertFalse(element("trade.menu.report").exists)
        launch(["-BaupilotScreen", "AbnMaengel"])
        scrollAndTap("ph.AbnMaengel.resolved")
        expect("screen.m10.behobeneMaengel")
        XCTAssertFalse(element("resolved.report").exists)
    }

    // MARK: UX3-5 / UX3-11 (created project)

    /// „Heizplan hinzufügen“ imports a plan of Estrich and links it; the row opens it.
    func testTheHeatingPlanIsAddedLinkedAndOpened() {
        launch(["-BaupilotOwnProject", "-BaupilotScreen", "AbnGewerke"])
        scrollAndTap("inspections.trade.screed")
        tap("project.inspection.heating")
        expect("screen.inspection.screed.heating.step.1")
        tap("step.document.add")
        expectProbeLine("stepdoc dc_[A-Za-z0-9_-]+ plan screed/element/heating/step/1")
        expect("step.document.open")
        XCTAssertFalse(element("step.document.add").exists)
        XCTAssertEqual(element("step.document.open").label, "Heizplan, Dokument öffnen")
        tap("step.document.open")
        expect("pdf.page")
    }

    /// A step photo opens „Foto ansehen“ with its counter, title and kind; „Fertig“ closes it.
    func testAStepPhotoOpensTheViewer() {
        launch(["-BaupilotOwnProject", "-BaupilotScreen", "AbnGewerke"])
        tap("inspections.trade.earthworks")
        tap("project.inspection.pit")
        expect("screen.inspection.earthworks.pit.step.1")
        tap("step.photo.add")
        tap("step.photo.0")
        expect("photo.viewer")
        XCTAssertTrue(app.staticTexts["Foto 1 von 1"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Foto zum Prüfschritt · Erdarbeiten"].exists)
        let image = element("photo.viewer.image")
        XCTAssertTrue(image.label.hasPrefix("Foto 1 von 1: "), image.label)
        tap("photo.viewer.close")
        expectGone("photo.viewer")
        expect("screen.inspection.earthworks.pit.step.1")
    }

    /// Two defect photos: the viewer opens on the tapped one; VoiceOver's adjustment pages (counter and label).
    func testDefectPhotosPageInTheViewer() {
        launch(["-BaupilotOwnProject", "-BaupilotScreen", "AbnGewerke"])
        tap("inspections.trade.earthworks")
        tap("project.inspection.pit")
        tap("step.defect")
        expect("screen.defect.new")
        tap("defect.photo.add")
        XCTAssertTrue(app.staticTexts["Fotos (1)"].waitForExistence(timeout: 10))
        tap("defect.photo.add")
        XCTAssertTrue(app.staticTexts["Fotos (2)"].waitForExistence(timeout: 10))
        tap("defect.photo.1")
        expect("photo.viewer")
        XCTAssertTrue(app.staticTexts["Foto 2 von 2"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Foto vom Mangel · Erdarbeiten"].exists)
        let image = element("photo.viewer.image")
        image.swipeRight()
        XCTAssertTrue(app.staticTexts["Foto 1 von 2"].waitForExistence(timeout: 10))
        tap("photo.viewer.close")
        expectGone("photo.viewer")
        expect("screen.defect.new")
    }
}
