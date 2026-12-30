import Foundation

/// docs/kosten-endpreis.md: one own expense (`expenses` table); amounts are integer cents, `date` ISO `yyyy-MM-dd`.
struct ExpenseRecord: Codable, Equatable, Sendable {
    let id: String
    let title: String
    let vendor: String?
    let amountCents: Int64
    let date: String
    let tradeId: String?
    /// docs/ux-review-2-scannen.md SC-4: the receipt (`documents` id); `nil` or empty: none.
    var documentId: String? = nil
}

/// docs/kosten-endpreis.md: the project's money (`budget` table, one row per project), integer cents.
struct BudgetRecord: Codable, Equatable, Sendable {
    var ownCents: Int64 = 0
    var loanCents: Int64 = 0
    var otherCents: Int64 = 0

    var totalCents: Int64 { ownCents + loanCents + otherCents }
}

/// docs/abschlagszahlungen.md: one installment of a trade (`payments` table). Either a share of the awarded offer
/// (`percentBp`, 4000 = 40 %) or a fixed `amountCents`; `paidAt` ISO `yyyy-MM-dd` once paid.
struct PaymentRecord: Codable, Equatable, Sendable {
    var id: String
    var tradeId: String
    var title: String
    var percentBp: Int64?
    var amountCents: Int64?
    var paidAt: String?
    /// docs/rechnungen.md: the invoice assigned to this installment (`documents.id`) and its gross amount.
    var documentId: String?
    var invoiceCents: Int64?
    /// docs/rechnungen.md: how the paid amount was split over the Geldquellen (`nil`/empty: not split).
    var splits: [PaymentSplit]?
    /// docs/ux-review-2-felder.md FE-4: the due date, ISO `yyyy-MM-dd` (`nil`: none).
    var dueDate: String?

    /// FE-5: unpaid and due on or before `today` (ISO).
    func isDue(today: String) -> Bool { !paid && (dueDate.map { !$0.isEmpty && $0 <= today } ?? false) }

    var paid: Bool { paidAt != nil }

    /// What was (or will be) paid: the invoice amount when an invoice is assigned, else the planned amount.
    func paidCents(_ awardCents: Int64?) -> Int64 { invoiceCents ?? cents(awardCents) }

    var isSplit: Bool { !(splits ?? []).isEmpty }

    /// The amount in cents: the share of `awardCents` (rounded to the cent) or the fixed amount; 0 without either.
    func cents(_ awardCents: Int64?) -> Int64 {
        if let amountCents { return amountCents }
        guard let percentBp, let awardCents else { return 0 }
        return CostModel.divide(awardCents * percentBp, 10_000)
    }

    /// The share in basis points: `percentBp`, or the fixed amount converted against `awardCents`.
    func shareBp(_ awardCents: Int64?) -> Int64 {
        if let percentBp { return percentBp }
        guard let amountCents, let awardCents, awardCents > 0 else { return 0 }
        return CostModel.divide(amountCents * 10_000, awardCents)
    }
}

/// docs/rechnungen.md: one part of a paid installment, from one Geldquelle (`payments.splits` JSON).
struct PaymentSplit: Codable, Equatable, Sendable {
    var fundingId: String
    var cents: Int64
}

/// docs/finanzierung.md: one Geldquelle of the project (`funding` table), integer cents. `kind` is a `FundingKind` raw
/// value; the loan fields (`interestBp` 345 = 3,45 %, `drawnCents`, `freeUntil` ISO) only for Bankdarlehen and Förderkredit.
struct FundingRecord: Codable, Equatable, Sendable {
    var id: String
    var kind: String
    var title: String
    var amountCents: Int64
    var committed: Bool
    var interestBp: Int64?
    var drawnCents: Int64?
    var freeUntil: String?

    var isLoan: Bool { kind == FundingKind.loan.rawValue || kind == FundingKind.kfw.rawValue }
    /// „Noch nicht abgerufen“ of this source, never below 0.
    var notDrawnCents: Int64 { max(0, amountCents - (drawnCents ?? 0)) }
}

