import XCTest
@testable import Baupilot

/// docs/angebot-auslesen.md: firm and gross price from an offer's text.
final class OfferTextReaderTests: XCTestCase {
    private let windows = """
    Toha Fenster & Türen GmbH · Industriestr. 4 · 50667 Köln
    Familie Muster
    Musterweg 12
    12345 Musterstadt
    Angebot Nr. 2026-114
    Datum: 12.12.2026
    Pos. Menge Beschreibung Einzelpreis Gesamt
    1 8 Stk Kunststofffenster 3-fach 850,00 € 6.800,00 €
    2 1 Stk Haustür 1.430,00 € 1.430,00 €
    Nettobetrag 8.230,00 €
    zzgl. 19 % MwSt. 1.563,70 €
    Gesamtbetrag brutto 9.793,70 €
    Toha Fenster & Türen GmbH · Geschäftsführer: A. Toha · Amtsgericht Köln HRB 12345
    IBAN DE12 3456 7890 1234 5678 90
    """

    func testReadsFirmAndGrossTotal() {
        let result = OfferTextReader.suggestion(from: windows)
        XCTAssertEqual(result.firm, "Toha Fenster & Türen GmbH")
        XCTAssertEqual(result.amount, Decimal(string: "9793.70"))
    }

    func testOwnerLineNamesTheFirmAboveIt() {
        let text = """
        Malerbetrieb Schulz
        Inh. Peter Schulz
        Lindenallee 3, 10115 Berlin
        Summe netto 4.200,00
        19% USt 798,00
        Summe 4.998,00
        """
        let result = OfferTextReader.suggestion(from: text)
        XCTAssertEqual(result.firm, "Malerbetrieb Schulz")
        XCTAssertEqual(result.amount, Decimal(4998))
    }

    func testAmountOnTheLineAfterItsLabel() {
        let result = OfferTextReader.suggestion(from: "Elektro Meier e.K. | Bahnhofstr. 1 | 80331 München\nAngebotssumme\n12.450,50 EUR")
        XCTAssertEqual(result.firm, "Elektro Meier e.K.")
        XCTAssertEqual(result.amount, Decimal(string: "12450.50"))
    }

    func testSenderLineWithoutLegalForm() {
        let result = OfferTextReader.suggestion(from: "Dachdeckerei Krause · Am Hang 2 · 34117 Kassel\nPreis 7.900,- €")
        XCTAssertEqual(result.firm, "Dachdeckerei Krause")
        XCTAssertEqual(result.amount, Decimal(7900))
    }

    func testNothingFoundStaysEmpty() {
        let result = OfferTextReader.suggestion(from: "Grundriss EG\nMaßstab 1:100")
        XCTAssertTrue(result.isEmpty)
    }

    func testFillsOnlyEmptyFields() {
        let suggestion = DocumentSuggestion(firm: "Toha GmbH", amount: Decimal(string: "9793.70"))
        let filled = suggestion.filling(DocumentDetails(kind: "offer", tradeId: nil))
        XCTAssertEqual(filled.firm, "Toha GmbH")
        XCTAssertEqual(filled.amount, "9.793,70 €")
        XCTAssertNotNil(Money.parse(filled.amount))
        let kept = suggestion.filling(DocumentDetails(kind: "offer", tradeId: nil, firm: "Eigene", amount: "1.000"))
        XCTAssertEqual(kept.firm, "Eigene")
        XCTAssertEqual(kept.amount, "1.000")
    }

    func testRowsJoinColumnsOfOneLine() {
        let lines = [
            TextLine(text: "9.793,70 €", top: 100, bottom: 112, left: 400),
            TextLine(text: "Gesamtbetrag brutto", top: 101, bottom: 113, left: 50),
            TextLine(text: "Toha GmbH", top: 10, bottom: 22, left: 50),
        ]
        XCTAssertEqual(TextLine.rows(lines), "Toha GmbH\nGesamtbetrag brutto  9.793,70 €")
    }
}
