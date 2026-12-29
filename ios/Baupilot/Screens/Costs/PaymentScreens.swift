import SwiftUI

// docs/abschlagszahlungen.md: screen 61 „Abschläge“ (IosAbschlaege.dc.html) and 62 „Abschlag“ (IosAbschlag.dc.html).

extension TradeCost {
    /// The paid share of the award in basis points (0 without an award).
    var paidBp: Int64 { awardCents.map { $0 > 0 ? paidInstallmentsCents * 10_000 / $0 : 0 } ?? 0 }

    /// IosAbschlaege.dc.html: Fenster & Türen of Fensterbau Weber, 36.800 €, 30 % and 40 % paid, 30 % open.
    static let paymentsSample = TradeCost(
        tradeId: "windows", name: String(localized: "Fenster & Türen"), kind: .open, cents: 3_680_000, offerCents: 3_680_000,
        offerFirm: String(localized: "Fensterbau Weber"), offerAwarded: true, pricedOffers: 2,
        payments: [
            PaymentRecord(id: "pay-windows-1", tradeId: "windows", title: String(localized: "Anzahlung"), percentBp: 3000, paidAt: "2026-10-02"),
            PaymentRecord(
                id: "pay-windows-2", tradeId: "windows", title: String(localized: "Material geliefert"), percentBp: 4000, paidAt: "2026-11-28",
                splits: [PaymentSplit(fundingId: "fund-own", cents: 736_000), PaymentSplit(fundingId: "fund-sparkasse", cents: 736_000)],
                dueDate: "2026-11-27"),
            PaymentRecord(id: "pay-windows-3", tradeId: "windows", title: String(localized: "Nach Abnahme"), percentBp: 3000, dueDate: "2026-12-18"),
        ])
}

/// Whole percent of basis points for sums („70 %“, „100 % verplant“, AZ-A6).
func wholePercent(_ bp: Int64) -> String { CostModel.percent((bp + 50) / 100 * 100) }

/// What „Abschlag“ starts with. `value` is „40 %“ or „14.720,00 €“, `paidAt` „28.11.2026“.
struct PaymentDraft: Equatable {
    var title = ""
    var fixed = false
    var value = ""
    var paid = false
    var paidAt = ""
    /// FE-4: „Fällig am“ („27.11.2026“; empty: none).
    var dueDate = ""

    /// A new installment: not paid yet, „Bezahlt am“ prefilled with today (AZ-A3).
    static func new(today: Date) -> PaymentDraft { PaymentDraft(paidAt: ExpenseDraft.new(today: today).fields[3]) }

    static func of(_ payment: PaymentRecord, today: Date) -> PaymentDraft {
        PaymentDraft(
            title: payment.title, fixed: payment.percentBp == nil && payment.amountCents != nil,
            value: payment.percentBp.map(CostModel.percent) ?? payment.amountCents.map(CostModel.exact) ?? "",
            paid: payment.paid, paidAt: payment.paidAt.map(CostModel.date) ?? new(today: today).paidAt,
            dueDate: payment.dueDate.map(CostModel.date) ?? "")
    }

    /// IosAbschlag.dc.html.
    static let sample = PaymentDraft(
        title: String(localized: "Material geliefert"), fixed: false, value: "40 %", paid: true, paidAt: String(localized: "Sa, 28.11.2026"), dueDate: String(localized: "Fr, 27.11.2026"))
}

extension PaymentLive {
    /// IosAbschlag.dc.html (docs/rechnungen.md): the „Bezahlt aus“ row of the demo's split.
    static let sampleSplit = String(localized: "Eigenkapital 7.360 € · Sparkasse 7.360 €")
}

/// „Abschlag“ in the app: the draft, the trade's award and firm, and the share the other installments plan.
struct PaymentLive {
    var draft: PaymentDraft
    var editing: Bool
    var awardCents: Int64?
    var firm: String?
    var otherBp: Int64 = 0
    /// docs/rechnungen.md (RE-D9): „Bezahlt aus“ for a saved, paid installment of a project with committed sources.
    var splitSummary: String?
}

// MARK: - Abschläge (screen 61)

