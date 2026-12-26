import Foundation

// docs/rechnungen.md: the pure rules of screen 70 „Rechnung prüfen“ and 71 „Bezahlt aus“ (Android `InvoiceModel`).

/// What an invoice is assigned to on screen 70 („Gehört zu“).
enum InvoiceTarget: Equatable, Sendable {
    case payment(String)
    case final
    case new
}

/// One line of the card „Prüfung“: a tick (fits) or a warning sign (differs).
struct InvoiceCheck: Equatable, Sendable {
    let ok: Bool
    let text: String
}

/// One Geldquelle on screen 71: how much it still has before this payment and the prefilled part.
struct SplitSource: Equatable, Sendable {
    let source: FundingRecord
    let availableCents: Int64
    var prefillCents: Int64 = 0
}

enum InvoiceModel {
    /// ±1 € counts as rounding (docs/rechnungen.md).
    static let toleranceCents: Int64 = 100

    /// The chips of „Gehört zu“: the trade's open installments (and the one this invoice is assigned to), then
    /// „Schlussrechnung“ and „Neuer Abschlag“. Without an award only „Neuer Abschlag“.
    static func chips(trade: TradeCost?, documentId: String) -> [(target: InvoiceTarget, label: String)] {
        guard let trade, let award = trade.awardCents else { return [(.new, CostCopy.invoiceNew)] }
        let payments = trade.payments.filter { !$0.paid || $0.documentId == documentId }
        return payments.map { (.payment($0.id), CostCopy.invoiceChip($0.title, CostModel.sum($0.cents(award)))) }
            + [(.final, CostCopy.invoiceFinal), (.new, CostCopy.invoiceNew)]
    }

    /// The preselected chip: Schlussrechnung when the PDF says so, else the installment already holding this invoice,
    /// else the open one with the nearest amount, else „Neuer Abschlag“.
    static func preselect(trade: TradeCost?, documentId: String, invoiceCents: Int64?, final: Bool) -> InvoiceTarget {
        guard let trade, let award = trade.awardCents else { return .new }
        if final { return .final }
        if let linked = trade.payments.first(where: { $0.documentId == documentId }) { return .payment(linked.id) }
        let open = trade.payments.filter { !$0.paid }
        guard let invoiceCents, !open.isEmpty else { return open.first.map { .payment($0.id) } ?? .new }
        let nearest = open.min { abs($0.cents(award) - invoiceCents) < abs($1.cents(award) - invoiceCents) }
        return nearest.map { .payment($0.id) } ?? .new
    }

    /// The rows of „Prüfung“ (docs/rechnungen.md, Rechenregeln). `readFirm` only right after the import (RE-D10).
    static func checks(trade: TradeCost?, target: InvoiceTarget, invoiceCents: Int64, readFirm: String?) -> [InvoiceCheck] {
        guard let trade, let award = trade.awardCents else { return [InvoiceCheck(ok: false, text: CostCopy.invoiceNoAward)] }
        var rows: [InvoiceCheck] = []
        if let readFirm, let firm = trade.offerFirm {
            let a = normalized(readFirm), b = normalized(firm)
            rows.append(a.contains(b) || b.contains(a)
                ? InvoiceCheck(ok: true, text: CostCopy.invoiceFirmOk)
                : InvoiceCheck(ok: false, text: CostCopy.invoiceFirmOff(readFirm, firm)))
        }
        switch target {
        case let .payment(id):
            if let payment = trade.payments.first(where: { $0.id == id }) {
                let expected = payment.cents(award)
                let agreed = payment.percentBp.map { "\(CostModel.percent($0)) = \(CostModel.sum(expected))" } ?? CostModel.sum(expected)
                let delta = invoiceCents - expected
                rows.append(abs(delta) <= toleranceCents
                    ? InvoiceCheck(ok: true, text: CostCopy.invoiceAsAgreed(agreed))
                    : InvoiceCheck(ok: false, text: CostCopy.invoiceOff(CostModel.sum(abs(delta)), more: delta > 0, agreed: agreed)))
            }
            rows.append(billedRow(trade: trade, award: award, excluding: id, invoiceCents: invoiceCents))
        case .new:
            rows.append(billedRow(trade: trade, award: award, excluding: nil, invoiceCents: invoiceCents))
        case .final:
            let offer = trade.offerCents ?? award
            let delta = invoiceCents - offer
            if abs(delta) <= toleranceCents {
                rows.append(InvoiceCheck(ok: true, text: CostCopy.invoiceFinalAsOffer(CostModel.sum(invoiceCents))))
            } else {
                let percent = offer > 0 ? CostCopy.signedTenths(CostModel.divide(abs(delta) * 1000, offer), negative: delta < 0) : ""
                rows.append(InvoiceCheck(
                    ok: delta < 0, text: CostCopy.invoiceFinalOff(CostModel.sum(invoiceCents), CostModel.sum(abs(delta)), more: delta > 0, percent: percent)))
            }
            let paid = trade.payments.filter(\.paid)
            let paidCents = paid.reduce(0) { $0 + $1.paidCents(award) }
            rows.append(InvoiceCheck(
                ok: true, text: CostCopy.invoiceFinalRest(paid.count, CostModel.sum(paidCents), CostModel.sum(max(0, invoiceCents - paidCents)))))
        }
        return rows
    }