/// docs/finanzierung.md: the kinds of a Geldquelle, their chip labels and title suggestions.
enum FundingKind: String, CaseIterable, Sendable {
    case own, loan, kfw, grant, `private`, other

    var label: String {
        switch self {
        case .own: String(localized: "Eigenkapital")
        case .loan: String(localized: "Bankdarlehen")
        case .kfw: String(localized: "Förderkredit (KfW)")
        case .grant: String(localized: "Zuschuss / Förderung")
        case .private: String(localized: "Familie / Privat")
        case .other: String(localized: "Sonstiges")
        }
    }

    var suggestions: [String] {
        switch self {
        case .own: [String(localized: "Ersparnisse"), String(localized: "Bausparguthaben"), String(localized: "Tagesgeld")]
        case .loan: [String(localized: "Sparkasse Baudarlehen"), String(localized: "Nachfinanzierung"), String(localized: "Bauspardarlehen")]
        case .kfw: [String(localized: "KfW 297"), String(localized: "KfW 300"), String(localized: "KfW 124")]
        case .grant: [String(localized: "BAFA-Zuschuss"), String(localized: "Landesförderung")]
        case .private: [String(localized: "Eltern"), String(localized: "Familiendarlehen")]
        case .other: [String(localized: "Arbeitgeberdarlehen"), String(localized: "Grundstücksverkauf")]
        }
    }

    var isLoan: Bool { self == .loan || self == .kfw }
}

/// The demo project's sync-only cost fields (KO-A1: never part of the record types): the awarded offers
/// (`offers.state`) and the final prices (`trades.finalPriceCents`). The seeder writes them onto the fixture rows.
struct FixtureCosts: Decodable, Sendable {
    struct FinalPrice: Decodable, Sendable {
        let tradeId: String
        let cents: Int64
    }

    /// docs/eigenleistung.md: a trade done by the owners (`trades.selfPerformed`, `materialEstimateCents`).
    struct SelfPerformed: Decodable, Sendable {
        let tradeId: String
        let estimateCents: Int64?
    }

    let awardedOfferIds: [String]
    let finalPrices: [FinalPrice]
    let selfPerformed: [SelfPerformed]?
    /// docs/abschlagszahlungen.md: the demo's installments (`payments` table).
    let payments: [PaymentRecord]?
    /// docs/finanzierung.md: the demo's Geldquellen (`funding` table).
    let funding: [FundingRecord]?
}

/// What the cost overview is computed from. `budget` `nil`: none entered yet.
struct CostInputs: Sendable {
    var trades: [Trade]
    var offers: [Offer]
    var awardedOfferIds: Set<String>
    var finalPrices: [String: Int64]
    var expenses: [ExpenseRecord]
    var budget: BudgetRecord?
    /// docs/eigenleistung.md: the Eigenleistung trades and their material estimate in cents (`nil`: none).
    var selfTrades: [String: Int64?] = [:]
    /// docs/abschlagszahlungen.md: the installments of all trades.
    var payments: [PaymentRecord] = []
    /// docs/finanzierung.md: the Geldquellen; without any, the `budget` row stands in (legacy ids use `projectId`).
    var funding: [FundingRecord] = []
    var projectId = ""
}

/// How a trade counts in the overview (docs/kosten-endpreis.md, Rechenregeln).
enum CostKind: Equatable, Sendable { case paid, open, forecast, missing, selfPerformed }

/// One trade of the overview. `cents` is the final price, the awarded or the cheapest offer, or `nil` (`.missing`).
/// `offerCents`/`offerFirm` is the trade's offer of reference: the awarded one, else the cheapest with a price.
/// Eigenleistung (`.selfPerformed`): `cents` is the larger of `estimateCents` and `materialCents`, offers do not count.
struct TradeCost: Equatable, Sendable {
    let tradeId: String
    let name: String
    let kind: CostKind
    let cents: Int64?
    let offerCents: Int64?
    let offerFirm: String?
    let offerAwarded: Bool
    let pricedOffers: Int
    /// Σ of the trade's own expenses (the material of an Eigenleistung).
    var materialCents: Int64 = 0
    var estimateCents: Int64?
    /// docs/abschlagszahlungen.md: the trade's installments (only awarded, non-self trades), in order.
    var payments: [PaymentRecord] = []

