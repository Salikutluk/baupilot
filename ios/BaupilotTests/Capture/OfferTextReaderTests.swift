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

    /// A real order confirmation's shape: letterhead only in the page image (read by text recognition, „|“ read as
    /// „I“), item prices on the first pages, the gross total on the second-to-last page.
    func testLetterheadByRecognitionAndTotalOnALaterPage() {
        let first = """
        Eheleute
        Anna & Ben Beispiel
        Auftrag : AB25010311 vom 14.01.2025
        Ihre Objekt-Grundausstattung Kunststoff
        Glas: Isolierglas, 3-fach, 4/18/4/18/4 Ug: 0,5
        ToHa Vertrieb & Montage
        ToHa Vertrieb & Montage I Am Rosenhag 6 I 68794 Oberhausen-Rheinhausen
        ToHa Vertrieb & Montage  Bankverbindung  Geschäftsführer
        68794 Oberhausen-Rheinhausen  IBAN: DE04 6707 0010 0508 1385 00
        """
        let items = "Position Bezeichnung Menge E-Preis G-Preis\n1 EG - Wohnen 1 Stk. 5.984,16 5.984,16"
        let totals = """
        Summe der Positionen 31.058,04
        Sonderrabatt -1.058,04
        Summe Netto 30.000,00
        Mehrwertsteuer 19,00 % 5.700,00
        Summe Brutto 35.700,00
        """
        let text = [first, items, totals, "Zahlungsbedingung: Zahlbar ohne Abzug"]
            .joined(separator: String(OfferTextReader.pageBreak))
        let result = OfferTextReader.suggestion(from: text)
        XCTAssertEqual(result.firm, "ToHa Vertrieb & Montage")
        XCTAssertEqual(result.amount, Decimal(35700))
    }

    /// „Mehrwertsteuer 19,00 %“: a rate, not an amount.
    func testPercentIsNoAmount() {
        XCTAssertEqual(OfferTextReader.amounts("Mehrwertsteuer  19,00 %  5.700,00"), [570_000])
    }

    /// Text recognition read the second „|“ of the sender line as „1“.
    func testSenderLineWithTwoParts() {
        let result = OfferTextReader.suggestion(from: "ToHa Vertrieb & Montage | Am Rosenhag 6 1 68794 Oberhausen-Rheinhausen")
        XCTAssertEqual(result.firm, "ToHa Vertrieb & Montage")
    }

    /// Text recognition glued the „|“ to the street: „IAm Rosenhag“.
    func testSeparatorGluedToTheStreet() {
        let result = OfferTextReader.suggestion(from: "Muster Bau & Montage IAm Weiher 6 I 12345 Musterstadt")
        XCTAssertEqual(result.firm, "Muster Bau & Montage")
    }

    // Shapes of real offers (made-up names): docs/angebot-auslesen.md AA-4.

    func testHeadingFirmIsCutAfterTheLegalForm() {
        let result = OfferTextReader.suggestion(from: "Heizung Muster GmbH Sanitär-Heizung-Gas, Ahornring\n58, 76726 Musterheim\nZwischensumme (netto) 64.710,56\nUmsatzsteuer 19 % 12.295,01\nGesamtbetrag 77.005,57")
        XCTAssertEqual(result.firm, "Heizung Muster GmbH")
        XCTAssertEqual(result.amount, Decimal(string: "77005.57"))
    }

    func testLabelsAsTableHeader() {
        let result = OfferTextReader.suggestion(from: "Beschlag Muster GmbH\nMarie-Curie-Straße 14 · 64653 Musterstadt\n34 Montage 14,000 STK 200,00 1 2.800,00\nSumme  Summe Summe  Nettobetrag  MwSt. RECHNUNGSBETRAG\nWarenwert  Versand Lf-Bezug  19,00 %  EUR\n9.202,48  69,95  15,00  9.287,43  1.764,61  11.052,04")
        XCTAssertEqual(result.firm, "Beschlag Muster GmbH")
        XCTAssertEqual(result.amount, Decimal(string: "11052.04"))
    }

    func testLetterSpacedScanWithoutSeparators() {
        let result = OfferTextReader.suggestion(from: "Estrich Muster  Am Bach 36\nDB Estrich Muster.Robert-Koch-Str. 36.68535 Musterhausen\nAn\nAnna und Ben Beispiel\n2  KG  1x Zementheizestrich  31,50  65,88  2.075,22\nN e t t o  7.818,28\nM w s t 1 9 %  1.485,47\nG e s a m t b e t r a g  9.303,75")
        XCTAssertEqual(result.firm, "DB Estrich Muster")
        XCTAssertEqual(result.amount, Decimal(string: "9303.75"))
    }

    /// „Aufbau KG 150 mm“ is the basement floor, not a firm.
    func testFloorIsNoLegalForm() {
        let text = "Muster Estrichbau•Am Bach 3• 12345 Musterort\nAufbau DG,OG und EG  150 mm mit Belag\nAufbau KG  150 mm mit Belag\nGesamtbetrag  9.303,75"
        XCTAssertEqual(OfferTextReader.suggestion(from: text).firm, "Muster Estrichbau")
    }

    /// Text recognition misread the letterhead's „GmbH“; a sentence naming the firm must not win.
    func testSentenceAboutTheFirmIsNoName() {
        let text = "Beschlag Muster Gmbt\nQualitätsprodukte der Beschlag Muster GmbH und unsere Kompetenz in Sachen Bauelemente\nBeschlag Muster GmbH Marie-Curie-Straße 14- D-64653 Musterstadt"
        XCTAssertEqual(OfferTextReader.suggestion(from: text).firm, "Beschlag Muster GmbH")
    }

    /// A configurator offer (AA-5): „€29 265,14“, and a „Gesamtsumme“ of discounts above the „Brutto“ line.
    func testExplicitBruttoWinsAndSpacedThousands() {
        let result = OfferTextReader.suggestion(from: "Fenster Muster GmbH\nKleine Ziegelstr. 8, D-72793 Musterstadt\n5 Stck. €1 339,00\nPositionssumme: €28 510,00\ndie Gesamtsumme der zusätzlichen €14 969,19\nAngebotsnettowert: €47 293,38\nAngebotspreis Netto €24 592,56\nMwSt.: 19,0% €4 672,59\nAngebotspreis Brutto: €29 265,14")
        XCTAssertEqual(result.firm, "Fenster Muster GmbH")
        XCTAssertEqual(result.amount, Decimal(string: "29265.14"))
        XCTAssertEqual(OfferTextReader.amounts("4 498,00"), [49800])
    }

    /// Text recognition put the logo word beside the firm on one row.
    func testLogoCellBesideTheFirm() {
        XCTAssertEqual(OfferTextReader.suggestion(from: "MUSTA  MUSTA Fenster Support GmbH\nKleine Str. 8, D-12345 Musterstadt").firm, "MUSTA Fenster Support GmbH")
    }
}
