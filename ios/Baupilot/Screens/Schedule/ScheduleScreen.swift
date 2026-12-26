import SwiftUI

enum ScheduleAction {
    case openTrade(String)
    /// docs/gewerke-verwalten.md: the „+“ („Gewerk hinzufügen“).
    case addTrade
    /// docs/ux-review-onboarding.md OB-35a: „Fragen beantworten“ and „Nicht mehr anzeigen“ of the card.
    case answerQuestions, dismissQuestions
    /// docs/ux-review-zeitplan.md ZP-1: „Liste“ (false) or „Balken“ (true).
    case showBars(Bool)
}

/// Zeitplan: header, segment, ask card and the list (IosZeitplan.dc.html) or the legend and the time chart
/// (IosZeitplanBalken.dc.html).
struct ScheduleScreen: View {
    let model: ScheduleModel
    let onAction: (ScheduleAction) -> Void
    /// docs/gewerke-verwalten.md (GV-I1): the „+“ adds only in a real project; elsewhere it is drawn without action.
    var canAdd = false
    /// docs/ux-review-rollen.md RO-24b: a Handwerker sees the „+“ locked, with the hint under the header.
    var locked = false
    /// OB-35a/b: „Zeitplan an Ihr Haus anpassen“ above everything (real projects until applied or dismissed).
    var showsHausCard = false
    /// ZP-1: the chosen view, kept by the app for the session.
    var showsBars = false

    private func action(for ask: ScheduleModel.AskRow) -> (() -> Void)? {
        guard case let .trade(id)? = ask.target else { return nil }
        return { onAction(.openTrade(id)) }
    }

    private var askCard: some View {
        Card(style: .standard) {
            VStack(alignment: .leading, spacing: 8) {
                Text(ScreenCopy.Zeitplan.askHeading)
                    .interText(13, .semibold)
                    .foregroundStyle(Tokens.aFg.color)
                ForEach(Array(model.asks.enumerated()), id: \.offset) { index, ask in
                    AskRow(title: ask.name, subtitle: ask.sub, action: action(for: ask))
                        .accessibilityIdentifier("schedule.ask.\(index)")
                }
            }
        }
    }