    /// The awarded offer, the base of the installments' shares.
    var awardCents: Int64? { offerAwarded ? offerCents : nil }

    /// Σ of the paid installments (docs/rechnungen.md: the invoice amount where one is assigned).
    var paidInstallmentsCents: Int64 { payments.filter(\.paid).reduce(0) { $0 + $1.paidCents(awardCents) } }

    /// „N % verplant“: Σ shares in basis points.
    var plannedBp: Int64 { payments.reduce(0) { $0 + $1.shareBp(awardCents) } }

    /// What still counts as „Beauftragt, noch offen“: an open trade's award minus its paid installments, never below 0.
    var openRestCents: Int64 { kind == .open ? max(0, (cents ?? 0) - paidInstallmentsCents) : 0 }

    /// Eigenleistung: estimate still to buy, never below 0.
    var materialOpenCents: Int64 { kind == .selfPerformed ? max(0, (estimateCents ?? 0) - materialCents) : 0 }

    /// Final price minus the offer, when both exist.
    var deltaCents: Int64? {
        guard kind == .paid, let cents, let offerCents else { return nil }
        return cents - offerCents
    }
}

/// A paid installment that counts as „Bezahlt“, with its paid amount (docs/rechnungen.md).
struct PaidPayment: Equatable, Sendable {
    let payment: PaymentRecord
    let cents: Int64
}

struct CostSummary: Equatable, Sendable {
    let trades: [TradeCost]
    /// Newest first.
    let expenses: [ExpenseRecord]
    let paidCents: Int64
    let openCents: Int64
    let cheapestCents: Int64
    let budget: BudgetRecord?
    /// Σ (final − offer) over the trades with both.
    let extraCents: Int64
    /// docs/eigenleistung.md „Eigenleistung, Material offen“: Σ max(0, estimate − material).
    var selfOpenCents: Int64 = 0
    /// docs/finanzierung.md: the Geldquellen (the `budget` row's values while there are none).
    var sources: [FundingRecord] = []
    /// ISO day the Bereitstellungszinsen warnings count from (snapshots and tests set it).
    var today = DueLabels.isoDay(Date())
    /// docs/rechnungen.md: the paid installments that count as „Bezahlt“ (open trades, awarded) with their paid amount.
    var paidPayments: [PaidPayment] = []

    /// docs/ux-review-onboarding.md OB-40: the optional trades (not in the forecast) by phase, with their cheapest offer.
    var optional: [OptionalCost] = []

    var forecastCents: Int64 { paidCents + openCents + cheapestCents + selfOpenCents }
    var hasSelf: Bool { trades.contains { $0.kind == .selfPerformed } }
    /// Zugesagt − Prognose; `nil` without any Geldquelle. Negative: „Finanzierungslücke“.
    var bufferCents: Int64? { sources.isEmpty ? nil : committedCents - forecastCents }

    // MARK: docs/finanzierung.md, Rechenregeln

