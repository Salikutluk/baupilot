import SwiftUI

// docs/finanzierung.md: screen 56 „Finanzierung“ (IosBudget.dc.html) and 64 „Geldquelle“ (IosGeldquelle.dc.html).

/// What „Geldquelle“ starts with; amounts as typed („380.000 €“), `freeUntil` „15.02.2027“.
struct FundingDraft: Equatable {
    var kind = FundingKind.loan
    var title = ""
    var amount = ""
    var committed = true
    var drawn = ""
    var interest = ""
    var freeUntil = ""

    static func of(_ source: FundingRecord) -> FundingDraft {
        FundingDraft(
            kind: FundingKind(rawValue: source.kind) ?? .other, title: source.title, amount: CostCopy.estimate(source.amountCents),
            committed: source.committed, drawn: source.drawnCents.map(CostCopy.estimate) ?? "",
            interest: source.interestBp.map(CostModel.percent) ?? "", freeUntil: source.freeUntil.map(CostModel.date) ?? "")
    }

    /// IosGeldquelle.dc.html.
    static let sample = FundingDraft(
        kind: .loan, title: String(localized: "Sparkasse Baudarlehen"), amount: "380.000 €", committed: true, drawn: "0 €", interest: "3,45 %",
        freeUntil: "15.02.2027")
}

/// „Geldquelle“ in the app: the draft and whether an existing source is edited.
struct FundingLive {
    var draft: FundingDraft
    var editing: Bool
}

extension FundingKind {
    /// The row icon of screen 56.
    var icon: BaupilotIcon {
        switch self {
        case .own: .euro
        case .loan: .building
        case .kfw: .home
        case .grant: .contract
        case .private: .userProfile
        case .other: .receipt
        }
    }
}

extension View {
    /// FI-I3 (as Android KO-A9): the template is rendered at 3x, where Chrome rounds Inter's ascent and descent in
    /// device pixels; a one-line `line-height: normal` box is then up to ⅓ pt off the 1x box of `InterMetrics`
    /// (13 px: 47 instead of 48 device pixels). Only on the Finanzierung screens; the design system is unchanged.
    /// The baseline moves with Blink's rule (`InterMetrics.baselineOffset`) applied in device pixels.
    func browserLineBox(_ size: CGFloat) -> some View {
        let ascent = (InterMetrics.ascender * size * 3 / InterMetrics.unitsPerEm).rounded()
        let descent = (InterMetrics.descender * size * 3 / InterMetrics.unitsPerEm).rounded()
        let shrunk = descent < InterMetrics.descender * size * 3 / InterMetrics.unitsPerEm
        let baseline = (shrunk ? ascent - 1 : ascent) / 3
        let top = baseline - InterMetrics.baselineOffset(size)
        return padding(EdgeInsets(top: top, leading: 0, bottom: (ascent + descent) / 3 - InterMetrics.lineBox(size) - top, trailing: 0))
    }
}

// MARK: - Finanzierung (screen 56)

struct FundingScreen: View {
    let summary: CostSummary
    let projectLabel: String
    var onAction: (CostAction) -> Void = { _ in }

