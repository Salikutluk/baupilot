import UIKit
import XCTest
@testable import Baupilot

/// docs/angebot-auslesen.md end to end: a drawn offer PDF → DocumentTextExtractor → OfferTextReader.
final class OfferPdfExtractionTests: XCTestCase {
    func testReadsFirmAndPriceFromDrawnPdf() async {
        let page = CGRect(x: 0, y: 0, width: 595, height: 842)
        let data = UIGraphicsPDFRenderer(bounds: page).pdfData { context in
            context.beginPage()
            let font = [NSAttributedString.Key.font: UIFont.systemFont(ofSize: 11)]
            func draw(_ text: String, _ x: CGFloat, _ y: CGFloat) {
                (text as NSString).draw(at: CGPoint(x: x, y: y), withAttributes: font)
            }
            draw("Toha Fenster & Türen GmbH · Industriestr. 4 · 50667 Köln", 50, 50)
            draw("Angebot Nr. 2026-114", 50, 120)
            draw("Nettobetrag 8.230,00 €", 50, 300)
            draw("zzgl. 19 % MwSt. 1.563,70 €", 50, 320)
            draw("Gesamtbetrag brutto", 50, 340)
            draw("9.793,70 €", 450, 340)
        }

        let text = await DocumentTextExtractor.text(of: data)
        let result = OfferTextReader.suggestion(from: text)

        XCTAssertEqual(result.firm, "Toha Fenster & Türen GmbH", text)
        XCTAssertEqual(result.amount, Decimal(string: "9793.70"), text)
    }

    /// Letterhead only as an image, totals in a label column and an amount column, then a page of terms.
    func testReadsImageLetterheadAndColumnTotalsBeforeTheTermsPage() async {
        let page = CGRect(x: 0, y: 0, width: 595, height: 842)
        let font = [NSAttributedString.Key.font: UIFont.systemFont(ofSize: 11)]
        let letterhead = UIGraphicsImageRenderer(size: CGSize(width: 495, height: 40)).image { _ in
            UIColor.white.setFill() // lint-hex: allow paper behind the letterhead image of a test PDF, not a UI colour
            UIRectFill(CGRect(x: 0, y: 0, width: 495, height: 40))
            ("ToHa Vertrieb & Montage | Am Rosenhag 6 | 68794 Oberhausen-Rheinhausen" as NSString)
                .draw(at: CGPoint(x: 0, y: 12), withAttributes: font)
        }
        let data = UIGraphicsPDFRenderer(bounds: page).pdfData { context in
            func draw(_ text: String, _ x: CGFloat, _ y: CGFloat) {
                (text as NSString).draw(at: CGPoint(x: x, y: y), withAttributes: font)
            }
            context.beginPage()
            letterhead.draw(in: CGRect(x: 50, y: 40, width: 495, height: 40))
            draw("Eheleute Muster", 50, 120)
            draw("Musterweg 1", 50, 134)
            draw("12345 Musterstadt", 50, 148)
            draw("Sehr geehrte Eheleute Muster, wir bedanken uns für Ihren Auftrag.", 50, 200)
            context.beginPage()
            draw("1 Stk. Hebeschiebe-Element", 50, 100)
            draw("5.984,16", 480, 100)
            for (row, label) in ["Summe der Positionen", "Summe Netto", "Mehrwertsteuer", "Summe Brutto"].enumerated() {
                draw(label, 50, 600 + CGFloat(row) * 14)
            }
            draw("19,00 %", 380, 628)
            for (row, amount) in ["30.000,00", "30.000,00", "5.700,00", "35.700,00"].enumerated() {
                draw(amount, 480, 600 + CGFloat(row) * 14)
            }
            context.beginPage()
            draw("Zahlungsbedingung: Zahlbar ohne Abzug, 80% nach Auftragserteilung", 50, 100)
        }

        let text = await DocumentTextExtractor.text(of: data)
        let result = OfferTextReader.suggestion(from: text)

        XCTAssertEqual(result.firm, "ToHa Vertrieb & Montage", text)
        XCTAssertEqual(result.amount, Decimal(35700), text)
    }
}