    /// „Abgerechnet mit dieser Rechnung: 44.160 € von 36.800 € Auftrag (120 %)“, a warning above 100 %.
    private static func billedRow(trade: TradeCost, award: Int64, excluding id: String?, invoiceCents: Int64) -> InvoiceCheck {
        let billed = trade.payments.filter { $0.paid && $0.id != id }.reduce(0) { $0 + $1.paidCents(award) } + invoiceCents
        let percent = award > 0 ? CostModel.divide(billed * 100, award) : 0
        return InvoiceCheck(ok: billed <= award + toleranceCents, text: CostCopy.invoiceBilled(CostModel.sum(billed), CostModel.sum(award), percent))
    }

    /// The amount 71 distributes: the rest after the paid installments for a Schlussrechnung, else the invoice.
    static func payCents(trade: TradeCost?, target: InvoiceTarget, invoiceCents: Int64) -> Int64 {
        guard target == .final, let trade, let award = trade.awardCents else { return invoiceCents }
        return max(0, invoiceCents - trade.payments.filter(\.paid).reduce(0) { $0 + $1.paidCents(award) })
    }

    private static func normalized(_ text: String) -> String {
        text.lowercased().filter { $0.isLetter || $0.isNumber }
    }

    // MARK: - Bezahlt aus (screen 71)

    /// The committed sources with what each still has before `payment` (its own parts added back) and the prefill:
    /// the saved split, else own money first (Eigenkapital, then the other non-loans), the rest on the loan with the
    /// largest drawable rest (RE-D4).
    static func splitSources(summary: CostSummary, cents: Int64, payment: PaymentRecord?) -> [SplitSource] {
        let own = Dictionary((payment?.splits ?? []).map { ($0.fundingId, $0.cents) }, uniquingKeysWith: +)
        var rows = summary.sources.filter(\.committed).map { source in
            SplitSource(
                source: source,
                availableCents: (source.isLoan ? summary.notDrawnCents(of: source) : summary.ownLeftCents(of: source)) + (own[source.id] ?? 0))
        }
        if let splits = payment?.splits, !splits.isEmpty {
            for index in rows.indices { rows[index].prefillCents = own[rows[index].source.id] ?? 0 }
            return rows
        }
        var rest = cents
        let order = rows.indices.filter { !rows[$0].source.isLoan }
            .sorted { (rows[$0].source.kind == FundingKind.own.rawValue ? 0 : 1, $0) < (rows[$1].source.kind == FundingKind.own.rawValue ? 0 : 1, $1) }
        for index in order where rest > 0 {
            let take = min(rest, max(0, rows[index].availableCents))
            rows[index].prefillCents = take
            rest -= take
        }
        if rest > 0, let loan = rows.indices.filter({ rows[$0].source.isLoan }).max(by: { rows[$0].availableCents < rows[$1].availableCents }) {
            rows[loan].prefillCents += rest
        }
        return rows
    }

    /// The green card of 71: own money beside a loan with a rate („… spart ca. 317 € Zinsen im Jahr (Sparkasse
    /// Baudarlehen, 3,45 %).“); `nil` otherwise.
    static func savingText(_ parts: [(FundingRecord, Int64)]) -> String? {
        let used = parts.filter { $0.1 > 0 }
        let own = used.filter { !$0.0.isLoan }.reduce(0) { $0 + $1.1 }
        guard own > 0, let loan = used.filter({ $0.0.isLoan && ($0.0.interestBp ?? 0) > 0 }).max(by: { ($0.0.interestBp ?? 0) < ($1.0.interestBp ?? 0) })?.0,
              let rate = loan.interestBp else { return nil }
        return CostCopy.saving(CostModel.sum(own), CostModel.sum(CostModel.divide(own * rate, 10_000)), loan.title, CostModel.percent(rate))
    }

    /// „Eigenkapital 7.360 € · Sparkasse 7.360 €“ (first word of each source), or „Nicht aufgeteilt“.
    static func splitSummary(_ splits: [PaymentSplit]?, sources: [FundingRecord]) -> String {
        let parts = (splits ?? []).filter { $0.cents > 0 }.compactMap { split in
            sources.first { $0.id == split.fundingId }.map { "\($0.title.split(separator: " ").first.map(String.init) ?? $0.title) \(CostModel.sum(split.cents))" }
        }
        return parts.isEmpty ? CostCopy.notSplit : parts.joined(separator: " · ")
    }

    /// The groups of a split for screen 61: „Eigenkapital + Darlehen“; `nil` when not split.
    static func splitGroups(_ splits: [PaymentSplit]?, sources: [FundingRecord]) -> String? {
        let kinds = (splits ?? []).filter { $0.cents > 0 }.compactMap { split in sources.first { $0.id == split.fundingId } }
        guard !kinds.isEmpty else { return nil }
        var groups: [String] = []
        if kinds.contains(where: { $0.kind == FundingKind.own.rawValue }) { groups.append(CostCopy.groupOwn) }
        if kinds.contains(where: \.isLoan) { groups.append(CostCopy.groupLoan) }
        if kinds.contains(where: { !$0.isLoan && $0.kind != FundingKind.own.rawValue }) { groups.append(CostCopy.groupOther) }
        return groups.joined(separator: " + ")
    }
}
