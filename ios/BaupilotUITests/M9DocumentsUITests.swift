import XCTest

/// M9 W9–W11 through the DEBUG probe (the real `RootActions` on the seeded store); one probe line per call.
/// With `NoAppActions` the same controls stay without action (`PlaceholderUITests`). Helpers copied per class.
@MainActor
final class M9DocumentsUITests: XCTestCase {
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

    // MARK: Tests

    /// W9: an imported PDF opens in the PDF viewer, and „Teilen“ hands its file to the share sheet.
    func testW9AnImportedPdfOpensInTheViewerAndShares() {
        launchProbe(screen: "Dokumente")
        tap("ph.Dokumente.add")
        expectProbeLine("import dc_[A-Za-z0-9_-]+ ")
        // The form that files the document follows the import; saving it unchanged keeps the kind.
        tap("document.details.save")
        let row = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'documents.row.dc_'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "imported row")
        for _ in 0..<6 where !row.isHittable { app.swipeUpAndSettle(row) }
        XCTAssertTrue(element("documents.filter.plan").firstMatch.label.hasSuffix(" 13"), "the chip counts the import")
        row.tap()
        XCTAssertTrue(element("pdf.page").waitForExistence(timeout: 10), "PDF page")
        tap("pdf.share")
        expectProbeLine("share dc_[A-Za-z0-9_-]+\\.pdf")
    }

    /// W9: the drawn fixture document has no file; „Teilen“ only hints.
    func testW9AFixtureDocumentWithoutFileOnlyHints() {
        launchProbe(screen: "DokViewer")
        tap("ph.DokViewer.share")
        expectAlert("Zu diesem Dokument gibt es keine PDF-Datei.")
        expectProbeLine("share none")
    }

    /// W10: „PDF“ on Erdarbeiten; the fixture trade was never signed in the app, so there is no protocol yet.
    func testW10ErdWithoutASignedProtocolHints() {
        launchProbe(screen: "Erd")
        tap("ph.Erd.pdf")
        expectAlert("Für dieses Gewerk liegt noch kein unterschriebenes Protokoll vor.")
        expectProbeLine("protocol earthworks none")
    }

    /// W10: „PDF“ on Zimmerer asks for the signed protocol (the cache finding a signed one: `CaptureRepositoryTests.testPdfCacheFindsTheProtocolOfTheTrade`).
    func testW10ZimmererAsksForTheSignedProtocol() {
        launchProbe(screen: "Zimmerer")
        tap("ph.Zimmerer.pdf")
        expectAlert("Für dieses Gewerk liegt noch kein unterschriebenes Protokoll vor.")
        expectProbeLine("protocol carpentry none")
    }

    /// W11: the fact rows „Gewerk“ and „Typ“ change the document through a system choice.
    func testW11FactRowsChangeTradeAndKind() {
        launchProbe(screen: "DokViewer")
        tap("ph.DokViewer.fact.1")
        let contract = app.buttons["Verträge"]
        XCTAssertTrue(contract.waitForExistence(timeout: 10), "kind choice")
        contract.tap()
        expectProbeLine("change doc-offer-wagner - contract")
        tap("ph.DokViewer.fact.0")
        let tiles = app.buttons["Fliesen"]
        XCTAssertTrue(tiles.waitForExistence(timeout: 10), "trade choice")
        tiles.tap()
        expectProbeLine("change doc-offer-wagner tiles -")
    }
}
