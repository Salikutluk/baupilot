import SwiftUI

/// docs/kosten-endpreis.md: the live content of Kosten, Ausgabe, Budget and Endpreis; `nil` in `M10ProjectsLive`
/// keeps the prototypes' samples (snapshots).
struct CostsLive {
    var summary = CostSummary.empty
    var projectLabel = ""
    /// „Ausgabe“: the four field texts, the trade and whether an existing expense is edited.
    var expense = ExpenseDraft.empty
    var editing = false
    /// The trades for „Gewerk“ (id, name) in phase order.
    var trades: [(id: String, name: String)] = []
    /// „Budget“: the three field texts.
    var budget = ["", "", ""]
    /// „Endpreis eintragen“: the trade and the field's first text.
    var finalPrice: FinalPriceModel?
    /// docs/abschlagszahlungen.md: the trade of „Abschläge“ and the „Abschlag“ being edited or added.
    var paymentsTrade: TradeCost?
    var payment: PaymentLive?
    /// The Übersicht row is shown (lead roles, real data; KO-D2).
    var shown = false
}

/// What „Ausgabe“ starts with: title, vendor, amount, date (TT.MM.JJJJ) and the trade.
struct ExpenseDraft {
    var fields: [String]
    var tradeId: String?

    static let empty = ExpenseDraft(fields: ["", "", "", ""], tradeId: nil)

    static func of(_ expense: ExpenseRecord) -> ExpenseDraft {
        ExpenseDraft(
            fields: [expense.title, expense.vendor ?? "", CostModel.exact(expense.amountCents), CostModel.date(expense.date)],
            tradeId: expense.tradeId)
    }

    /// A new expense dated today.
    static func new(today: Date) -> ExpenseDraft {
        var berlin = Calendar(identifier: .gregorian)
        berlin.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .current
        let p = berlin.dateComponents([.year, .month, .day], from: today)
        return ExpenseDraft(fields: ["", "", "", String(format: "%02d.%02d.%04d", p.day ?? 1, p.month ?? 1, p.year ?? 2000)], tradeId: nil)
    }
}

/// „Endpreis eintragen“ of one trade.
struct FinalPriceModel: Equatable {
    let tradeId: String
    let tradeName: String
    let firm: String?
    let offerCents: Int64?
    let awarded: Bool
    let finalCents: Int64?
    /// docs/abschlagszahlungen.md: the paid installments (count, Σ) for „Schon bezahlt … / Schlusszahlung“.
    var paidInstallments = 0
    var paidInstallmentsCents: Int64 = 0

    /// The final price, else the offer (awarded, else cheapest), else empty.
    var prefill: String { (finalCents ?? offerCents).map(CostModel.exact) ?? "" }

    var from: String? {
        offerCents.map(CostModel.sum).map { offer in
            finalCents != nil ? CostCopy.offerWas(offer) : awarded ? CostCopy.fromOrder(offer) : CostCopy.fromCheapest(offer)
        }
    }

    static func of(_ trade: TradeCost) -> FinalPriceModel {
        FinalPriceModel(
            tradeId: trade.tradeId, tradeName: trade.name, firm: trade.offerFirm, offerCents: trade.offerCents,
            awarded: trade.offerAwarded, finalCents: trade.kind == .paid ? trade.cents : nil,
            paidInstallments: trade.payments.filter(\.paid).count, paidInstallmentsCents: trade.paidInstallmentsCents)
    }

    /// IosEndpreis.dc.html: Fensterbau Weber, 36.800 € ordered, 37.450,00 € typed.
    static let sample = FinalPriceModel(
        tradeId: "windows", tradeName: "Fenster & Türen", firm: "Fensterbau Weber", offerCents: 3_680_000, awarded: true,
        finalCents: nil, paidInstallments: 2, paidInstallmentsCents: 2_576_000)
}

/// The texts (Ios{Kosten,Ausgabe,Budget,Endpreis}.dc.html; those without a prototype: KO-A5, Android `ScreenCopy.Costs`).
enum CostCopy {
    static let homeRow = "Kosten"
    static func paidLabel(_ cents: Int64) -> String { "\(CostModel.sum(cents)) bezahlt" }

