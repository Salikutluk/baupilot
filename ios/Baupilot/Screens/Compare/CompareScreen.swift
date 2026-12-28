import SwiftUI

enum CompareAction {
    /// A document's viewer, or its PDF (M9 W9).
    case openDocument(AppRoute)
    /// M9 W5, W7 (after the confirmation), W8.
    case remind(String)
    case award(String)
    case ask(String)
}

/// Angebotsvergleich (IosVergleich.dc.html): back bar, title, comparison table, note, pending offer, action bar.
struct CompareScreen: View {
    let model: CompareModel
    let backLabel: String
    let onBack: () -> Void
    let onAction: (CompareAction) -> Void
    /// M9: the award and the remind/ask buttons act only with live actions.
    var live = false
    @State private var confirmingAward = false
    /// The column the owner picked (real projects only).
    @State private var picked: Int?

    /// The offer the buttons act on: the pick in a real project, the best column in the demo.
    private var offerId: String? {
        guard model.selectable else { return model.awardOfferId }
        return picked.map { model.columns[$0].offerId }
    }

    private var awardLabel: String {
        guard model.selectable, let picked else { return model.awardLabel }
        let label = String(localized: "\(model.columns[picked].name) beauftragen")
        return label.count <= 22 ? label : String(localized: "Beauftragen")
    }

    private var awardTitle: String {
        guard model.selectable, let picked else { return model.awardTitle ?? model.awardLabel + "?" }
        let price = model.rows.first?.values[safe: picked].map { String(localized: " für \($0)") } ?? ""
        return String(localized: "\(model.columns[picked].name)\(price) beauftragen?")
    }

    /// Card width 350 = 390 - 2 x 20 gutter; padding 14, gap 10, label column 104 (IosVergleich.dc.html:33).
    private let widths = ComparisonLayout.columns(cardWidth: 350, padding: 14, gap: 10, labelColumn: 104)

    /// `minmax(0, 1fr) minmax(0, 1.4fr)` over 350 - 10 gap (IosVergleich.dc.html:65).
    private static let barButtonWidths: (ask: CGFloat, award: CGFloat) = {
        let free: CGFloat = 340
        return (free / 2.4, free * 1.4 / 2.4)
    }()

    var body: some View {
        ScreenScaffold(kind: .detail) {
            BackBar(label: backLabel, action: onBack, trailing: .note(model.deadlineNote))
            DetailTitle(model.title, subtitle: model.subtitle, style: .size28)
            ComparisonTable(
                columns: model.columns.map(column),
                rows: model.rows.map {
                    ComparisonTable.Row(
                        label: $0.label, values: $0.values, strong: $0.strong, highlighted: $0.highlighted)
                },
                widths: widths,
                badgeBackground: Tokens.chip.vergleich,
                accessibilityLabel: model.tableLabel,
                selection: model.selectable
                    ? ComparisonTable.Selection(label: String(localized: "Auswahl"), selected: picked) { picked = $0 } : nil)
            InfoCallout(text: model.note, icon: .infoW22, tone: .info, radius: .r14, textSize: 14, textLines: .block)
            if let pending = model.pending {
                ActionRow(
                    title: pending.firm, subtitle: pending.text, actionTitle: model.remindLabel,
                    action: live ? { onAction(.remind(pending.offerId)) } : nil)
                    .accessibilityIdentifier("ph.Vergleich.remind")
            }
        } bottomBar: {
            BottomActionBar {
                HStack(spacing: 10) {
                    SecondaryButton(
                        model.askLabel, size: .medium,
                        action: live ? offerId.map { id in { onAction(.ask(id)) } } : nil)
                        .frame(width: Self.barButtonWidths.ask)
                        .accessibilityIdentifier("ph.Vergleich.ask")
                    PrimaryButton(
                        awardLabel, size: .medium, action: live && offerId != nil ? { confirmingAward = true } : nil)
                        .frame(width: Self.barButtonWidths.award)
                        .accessibilityIdentifier("ph.Vergleich.award")
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.compare.\(model.tradeId)")
        // M9 W7: the system confirmation before an award.
        .confirmationDialog(awardTitle, isPresented: $confirmingAward, titleVisibility: .visible) {
            Button("Beauftragen") { if let id = offerId { onAction(.award(id)) } }
                .accessibilityIdentifier("compare.award.confirm")
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Die anderen Angebote dieses Gewerks bleiben offen. Die Firma erhält eine Auftragsmitteilung.")
        }
    }

    private func column(_ column: CompareModel.Column) -> ComparisonTable.Column {
        ComparisonTable.Column(
            name: column.name, badge: column.best ? ScreenCopy.Vergleich.bestLabel : nil,
            action: documentAction(column.target), identifier: "compare.column.\(column.offerId)")
    }

    private func documentAction(_ target: AppRoute?) -> (() -> Void)? {
        guard let target else { return nil }
        return { onAction(.openDocument(target)) }
    }
}
