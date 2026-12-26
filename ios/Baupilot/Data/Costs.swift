import Foundation

/// docs/kosten-endpreis.md: one own expense (`expenses` table); amounts are integer cents, `date` ISO `yyyy-MM-dd`.
struct ExpenseRecord: Codable, Equatable, Sendable {
    let id: String
    let title: String
    let vendor: String?
    let amountCents: Int64
    let date: String
    let tradeId: String?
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

    var paid: Bool { paidAt != nil }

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

    /// Σ of the paid installments.
    var paidInstallmentsCents: Int64 { payments.filter(\.paid).reduce(0) { $0 + $1.cents(awardCents) } }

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

    /// docs/ux-review-onboarding.md OB-40: the optional trades (not in the forecast) by phase, with their cheapest offer.
    var optional: [OptionalCost] = []

    var forecastCents: Int64 { paidCents + openCents + cheapestCents + selfOpenCents }
    var hasSelf: Bool { trades.contains { $0.kind == .selfPerformed } }
    var bufferCents: Int64? { budget.map { $0.totalCents - forecastCents } }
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
            selfOpenCents: trades.reduce(0) { $0 + $1.materialOpenCents })
    }

    static func trade(_ trade: Trade, _ inputs: CostInputs) -> TradeCost {
        let priced = inputs.offers.filter { $0.tradeId == trade.id }
            .compactMap { offer in cents(offer.price).map { (offer, $0) } }
            .sorted { ($0.1, $0.0.id) < ($1.1, $1.0.id) }
        let awarded = priced.first { inputs.awardedOfferIds.contains($0.0.id) }
        let reference = awarded ?? priced.first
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
        } else if let reference {
            (kind, value) = (.forecast, reference.1)
        } else {
            (kind, value) = (.missing, nil)
        }
        return TradeCost(
            tradeId: trade.id, name: trade.name, kind: kind, cents: value, offerCents: reference?.1, offerFirm: reference?.0.firm,
            offerAwarded: awarded != nil, pricedOffers: priced.count,
            payments: awarded == nil ? [] : inputs.payments.filter { $0.tradeId == trade.id })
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