    static let title = "Kosten"
    static let back = "Übersicht"
    static let budget = "Budget"
    static let edit = "Bearbeiten"
    static let enterBudget = "Budget eintragen"
    static let paid = "Bezahlt"
    static let open = "Beauftragt, noch offen"
    static let cheapest = "Günstigste Angebote"
    static let forecast = "Prognose gesamt"
    static let buffer = "Puffer"
    static let trades = "Gewerke"
    static let expenses = "Weitere Ausgaben"
    static let add = "Ausgabe hinzufügen"
    static let badgeOpen = "Offen"
    static let badgeForecast = "Prognose"
    static let badgeMissing = "Fehlt"
    static let subOpen = "Beauftragt · Abnahme offen"
    static let subMissing = "Noch kein Angebot"
    static let noValue = "–"
    static func subPaid(_ offer: String?) -> String { offer.map { "Angebot \($0) · abgenommen" } ?? "abgenommen" }
    static func subForecast(_ count: Int) -> String { count == 1 ? "Einziges Angebot" : "Günstigstes von \(count) Angeboten" }
    static func sources(own: String, loan: String, other: String?) -> String {
        (["Eigenkapital \(own)", "Finanzierung \(loan)"] + (other.map { ["Weitere Mittel \($0)"] } ?? [])).joined(separator: " · ")
    }

    /// docs/ux-review-onboarding.md OB-40: „Optional, nicht eingerechnet: Photovoltaik ab 12.400 €, Küche“; `nil` without
    /// optional trades.
    static func optionalLine(_ trades: [OptionalCost]) -> String? {
        guard !trades.isEmpty else { return nil }
        return "Optional, nicht eingerechnet: " + trades.map { trade in
            trade.cheapestCents.map { "\(trade.name) ab \(CostModel.sum($0))" } ?? trade.name
        }.joined(separator: ", ")
    }

    static func note(missing: [String], extra: String?, more: Bool) -> String? {
        let parts = [
            missing.isEmpty ? nil : "Noch ohne Angebot: \(missing.joined(separator: ", ")).",
            extra.map { "Bisher \($0) \(more ? "mehr" : "weniger") als in den Angeboten." },
        ].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }

    static let expenseTitle = "Ausgabe"
    static let cancel = "Abbrechen"
    static let save = "Sichern"
    static let delete = "Löschen"
    /// UX-8: deleting asks first.
    static let deleteExpenseTitle = "Ausgabe löschen?"
    static let deletePaymentTitle = "Abschlag löschen?"
    static let deleteCancel = "Abbrechen"
    static let fieldTitle = "Was wurde gekauft?"
    static let fieldVendor = "Wo? (optional)"
    static let fieldAmount = "Betrag"
    static let fieldDate = "Datum"
    static let trade = "Gewerk"
    static let tradeSub = "Optional, für die Übersicht je Gewerk"
    static let noTrade = "Kein Gewerk"
    static let expenseNote = "Die Ausgabe zählt sofort zu „Bisher bezahlt“."
    static let expenseSample = ["Fliesenkleber und Silikon", "Bauhaus", "86,40 €", "Sa, 12.12.2026"]
    static let expenseSampleTrade = "Fliesen"

    static let fieldOwn = "Eigenkapital"
    static let fieldLoan = "Finanzierung (Bank)"
    static let fieldOther = "Weitere Mittel (optional)"
    static let otherPrompt = "z. B. KfW, Förderung"
    static let total = "Gesamt verfügbar"
    static let budgetNote = "Budget und Kosten sehen nur Bauherr und Bauleitung."
    static let budgetSample = ["250.000 €", "442.000 €", ""]

    static let finalTitle = "Endpreis eintragen"
    static let finalField = "Endpreis (brutto)"
    static let finalSave = "Speichern und abschließen"
    static let finalLater = "Später eintragen"
    static let finalSample = "37.450,00 €"
    static func finalQuestion(firm: String?, trade: String) -> String {
        firm.map { "Was hat \($0) für \(trade) am Ende berechnet?" } ?? "Was wurde für \(trade) am Ende berechnet?"
    }
    static func fromOrder(_ price: String) -> String { "Vorbefüllt aus dem Auftrag: \(price)" }
    static func fromCheapest(_ price: String) -> String { "Vorbefüllt aus dem günstigsten Angebot: \(price)" }
    static func offerWas(_ price: String) -> String { "Im Angebot: \(price)" }
    static func finalDelta(_ amount: String, more: Bool) -> String { "\(amount) \(more ? "mehr" : "weniger") als im Angebot" }

