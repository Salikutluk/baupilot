import XCTest
@testable import Baupilot

/// docs/mehrsprachigkeit.md (step 2): display translation of German texts outside the String Catalog.
@MainActor
final class ContentTextTests: XCTestCase {
    func testWithoutAFileEveryTextStaysAsItIs() {
        let text = ContentText(data: nil)
        XCTAssertFalse(text.isActive)
        XCTAssertEqual(text.display("Bad OG"), "Bad OG")
    }

    func testExactTextsTemplatesAndComposedRows() {
        let json = """
        {"exact": {"Bad OG": "Bathroom upstairs", "Dusche": "Shower", "Tage": "days"},
         "templates": [["{1} von {2} geprüft", "{1} of {2} checked"], ["{1} {2} überfällig", "{1} {2} overdue"],
                       ["Frist {1}", "Deadline {1}"]]}
        """
        let text = ContentText(data: Data(json.utf8))
        XCTAssertEqual(text.display("Bad OG"), "Bathroom upstairs")
        XCTAssertEqual(text.display("3 von 6 geprüft"), "3 of 6 checked")
        XCTAssertEqual(text.display("2 Tage überfällig"), "2 days overdue")
        XCTAssertEqual(text.display("Bad OG · Dusche"), "Bathroom upstairs · Shower")
        XCTAssertEqual(text.display("Dusche · Frist 15.01."), "Shower · Deadline 15.01.")
        XCTAssertEqual(text.display("Max Mustermann"), "Max Mustermann")
    }

    func testTheGeneratedEnglishFileTranslatesFixtureAndComposedTexts() throws {
        let url = ReferenceSnapshot.repoRootURL.appendingPathComponent("fixtures/content-en.json")
        let text = ContentText(data: try Data(contentsOf: url))
        XCTAssertEqual(text.display("Bad OG · Dusche"), "Bathroom upstairs · Shower")
        XCTAssertEqual(text.display("3 von 6 geprüft"), "3 of 6 checked")
        XCTAssertEqual(text.display("3 Tage überfällig"), "3 days overdue")
        XCTAssertEqual(text.display("Estrich"), "Screed")
        XCTAssertEqual(text.display("9 Prüfschritte · abgenommen 14.04."), "9 check steps · accepted 14.04.")
        XCTAssertEqual(text.display("KW 15"), "CW 15")
        XCTAssertEqual(text.display("Defect overdue: Riss in Kellerwand Nord"), "Defect overdue: Crack in north basement wall")
        XCTAssertEqual(text.display("No quote yet: Tiling, Außenanlagen …"), "No quote yet: Tiling, Landscaping …")
        XCTAssertEqual(text.display("Mär – Apr 2026"), "Mar – Apr 2026")
        XCTAssertEqual(text.display("Eigenkapital 250.000 € · Darlehen 442.000 €"), "Equity 250.000 € · Loans 442.000 €")
    }

    func testTheAppRunsInGermanInTests() {
        XCTAssertFalse(ContentText.shared.isActive)
    }
}
