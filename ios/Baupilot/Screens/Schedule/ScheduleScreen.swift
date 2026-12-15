import SwiftUI

enum ScheduleAction {
    case openTrade(String)
}

/// Zeitplan (IosZeitplan.dc.html): header, ask card, legend and the time chart.
struct ScheduleScreen: View {
    let model: ScheduleModel
    let onAction: (ScheduleAction) -> Void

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

    /// Kicker and title (IosZeitplan:21-22).
    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(model.moveInLabel)
                .interText(13, .semibold)
                .foregroundStyle(Tokens.muted.color)
            Text(ScreenCopy.Zeitplan.title)
                .interText(32, .bold, tracking: -0.6)
                .foregroundStyle(Tokens.text.color)
                .accessibilityAddTraits(.isHeader)
        }
    }

    private var legend: some View {
        ScheduleLegend(items: [
            .square(ScreenCopy.Zeitplan.legendDone, Tokens.done),
            .square(ScreenCopy.Zeitplan.legendRunning, Tokens.accent),
            .square(ScreenCopy.Zeitplan.legendPlanned, Tokens.plan),
            .diamond(ScreenCopy.Zeitplan.legendAsk),
        ])
    }

    var body: some View {
        ScreenScaffold(kind: .tabRoot, sectionSpacing: .regular) {
            header
            // M10 A-P8: a real project without asks shows no ask card.
            if !model.asks.isEmpty { askCard }
            legend
            ScheduleChart(
                layout: model.layout, todayLabel: ScreenCopy.Zeitplan.today,
                accessibilityLabel: model.ariaLabel)
            if !model.awarded.isEmpty { awardedCard }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.schedule")
    }
}
