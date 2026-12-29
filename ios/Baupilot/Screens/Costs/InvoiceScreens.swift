import SwiftUI

// docs/rechnungen.md: screen 71 „Rechnung prüfen“ (IosRechnungPruefen.dc.html) and 72 „Bezahlt aus“
// (IosBezahltAus.dc.html).

/// What screen 71 holds: the amount as typed and the chosen „Gehört zu“.
struct InvoiceDraft: Equatable, Sendable {
    var amount = ""
    var target = InvoiceTarget.new
}

/// Screen 71 in the app: the invoice document, its trade (with installments and award) and what the PDF said.
struct InvoiceLive {
    var documentId: String
    var title: String
    var tradeName: String
    var trade: TradeCost?
    var draft: InvoiceDraft
    /// The amount came from the PDF in this session (AA, „Aus dem PDF übernommen …“).
    var fromPdf = false
    /// The firm read from the PDF in this session (RE-D10).
    var readFirm: String?

    /// IosRechnungPruefen.dc.html: the demo's „2. Abschlagsrechnung“ read from a PDF, against „Nach Abnahme“.
    static let sample = InvoiceLive(
        documentId: "doc-invoice-windows-2", title: String(localized: "2. Abschlagsrechnung"), tradeName: String(localized: "Fenster & Türen"),
        trade: .paymentsSample, draft: InvoiceDraft(amount: "18.400 €", target: .payment("pay-windows-3")), fromPdf: true,
        readFirm: String(localized: "Fensterbau Weber"))
}

/// Screen 71 in the app: what is paid, the committed sources with their prefill, and whether it is paid already.
struct PayLive {
    var title: String
    var cents: Int64
    var paidAt: String
    var sources: [SplitSource]
    var paid = false

    /// IosBezahltAus.dc.html: the 18.400 € invoice, changed by hand to 50/50 (RE-D11).
    static let sample = PayLive(
        title: String(localized: "2. Abschlagsrechnung"), cents: 1_840_000, paidAt: String(localized: "Sa, 26.12.2026"),
        sources: [
            SplitSource(source: FundingRecord.demo[0], availableCents: 5_484_000, prefillCents: 920_000),
            SplitSource(source: FundingRecord.demo[1], availableCents: 37_264_000, prefillCents: 920_000),
            SplitSource(source: FundingRecord.demo[2], availableCents: 6_200_000, prefillCents: 0),
        ])
}

extension FundingRecord {
    /// The demo's Geldquellen (fixtures/baupilot.json `costs.funding`), for the samples of 61, 62 and 71.
    static let demo = [
        FundingRecord(id: "fund-own", kind: "own", title: String(localized: "Eigenkapital"), amountCents: 25_000_000, committed: true),
        FundingRecord(
            id: "fund-sparkasse", kind: "loan", title: String(localized: "Sparkasse Baudarlehen"), amountCents: 38_000_000, committed: true,
            interestBp: 345, drawnCents: 0, freeUntil: "2027-02-15"),
        FundingRecord(id: "fund-kfw", kind: "kfw", title: String(localized: "KfW 297"), amountCents: 6_200_000, committed: true, interestBp: 110, drawnCents: 0),
        FundingRecord(id: "fund-parents", kind: "private", title: String(localized: "Eltern"), amountCents: 2_000_000, committed: false),
    ]
}

/// The modal header of 71/72: „Abbrechen“ left, the title centred, nothing right.
private struct InvoiceHeader: View {
    let title: String
    let onCancel: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Button(action: onCancel) {
                Text(CostCopy.cancel).interText(17, .regular).browserLineBox(17).foregroundStyle(Tokens.accent.color)
                    .frame(minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("m10.cancel")
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(title).interText(17, .semibold).browserLineBox(17).fixedSize().layoutPriority(1).accessibilityAddTraits(.isHeader)
            Color.clear.frame(maxWidth: .infinity, maxHeight: 1)
        }
        .frame(height: 44)
    }
}

/// The bottom bar of 71/72: the accent button and a text button below.
private struct InvoiceBar: View {
    let primary: String
    let secondary: String
    var primaryEnabled = true
    let onPrimary: () -> Void
    let onSecondary: () -> Void
    var identifiers = ("invoice.pay", "invoice.save")