    // docs/eigenleistung.md: Kosten rows, screen 57 (IosEigenleistung) and 58 (IosGewerkEigen).
    static let selfOpen = "Eigenleistung, Material offen"
    static let badgeSelf = "Eigenleistung"
    static func subSelf(_ material: String, _ estimate: String?) -> String {
        estimate.map { "Material \(material) von geschätzt \($0)" } ?? "Material \(material)"
    }
    /// An estimate: whole euros as „3.500 €“, else with cents.
    static func estimate(_ cents: Int64) -> String { cents % 100 == 0 ? CostModel.sum(cents) : CostModel.exact(cents) }
    static let selfTitle = "Eigenleistung"
    static let selfSwitch = "Mache ich selbst"
    static let selfSwitchSub = "Ohne Firma, ohne Angebote und Endpreis"
    static let selfEstimate = "Geschätzte Materialkosten (optional)"
    static let selfEstimateHelp = "Fließt in die Prognose, bis das Material gekauft ist."
    static func selfNote(_ trade: String) -> String {
        "Es zählen nur Materialkosten: Ausgaben mit Gewerk \(trade). Angebote bleiben gespeichert und zählen nicht mehr."
    }
    static let selfSampleTrade = "Maler"
    static let selfSampleEstimate = "3.500 €"
    static let selfSampleWindow = "KW 30–32"
    static let selfChip = "Eigenleistung"
    static let factWindow = "Zeitfenster"
    static let factMaterial = "Material bisher"
    static let factEstimate = "Geschätzt"
    static let material = "Material"
    static func materialProgress(_ percent: Int, _ estimate: String) -> String { "\(percent) % von \(estimate)" }
    static let materialAdd = "Material hinzufügen"
    static let attach = "Dokument hinzufügen"
    static let stepsTitle = "Nächste Schritte"
    static let steps = ["Als Eigenleistung markiert", "Material kaufen und eintragen", "Fertigstellen und abnehmen"]

    // docs/abschlagszahlungen.md: Kosten rows, screen 61 (IosAbschlaege), 62 (IosAbschlag), 55 (IosEndpreis).
    static func subPayments(_ paid: Int, _ all: Int) -> String { "\(paid) von \(all) Abschlägen bezahlt" }
    static func badgePaid(_ percent: String) -> String { "\(percent) bezahlt" }
    static func paymentsSubtitle(_ firm: String?, _ award: String) -> String {
        ([firm].compactMap { $0 } + ["Auftrag \(award)"]).joined(separator: " · ")
    }
    static let paidSoFar = "Bisher bezahlt"
    static func paidShare(_ percent: String, _ paid: Int, _ all: Int) -> String { "\(percent) des Auftrags · \(paid) von \(all) Abschlägen" }
    static let stillOpen = "Noch offen"
    static let payments = "Abschläge"
    static func planned(_ percent: String) -> String { "\(percent) verplant" }
    static func paymentSub(_ share: String, _ paidAt: String?) -> String {
        paidAt.map { "\(share) · bezahlt am \($0)" } ?? "\(share) · noch offen"
    }
    /// AZ-A3: a fixed amount names itself instead of a share.
    static let fixedShare = "Fester Betrag"
    static let finalRow = "Endpreis"
    static let finalRowSub = "Nach der Abnahme eintragen"
    /// AZ-A2: with a final price the row shows the final payment.
    static func finalRowSub(_ rest: String) -> String { "Schlusszahlung \(rest)" }
    static let paymentsNote = "Nach der Abnahme bleibt nur die Schlusszahlung: Endpreis minus Abschläge."
    static let paymentAdd = "Abschlag hinzufügen"
    static let paymentTitle = "Abschlag"
    static let paymentField = "Wofür?"
    static let paymentChips = ["Anzahlung", "Material geliefert", "Geschoss fertig", "Nach Abnahme"]
    static let paymentAs = "Betrag als"
    static let modePercent = "% vom Auftrag"
    static let modeFixed = "Fester Betrag"
    static let fieldShare = "Anteil"
    static func shareOf(_ amount: String, _ award: String, _ firm: String?) -> String {
        "= \(amount) von \(award)" + (firm.map { " (Auftrag \($0))" } ?? "")
    }
    /// AZ-A5: the over-100 % hint of the form.
    static func overPlanned(_ percent: String) -> String { "Damit sind \(percent) des Auftrags verplant." }
    static let paidSwitch = "Bezahlt"
    static let paidSwitchSub = "Zählt dann zu „Bezahlt“ in den Kosten"
    static let paidAt = "Bezahlt am"
    static let paymentNote = "Steht so im Vertrag? Beim Rohbau z. B. je Geschoss einen Abschlag anlegen."
    static func alreadyPaid(_ count: Int) -> String { "Schon bezahlt (\(count) \(count == 1 ? "Abschlag" : "Abschläge"))" }
    static let finalPayment = "Schlusszahlung"
}

enum CostAction: Equatable {
    case back
    case budget
    case trade(String)
    case expense(String)
    case add
    case saveExpense([String], tradeId: String?)
    case deleteExpense
    case saveBudget([String])
    case saveFinalPrice(String)
    case later
    /// docs/abschlagszahlungen.md: screen 61's rows, „Endpreis“ and „Abschlag hinzufügen“; screen 62's „Sichern“, „Löschen“.
    case payment(String)
    case finalPrice
    case addPayment
    case savePayment(PaymentDraft)
    case deletePayment
}

