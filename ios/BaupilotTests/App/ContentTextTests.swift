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
    }

    func testTheAppRunsInGermanInTests() {
        XCTAssertFalse(ContentText.shared.isActive)
    }
}