    /// „Zugesagt“: the budget.
    var committedCents: Int64 { sources.filter(\.committed).reduce(0) { $0 + $1.amountCents } }
    /// „Geplant“: never part of the buffer.
    var plannedCents: Int64 { sources.filter { !$0.committed }.reduce(0) { $0 + $1.amountCents } }
    /// „Noch nicht abgerufen“ of the committed loans.
    var notDrawnCents: Int64 { sources.filter { $0.committed && $0.isLoan }.reduce(0) { $0 + notDrawnCents(of: $1) } }
    /// docs/rechnungen.md: Σ split cents per Geldquelle over the paid installments.
    var splitCentsBySource: [String: Int64] {
        paidPayments.flatMap { $0.payment.splits ?? [] }.reduce(into: [:]) { $0[$1.fundingId, default: 0] += $1.cents }
    }
    /// docs/rechnungen.md: ausgezahlt = the hand-entered `drawnCents` + the splits of this loan.
    func drawnCents(of source: FundingRecord) -> Int64 { (source.drawnCents ?? 0) + (splitCentsBySource[source.id] ?? 0) }
    func notDrawnCents(of source: FundingRecord) -> Int64 { max(0, source.amountCents - drawnCents(of: source)) }
    /// „Eigenkapital übrig (geschätzt)“: committed non-loan money minus its split parts minus what is paid without a
    /// split, never below 0 (docs/rechnungen.md).
    var ownLeftCents: Int64 {
        let own = sources.filter { $0.committed && !$0.isLoan }
        let splitPaid = paidPayments.filter { $0.payment.isSplit }.reduce(0) { $0 + $1.cents }
        let ownSplit = own.reduce(0) { $0 + (splitCentsBySource[$1.id] ?? 0) }
        return max(0, own.reduce(0) { $0 + $1.amountCents } - ownSplit - (paidCents - splitPaid))
    }
    /// What is left of one non-loan source (screen 72 „noch … übrig“): its amount minus its split parts, and the
    /// unsplit payments taken from the non-loan sources in list order.
    func ownLeftCents(of source: FundingRecord) -> Int64 {
        let own = sources.filter { $0.committed && !$0.isLoan }
        var unsplit = paidCents - paidPayments.filter { $0.payment.isSplit }.reduce(0) { $0 + $1.cents }
        for item in own {
            let rest = max(0, item.amountCents - (splitCentsBySource[item.id] ?? 0))
            let used = min(rest, max(0, unsplit))
            unsplit -= used
            if item.id == source.id { return rest - used }
        }
        return 0
    }
    /// docs/rechnungen.md „Zinsen gespart (geschätzt)“ per year in cents: own parts × the highest rate of the loans in
    /// the same split; `nil` without such a split.
    var interestSavedCents: Int64? {
        let byId = Dictionary(sources.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let values = paidPayments.compactMap { CostModel.interestSaved($0.payment.splits ?? [], sources: byId) }
        return values.isEmpty ? nil : values.reduce(0, +)
    }
    /// „Mit geplanten Mitteln“: buffer + planned, only with planned money.
    var withPlannedCents: Int64? { plannedCents > 0 ? bufferCents.map { $0 + plannedCents } : nil }
    /// 0 ≤ buffer < 10 % of the forecast.
    var reserveLow: Bool { bufferCents.map { $0 >= 0 && $0 * 10 < forecastCents } ?? false }
    /// The own money is used up and a loan is not drawn yet.
    var loanNext: Bool { !sources.isEmpty && ownLeftCents == 0 && notDrawnCents > 0 }
    /// „Ab/Seit {Datum} Bereitstellungszinsen für {Bezeichnung}“: committed loans with an undrawn rest whose free period
    /// ended or ends within 60 days.
    var interestWarnings: [String] {
        let limit = DueLabels.deadline(daysFrom: today, offset: 60) ?? today
        return sources.compactMap { source in
            guard source.committed, source.isLoan, source.notDrawnCents > 0, let free = source.freeUntil, free <= limit else { return nil }
            return CostCopy.interestWarning(date: CostModel.date(free), title: source.title, past: free < today)
        }
    }
    /// „Eigenkapital 250.000 € · Darlehen 442.000 €“ of the committed sources; groups with 0 € are left out.
    var groups: String {
        let committed = sources.filter(\.committed)
        func total(_ match: (FundingRecord) -> Bool) -> Int64 { committed.filter(match).reduce(0) { $0 + $1.amountCents } }
        return [
            (CostCopy.groupOwn, total { $0.kind == FundingKind.own.rawValue }),
            (CostCopy.groupLoan, total(\.isLoan)),
            (CostCopy.groupOther, total { !$0.isLoan && $0.kind != FundingKind.own.rawValue }),
        ].filter { $0.1 > 0 }.map { "\($0.0) \(CostModel.sum($0.1))" }.joined(separator: " · ")
    }
    var missing: [String] { trades.filter { $0.kind == .missing }.map(\.name) }
    /// docs/ux-review-feedback.md FB-19e: no budget, no priced offer or price, no installment and no expense.
    var isEmpty: Bool {
        (budget?.totalCents ?? 0) == 0 && expenses.isEmpty && trades.allSatisfy { $0.kind == .missing && $0.payments.isEmpty }
    }

    static let empty = CostSummary(trades: [], expenses: [], paidCents: 0, openCents: 0, cheapestCents: 0, budget: nil, extraCents: 0)
}

/// OB-40: an optional trade and its cheapest priced offer (`nil`: none).
struct OptionalCost: Equatable, Sendable {
    let name: String
    let cheapestCents: Int64?
}

/// docs/kosten-endpreis.md: the pure cost rules (Android `CostModel`).
enum CostModel {
    /// OB-40: the trades of `inputs` in `ids` by phase, with their cheapest priced offer.
    static func optional(_ inputs: CostInputs, ids: Set<String>) -> [OptionalCost] {
        inputs.trades.filter { ids.contains($0.id) }.sorted { $0.phase < $1.phase }.map { trade in
            OptionalCost(name: trade.name, cheapestCents: inputs.offers.filter { $0.tradeId == trade.id }.compactMap { cents($0.price) }.min())
        }
    }