struct PaymentsScreen: View {
    let trade: TradeCost
    /// docs/rechnungen.md: the Geldquellen the rows' splits name.
    var sources: [FundingRecord] = []
    var onAction: (CostAction) -> Void = { _ in }

    var body: some View {
        let award = trade.awardCents ?? 0
        let paid = trade.paidInstallmentsCents
        let final = trade.kind == .paid ? trade.cents : nil
        ZStack(alignment: .bottom) {
            Tokens.bg.color
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 14) {
                    BackBar(label: CostCopy.title, action: { onAction(.back) })
                    VStack(alignment: .leading, spacing: 2) {
                        Text(trade.name).interText(32, .bold, tracking: -0.6).browserLineBox(32).accessibilityAddTraits(.isHeader)
                        Text(CostCopy.paymentsSubtitle(trade.offerFirm, CostModel.sum(award)))
                            .interText(13, .semibold).browserLineBox(13).foregroundStyle(Tokens.muted.color)
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(CostCopy.paidSoFar).interText(13, .semibold).browserLineBox(13).foregroundStyle(Tokens.muted.color)
                            Text(CostModel.sum(paid)).interText(30, .bold, tracking: -0.6).browserLineBox(30).accessibilityIdentifier("payments.paid")
                            Text(CostCopy.paidShare(wholePercent(trade.paidBp), trade.payments.filter(\.paid).count, trade.payments.count))
                                .interText(13, .regular).browserLineBox(13).foregroundStyle(Tokens.muted.color)
                        }
                        GeometryReader { proxy in
                            Tokens.accent.color.frame(width: proxy.size.width * min(max(Double(trade.paidBp) / 10_000, 0), 1))
                        }
                        .frame(height: 10)
                        .background(Tokens.track.home.color)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                        .accessibilityHidden(true)
                        // AZ-A2: with a final price the rest is the final payment (final − paid), else award − paid.
                        HStack(spacing: 8) {
                            Text(CostCopy.stillOpen).interText(15, .regular).browserLineBox(15).frame(maxWidth: .infinity, alignment: .leading)
                            Text(CostModel.sum(max(0, (final ?? award) - paid))).interText(15, .semibold).browserLineBox(15)
                                .accessibilityIdentifier("payments.open")
                        }
                        .frame(minHeight: 26)
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 18))
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(CostCopy.payments).interText(20, .bold).browserLineBox(20).accessibilityAddTraits(.isHeader)
                            Spacer(minLength: 0)
                            Text(CostCopy.planned(wholePercent(trade.plannedBp))).interText(14, .regular).browserLineBox(14)
                                .foregroundStyle(Tokens.muted.color).accessibilityIdentifier("payments.planned")
                        }
                        if !trade.payments.isEmpty {
                            VStack(spacing: 0) {
                                ForEach(Array(trade.payments.enumerated()), id: \.offset) { index, payment in
                                    row(payment, award: trade.awardCents, divider: index > 0)
                                }
                            }
                            .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 18))
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                        }
                    }
                    Button { onAction(.finalPrice) } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(CostCopy.finalRow).interText(16, .semibold).browserLineBox(16)
                                Text(final.map { CostCopy.finalRowSub(CostModel.sum($0 - paid)) } ?? CostCopy.finalRowSub)
                                    .interText(13, .regular).browserLineBox(13).foregroundStyle(Tokens.muted.color)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            Text(final.map(CostModel.sum) ?? CostCopy.badgeOpen).interText(15, final == nil ? .regular : .semibold).browserLineBox(15)
                                .foregroundStyle((final == nil ? Tokens.muted : Tokens.text).color)
                            Icon(.chevronRightW22, size: 16, color: Tokens.muted.color)
                        }
                        .padding(EdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14))
                        .frame(minHeight: 58)
                        .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 18))
                        .contentShape(Rectangle())
                        .accessibilityElement(children: .combine)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("payments.final")
                    M10Note(text: CostCopy.paymentsNote)
                }
                .padding(EdgeInsets(top: 50, leading: 20, bottom: 120, trailing: 20))
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
            CostButtonBar(label: CostCopy.paymentAdd, icon: .plusW24, identifier: "payments.add") { onAction(.addPayment) }
        }
        .foregroundStyle(Tokens.text.color)
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.payments")
    }

    private func row(_ payment: PaymentRecord, award: Int64?, divider: Bool) -> some View {
        Button { onAction(.payment(payment.id)) } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill((payment.paid ? Tokens.ok.core : Tokens.surface).color)
                    Circle().strokeBorder((payment.paid ? Tokens.ok.core : Tokens.off).color, lineWidth: 2)
                    if payment.paid { Icon(.checkW35, size: 13, color: Tokens.surface.color) }
                }
                .frame(width: 26, height: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text(payment.title).interText(16, .semibold).browserLineBox(16)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        if let invoice = payment.invoiceCents, abs(invoice - payment.cents(award)) > InvoiceModel.toleranceCents {
                            Icon(.alertTriangleW22, size: 13, color: Tokens.wFg.core.color).accessibilityLabel(CostCopy.invoiceHint)
                        }
                        Text(CostCopy.paymentSub(
                            payment.percentBp.map(CostModel.percent) ?? CostCopy.fixedShare, payment.paidAt.map(CostModel.date),
                            due: payment.dueDate.map(CostModel.date),
                            groups: payment.paid ? InvoiceModel.splitGroups(payment.splits, sources: sources) : nil,
                            invoice: payment.invoiceCents.map(CostModel.sum)))
                            .interText(13, .regular, lines: .greedy).foregroundStyle(Tokens.muted.color)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(CostModel.sum(payment.cents(award))).interText(15, .semibold).browserLineBox(15)
                    .foregroundStyle((payment.paid ? Tokens.text : Tokens.muted).color).fixedSize()
                Icon(.chevronRightW22, size: 16, color: Tokens.muted.color)
            }
            .padding(EdgeInsets(top: 10, leading: 14, bottom: 10, trailing: 14))
            .frame(minHeight: 62)
            .overlay(alignment: .top) { if divider { Rectangle().fill(Tokens.border.color).frame(height: 1) } }
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("payments.row.\(payment.id)")
    }
}

