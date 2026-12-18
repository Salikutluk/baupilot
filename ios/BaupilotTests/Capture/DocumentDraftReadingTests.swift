import XCTest
@testable import Baupilot

/// docs/angebot-auslesen.md AA-6: „Zuordnen“ shows „PDF wird gelesen …“ until the read returns, then the filled form.
final class DocumentDraftReadingTests: XCTestCase {
    private func readingDraft() -> DocumentDraft {
        DocumentDraft(id: "dc_1", details: DocumentDetails(kind: "offer", tradeId: nil), reading: true)
    }

    func testFoundFirmAndPriceFillTheForm() {
        var draft = readingDraft()
        draft.finishReading(with: DocumentSuggestion(firm: "Muster GmbH", amount: Decimal(string: "9793.70")))
        XCTAssertFalse(draft.reading)
        XCTAssertTrue(draft.readFromDocument)
        XCTAssertEqual(draft.details.firm, "Muster GmbH")
        XCTAssertEqual(draft.details.amount, "9.793,70 €")
    }

    func testNothingFoundShowsTheEmptyFormWithoutTheNote() {
        for suggestion in [nil, DocumentSuggestion()] {
            var draft = readingDraft()
            draft.finishReading(with: suggestion)
            XCTAssertFalse(draft.reading)
            XCTAssertFalse(draft.readFromDocument)
            XCTAssertEqual(draft.details.firm, "")
        }
    }
}
