import SwiftUI

enum InspectionsAction {
    case selectView(InspectionsView)
    case open(AppRoute)
}

/// Abnahmen je Gewerk (IosAbnGewerke.dc.html), view "Gewerke".
struct InspectionsScreen: View {
    let model: InspectionsModel
    let onAction: (InspectionsAction) -> Void
    /// M10 N5: „Vorlagen“.
    var onM10: ((M10Screen) -> Void)?

    var body: some View {
        ScreenScaffold(kind: .tabRoot) {
            // A content container of its own: on the scaffold the identifier would merge with `screen.inspections`.
            VStack(alignment: .leading, spacing: 14) {
                // NV-12: „Vorlagen“ (padding 0 4) beside the avatar (IosAbnGewerke:18-29).
                TabRootHeader(title: model.title) {
                    LargeTitleHeader.TrailingView(
                        trailing: .link(text: model.templatesLabel, action: onM10.map { open in { open(.vorlagen) } }),
                        identifier: "ph.AbnGewerke.vorlagen")
                    .padding(.horizontal, 4)
                }
                SegmentedControl(
                    segments: model.views, selection: 0, background: .chip(Tokens.chip.abnGewerke),
                    accessibilityLabel: model.viewsLabel,
                    identifiers: InspectionsView.allCases.map { "inspections.segment.\($0.rawValue)" }
                ) { index in
                    onAction(.selectView(InspectionsView.allCases[index]))
                }
                // IosAbnGewerke:31-38: one anchor per trade, the "today" row on `hi`.
                Card(padding: EdgeInsets()) {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(model.rows.enumerated()), id: \.element.tradeId) { index, row in
                            tradeRow(row, index: index)
                        }
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("inspections.view.trades")
        }
    }

    /// `IosAbnGewerke.dc.html:34`: the subtitle is 13 px with a normal line height and Chrome breaks it greedily, so
    /// "abgenommen" stays on line 1 and only the date wraps (reference). SwiftUI `Text` would push it down.
    private func tradeRow(_ row: InspectionTradeRow, index: Int) -> some View {
        let target = row.target
        return ListRow(
            title: row.name, subtitle: row.subtitle,
            trailing: .chipAndChevron(chip(row.statusLabel, row.status), .small),
            titleSize: .large, density: .minHeight(54), showsDivider: index > 0,
            background: row.status == .today ? Tokens.hi : nil, subtitleLines: .greedy,
            action: target.map { route in { onAction(.open(route)) } }
        )
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("inspections.trade.\(row.tradeId)")
    }

    /// IosAbnGewerke:31-38, `S` (FA-5): accepted done, reserved finding (the screen's `wFg`), today running,
    /// planned planned.
    private func chip(_ label: String, _ status: InspectionStatus) -> StatusChip {
        switch status {
        case .accepted: return StatusChip(label, kind: .done)
        case .reserved: return StatusChip(label, kind: .finding, foreground: Tokens.wFg.abnGewerke)
        case .today: return StatusChip(label, kind: .running)
        case .planned: return StatusChip(label, kind: .planned)
        }
    }
}