    static func summary(_ inputs: CostInputs) -> CostSummary {
        let trades = inputs.trades.sorted { $0.phase < $1.phase }.map { trade($0, inputs) }
        let final = trades.filter { $0.kind == .paid }
        return CostSummary(
            trades: trades,
            expenses: inputs.expenses.sorted { ($0.date, $1.id) > ($1.date, $0.id) },
            // docs/abschlagszahlungen.md: paid installments of open trades count as paid; with a final price only the final price.
            paidCents: final.reduce(0) { $0 + ($1.cents ?? 0) } + inputs.expenses.reduce(0) { $0 + $1.amountCents }
                + trades.filter { $0.kind == .open }.reduce(0) { $0 + $1.paidInstallmentsCents },
            openCents: trades.reduce(0) { $0 + $1.openRestCents },
            cheapestCents: trades.filter { $0.kind == .forecast }.reduce(0) { $0 + ($1.cents ?? 0) },
            budget: inputs.budget,
            extraCents: final.reduce(0) { $0 + ($1.deltaCents ?? 0) },
            selfOpenCents: trades.reduce(0) { $0 + $1.materialOpenCents },
            sources: sources(funding: inputs.funding, budget: inputs.budget, projectId: inputs.projectId),
            paidPayments: trades.filter { $0.kind == .open }.flatMap { trade in
                trade.payments.filter(\.paid).map { PaidPayment(payment: $0, cents: $0.paidCents(trade.awardCents)) }
            })
    }

    /// docs/rechnungen.md: the own parts of one split × the highest rate of its loans (cents per year, rounded);
    /// `nil` without a loan part with a rate or without own money.
    static func interestSaved(_ splits: [PaymentSplit], sources: [String: FundingRecord]) -> Int64? {
        let parts = splits.compactMap { s in sources[s.fundingId].map { ($0, s.cents) } }.filter { $0.1 > 0 }
        let own = parts.filter { !$0.0.isLoan }.reduce(0) { $0 + $1.1 }
        guard own > 0, let rate = parts.filter({ $0.0.isLoan }).compactMap({ $0.0.interestBp }).max(), rate > 0 else { return nil }
        return divide(own * rate, 10_000)
    }