// MARK: - Kosten (IosKosten.dc.html, screen 53)

struct CostsScreen: View {
    let summary: CostSummary
    let projectLabel: String
    var onAction: (CostAction) -> Void = { _ in }

    var body: some View {
        ZStack(alignment: .bottom) {
            Tokens.bg.color
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 14) {
                    BackBar(label: CostCopy.back, action: { onAction(.back) })
                    VStack(alignment: .leading, spacing: 2) {
                        Text(CostCopy.title).interText(32, .bold, tracking: -0.6).accessibilityAddTraits(.isHeader)
                        Text(projectLabel).interText(13, .semibold).foregroundStyle(Tokens.muted.color)
                    }
                    if summary.isEmpty {
                        // docs/ux-review-feedback.md FB-19e: nothing yet; the bar „Ausgabe hinzufügen“ stays.
                        EmptyState(
                            ScreenCopy.Empty.costs, action: ScreenCopy.Empty.costsAction, identifier: "costs.empty",
                            onAction: { onAction(.budget) })
                    } else {
                        content
                    }
                }
                .padding(EdgeInsets(top: 50, leading: 20, bottom: 120, trailing: 20))
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
            CostButtonBar(label: CostCopy.add, icon: .plusW24, identifier: "costs.add", background: Tokens.barSolid) { onAction(.add) }
        }
        .foregroundStyle(Tokens.text.color)
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.costs")
    }

    @ViewBuilder
    private var content: some View {
                    budgetCard
                    section(CostCopy.trades) {
                        ForEach(Array(summary.trades.enumerated()), id: \.offset) { index, trade in
                            tradeRow(trade, divider: index > 0)
                        }
                    }
                    if !summary.expenses.isEmpty {
                        section(CostCopy.expenses) {
                            // docs/eigenleistung.md: the material of an Eigenleistung names its trade.
                            let selfNames = Dictionary(
                                summary.trades.filter { $0.kind == .selfPerformed }.map { ($0.tradeId, $0.name) }) { first, _ in first }
                            ForEach(Array(summary.expenses.enumerated()), id: \.offset) { index, expense in
                                expenseRow(expense, selfTrade: expense.tradeId.flatMap { selfNames[$0] }, divider: index > 0)
                            }
                        }
                    }
    }

    private var budgetCard: some View {
        let budget = summary.budget.flatMap { $0.totalCents > 0 ? $0 : nil }
        let parts: [(String, Int64, ColorToken)] = [
            (CostCopy.paid, summary.paidCents, Tokens.accent),
            (CostCopy.open, summary.openCents, Tokens.iFg),
            (CostCopy.cheapest, summary.cheapestCents, Tokens.off),
        ] + (summary.hasSelf ? [(CostCopy.selfOpen, summary.selfOpenCents, Tokens.oFg)] : [])
        // Shares of the budget, or of the forecast while there is none.
        let whole = Double(max(budget?.totalCents ?? summary.forecastCents, 1))
        let extra = summary.extraCents == 0 ? nil : summary.extraCents
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(CostCopy.budget).interText(13, .semibold).foregroundStyle(Tokens.muted.color)
                Spacer(minLength: 0)
                Button { onAction(.budget) } label: {
                    Text(budget == nil ? CostCopy.enterBudget : CostCopy.edit).interText(15, .semibold)
                        .foregroundStyle(Tokens.accent.color)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.vertical, -12)
                .accessibilityIdentifier("costs.budget")
            }
            if let budget {
                VStack(alignment: .leading, spacing: 2) {
                    Text(CostModel.sum(budget.totalCents)).interText(30, .bold, tracking: -0.6)
                    Text(CostCopy.sources(
                        own: CostModel.sum(budget.ownCents), loan: CostModel.sum(budget.loanCents),
                        other: budget.otherCents > 0 ? CostModel.sum(budget.otherCents) : nil))
                    .interText(13, .regular, lines: .greedy)
                    .foregroundStyle(Tokens.muted.color)
                }
            }
            GeometryReader { proxy in
                HStack(spacing: 0) {
                    ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                        part.2.color.frame(width: proxy.size.width * min(max(Double(part.1) / whole, 0), 1))
                    }
                    Spacer(minLength: 0)
                }
            }
            .frame(height: 10)
            .background(Tokens.track.home.color)
            .clipShape(RoundedRectangle(cornerRadius: 5))
            .accessibilityHidden(true)
            VStack(spacing: 0) {
                ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 3).fill(part.2.color).frame(width: 10, height: 10)
                        Text(part.0).interText(15, .regular).frame(maxWidth: .infinity, alignment: .leading)
                        Text(CostModel.sum(part.1)).interText(15, .semibold)
                    }
                    .frame(minHeight: 26)
                    .accessibilityElement(children: .combine)
                }
                HStack(spacing: 8) {
                    Text(CostCopy.forecast).frame(maxWidth: .infinity, alignment: .leading)
                    Text(CostModel.sum(summary.forecastCents))
                }
                .interText(15, .bold)
                .frame(minHeight: 30)
                .padding(.top, 7)
                .overlay(alignment: .top) { Rectangle().fill(Tokens.border.color).frame(height: 1) }
                .padding(.top, 4)
                .accessibilityElement(children: .combine)
                // OB-40: under the forecast, only with optional trades (IosKosten: 13 `muted`, line height 1.4).
                if let line = CostCopy.optionalLine(summary.optional) {
                    Text(line).interText(13, .regular, lineHeight: .factor(1.4), lines: .greedy)
                        .foregroundStyle(Tokens.muted.color)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 2)
                        .accessibilityIdentifier("costs.optional")
                }
                if let buffer = summary.bufferCents, budget != nil {
                    HStack(spacing: 8) {
                        Text(CostCopy.buffer).frame(maxWidth: .infinity, alignment: .leading)
                        Text(CostModel.sum(buffer))
                    }
                    .interText(15, .semibold)
                    .foregroundStyle((buffer < 0 ? Tokens.danger : Tokens.ok.core).color)
                    .frame(minHeight: 26)
                    .accessibilityElement(children: .combine)
                }
            }
            if let note = CostCopy.note(missing: summary.missing, extra: extra.map { CostModel.sum(abs($0)) }, more: (extra ?? 0) > 0) {
                HStack(alignment: .top, spacing: 8) {
                    Icon(.info, size: 18, color: Tokens.wFg.core.color).padding(.top, 1)
                    Text(note).interText(14, .regular, lineHeight: .factor(1.4), lines: .greedy)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .foregroundStyle(Tokens.wFg.core.color)
                .padding(EdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12))
                .background(Tokens.wSoft.color, in: RoundedRectangle(cornerRadius: 12))
                .accessibilityElement(children: .combine)
            }
        }
        .padding(18)
        .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 18))
    }

    private func section<Rows: View>(_ title: String, @ViewBuilder rows: () -> Rows) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).interText(20, .bold).accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) { rows() }
                .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 18))
                .clipShape(RoundedRectangle(cornerRadius: 18))
        }
    }

    private func tradeRow(_ trade: TradeCost, divider: Bool) -> some View {
        let sub: String
        let badge: (String, ColorToken, ColorToken)?
        switch trade.kind {
        case .paid:
            sub = CostCopy.subPaid(trade.offerCents.map(CostModel.sum))
            badge = trade.deltaCents.map { delta in
                (CostModel.delta(delta), delta > 0 ? Tokens.wSoft : delta < 0 ? Tokens.oSoft : Tokens.chip.core,
                 delta > 0 ? Tokens.wFg.core : delta < 0 ? Tokens.oFg : Tokens.muted)
            }
        case .open where !trade.payments.isEmpty:
            // docs/abschlagszahlungen.md: „2 von 3 Abschlägen bezahlt“, „70 % bezahlt“.
            sub = CostCopy.subPayments(trade.payments.filter(\.paid).count, trade.payments.count)
            badge = (CostCopy.badgePaid(wholePercent(trade.paidBp)), Tokens.iSoft, Tokens.iFg)
        case .open: (sub, badge) = (CostCopy.subOpen, (CostCopy.badgeOpen, Tokens.iSoft, Tokens.iFg))
        case .forecast: (sub, badge) = (CostCopy.subForecast(trade.pricedOffers), (CostCopy.badgeForecast, Tokens.chip.core, Tokens.muted))
        case .missing: (sub, badge) = (CostCopy.subMissing, (CostCopy.badgeMissing, Tokens.wSoft, Tokens.wFg.core))
        case .selfPerformed:
            sub = CostCopy.subSelf(CostModel.exact(trade.materialCents), trade.estimateCents.map(CostCopy.estimate))
            badge = (CostCopy.badgeSelf, Tokens.iSoft, Tokens.iFg)
        }
        return Button { onAction(.trade(trade.tradeId)) } label: {
            row(divider: divider) {
                titled(trade.name, sub)
                VStack(alignment: .trailing, spacing: 3) {
                    Text(trade.cents.map(CostModel.sum) ?? CostCopy.noValue).interText(15, .semibold)
                        .foregroundStyle((trade.kind == .paid ? Tokens.text : Tokens.muted).color)
                    if let (text, bg, fg) = badge {
                        Text(text).interText(12, .semibold).foregroundStyle(fg.color)
                            .padding(.horizontal, 7).padding(.vertical, 2)
                            .background(bg.color, in: RoundedRectangle(cornerRadius: 7))
                    }
                }
                .fixedSize()
                Icon(.chevronRightW22, size: 16, color: Tokens.muted.color)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("costs.trade.\(trade.tradeId)")
    }

    private func expenseRow(_ expense: ExpenseRecord, selfTrade: String?, divider: Bool) -> some View {
        Button { onAction(.expense(expense.id)) } label: {
            row(divider: divider) {
                titled(expense.title, ([expense.vendor, CostModel.date(expense.date), selfTrade].compactMap { $0 }).joined(separator: " · "))
                Text(CostModel.exact(expense.amountCents)).interText(15, .semibold).fixedSize()
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("costs.expense.\(expense.id)")
    }

    private func titled(_ title: String, _ sub: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).interText(16, .semibold)
            Text(sub).interText(13, .regular).foregroundStyle(Tokens.muted.color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func row<Content: View>(divider: Bool, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 10) { content() }
            .padding(EdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14))
            .frame(minHeight: 58)
            .overlay(alignment: .top) { if divider { Rectangle().fill(Tokens.border.color).frame(height: 1) } }
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
    }
}

/// The 54 pt accent button in the bottom bar (IosKosten.dc.html:96).
struct CostButtonBar: View {
    let label: String
    let icon: BaupilotIcon
    let identifier: String
    /// UX-10: Kosten draws the bar opaque (`barSolid`), so the list does not show through.
    var background = Tokens.bar
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Icon(icon, size: 20, color: Tokens.onAccent.color)
                Text(label).interText(17, .semibold)
            }
            .foregroundStyle(Tokens.onAccent.color)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(Tokens.accent.color, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
        .padding(EdgeInsets(top: 12, leading: 20, bottom: 34, trailing: 20))
        .background(background.color)
        .overlay(alignment: .top) { Rectangle().fill(Tokens.border.color).frame(height: 1) }
    }
}

// MARK: - Ausgabe (IosAusgabe.dc.html, screen 54)

struct ExpenseScreen: View {
    /// `nil`: the prototype's fixed sample (snapshots).
    var live: CostsLive?
    var onAction: (CostAction) -> Void = { _ in }

    @State private var fields: [String]
    @State private var tradeId: String?
    @State private var confirmingDelete = false
    /// docs/ux-review-feedback.md FB-18b.
    @FocusState private var focused: String?
    @State private var checks = FieldChecks()

    /// FB-18a: „Was wurde gekauft?“, „Betrag“ and „Datum“ are required; „Wo? (optional)“ is not.
    static let required = [true, false, true, true]

    private var errors: FieldErrors {
        [("costs.expense.field.0", FieldRules.required(fields[0], FieldRules.Copy.expenseTitle)),
         ("costs.expense.field.2", FieldRules.amount(fields[2])), ("costs.expense.field.3", FieldRules.date(fields[3]))]
    }

    init(live: CostsLive?, onAction: @escaping (CostAction) -> Void = { _ in }) {
        self.live = live
        self.onAction = onAction
        _fields = State(initialValue: live?.expense.fields ?? CostCopy.expenseSample)
        _tradeId = State(initialValue: live?.expense.tradeId)
    }

    private static let labels = [CostCopy.fieldTitle, CostCopy.fieldVendor, CostCopy.fieldAmount, CostCopy.fieldDate]

    var body: some View {
        M10Frame(screen: .ausgabe) {
            BackBar.modal(
                cancel: CostCopy.cancel, title: CostCopy.expenseTitle, confirm: CostCopy.save, onCancel: { onAction(.back) },
                onConfirm: live == nil ? nil : {
                    checks.check(errors, focus: { focused = $0 }) { onAction(.saveExpense(fields, tradeId: tradeId)) }
                },
                cancelIdentifier: "m10.cancel", confirmIdentifier: "costs.expense.save")
            ForEach(0..<4, id: \.self) { index in
                if live != nil {
                    let id = "costs.expense.field.\(index)"
                    M10Field(
                        label: Self.labels[index], value: "", text: $fields[index], identifier: id,
                        date: index == 3 ? .day(removable: false) : nil, required: Self.required[index],
                        error: checks.error(id, in: errors), focus: $focused)
                } else {
                    M10Field(label: Self.labels[index], value: fields[index], required: Self.required[index])
                }
            }
            tradeRow
            M10Note(text: CostCopy.expenseNote)
                .onChange(of: focused) { old, _ in checks.leave(old) }
            if live?.editing == true {
                Button { confirmingDelete = true } label: {
                    Text(CostCopy.delete).interText(17, .regular).foregroundStyle(Tokens.danger.color)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("costs.expense.delete")
            }
        }
        .alert(CostCopy.deleteExpenseTitle, isPresented: $confirmingDelete) {
            Button(CostCopy.delete, role: .destructive) { onAction(.deleteExpense) }
                .accessibilityIdentifier("costs.expense.delete.confirm")
            Button(CostCopy.deleteCancel, role: .cancel) {}
        }
    }

    @ViewBuilder
    private var tradeRow: some View {
        if let live {
            let name = live.trades.first { $0.id == tradeId }?.name ?? CostCopy.noTrade
            Menu {
                Button(CostCopy.noTrade) { tradeId = nil }
                ForEach(live.trades, id: \.id) { trade in Button(trade.name) { tradeId = trade.id } }
            } label: {
                M10Section(rows: [M10Row(label: CostCopy.trade, sub: CostCopy.tradeSub, value: name)])
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("costs.expense.trade")
        } else {
            M10Section(rows: [M10Row(label: CostCopy.trade, sub: CostCopy.tradeSub, value: CostCopy.expenseSampleTrade)])
        }
    }
}

// MARK: - Budget (IosBudget.dc.html, screen 56)

struct BudgetScreen: View {
    var live: CostsLive?
    var onAction: (CostAction) -> Void = { _ in }

    @State private var fields: [String]
    /// docs/ux-review-feedback.md FB-18a: no field is required (empty is 0 €), but a filled one must be an amount.
    @FocusState private var focused: String?
    @State private var checks = FieldChecks()

    init(live: CostsLive?, onAction: @escaping (CostAction) -> Void = { _ in }) {
        self.live = live
        self.onAction = onAction
        _fields = State(initialValue: live?.budget ?? CostCopy.budgetSample)
    }

    private var errors: FieldErrors {
        fields.indices.map { ("costs.budget.field.\($0)", FieldRules.amount(fields[$0], optional: true)) }
    }

    private static let labels = [CostCopy.fieldOwn, CostCopy.fieldLoan, CostCopy.fieldOther]

    var body: some View {
        let total = fields.reduce(Int64(0)) { sum, text in
            sum + (text.trimmingCharacters(in: .whitespaces).isEmpty ? 0 : CostModel.parseInput(text) ?? 0)
        }
        M10Frame(screen: .budget) {
            BackBar.modal(
                cancel: CostCopy.cancel, title: CostCopy.budget, confirm: CostCopy.save, onCancel: { onAction(.back) },
                onConfirm: live == nil ? nil : { checks.check(errors, focus: { focused = $0 }) { onAction(.saveBudget(fields)) } },
                cancelIdentifier: "m10.cancel", confirmIdentifier: "costs.budget.save")
            ForEach(0..<3, id: \.self) { index in
                let prompt = index == 2 ? CostCopy.otherPrompt : nil
                if live != nil {
                    let id = "costs.budget.field.\(index)"
                    M10Field(
                        label: Self.labels[index], value: "", text: $fields[index], identifier: id, prompt: prompt,
                        error: checks.error(id, in: errors), focus: $focused)
                } else {
                    M10Field(label: Self.labels[index], value: fields[index].isEmpty ? prompt ?? "" : fields[index], muted: fields[index].isEmpty)
                }
            }
            HStack {
                Text(CostCopy.total).frame(maxWidth: .infinity, alignment: .leading)
                Text(CostModel.sum(total)).accessibilityIdentifier("costs.budget.total")
            }
            .interText(17, .bold)
            .padding(.horizontal, 14)
            .frame(minHeight: 52)
            .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 16))
            .accessibilityElement(children: .combine)
            M10Note(text: CostCopy.budgetNote)
                .onChange(of: focused) { old, _ in checks.leave(old) }
        }
    }
}

// MARK: - Endpreis (IosEndpreis.dc.html, screen 55): a sheet over the sign-off or the cost overview.

struct FinalPriceSheet: View {
    let model: FinalPriceModel
    /// Editable when live; the snapshot shows the prototype's typed value.
    let editable: Bool
    var onAction: (CostAction) -> Void = { _ in }

    @State private var text: String

    init(model: FinalPriceModel, initial: String, editable: Bool, onAction: @escaping (CostAction) -> Void = { _ in }) {
        self.model = model
        self.editable = editable
        self.onAction = onAction
        _text = State(initialValue: initial)
    }

    var body: some View {
        let delta = model.offerCents.flatMap { offer in CostModel.parseInput(text).map { $0 - offer } }.flatMap { $0 == 0 ? nil : $0 }
        ZStack(alignment: .bottom) {
            Tokens.scrim.color.ignoresSafeArea().onTapGesture { onAction(.later) }.accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 14) {
                Capsule().fill(Tokens.off.color).frame(width: 36, height: 5).frame(maxWidth: .infinity)
                VStack(alignment: .leading, spacing: 4) {
                    Text(CostCopy.finalTitle).interText(22, .bold, tracking: -0.3).accessibilityAddTraits(.isHeader)
                    Text(CostCopy.finalQuestion(firm: model.firm, trade: model.tradeName))
                        .interText(15, .regular, lineHeight: .factor(1.4), lines: .greedy)
                        .foregroundStyle(Tokens.muted.color)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text(CostCopy.finalField).interText(13, .semibold).foregroundStyle(Tokens.muted.color)
                    Group {
                        if editable {
                            TextField("", text: $text)
                                .font(.inter(20, .semibold))
                                .keyboardType(.decimalPad)
                                .accessibilityLabel(CostCopy.finalField)
                                .accessibilityIdentifier("costs.finalPrice.field")
                        } else {
                            Text(text).interText(20, .semibold)
                        }
                    }
                    .foregroundStyle(Tokens.text.color)
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, minHeight: 52, maxHeight: 52, alignment: .leading)
                    .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Tokens.accent.color, lineWidth: 2))
                    if let from = model.from {
                        Text(from).interText(13, .regular).foregroundStyle(Tokens.muted.color)
                    }
                }
                if let delta {
                    let more = delta > 0
                    HStack(spacing: 8) {
                        Icon(.arrowUpRight, size: 18, color: (more ? Tokens.wFg.core : Tokens.oFg).color)
                            .rotationEffect(.degrees(more ? 0 : 90))
                        Text(CostCopy.finalDelta(CostModel.sum(abs(delta)), more: more)).interText(14, .regular)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .foregroundStyle((more ? Tokens.wFg.core : Tokens.oFg).color)
                    .padding(EdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12))
                    .background((more ? Tokens.wSoft : Tokens.oSoft).color, in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityElement(children: .combine)
                }
                // docs/abschlagszahlungen.md (AZ-A7): with paid installments, what is left to pay.
                if model.paidInstallments > 0, let entered = CostModel.parseInput(text) {
                    // Two 15 line boxes (Chrome: 18.15, drawn on whole device pixels) and the 6 gap: 200 px at 3x.
                    VStack(spacing: 6) {
                        HStack {
                            Text(CostCopy.alreadyPaid(model.paidInstallments)).interText(15, .regular).foregroundStyle(Tokens.muted.color)
                            Spacer(minLength: 8)
                            Text(CostModel.sum(model.paidInstallmentsCents)).interText(15, .semibold)
                                .accessibilityIdentifier("costs.finalPrice.payments")
                        }
                        .frame(height: 55.0 / 3)
                        HStack {
                            Text(CostCopy.finalPayment).interText(15, .bold)
                            Spacer(minLength: 8)
                            Text(CostModel.sum(entered - model.paidInstallmentsCents)).interText(15, .bold)
                                .accessibilityIdentifier("costs.finalPrice.rest")
                        }
                        .frame(height: 55.0 / 3)
                    }
                    .padding(EdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14))
                    .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityElement(children: .combine)
                }
                VStack(spacing: -4 + 14) {
                    Button { onAction(.saveFinalPrice(text)) } label: {
                        Text(CostCopy.finalSave).interText(17, .semibold).foregroundStyle(Tokens.onAccent.color)
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .background(Tokens.accent.color, in: RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("costs.finalPrice.save")
                    Button { onAction(.later) } label: {
                        Text(CostCopy.finalLater).interText(17, .regular).foregroundStyle(Tokens.accent.color)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("costs.finalPrice.later")
                }
            }
            .foregroundStyle(Tokens.text.color)
            .padding(EdgeInsets(top: 8, leading: 20, bottom: 34, trailing: 20))
            .background(Tokens.bg.color, in: UnevenRoundedRectangle(topLeadingRadius: 14, topTrailingRadius: 14))
            .accessibilityElement(children: .contain)
            .accessibilityLabel(CostCopy.finalTitle)
            .accessibilityIdentifier("screen.costs.finalPrice")
        }
        // The sheet rises above the keyboard; it still reaches under the home indicator.
        .ignoresSafeArea(.container)
    }
}