    var body: some View {
        ZStack(alignment: .bottom) {
            Tokens.bg.color
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 14) {
                    BackBar(label: CostCopy.title, action: { onAction(.back) })
                    VStack(alignment: .leading, spacing: 2) {
                        Text(CostCopy.funding).interText(32, .bold, tracking: -0.6).browserLineBox(32).accessibilityAddTraits(.isHeader)
                        Text(projectLabel).interText(13, .semibold).browserLineBox(13).foregroundStyle(Tokens.muted.color)
                    }
                    card
                    if summary.loanNext { M10Note(text: CostCopy.loanNextHint, tone: .warn).accessibilityIdentifier("funding.loanNext") }
                    if !summary.sources.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(CostCopy.sources).interText(20, .bold).browserLineBox(20).accessibilityAddTraits(.isHeader)
                            VStack(spacing: 0) {
                                ForEach(Array(summary.sources.enumerated()), id: \.offset) { index, source in
                                    row(source, divider: index > 0)
                                }
                            }
                            .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 18))
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                        }
                    }
                    M10Note(text: CostCopy.fundingHint)
                    Text(CostCopy.budgetNote).interText(13, .regular, lines: .greedy).foregroundStyle(Tokens.muted.color)
                        .padding(.horizontal, 4)
                }
                .padding(EdgeInsets(top: 50, leading: 20, bottom: 120, trailing: 20))
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
            CostButtonBar(label: CostCopy.fundingAdd, icon: .plusW24, identifier: "funding.add") { onAction(.addFunding) }
        }
        .foregroundStyle(Tokens.text.color)
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(M10Screen.budget.identifier)
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(CostCopy.committed).interText(13, .semibold).browserLineBox(13).foregroundStyle(Tokens.muted.color)
                Text(CostModel.sum(summary.committedCents)).interText(30, .bold, tracking: -0.6).browserLineBox(30)
                    .accessibilityIdentifier("funding.committed")
                if !summary.groups.isEmpty {
                    Text(summary.groups).interText(13, .regular, lines: .greedy).browserLineBox(13).foregroundStyle(Tokens.muted.color)
                }
            }
            VStack(spacing: 0) {
                ForEach(Array(cardRows.enumerated()), id: \.offset) { _, item in
                    HStack(spacing: 8) {
                        Text(item.0).interText(15, .regular).frame(maxWidth: .infinity, alignment: .leading)
                        Text(item.1).interText(15, .semibold).accessibilityIdentifier(item.2)
                    }
                    .frame(minHeight: 26)
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 18))
    }

    /// Label, value and identifier of the card rows; docs/rechnungen.md adds „Zinsen gespart (geschätzt)“ once a split
    /// saves interest.
    private var cardRows: [(String, String, String)] {
        var rows = [
            (CostCopy.planned, CostModel.sum(summary.plannedCents), "funding.planned"),
            (CostCopy.notDrawn, CostModel.sum(summary.notDrawnCents), "funding.notDrawn"),
            (CostCopy.ownLeft, CostModel.sum(summary.ownLeftCents), "funding.ownLeft"),
        ]
        if let saved = summary.interestSavedCents, saved > 0 {
            rows.append((CostCopy.interestSaved, CostCopy.interestSavedValue(CostModel.sum(saved)), "funding.saved"))
        }
        return rows
    }

    private func row(_ source: FundingRecord, divider: Bool) -> some View {
        Button { onAction(.funding(source.id)) } label: {
            HStack(spacing: 10) {
                Icon((FundingKind(rawValue: source.kind) ?? .other).icon, size: 22, color: Tokens.accent.color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(source.title).interText(16, .semibold, lines: .greedy)
                    Text(CostCopy.sourceSub(source, drawn: summary.drawnCents(of: source))).interText(13, .regular, lines: .greedy).foregroundStyle(Tokens.muted.color)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(CostModel.sum(source.amountCents)).interText(15, .semibold)
                    .foregroundStyle((source.committed ? Tokens.text : Tokens.muted).color).fixedSize()
                Icon(.chevronRightW22, size: 16, color: Tokens.muted.color)
            }
            .padding(EdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14))
            .frame(minHeight: 58)
            .overlay(alignment: .top) { if divider { Rectangle().fill(Tokens.border.color).frame(height: 1) } }
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("funding.row.\(source.id)")
    }
}

// MARK: - Geldquelle (screen 64)

struct FundingSourceScreen: View {
    /// `nil`: the prototype's sample (snapshots).
    var live: FundingLive?
    var onAction: (CostAction) -> Void = { _ in }

    @State private var draft: FundingDraft
    /// docs/ux-review-feedback.md FB-18: „Bezeichnung“ and „Betrag“ are required; „Abgerufen“ (loans) must be an amount.
    @FocusState private var focused: String?
    @State private var checks = FieldChecks()

    private var errors: FieldErrors {
        [("funding.title", FieldRules.required(draft.title, FieldRules.Copy.sourceTitle)),
         ("funding.amount", FieldRules.amount(draft.amount)),
         ("funding.drawn", draft.kind.isLoan ? FieldRules.amount(draft.drawn, optional: true) : nil)]
    }

    private func error(_ id: String) -> String? { live == nil ? nil : checks.error(id, in: errors) }

    init(live: FundingLive?, onAction: @escaping (CostAction) -> Void = { _ in }) {
        self.live = live
        self.onAction = onAction
        _draft = State(initialValue: live?.draft ?? .sample)
    }