    var body: some View {
        VStack(spacing: 4) {
            Button(action: onPrimary) {
                Text(primary).interText(17, .semibold).browserLineBox(17).foregroundStyle(Tokens.onAccent.color)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(Tokens.accent.color.opacity(primaryEnabled ? 1 : 0.4), in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            .disabled(!primaryEnabled)
            .accessibilityIdentifier(identifiers.0)
            Button(action: onSecondary) {
                Text(secondary).interText(17, .regular).browserLineBox(17).foregroundStyle(Tokens.accent.color)
                    .frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(identifiers.1)
        }
        .padding(EdgeInsets(top: 12, leading: 20, bottom: 34, trailing: 20))
        .background(Tokens.bar.color)
        .overlay(alignment: .top) { Rectangle().fill(Tokens.border.color).frame(height: 1) }
    }
}

// MARK: - Rechnung prüfen (screen 71)

struct InvoiceScreen: View {
    /// `nil`: the prototype's sample (snapshots).
    var live: InvoiceLive?
    var onAction: (CostAction) -> Void = { _ in }

    @State private var draft: InvoiceDraft

    init(live: InvoiceLive?, onAction: @escaping (CostAction) -> Void = { _ in }) {
        self.live = live
        self.onAction = onAction
        _draft = State(initialValue: (live ?? .sample).draft)
    }

    var body: some View {
        let model = live ?? .sample
        let cents = CostModel.parseInput(draft.amount)
        let checks = cents.map { InvoiceModel.checks(trade: model.trade, target: draft.target, invoiceCents: $0, readFirm: model.readFirm) } ?? []
        let firm = model.trade?.offerFirm ?? model.readFirm
        M10Frame(screen: .rechnungPruefen, content: {
            InvoiceHeader(title: CostCopy.invoiceTitle, onCancel: { onAction(.back) })
            VStack(alignment: .leading, spacing: 2) {
                Text(model.title).interText(22, .bold, tracking: -0.3, lines: .greedy).browserLineBox(22).accessibilityAddTraits(.isHeader)
                Text(([model.tradeName] + [firm].compactMap { $0 }).joined(separator: " · "))
                    .interText(13, .semibold, lines: .greedy).browserLineBox(13).foregroundStyle(Tokens.muted.color)
            }
            VStack(alignment: .leading, spacing: 8) {
                label(CostCopy.invoiceAmount)
                Group {
                    if live != nil {
                        TextField("", text: $draft.amount)
                            .font(.inter(16, .regular))
                            .keyboardType(.decimalPad)
                            .autocorrectionDisabled()
                            .accessibilityLabel(CostCopy.invoiceAmount)
                            .accessibilityIdentifier("invoice.amount")
                    } else {
                        Text(draft.amount).interText(16, .regular).browserLineBox(16)
                    }
                }
                .foregroundStyle(Tokens.text.color)
                .padding(.horizontal, 15)
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Tokens.fieldBorder.color, lineWidth: 1))
                if model.fromPdf {
                    Text(CostCopy.invoiceFromPdf).interText(13, .regular).browserLineBox(13).foregroundStyle(Tokens.muted.color)
                        .accessibilityIdentifier("invoice.fromPdf")
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                label(CostCopy.invoiceBelongs)
                FlowLayout(spacing: 8, lineSpacing: 8) {
                    ForEach(Array(InvoiceModel.chips(trade: model.trade, documentId: model.documentId).enumerated()), id: \.offset) { index, chip in
                        let on = chip.target == draft.target
                        Button { if live != nil { draft.target = chip.target } } label: {
                            Text(chip.label).interText(14, on ? .semibold : .regular).browserLineBox(14)
                                .fixedSize()
                                .foregroundStyle((on ? Tokens.aFg : Tokens.text).color)
                                .padding(.horizontal, on ? 12 : 13)
                                .frame(height: 34)
                                .background((on ? Tokens.aSoft : Tokens.bg).color, in: Capsule())
                                .overlay { if !on { Capsule().strokeBorder(Tokens.fieldBorder.color, lineWidth: 1) } }
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? .isSelected : [])
                        .accessibilityIdentifier("invoice.chip.\(index)")
                    }
                }
            }
            if !checks.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    label(CostCopy.invoiceCheck)
                    ForEach(Array(checks.enumerated()), id: \.offset) { index, check in
                        HStack(alignment: .top, spacing: 10) {
                            Icon(check.ok ? .checkCircleW24 : .alertTriangleW22, size: 20, color: (check.ok ? Tokens.ok.core : Tokens.wFg.core).color)
                            GreedyLabel(text: check.text, size: 15, weight: .regular, color: Tokens.text, lineHeight: .factor(1.35))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("invoice.check.\(index)")
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 16))
            }
            if checks.contains(where: { !$0.ok }) {
                M10Note(text: CostCopy.invoiceHint, tone: .warn).accessibilityIdentifier("invoice.hint")
            }
        }, bottom: {
            InvoiceBar(
                primary: CostCopy.invoiceMarkPaid, secondary: CostCopy.invoiceSaveOnly,
                onPrimary: { if live != nil { onAction(.invoiceSave(draft, pay: true)) } },
                onSecondary: { if live != nil { onAction(.invoiceSave(draft, pay: false)) } })
        })
    }

    private func label(_ text: String) -> some View {
        Text(text).interText(13, .semibold).browserLineBox(13).foregroundStyle(Tokens.muted.color)
    }
}

// MARK: - Bezahlt aus (screen 72)

struct PayScreen: View {
    /// `nil`: the prototype's sample (snapshots).
    var live: PayLive?
    var onAction: (CostAction) -> Void = { _ in }

