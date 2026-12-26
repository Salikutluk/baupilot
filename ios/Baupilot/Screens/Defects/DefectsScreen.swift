import SwiftUI

enum DefectsAction {
    case selectView(InspectionsView)
    /// M9 W5, W4.
    case remind(String)
    case resolve(String)
}

/// Offene Mängel & Fristen (IosAbnMaengel.dc.html), view "Offene Mängel". The late-card buttons and the "Behobene
/// Mängel" row are placeholder links without an action (M4 D5).
struct DefectsScreen: View {
    let model: DefectsBoardModel
    let onAction: (DefectsAction) -> Void
    /// M9: the late card's buttons act only with live actions.
    var live = false
    /// M10 N5/N6: „Vorlagen“ and „Behobene Mängel“.
    var onM10: ((M10Screen) -> Void)?

    var body: some View {
        ScreenScaffold(kind: .tabRoot) {
            // A content container of its own: on the scaffold the identifier would merge with `screen.inspections`.
            VStack(alignment: .leading, spacing: 14) {
                LargeTitleHeader(
                    title: model.title, trailing: .link(text: model.templatesLabel, action: onM10.map { open in { open(.vorlagen) } }),
                    trailingIdentifier: "ph.AbnMaengel.vorlagen")
                SegmentedControl(
                    segments: model.views, selection: 1, height: .regular,
                    background: .chip(Tokens.chip.abnMaengel), accessibilityLabel: model.viewsLabel,
                    identifiers: InspectionsView.allCases.map { "inspections.segment.\($0.rawValue)" }
                ) { index in
                    onAction(.selectView(InspectionsView.allCases[index]))
                }
                ForEach(model.cards, id: \.id) { card in
                    defectCard(card)
                }
                // docs/ux-review-feedback.md FB-19d; the „Behobene Mängel“ row stays below.
                if model.cards.isEmpty {
                    EmptyState(
                        ScreenCopy.Empty.defects, action: ScreenCopy.Empty.defectsAction, identifier: "defects.empty",
                        onAction: { onAction(.selectView(.trades)) })
                }
                // IosAbnMaengel:47-54: the link row in a 14-radius card, padding 0 14.
                Card(style: .row, padding: EdgeInsets(top: 0, leading: 14, bottom: 0, trailing: 14)) {
                    CountLinkRow(
                        icon: .checkW26, iconColor: Tokens.ok.core, title: model.resolvedLabel,
                        count: model.resolvedCount, action: onM10.map { open in { open(.behobeneMaengel) } })
                        .accessibilityIdentifier("ph.AbnMaengel.resolved")
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("inspections.view.defects")
        }
    }

    /// IosAbnMaengel:30-45. A late card has the red 1 pt border; the buttons sit in a trailing row below the meta line.
    private func defectCard(_ card: DefectCard) -> some View {
        let late = card.urgency == .late
        return Card(
            padding: EdgeInsets(top: 14, leading: 14, bottom: 14, trailing: 14),
            border: late ? .overdue(Tokens.err.abnMaengel) : nil
        ) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(card.trade)
                        .interText(13, .semibold)
                        .foregroundStyle(Tokens.muted.color)
                    Spacer(minLength: 0)
                    StatusBadge(card.dueLabel, tone: tone(card.urgency), weight: .bold)
                }
                Text(card.title)
                    .interText(16, .semibold)
                    .foregroundStyle(Tokens.text.color)
                Text(card.meta)
                    .interText(13, .regular)
                    .foregroundStyle(Tokens.muted.color)
                // UX-3: „Als behoben markieren“ does not fit beside the meta line; the buttons wrap to their own
                // trailing row (IosAbnMaengel: `flex-wrap`, `row-gap: 8px`, `margin-left: auto`).
                if card.showsActions {
                    HStack(spacing: 8) {
                        Spacer(minLength: 0)
                        PillButton(
                            model.remindLabel, style: .outline(border: Tokens.border.abnMaengel),
                            action: live ? { onAction(.remind(card.id)) } : nil)
                        .accessibilityIdentifier("ph.AbnMaengel.remind.\(card.id)")
                        PillButton(model.resolveLabel, style: .filled, action: live ? { onAction(.resolve(card.id)) } : nil)
                            .accessibilityIdentifier("ph.AbnMaengel.resolve.\(card.id)")
                    }
                }
            }
        }
        .accessibilityElement(children: card.showsActions ? .contain : .combine)
        .accessibilityIdentifier("defect.\(card.id)")
    }

    /// IosAbnMaengel:57-59: late `eSoft/eFg`, soon `wSoft/wFg`, later `chip/muted`.
    private func tone(_ urgency: DefectUrgency) -> StatusBadge.Tone {
        switch urgency {
        case .late: return .error()
        case .soon: return .warn(fg: Tokens.wFg.abnMaengel)
        case .later: return .neutral(bg: Tokens.chip.abnMaengel)
        }
    }
}