    var body: some View {
        M10Frame(screen: .geldquelle) {
            BackBar.modal(
                cancel: CostCopy.cancel, title: CostCopy.sourceTitle, confirm: CostCopy.save, onCancel: { onAction(.back) },
                onConfirm: live == nil ? nil : { checks.check(errors, focus: { focused = $0 }) { onAction(.saveFunding(draft)) } },
                cancelIdentifier: "m10.cancel", confirmIdentifier: "funding.save")
            VStack(alignment: .leading, spacing: 8) {
                label(CostCopy.kind)
                chips(FundingKind.allCases.map(\.label), selected: draft.kind.label, prefix: "funding.kind") { index in
                    draft.kind = FundingKind.allCases[index]
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                label(CostCopy.fieldName, required: true)
                field($draft.title, label: CostCopy.fieldName, identifier: "funding.title", keyboard: .default)
                if let error = error("funding.title") { FieldError(error) }
                chips(draft.kind.suggestions, selected: draft.title, prefix: "funding.chip") { index in
                    draft.title = draft.kind.suggestions[index]
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                label(CostCopy.fieldAmount, required: true)
                field($draft.amount, label: CostCopy.fieldAmount, identifier: "funding.amount", keyboard: .decimalPad)
                if let error = error("funding.amount") { FieldError(error) }
                SegmentedControl(
                    segments: [CostCopy.committed, CostCopy.planned], selection: draft.committed ? 0 : 1, height: .medium,
                    background: .seg, accessibilityLabel: CostCopy.commitAs,
                    identifiers: ["funding.mode.committed", "funding.mode.planned"],
                    onSelect: { if live != nil { draft.committed = $0 == 0 } })
            }
            if draft.kind.isLoan {
                VStack(spacing: 0) {
                    loanRow(CostCopy.fieldDrawn, $draft.drawn, identifier: "funding.drawn", keyboard: .decimalPad, divider: false)
                    loanRow(CostCopy.fieldInterest, $draft.interest, identifier: "funding.interest", keyboard: .decimalPad, divider: true)
                    loanRow(CostCopy.fieldFree, $draft.freeUntil, identifier: "funding.freeUntil", keyboard: .numbersAndPunctuation, divider: true)
                }
                .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 16))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                if let error = error("funding.drawn") { FieldError(error).padding(.top, -8) }
            }
            M10Note(text: CostCopy.sourceNote)
                .onChange(of: focused) { old, _ in checks.leave(old) }
            if live?.editing == true {
                Button { onAction(.deleteFunding) } label: {
                    Text(CostCopy.delete).interText(17, .regular).foregroundStyle(Tokens.danger.color)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("funding.delete")
            }
        }
    }

    /// FB-18a: a required field's label carries „ *“.
    private func label(_ text: String, required: Bool = false) -> some View {
        Text(FieldMark.label(text, required: required)).interText(13, .semibold).browserLineBox(13).foregroundStyle(Tokens.muted.color)
            .accessibilityLabel(text)
    }

    /// The chips of IosGeldquelle (as IosAbschlag): 34 high, the selected one in `aSoft`.
    private func chips(_ labels: [String], selected: String, prefix: String, onTap: @escaping (Int) -> Void) -> some View {
        FlowLayout(spacing: 8, lineSpacing: 8) {
            ForEach(Array(labels.enumerated()), id: \.offset) { index, chip in
                let on = selected == chip
                Button { if live != nil { onTap(index) } } label: {
                    Text(chip).interText(14, on ? .semibold : .regular)
                        .fixedSize()
                        .foregroundStyle((on ? Tokens.aFg : Tokens.text).color)
                        // CSS `padding: 0 12px` plus the 1 px border of an unselected chip.
                        .padding(.horizontal, on ? 12 : 13)
                        .frame(height: 34)
                        .background((on ? Tokens.aSoft : Tokens.bg).color, in: Capsule())
                        .overlay { if !on { Capsule().strokeBorder(Tokens.fieldBorder.color, lineWidth: 1) } }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
                .accessibilityIdentifier("\(prefix).\(index)")
            }
        }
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
                Text(text.wrappedValue).interText(16, .regular)
            }
        }
        .foregroundStyle(Tokens.text.color)
        // CSS `padding: 0 14px` inside the 1 px border.
        .padding(.horizontal, 15)
        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
        .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(FieldMark.border(Tokens.fieldBorder, error: error(identifier)).color, lineWidth: 1))
    }

    private func loanRow(
        _ title: String, _ text: Binding<String>, identifier: String, keyboard: UIKeyboardType, divider: Bool
    ) -> some View {
        HStack(spacing: 12) {
            Text(title).interText(16, .regular).frame(maxWidth: .infinity, alignment: .leading)
            if live != nil {
                TextField("", text: text)
                    .font(.inter(15, .regular))
                    .foregroundStyle(Tokens.muted.color)
                    .multilineTextAlignment(.trailing)
                    .keyboardType(keyboard)
                    .focused($focused, equals: identifier)
                    .accessibilityLabel(title)
                    .accessibilityHint(error(identifier) ?? "")
                    .accessibilityIdentifier(identifier)
            } else {
                Text(text.wrappedValue).interText(15, .regular).foregroundStyle(Tokens.muted.color)
            }
        }
        .padding(EdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14))
        .frame(minHeight: 46)
        .overlay(alignment: .top) { if divider { Rectangle().fill(Tokens.border.color).frame(height: 1) } }
    }
}