    @State private var paidAt: String
    @State private var amounts: [String]
    /// The amount field being typed in; leaving it writes the amount as „9.200 €“ (RE-I8).
    @FocusState private var focused: Int?

    init(live: PayLive?, onAction: @escaping (CostAction) -> Void = { _ in }) {
        self.live = live
        self.onAction = onAction
        let model = live ?? .sample
        _paidAt = State(initialValue: model.paidAt)
        _amounts = State(initialValue: model.sources.map { CostModel.field($0.prefillCents) })
    }

    var body: some View {
        let model = live ?? .sample
        let parts = model.sources.enumerated().map { ($0.element.source, CostModel.parseInput(amounts[safe: $0.offset] ?? "") ?? 0) }
        let distributed = parts.reduce(0) { $0 + $1.1 }
        let balanced = model.sources.isEmpty || distributed == model.cents
        M10Frame(screen: .bezahltAus, content: {
            InvoiceHeader(title: CostCopy.payTitle, onCancel: { onAction(.back) })
            Text(CostCopy.paySubtitle(model.title, CostModel.sum(model.cents)))
                .interText(13, .semibold, lines: .greedy).browserLineBox(13).foregroundStyle(Tokens.muted.color)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, -10)
            HStack(spacing: 12) {
                Text(CostCopy.paidAt).interText(16, .regular).browserLineBox(16).frame(maxWidth: .infinity, alignment: .leading)
                if live != nil {
                    TextField("", text: $paidAt)
                        .font(.inter(15, .regular))
                        .foregroundStyle(Tokens.muted.color)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.numbersAndPunctuation)
                        .accessibilityLabel(CostCopy.paidAt)
                        .accessibilityIdentifier("pay.paidAt")
                } else {
                    Text(paidAt).interText(15, .regular).browserLineBox(15).foregroundStyle(Tokens.muted.color)
                }
            }
            .padding(EdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14))
            .frame(minHeight: 46)
            .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 16))
            if model.sources.isEmpty {
                M10Note(text: CostCopy.payNoSources).accessibilityIdentifier("pay.noSources")
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text(CostCopy.sources).interText(20, .bold).browserLineBox(20).accessibilityAddTraits(.isHeader)
                    VStack(spacing: 0) {
                        ForEach(Array(model.sources.enumerated()), id: \.offset) { index, row in
                            sourceRow(row, index: index)
                        }
                    }
                    .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 18))
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    HStack(spacing: 8) {
                        Text(CostCopy.distributed).interText(15, .regular).browserLineBox(15).foregroundStyle(Tokens.muted.color)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Group {
                            if distributed == model.cents {
                                Text(CostCopy.distributedOf(CostModel.sum(distributed), CostModel.sum(model.cents)))
                            } else if distributed < model.cents {
                                Text(CostCopy.distributeRest(CostModel.sum(model.cents - distributed))).foregroundStyle(Tokens.danger.color)
                            } else {
                                Text(CostCopy.distributeOver(CostModel.sum(distributed - model.cents))).foregroundStyle(Tokens.danger.color)
                            }
                        }
                        .font(.inter(15, .semibold))
                        .accessibilityIdentifier("pay.distributed")
                    }
                    .padding(.horizontal, 4)
                }
                if let saving = InvoiceModel.savingText(parts) {
                    HStack(alignment: .top, spacing: 10) {
                        Icon(.checkCircleW24, size: 20, color: Tokens.oFg.color)
                        Text(saving).interText(14, .regular, lineHeight: .factor(1.4), lines: .greedy)
                            .foregroundStyle(Tokens.oFg.color)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(EdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14))
                    .background(Tokens.oSoft.color, in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("pay.saving")
                }
            }
            if live?.paid == true {
                Button { onAction(.payReopen) } label: {
                    Text(CostCopy.payReopen).interText(17, .regular).browserLineBox(17).foregroundStyle(Tokens.danger.color)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("pay.reopen")
            }
        }, bottom: {
            InvoiceBar(
                primary: CostCopy.paySave, secondary: CostCopy.cancel, primaryEnabled: live == nil || balanced,
                onPrimary: { if live != nil { onAction(.paySave(paidAt: paidAt, amounts: amounts)) } },
                onSecondary: { onAction(.back) }, identifiers: ("pay.save", "pay.cancel"))
        })
        .onChange(of: focused) { left, _ in
            guard let left, left < amounts.count else { return }
            let text = amounts[left].trimmingCharacters(in: .whitespaces)
            amounts[left] = text.isEmpty ? CostModel.field(0) : CostModel.parseInput(text).map(CostModel.field) ?? text
        }
        // A prefilled amount is replaced, not appended to, when typed into.
        .onReceive(NotificationCenter.default.publisher(for: UITextField.textDidBeginEditingNotification)) { note in
            let field = note.object as? UITextField
            DispatchQueue.main.async { field?.selectAll(nil) }
        }
    }

    private func sourceRow(_ row: SplitSource, index: Int) -> some View {
        let kind = FundingKind(rawValue: row.source.kind) ?? .other
        let left = CostModel.sum(max(0, row.availableCents))
        let value = amounts[safe: index] ?? ""
        let zero = (CostModel.parseInput(value) ?? 0) == 0
        return HStack(spacing: 10) {
            Icon(kind.icon, size: 22, color: Tokens.accent.color)
            VStack(alignment: .leading, spacing: 2) {
                Text(row.source.title).interText(15, .semibold, lines: .greedy).browserLineBox(15)
                Text(row.source.isLoan ? CostCopy.loanLeftSub(left) : CostCopy.ownLeftSub(left))
                    .interText(13, .regular, lines: .greedy).browserLineBox(13).foregroundStyle(Tokens.muted.color)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Group {
                if live != nil {
                    TextField("", text: Binding(get: { amounts[safe: index] ?? "" }, set: { if index < amounts.count { amounts[index] = $0 } }))
                        .font(.inter(16, .regular))
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.decimalPad)
                        .accessibilityLabel(row.source.title)
                        .accessibilityIdentifier("pay.amount.\(index)")
                        .focused($focused, equals: index)
                } else {
                    Text(value).interText(16, .regular).browserLineBox(16)
                }
            }
            .foregroundStyle((zero ? Tokens.muted : Tokens.text).color)
            .padding(.horizontal, 11)
            .frame(width: 96, height: 40, alignment: .trailing)
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Tokens.fieldBorder.color, lineWidth: 1))
        }
        .padding(EdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14))
        .frame(minHeight: 64)
        .overlay(alignment: .top) { if index > 0 { Rectangle().fill(Tokens.border.color).frame(height: 1) } }
    }
}