    /// A real project: the trades with their awarded firm.
    private var awardedCard: some View {
        Card(style: .standard) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Beauftragte Firmen")
                    .interText(13, .semibold)
                    .foregroundStyle(Tokens.okText.color)
                ForEach(Array(model.awarded.enumerated()), id: \.offset) { index, row in
                    AskRow(title: row.name, subtitle: row.sub, action: action(for: row))
                        .accessibilityIdentifier("schedule.awarded.\(index)")
                }
            }
        }
    }

    /// Kicker and title, and the „+“: 44 round `surface`, 22 `accent` plus (IosZeitplan:19-24).
    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            headerRow
            if locked { QuietLine(AppAlert.tradeAddForbidden.rawValue, identifier: "schedule.add.locked") }
        }
    }

    private var headerRow: some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(model.moveInLabel)
                    .interText(13, .semibold)
                    .foregroundStyle(Tokens.muted.color)
                Text(ScreenCopy.Zeitplan.title)
                    .interText(32, .bold, tracking: -0.6)
                    .foregroundStyle(Tokens.text.color)
                    .accessibilityAddTraits(.isHeader)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button { if canAdd { onAction(.addTrade) } } label: {
                Icon(.plusW24, size: 22, color: Tokens.accent.color)
                    .frame(width: 44, height: 44)
                    .background(Tokens.surface.color, in: Circle())
            }
            .buttonStyle(.plain)
            .locked(locked)
            .accessibilityLabel(TradeNewCopy.addLabel)
            .accessibilityIdentifier("schedule.add")
        }
    }

    /// OB-35a (no prototype of its own, OB-I13): title 17 600, text 15 `muted`, „Fragen beantworten“ 44 high `accent`
    /// button, „Nicht mehr anzeigen“ 15 600 `accent` link.
    private var hausCard: some View {
        Card(style: .standard) {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(HausCopy.cardTitle).interText(17, .semibold).foregroundStyle(Tokens.text.color)
                        .accessibilityAddTraits(.isHeader)
                    Text(HausCopy.cardText).interText(15, .regular, lineHeight: .factor(1.4), lines: .greedy)
                        .foregroundStyle(Tokens.muted.color)
                }
                HStack(spacing: 16) {
                    Button { onAction(.answerQuestions) } label: {
                        Text(HausCopy.cardAction).interText(15, .semibold).foregroundStyle(Tokens.onAccent.color)
                            .padding(.horizontal, 16)
                            .frame(minHeight: 44)
                            .background(Tokens.accent.color, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("schedule.haus.answer")
                    Button { onAction(.dismissQuestions) } label: {
                        Text(HausCopy.cardDismiss).interText(15, .semibold).foregroundStyle(Tokens.accent.color)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("schedule.haus.dismiss")
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("schedule.haus")
    }

    /// ZP-1 (IosZeitplan:26-28): „Liste | Balken“, 44 high on `chip`, like the Abnahmen views.
    private var segment: some View {
        SegmentedControl(
            segments: ScreenCopy.Zeitplan.views, selection: showsBars ? 1 : 0, height: .regular,
            accessibilityLabel: ScreenCopy.Zeitplan.viewsLabel,
            identifiers: ["schedule.segment.list", "schedule.segment.bars"]
        ) { index in
            onAction(.showBars(index == 1))
        }
    }

    /// ZP-2 … ZP-5, ZP-7 (IosZeitplan:46-73): the trades in plan order on a `surface` card (padding 4), „Heute“ before
    /// `todayIndex`. A row is min 64 high, padding 0 12, radius 12: the mark in a 24 box, name 16 over „range · firm“
    /// 13 `muted`, the chip and a 14 chevron; the running trade is tinted `aSoft`, like the active Haus-Fragen answer.
    private var list: some View {
        VStack(spacing: 0) {
            ForEach(Array(model.list.rows.enumerated()), id: \.offset) { index, row in
                if index == model.list.todayIndex { todayDivider }
                listRow(row, index: index)
            }
        }
        .padding(4)
        .frame(maxWidth: .infinity)
        .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 16))
        // ZP-I5: the reference paints the list 1 pt higher (Chrome's line boxes in the card above), like UX-I5.
        .offset(y: -1)
    }

    private func listRow(_ row: ScheduleListRow, index: Int) -> some View {
        let running = row.status == .running
        return HStack(spacing: 12) {
            ZStack {
                switch row.status {
                case .done: Icon(.check, size: 20, color: Tokens.done.color)
                case .running: Circle().fill(Tokens.accent.color).frame(width: 12, height: 12)
                default: Circle().strokeBorder(Tokens.plan.color, lineWidth: 2).frame(width: 12, height: 12)
                }
            }
            .frame(width: 24, height: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(row.name).interText(16, running ? .semibold : .regular).foregroundStyle(Tokens.text.color)
                Text("\(row.range) · \(row.firm)").interText(13, .regular).foregroundStyle(Tokens.muted.color)
                    .lineLimit(1).truncationMode(.tail)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            ScheduleStatusChip(status: row.status)
            Icon(.chevronRightW24, size: 14, color: Tokens.muted.color)
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 64)
        .background(running ? Tokens.aSoft.color : .clear, in: RoundedRectangle(cornerRadius: 12))
        .contentShape(Rectangle())
        .onTapGesture { onAction(.openTrade(row.tradeId)) }
        // ZP-7: one element; `children: .ignore` still left the row's texts visible to XCUITest and the audit.
        .accessibilityRepresentation {
            Color.clear
                .accessibilityLabel(row.label)
                .accessibilityHint(ScreenCopy.Zeitplan.rowHint)
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { onAction(.openTrade(row.tradeId)) }
        }
        .accessibilityIdentifier("schedule.row.\(index)")
    }

    /// ZP-5: „Heute“ 12 / 700 and a 2 `text` line, 32 high, padding 0 12; a header for VoiceOver (ZP-7).
    private var todayDivider: some View {
        HStack(spacing: 8) {
            Text(ScreenCopy.Zeitplan.today).interText(12, .bold).foregroundStyle(Tokens.text.color)
            Rectangle().fill(Tokens.text.color).frame(height: 2)
        }
        .padding(.horizontal, 12)
        .frame(height: 32)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(ScreenCopy.Zeitplan.today)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("schedule.today")
    }

    private var legend: some View {
        ScheduleLegend(items: [
            .square(ScreenCopy.Zeitplan.legendDone, Tokens.done),
            .square(ScreenCopy.Zeitplan.legendRunning, Tokens.accent),
            .square(ScreenCopy.Zeitplan.legendPlanned, Tokens.plan),
            .diamond(ScreenCopy.Zeitplan.legendAsk),
        ] + (model.layout.rows.contains(where: \.optional) ? [.dashed(HausCopy.optional)] : []))
    }

    var body: some View {
        ScreenScaffold(kind: .tabRoot, sectionSpacing: .regular) {
            header
            segment
            if showsHausCard { hausCard }
            // M10 A-P8: a real project without asks shows no ask card.
            if !model.asks.isEmpty { askCard }
            if showsBars {
                legend
                ScheduleChart(
                    layout: model.layout, todayLabel: ScreenCopy.Zeitplan.today,
                    accessibilityLabel: model.ariaLabel)
            } else {
                list
            }
            if !model.awarded.isEmpty { awardedCard }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.schedule")
    }
}

/// ZP-3 (IosZeitplan:69,110-113): 12 / 600, padding 8 x 4, radius 7, in the colours of the existing badges; „Läuft“
/// is outlined 1 `accent` on the tinted row, „Optional“ is the neutral badge.
private struct ScheduleStatusChip: View {
    let status: ListStatus

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 7)
        let (bg, fg): (Color, ColorToken) = switch status {
        case .done: (Tokens.oSoft.color, Tokens.oFg)
        case .running: (.clear, Tokens.aFg)
        case .optional: (Tokens.chip.color, Tokens.muted)
        case .selfPerformed: (Tokens.iSoft.color, Tokens.iFg)
        case .planned: (Tokens.open.color, Tokens.text)
        }
        Text(status.rawValue).interText(12, .semibold).foregroundStyle(fg.color)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(bg, in: shape)
            .overlay { if status == .running { shape.strokeBorder(Tokens.accent.color, lineWidth: 1) } }
            .fixedSize()
    }
}
