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
                // NV-12: „Vorlagen“ (padding 0 4) beside the avatar (IosAbnMaengel:18-29).
                TabRootHeader(title: model.title) {
                    LargeTitleHeader.TrailingView(
                        trailing: .link(text: model.templatesLabel, action: onM10.map { open in { open(.vorlagen) } }),
                        identifier: "ph.AbnMaengel.vorlagen")
                    .padding(.horizontal, 4)
                }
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
                // DM-1: the texts stay one element (as before), the buttons beside them are their own.
                VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(card.trade)
                        .interText(13, .semibold)
                        .foregroundStyle(Tokens.muted.color)
                    Spacer(minLength: 0)
                    chip(card)
                }
                // Inter's normal line height is 1.21 em (19.36 and 15.73 in Chrome); SwiftUI rounds each line up to
                // the pixel, which made every card 1 pt taller than IosAbnMaengel:30-45.
                Text(card.title)
                    .interText(16, .semibold)
                    .foregroundStyle(Tokens.text.color)
                    .scaledFrame(height: 19.36, alignment: .leading)
                Text(card.meta)
                    .interText(13, .regular)
                    .foregroundStyle(Tokens.muted.color)
                    .scaledFrame(height: 15.73, alignment: .leading)
                }
                .accessibilityElement(children: .combine)
                // UX-3: „Als behoben markieren“ does not fit beside the meta line; the buttons wrap to their own
                // trailing row (IosAbnMaengel: `flex-wrap`, `row-gap: 8px`, `margin-left: auto`).
                if card.showsActions {
                    HStack(spacing: 8) {
                        Spacer(minLength: 0)
                        PillButton(
                            model.remindLabel, style: .outline(border: Tokens.fieldBorder),
                            action: live ? { onAction(.remind(card.id)) } : nil)
                        .accessibilityIdentifier("ph.AbnMaengel.remind.\(card.id)")
                        // FA-6: both are secondary (IosAbnMaengel:49-50).
                        PillButton(model.resolveLabel, style: .outline(border: Tokens.fieldBorder), action: live ? { onAction(.resolve(card.id)) } : nil)
                            .accessibilityIdentifier("ph.AbnMaengel.resolve.\(card.id)")
                    }
                }
            }
        }
        .accessibilityElement(children: card.showsActions ? .contain : .combine)
        .accessibilityIdentifier("defect.\(card.id)")
    }

    /// IosAbnMaengel:57-59: late `eSoft/eFg`, soon `wSoft/wFg`, later `chip/muted`.
    /// FA-5 (IosAbnMaengel:80-82): overdue, due soon (the screen's `wFg`), later (the screen's `chip`).
    private func chip(_ card: DefectCard) -> StatusChip {
        switch card.urgency {
        case .late: return StatusChip(card.dueLabel, kind: .overdue)
        case .soon: return StatusChip(card.dueLabel, kind: .dueSoon, foreground: Tokens.wFg.abnMaengel)
        case .later: return StatusChip(card.dueLabel, kind: .later, background: Tokens.chip.abnMaengel)
        }
    }
}