// MARK: - Abschlag (screen 62)

struct PaymentScreen: View {
    /// `nil`: the prototype's sample (snapshots).
    var live: PaymentLive?
    var onAction: (CostAction) -> Void = { _ in }

    @State private var draft: PaymentDraft
    @State private var confirmingDelete = false
    /// docs/ux-review-feedback.md FB-18a/b: „Wofür?“, the share or amount and (when paid) „Bezahlt am“ are required.
    @FocusState private var focused: String?
    @State private var checks = FieldChecks()

    private var errors: FieldErrors {
        [("payment.title", FieldRules.required(draft.title, FieldRules.Copy.paymentTitle)),
         ("payment.value", draft.fixed ? FieldRules.amount(draft.value) : FieldRules.share(draft.value)),
         ("payment.paidAt", draft.paid ? FieldRules.date(draft.paidAt) : nil)]
    }

    private func error(_ id: String) -> String? { live == nil ? nil : checks.error(id, in: errors) }

    init(live: PaymentLive?, onAction: @escaping (CostAction) -> Void = { _ in }) {
        self.live = live
        self.onAction = onAction
        _draft = State(initialValue: live?.draft ?? .sample)
    }

    var body: some View {
        let award = live == nil ? FinalPriceModel.sample.offerCents : live?.awardCents
        let firm = live == nil ? FinalPriceModel.sample.firm : live?.firm
        let record = PaymentRecord(
            id: "", tradeId: "", title: draft.title,
            percentBp: draft.fixed ? nil : CostModel.parsePercent(draft.value),
            amountCents: draft.fixed ? CostModel.parseInput(draft.value) : nil)
        M10Frame(screen: .abschlag) {
            BackBar.modal(
                cancel: CostCopy.cancel, title: CostCopy.paymentTitle, confirm: CostCopy.save, onCancel: { onAction(.back) },
                onConfirm: live == nil ? nil : {
                    checks.check(errors, focus: { focused = $0 == "payment.paidAt" ? nil : $0 }) { onAction(.savePayment(draft)) }
                },
                cancelIdentifier: "m10.cancel", confirmIdentifier: "payment.save")
            VStack(alignment: .leading, spacing: 8) {
                label(CostCopy.paymentField)
                field($draft.title, label: CostCopy.paymentField, identifier: "payment.title", keyboard: .default)
                if let error = error("payment.title") { FieldError(error) }
                FlowLayout(spacing: 8, lineSpacing: 8) {
                    ForEach(Array(CostCopy.paymentChips.enumerated()), id: \.offset) { index, chip in
                        let selected = draft.title == chip
                        Button { if live != nil { draft.title = chip } } label: {
                            Text(chip).interText(14, selected ? .semibold : .regular).browserLineBox(14)
                                .foregroundStyle((selected ? Tokens.aFg : Tokens.text).color)
                                .padding(.horizontal, 12)
                                .frame(height: 34)
                                .background((selected ? Tokens.aSoft : Tokens.bg).color, in: Capsule())
                                .overlay { if !selected { Capsule().strokeBorder(Tokens.fieldBorder.color, lineWidth: 1) } }
                                .fixedSize()
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("payment.chip.\(index)")
                    }
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                label(CostCopy.fieldAmount)
                SegmentedControl(
                    segments: [CostCopy.modePercent, CostCopy.modeFixed], selection: draft.fixed ? 1 : 0, height: .medium,
                    background: .seg, accessibilityLabel: CostCopy.paymentAs,
                    identifiers: ["payment.mode.percent", "payment.mode.fixed"],
                    onSelect: { if live != nil { draft.fixed = $0 == 1 } })
                field($draft.value, label: draft.fixed ? CostCopy.fieldAmount : CostCopy.fieldShare, identifier: "payment.value", keyboard: .decimalPad)
                if let error = error("payment.value") { FieldError(error) }
                if let award {
                    let converted = draft.fixed
                        ? record.amountCents.map { _ in wholePercent(record.shareBp(award)) }
                        : record.percentBp.map { _ in CostModel.sum(record.cents(award)) }
                    if let converted {
                        Text(CostCopy.shareOf(converted, CostModel.sum(award), firm)).interText(13, .regular).browserLineBox(13)
                            .foregroundStyle(Tokens.muted.color).accessibilityIdentifier("payment.converted")
                    }
                    let total = (live?.otherBp ?? 0) + record.shareBp(award)
                    if live != nil, total > 10_000 {
                        M10Note(text: CostCopy.overPlanned(wholePercent(total)), tone: .warn).accessibilityIdentifier("payment.over")
                    }
                }
            }
            VStack(spacing: 0) {
                dueRow
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(CostCopy.paidSwitch).interText(16, .regular).browserLineBox(16)
                        Text(CostCopy.paidSwitchSub).interText(13, .regular, lineHeight: .factor(1.35), lines: .greedy)
                            .foregroundStyle(Tokens.muted.color)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    IosToggle(isOn: draft.paid, accessibilityLabel: CostCopy.paidSwitch) { if live != nil { draft.paid.toggle() } }
                        .accessibilityIdentifier("payment.paid")
                }
                .padding(EdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14))
                .frame(minHeight: 58)
                .overlay(alignment: .top) { Rectangle().fill(Tokens.border.color).frame(height: 1) }
                if draft.paid {
                    HStack(spacing: 12) {
                        Text(FieldMark.label(CostCopy.paidAt, required: true)).interText(16, .regular).browserLineBox(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityLabel(CostCopy.paidAt)
                        if live != nil {
                            // UX-5: the system date picker; the text keeps its look.
                            DateEntryButton(
                                title: CostCopy.paidAt, entry: .day(removable: false), text: $draft.paidAt,
                                identifier: "payment.paidAt"
                            ) {
                                Text(draft.paidAt).interText(15, .regular)
                                    .foregroundStyle((error("payment.paidAt") == nil ? Tokens.muted : Tokens.danger).color)
                                    .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                            }
                            .accessibilityHint(error("payment.paidAt") ?? "")
                        } else {
                            Text(draft.paidAt).interText(15, .regular).browserLineBox(15).foregroundStyle(Tokens.muted.color)
                        }
                    }
                    .padding(EdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14))
                    .frame(minHeight: 46)
                    .overlay(alignment: .top) { Rectangle().fill(Tokens.border.color).frame(height: 1) }
                    if let summary = live == nil ? PaymentLive.sampleSplit : live?.splitSummary {
                        Button { if live != nil { onAction(.paySplit) } } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(CostCopy.paidFrom).interText(16, .regular).browserLineBox(16)
                                    Text(summary).interText(13, .regular, lines: .greedy).foregroundStyle(Tokens.muted.color)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                Icon(.chevronRightW22, size: 16, color: Tokens.muted.color)
                            }
                            .padding(EdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14))
                            .frame(minHeight: 58)
                            .overlay(alignment: .top) { Rectangle().fill(Tokens.border.color).frame(height: 1) }
                            .contentShape(Rectangle())
                            .accessibilityElement(children: .combine)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("payment.split")
                    }
                }
            }
            .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 16))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            if let error = error("payment.paidAt") { FieldError(error).padding(.top, -8) }
            M10Note(text: CostCopy.paymentNote)
                .onChange(of: focused) { old, _ in checks.leave(old) }
            if live?.editing == true {
                Button { confirmingDelete = true } label: {
                    Text(CostCopy.delete).interText(17, .regular).browserLineBox(17).foregroundStyle(Tokens.danger.color)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("payment.delete")
            }
        }
        // FE-4: „Fällig am“ moved „Bezahlt“ under the decimal keyboard (the frame ignores the keyboard's safe area);
        // dragging the form puts the keyboard away.
        .scrollDismissesKeyboard(.immediately)
        .alert(CostCopy.deletePaymentTitle, isPresented: $confirmingDelete) {
            Button(CostCopy.delete, role: .destructive) { onAction(.deletePayment) }
                .accessibilityIdentifier("payment.delete.confirm")
            Button(CostCopy.deleteCancel, role: .cancel) {}
        }
    }

    /// FE-4 (IosAbschlag:66-69): „Fällig am“ 16 `text`, the date 15 `muted` („Optional“ without one), min 46,
    /// padding 8 14. The day picker with „Entfernen“; no check against „Bezahlt am“.
    private var dueRow: some View {
        let shown = draft.dueDate.isEmpty ? CostCopy.optionalValue : draft.dueDate
        return HStack(spacing: 12) {
            Text(CostCopy.dueAt).interText(16, .regular).browserLineBox(16).frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityHidden(true)
            if live != nil {
                DateEntryButton(title: CostCopy.dueAt, entry: .day(removable: true), text: $draft.dueDate, identifier: "payment.dueDate") {
                    Text(shown).interText(15, .regular).foregroundStyle(Tokens.muted.color)
                        .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                }
                .accessibilityValue(shown)
            } else {
                Text(shown).interText(15, .regular).browserLineBox(15).foregroundStyle(Tokens.muted.color)
                    .accessibilityLabel("\(CostCopy.dueAt), \(shown)")
            }
        }
        .padding(EdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14))
        .frame(minHeight: 46)
    }

    /// FB-18a: both labels name required fields.
    private func label(_ text: String) -> some View {
        Text(FieldMark.label(text, required: true)).interText(13, .semibold).browserLineBox(13).foregroundStyle(Tokens.muted.color)
            .accessibilityLabel(text)
    }

    @ViewBuilder
    private func field(_ text: Binding<String>, label: String, identifier: String, keyboard: UIKeyboardType) -> some View {
        Group {
            if live != nil {
                TextField("", text: text)
                    .font(.inter(16, .regular))
                    .keyboardType(keyboard)
                    .autocorrectionDisabled()
                    .focused($focused, equals: identifier)
                    .accessibilityLabel(label)
                    .accessibilityHint(error(identifier) ?? "")
                    .accessibilityIdentifier(identifier)
            } else {
                Text(text.wrappedValue).interText(16, .regular).browserLineBox(16)
            }
        }
        .foregroundStyle(Tokens.text.color)
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
        .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(FieldMark.border(Tokens.fieldBorder, error: error(identifier)).color, lineWidth: 1))
    }
}
