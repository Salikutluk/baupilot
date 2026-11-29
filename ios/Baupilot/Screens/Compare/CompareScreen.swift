import SwiftUI

enum CompareAction {
    case openDocument(String)
}

/// Angebotsvergleich (IosVergleich.dc.html): back bar, title, comparison table, note, pending offer, action bar.
struct CompareScreen: View {
    let model: CompareModel
    let backLabel: String
    let onBack: () -> Void
    let onAction: (CompareAction) -> Void

    /// Width of the table's frame: 350 = 390 - 2 x 20 gutter on the design screen, the real content width otherwise.
    @State private var contentWidth: CGFloat = 350

    /// Padding 14, gap 10, label column 104 (IosVergleich.dc.html:33).
    private var widths: ComparisonLayout.Widths {
        ComparisonLayout.columns(cardWidth: contentWidth, padding: 14, gap: 10, labelColumn: 104)
    }

    /// `minmax(0, 1fr) minmax(0, 1.4fr)` over the content width minus the 10 gap (IosVergleich.dc.html:65).
    private var barButtonWidths: (ask: CGFloat, award: CGFloat) {
        ComparisonLayout.barButtons(contentWidth: contentWidth, gap: 10, ratio: 1.4)
    }

    var body: some View {
        ScreenScaffold(kind: .detail) {
            BackBar(label: backLabel, action: onBack, trailing: .note(model.deadlineNote))
            DetailTitle(model.title, subtitle: model.subtitle, style: .size28)
            ProposedWidth {
                ComparisonTable(
                    columns: model.columns.map(column),
                    rows: model.rows.map {
                        ComparisonTable.Row(
                            label: $0.label, a: $0.a, b: $0.b, strong: $0.strong, highlighted: $0.highlighted)
                    },
                    widths: widths,
                    accessibilityLabel: model.tableLabel)
            }
            .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { new in
                if abs(new - contentWidth) >= 1.0 / 3.0 { contentWidth = new }
            }
            InfoCallout(text: model.note, icon: .infoW22, tone: .accent, radius: .r14, textSize: 14, textLines: .block)
            if let pending = model.pending {
                ActionRow(
                    title: pending.firm, subtitle: pending.text, actionTitle: model.remindLabel, action: nil)
                    .accessibilityIdentifier("ph.Vergleich.remind")
            }
        } bottomBar: {
            BottomActionBar {
                // The buttons are as wide as the measured content width; clamped like the table so that the first
                // pass at the design width cannot widen a narrower screen.
                ProposedWidth {
                    HStack(spacing: 10) {
                        SecondaryButton(model.askLabel, size: .medium, chip: Tokens.chip.vergleich, action: nil)
                            .frame(width: barButtonWidths.ask)
                            .accessibilityIdentifier("ph.Vergleich.ask")
                        PrimaryButton(model.awardLabel, size: .medium, action: nil)
                            .frame(width: barButtonWidths.award)
                            .accessibilityIdentifier("ph.Vergleich.award")
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.compare.\(model.tradeId)")
    }

    private func column(_ column: CompareModel.Column) -> ComparisonTable.Column {
        ComparisonTable.Column(
            name: column.name, badge: column.best ? ScreenCopy.Vergleich.bestLabel : nil,
            action: documentAction(column.target), identifier: "compare.column.\(column.offerId)")
    }

    private func documentAction(_ target: AppRoute?) -> (() -> Void)? {
        guard case let .document(id)? = target else { return nil }
        return { onAction(.openDocument(id)) }
    }
}

/// Takes exactly the width it is proposed and lays its one child out at its own size from the top leading corner.
/// The comparison table is drawn at the last measured width, so for one pass it can be wider than the screen allows;
/// as a plain child it would widen the scroll content, and everything reading the width would see the table's own.
private struct ProposedWidth: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 0
        let height = subviews.first?.sizeThatFits(ProposedViewSize(width: width, height: nil)).height ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, anchor: .topLeading, proposal: ProposedViewSize(bounds.size))
    }
}
