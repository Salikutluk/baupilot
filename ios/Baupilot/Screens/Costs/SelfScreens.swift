import SwiftUI

/// docs/eigenleistung.md screen 58: an Eigenleistung trade and its material.
struct SelfTradeModel: Sendable {
    let tradeId: String
    let name: String
    let phaseLabel: String
    let window: String
    let materialCents: Int64
    let estimateCents: Int64?
    /// The trade's expenses, newest first.
    let material: [ExpenseRecord]

    /// IosGewerkEigen.dc.html: Maler with the demo's two purchases.
    static let sample = SelfTradeModel(
        tradeId: "painting", name: String(localized: "Maler"), phaseLabel: String(localized: "Phase 10 · Maler"), window: CostCopy.selfSampleWindow, materialCents: 41_280,
        estimateCents: 350_000, material: [
            ExpenseRecord(
                id: "expense-obi-farbe", title: String(localized: "Wandfarbe weiß, 30 l"), vendor: "OBI", amountCents: 28_990, date: "2026-12-14",
                tradeId: "painting"),
            ExpenseRecord(
                id: "expense-bauhaus-maler", title: String(localized: "Malerband, Abdeckfolie"), vendor: String(localized: "Bauhaus"), amountCents: 12_290,
                date: "2026-12-10", tradeId: "painting"),
        ])

    /// Material bought of the estimate, 0…100 (rounded); `nil` without an estimate.
    var percent: Int? {
        guard let estimate = estimateCents, estimate > 0 else { return nil }
        return Int((Double(materialCents) * 100 / Double(estimate)).rounded()).clamped(0, 100)
    }
}

private extension Int {
    func clamped(_ low: Int, _ high: Int) -> Int { Swift.min(Swift.max(self, low), high) }
}

// MARK: - Eigenleistung (IosEigenleistung.dc.html, screen 57)

struct SelfPerformedScreen: View {
    let trade: String
    /// `nil`: the prototype's fixed sample (snapshots).
    var onSave: ((Bool, String) -> Void)?
    var onCancel: () -> Void = {}

    @State private var on: Bool
    @State private var estimate: String

    init(trade: String, selfPerformed: Bool, estimate: String, onSave: ((Bool, String) -> Void)?, onCancel: @escaping () -> Void = {}) {
        self.trade = trade
        self.onSave = onSave
        self.onCancel = onCancel
        _on = State(initialValue: selfPerformed)
        _estimate = State(initialValue: estimate)
    }

    var body: some View {
        M10Frame(screen: .eigenleistung) {
            BackBar.modal(
                cancel: CostCopy.cancel, title: CostCopy.selfTitle, confirm: CostCopy.save, onCancel: onCancel,
                onConfirm: onSave.map { save in { save(on, estimate) } },
                cancelIdentifier: "m10.cancel", confirmIdentifier: "self.save")
            M10Section(
                rows: [M10Row(label: CostCopy.selfSwitch, sub: CostCopy.selfSwitchSub, toggle: on, link: false)],
                onToggle: onSave == nil ? nil : { _, value in on = value })
            if onSave != nil {
                M10Field(
                    label: CostCopy.selfEstimate, value: "", text: $estimate, identifier: "self.estimate", hint: CostCopy.selfEstimateHelp)
            } else {
                M10Field(label: CostCopy.selfEstimate, value: estimate, hint: CostCopy.selfEstimateHelp)
            }
            M10Note(text: CostCopy.selfNote(trade))
        }
    }
}

// MARK: - Gewerk als Eigenleistung (IosGewerkEigen.dc.html, screen 58)

struct SelfTradeScreen: View {
    let model: SelfTradeModel
    let backLabel: String
    let onBack: () -> Void
    var onMore: (() -> Void)?
    var onExpense: ((String) -> Void)?
    var onAdd: (() -> Void)?
    /// DM-6 (Entscheidung G): a Handwerker has no trade menu, so no ⋯.
    var showsMore = true

    var body: some View {
        ScreenScaffold(kind: .detail, sectionSpacing: .medium) {
            BackBar(
                label: backLabel, action: onBack,
                trailing: showsMore ? .icon(.moreHorizontal, size: 22, label: ScreenCopy.Gewerk.moreLabel, action: onMore) : .none,
                trailingIdentifier: "ph.Gewerk.more")
            VStack(alignment: .leading, spacing: 10) {
                Text(model.name).interText(32, .bold, tracking: -0.6).foregroundStyle(Tokens.text.color)
                    .accessibilityAddTraits(.isHeader)
                // Wraps like the prototype's `flex-wrap: wrap`. CSS box of the 13 px chips: 6 + 15.73 (Chrome's normal
                // line) + 6 (EL-I2).
                FlowLayout(spacing: 8, lineSpacing: 8) {
                    StatusChip(CostCopy.selfChip, kind: .selfWork, size: .header).frame(height: 27.73)
                    Chip(model.phaseLabel, tone: .neutral()).frame(height: 27.73)
                }
            }
            FactStrip(items: [
                (label: CostCopy.factWindow, value: model.window),
                (label: CostCopy.factMaterial, value: CostModel.exact(model.materialCents)),
                (label: CostCopy.factEstimate, value: model.estimateCents.map(CostCopy.estimate) ?? CostCopy.noValue),
            ], style: .divided)
            // CSS box: 14 + 14.52 + 4 + 18.15 + 14 (Chrome's normal lines of 12 and 15 px); the shared strip rounds up (EL-I2).
            .frame(height: 64.67)
            material
            VStack(alignment: .leading, spacing: 10) {
                Text(CostCopy.stepsTitle).interText(20, .bold).foregroundStyle(Tokens.text.color).accessibilityAddTraits(.isHeader)
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(CostCopy.steps.enumerated()), id: \.offset) { index, step in
                        ChecklistRow(title: step, done: index == 0)
                    }
                }
            }
        } bottomBar: {
            BottomActionBar {
                HStack(spacing: 10) {
                    PrimaryButton(CostCopy.materialAdd, action: onAdd).accessibilityIdentifier("self.material.add")
                    SecondaryIconButton(icon: .plusW22, label: CostCopy.attach, action: nil)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.trade.\(model.tradeId)")
    }

    private var material: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(CostCopy.material).interText(20, .bold).foregroundStyle(Tokens.text.color).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                if let percent = model.percent, let estimate = model.estimateCents {
                    Text(CostCopy.materialProgress(percent, CostCopy.estimate(estimate))).interText(14, .regular)
                        .foregroundStyle(Tokens.muted.color)
                }
            }
            GeometryReader { proxy in
                Tokens.pFg.color.frame(width: proxy.size.width * Double(model.percent ?? 0) / 100)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }
            .frame(height: 8)
            .background(Tokens.chip.core.color)
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .accessibilityHidden(true)
            if !model.material.isEmpty {
                Card(padding: EdgeInsets()) {
                    VStack(spacing: 0) {
                        ForEach(Array(model.material.enumerated()), id: \.element.id) { index, expense in
                            ListRow(
                                title: expense.title,
                                subtitle: ([expense.vendor, CostModel.date(expense.date)].compactMap { $0 }).joined(separator: " · "),
                                leading: .iconTile(.shoppingBag, size: .s38),
                                trailing: .amount(CostModel.exact(expense.amountCents), size: 15, weight: .bold, color: Tokens.text),
                                density: .padded(v: 12), showsDivider: index > 0,
                                action: onExpense.map { open in { open(expense.id) } })
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("self.material.\(expense.id)")
                        }
                    }
                }
            }
        }
    }
}