    /// docs/finanzierung.md: the Geldquellen, or while there are none the `budget` row's non-zero values (all committed).
    static func sources(funding: [FundingRecord], budget: BudgetRecord?, projectId: String) -> [FundingRecord] {
        guard funding.isEmpty, let budget else { return funding }
        return [
            (FundingKind.own, CostCopy.legacyOwn, budget.ownCents), (.loan, CostCopy.legacyLoan, budget.loanCents),
            (.other, CostCopy.legacyOther, budget.otherCents),
        ].filter { $0.2 > 0 }.map { kind, title, cents in
            FundingRecord(id: "\(projectId).funding-\(kind.rawValue)", kind: kind.rawValue, title: title, amountCents: cents, committed: true)
        }
    }

    /// An optional amount („0 €“, „120.000 €“, empty): `.some(nil)` when empty, `nil` when unreadable.
    static func optionalAmount(_ text: String) -> Int64?? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty { return .some(nil) }
        if let cents = parseInput(t) { return .some(cents) }
        let digits = t.filter { !" €.,".contains($0) }
        return !digits.isEmpty && digits.allSatisfy { $0 == "0" } ? .some(0) : nil
    }

    static func trade(_ trade: Trade, _ inputs: CostInputs) -> TradeCost {
        let priced = inputs.offers.filter { $0.tradeId == trade.id }
            .compactMap { offer in cents(offer.price).map { (offer, $0) } }
            .sorted { ($0.1, $0.0.id) < ($1.1, $1.0.id) }
        let awarded = priced.first { inputs.awardedOfferIds.contains($0.0.id) }
        let reference = awarded ?? priced.first
        // docs/ux-review-4.md UX4-A: an awarded offer without a price (Hausanbieter) makes the trade awarded with no
        // amount: not in the forecast, Endpreis and Abschläge as for any awarded trade.
        let awardedUnpriced = awarded == nil && inputs.offers.contains {
            $0.tradeId == trade.id && inputs.awardedOfferIds.contains($0.id) && cents($0.price) == nil
        }
        if let estimate = inputs.selfTrades[trade.id] {
            let material = inputs.expenses.filter { $0.tradeId == trade.id }.reduce(0) { $0 + $1.amountCents }
            return TradeCost(
                tradeId: trade.id, name: trade.name, kind: .selfPerformed, cents: max(estimate ?? 0, material), offerCents: nil,
                offerFirm: nil, offerAwarded: false, pricedOffers: priced.count, materialCents: material, estimateCents: estimate)
        }
        let kind: CostKind
        let value: Int64?
        if let final = inputs.finalPrices[trade.id] {
            (kind, value) = (.paid, final)
        } else if let awarded {
            (kind, value) = (.open, awarded.1)
        } else if awardedUnpriced {
            (kind, value) = (.open, nil)
        } else if let reference {
            (kind, value) = (.forecast, reference.1)
        } else {
            (kind, value) = (.missing, nil)
        }
        return TradeCost(
            tradeId: trade.id, name: trade.name, kind: kind, cents: value, offerCents: reference?.1, offerFirm: reference?.0.firm,
            offerAwarded: awarded != nil || awardedUnpriced, pricedOffers: priced.count,
            payments: awarded == nil && !awardedUnpriced ? [] : inputs.payments.filter { $0.tradeId == trade.id })
    }

    /// `a / b` rounded half up (b > 0, a ≥ 0).
    static func divide(_ a: Int64, _ b: Int64) -> Int64 { (a * 2 + b) / (b * 2) }

    /// Basis points as German percent: 4000 → „40 %“, 1250 → „12,5 %“.
    static func percent(_ bp: Int64) -> String {
        let format = NumberFormatter()
        format.locale = Locale(identifier: "de_DE")
        format.numberStyle = .decimal
        format.maximumFractionDigits = 2
        return (format.string(from: NSDecimalNumber(mantissa: UInt64(abs(bp)), exponent: -2, isNegative: bp < 0)) ?? "\(bp)") + " %"
    }

