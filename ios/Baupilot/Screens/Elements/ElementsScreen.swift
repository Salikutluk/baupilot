import SwiftUI

enum ElementsAction {
    case open(AppRoute)
}

/// Fenster – Elemente (IosAbnElemente.dc.html).
struct ElementsScreen: View {
    let model: ElementsModel
    let backLabel: String
    let onBack: () -> Void
    let onAction: (ElementsAction) -> Void
    /// M10 N7: „Anleitung“.
    var onM10: ((M10Screen) -> Void)?
    @Environment(\.appActions) private var actions
    /// M9 W17: the floors whose "Alle n" is open.
    @State private var expanded: Set<Int> = []

    var body: some View {
        ScreenScaffold(kind: .detail) {
            BackBar(label: backLabel, action: onBack)
            DetailTitle(model.title, subtitle: model.subtitle, style: .size30)
            summaryCard
            ForEach(Array(model.floors.enumerated()), id: \.element.title) { index, floor in
                floorSection(floor, index: index)
            }
        } bottomBar: {
            BottomActionBar {
                PrimaryButton(model.nextLabel, action: { onAction(.open(model.nextTarget)) })
                    .accessibilityIdentifier("inspection.next")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.inspection.\(model.tradeId)")
    }

    /// IosAbnElemente:24-37: counter and guide link on one baseline, the segmented bar, the legend; gap 10.
    private var summaryCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text(model.counter)
                        .interText(16, .semibold)
                        .foregroundStyle(Tokens.text.color)
                    Spacer(minLength: 0)
                    InlineLink(model.guideLinkLabel, size: 14, action: onM10.map { open in { open(.anleitung) } }, identifier: "ph.AbnElemente.guide")
                }
                SegmentedProgress(
                    segments: model.progress.map(segmentColor), height: 8, accessibilityLabel: model.counter)
                ProgressLegend(
                    items: model.legend.map { ProgressLegend.Item(label: $0.label, color: segmentColor($0.status)) })
            }
        }
    }

    private func floorSection(_ floor: ElementsModel.FloorSection, index: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(
                floor.title, style: .caps(inset: 4, link: SectionHeader.Link(
                        title: floor.moreLabel, size: 13, action: moreAction(index),
                        identifier: "ph.AbnElemente.more.\(index)")))
            Card(padding: EdgeInsets()) {
                VStack(alignment: .leading, spacing: 0) {
                    let rows = floor.items + (expanded.contains(index) ? floor.more : [])
                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, item in
                        elementRow(item, index: index)
                    }
                }
            }
        }
    }

    /// M9 W17: "Alle n" opens (and closes) the floor's other elements.
    private func moreAction(_ index: Int) -> (() -> Void)? {
        guard actions.live else { return nil }
        return {
            if expanded.contains(index) { expanded.remove(index) } else { expanded.insert(index) }
        }
    }

    private func elementRow(_ item: ElementsModel.ElementRow, index: Int) -> some View {
        let target = item.target
        return ListRow(
            title: item.room, subtitle: item.type,
            leading: .textTile(item.id, .s36),
            trailing: .chip(chip(item)),
            density: .minHeight(54), showsDivider: index > 0,
            action: target.map { route in { onAction(.open(route)) } }
        )
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("inspection.element.\(item.id)")
    }

    /// IosAbnElemente:25-27, `segs`: ok `ok`, defect `wFg` (FA-3), open `track`.
    private func segmentColor(_ status: ElementStatus) -> ColorToken {
        switch status {
        case .ok: return Tokens.ok.core
        case .defect: return Tokens.wFg.core
        case .now, .open: return Tokens.track.abnElemente
        }
    }

    /// IosAbnElemente:61, `S` (FA-5): ok done, defect finding, now running, open neutral.
    private func chip(_ item: ElementsModel.ElementRow) -> StatusChip {
        switch item.status {
        case .ok: return StatusChip(item.label, kind: .done)
        case .defect: return StatusChip(item.label, kind: .finding)
        case .now: return StatusChip(item.label, kind: .running)
        case .open: return StatusChip(item.label, kind: .neutral)
        }
    }
}
