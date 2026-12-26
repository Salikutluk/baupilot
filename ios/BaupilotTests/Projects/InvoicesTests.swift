import XCTest
@testable import Baupilot

/// docs/rechnungen.md: the check of screen 70, the split of 71 and what the demo's Finanzierung shows.
final class InvoicesTests: XCTestCase {
    private let trade = TradeCost.paymentsSample

    func testTheSampleChecksAgainstNachAbnahme() {
        XCTAssertEqual(InvoiceModel.chips(trade: trade, documentId: "doc").map(\.label),
                       ["Nach Abnahme · 11.040 €", "Schlussrechnung", "Neuer Abschlag"])
        XCTAssertEqual(InvoiceModel.preselect(trade: trade, documentId: "doc", invoiceCents: 1_840_000, final: false), .payment("pay-windows-3"))
        XCTAssertEqual(InvoiceModel.preselect(trade: trade, documentId: "doc", invoiceCents: 1_840_000, final: true), .final)
        let checks = InvoiceModel.checks(trade: trade, target: .payment("pay-windows-3"), invoiceCents: 1_840_000, readFirm: "Fensterbau Weber GmbH")
        XCTAssertEqual(checks.map(\.ok), [true, false, false])
        XCTAssertEqual(checks.map(\.text), [
            "Firma wie im Auftrag",
            "7.360 € mehr als vereinbart (30 % = 11.040 €)",
            "Abgerechnet mit dieser Rechnung: 44.160 € von 36.800 € Auftrag (120 %)",
        ])
        // Within 1 € it is as agreed.
        XCTAssertTrue(InvoiceModel.checks(trade: trade, target: .payment("pay-windows-3"), invoiceCents: 1_104_050, readFirm: nil)[0].ok)
    }

    func testTheSchlussrechnungPaysTheRest() {
        XCTAssertEqual(InvoiceModel.payCents(trade: trade, target: .final, invoiceCents: 3_795_000), 3_795_000 - 2_576_000)
        XCTAssertEqual(InvoiceModel.payCents(trade: trade, target: .payment("pay-windows-3"), invoiceCents: 1_840_000), 1_840_000)
    }

    func testOwnMoneyFirstThenTheLoanAndTheSaving() async throws {
        var summary = CostModel.summary(try await MockRepository.bundled().costInputs())
        summary.today = "2026-12-23"
        XCTAssertEqual(summary.interestSavedCents, 25_392)
        let rows = InvoiceModel.splitSources(summary: summary, cents: 1_840_000, payment: nil)
        XCTAssertEqual(rows.map(\.source.id), ["fund-own", "fund-sparkasse", "fund-kfw"])
        XCTAssertEqual(rows.map(\.availableCents), [5_483_965, 37_264_000, 6_200_000])
        XCTAssertEqual(rows.map(\.prefillCents), [1_840_000, 0, 0])
        let saving = InvoiceModel.savingText([(rows[0].source, 920_000), (rows[1].source, 920_000), (rows[2].source, 0)])
        XCTAssertEqual(saving, "9.200 € aus Eigenkapital statt Darlehen: spart ca. 317 € Zinsen im Jahr (Sparkasse Baudarlehen, 3,45 %).")
        XCTAssertEqual(InvoiceModel.splitSummary(trade.payments[1].splits, sources: summary.sources), "Eigenkapital 7.360 € · Sparkasse 7.360 €")
        XCTAssertEqual(InvoiceModel.splitSummary(nil, sources: summary.sources), "Nicht aufgeteilt")
        XCTAssertEqual(InvoiceModel.splitGroups(trade.payments[1].splits, sources: summary.sources), "Eigenkapital + Darlehen")
    }

    func testTheReaderFindsNumberDateAndSchlussrechnung() {
        let read = OfferTextReader.invoice(["Fensterbau Weber GmbH", "Schlussrechnung", "Rechnungsnummer: RE-2026-118", "Rechnungsdatum 21.12.2026"])
        XCTAssertEqual(read.number, "RE-2026-118")
        XCTAssertEqual(read.date, "2026-12-21")
        XCTAssertTrue(read.final)
        XCTAssertFalse(OfferTextReader.invoice(["2. Abschlagsrechnung", "Rechnung Nr. 4711 vom 08.12.2026"]).final)
    }
}