    /// A share typed by the user („40“, „40 %“, „12,5“) in basis points; `nil` if unreadable or not positive.
    static func parsePercent(_ text: String) -> Int64? {
        var t = text.trimmingCharacters(in: .whitespaces)
        if t.hasSuffix("%") { t.removeLast() }
        t = t.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard !t.isEmpty, t.allSatisfy({ $0.isNumber || $0 == "." }), var value = Decimal(string: t, locale: Locale(identifier: "en_US_POSIX")),
              value > 0 else { return nil }
        var input = value * 100
        NSDecimalRound(&value, &input, 0, .plain)
        return (value as NSDecimalNumber).int64Value
    }

    /// An offer price („9.800 €“, „9.800,50 €“, „9800“) in cents; anything else `nil`.
    static func cents(_ text: String) -> Int64? {
        guard let value = Money.parse(text) else { return nil }
        var input = value * 100
        var rounded = Decimal()
        NSDecimalRound(&rounded, &input, 0, .plain)
        return (rounded as NSDecimalNumber).int64Value
    }

    /// An amount typed by the user („86,40“, „86,40 €“, „1.234,5“) in cents; `nil` if unreadable or not positive.
    static func parseInput(_ text: String) -> Int64? { cents(text.trimmingCharacters(in: .whitespacesAndNewlines)) }

    /// Whole euros for sums: „176.348 €“ (rounded), negative with „−“.
    static func sum(_ cents: Int64) -> String { sign(cents) + euros(abs(cents), fraction: 0) + " €" }

    /// With cents, for single amounts and fields: „86,40 €“.
    static func exact(_ cents: Int64) -> String { sign(cents) + euros(abs(cents), fraction: 2) + " €" }

    /// A field value: whole euros („18.400 €“), with cents only when there are any („18.437,50 €“).
    static func field(_ cents: Int64) -> String { cents % 100 == 0 ? sum(cents) : exact(cents) }

    /// A read amount (`DocumentSuggestion.amount`) in cents.
    static func cents(_ amount: Decimal) -> Int64 {
        var input = amount * 100
        var rounded = Decimal()
        NSDecimalRound(&rounded, &input, 0, .plain)
        return (rounded as NSDecimalNumber).int64Value
    }

    /// The delta badge: „+1.180 €“, „−350 €“, „±0 €“.
    static func delta(_ cents: Int64) -> String {
        cents > 0 ? "+" + sum(cents) : cents < 0 ? sum(cents) : "±0 €"
    }

    private static func sign(_ cents: Int64) -> String { cents < 0 ? "−" : "" }

    private static func euros(_ cents: Int64, fraction: Int) -> String {
        let format = NumberFormatter()
        format.locale = Locale(identifier: "de_DE")
        format.numberStyle = .decimal
        format.minimumFractionDigits = fraction
        format.maximumFractionDigits = fraction
        format.roundingMode = .halfUp
        return format.string(from: NSDecimalNumber(mantissa: UInt64(cents), exponent: -2, isNegative: false)) ?? "\(cents)"
    }

    /// ISO `yyyy-MM-dd` → „12.12.2026“; anything else unchanged.
    static func date(_ iso: String) -> String {
        let parts = iso.split(separator: "-")
        guard parts.count == 3, isoDate("\(parts[2]).\(parts[1]).\(parts[0])") == iso else { return iso }
        return "\(parts[2]).\(parts[1]).\(parts[0])"
    }

    /// „12.12.2026“ (also „1.2.2026“) → ISO; `nil` when it is no date.
    static func isoDate(_ text: String) -> String? {
        let parts = text.trimmingCharacters(in: .whitespaces).split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3, let d = Int(parts[0]), let m = Int(parts[1]), let y = Int(parts[2]), parts[2].count == 4 else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        guard let day = calendar.date(from: DateComponents(year: y, month: m, day: d)),
              calendar.component(.day, from: day) == d, calendar.component(.month, from: day) == m,
              calendar.component(.year, from: day) == y else { return nil }
        return String(format: "%04d-%02d-%02d", y, m, d)
    }
}
