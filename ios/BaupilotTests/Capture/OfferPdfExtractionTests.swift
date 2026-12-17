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
}
