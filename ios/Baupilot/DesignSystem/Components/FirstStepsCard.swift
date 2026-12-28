import SwiftUI

/// docs/ux-review-2-erster-start.md ES-1 (IosHome.dc.html, `state = 'schritte'`): the 13/600 heading with „n von 4
/// erledigt“ and „Ausblenden“ (44 pt hit area, −14 pt margin), 6 pt above an r14 `surface` card of 48 pt rows: a 22 pt
/// mark (done: `oSoft` circle with a 14 pt `oFg` tick; open: a 2 pt `off` ring), the 15/600 title (done `muted` with
/// „Erledigt“ under it) and a chevron.
struct FirstStepsCard: View {
    let titles: [String]
    let done: [Bool]
    var onStep: (Int) -> Void = { _ in }
    var onHide: () -> Void = {}

    private var count: Int { done.filter { $0 }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(FirstStepsCopy.title).interText(13, .semibold).foregroundStyle(Tokens.muted.color)
                    .accessibilityAddTraits(.isHeader)
                Text(FirstStepsCopy.progress(count)).interText(13, .regular).foregroundStyle(Tokens.muted.color)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button(action: onHide) {
                    Text(FirstStepsCopy.hide).interText(13, .semibold).foregroundStyle(Tokens.accent.color)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.vertical, -14)
                .accessibilityLabel(FirstStepsCopy.hideLabel)
                .accessibilityIdentifier("home.firstSteps.hide")
            }
            .padding(.horizontal, 4)
            VStack(spacing: 0) {
                ForEach(Array(titles.enumerated()), id: \.offset) { index, title in
                    row(index, title, done: done[safe: index] ?? false)
                }
            }
            .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 14))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(FirstStepsCopy.groupLabel(count))
        .accessibilityIdentifier("home.firstSteps")
    }

    private func row(_ index: Int, _ title: String, done: Bool) -> some View {
        Button { onStep(index) } label: {
            HStack(spacing: 10) {
                Group {
                    if done {
                        Icon(.checkW30, size: 14, color: Tokens.oFg.color)
                            .frame(width: 22, height: 22)
                            .background(Tokens.oSoft.color, in: Circle())
                    } else {
                        Circle().strokeBorder(Tokens.off.color, lineWidth: 2).frame(width: 22, height: 22)
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).interText(15, .semibold).foregroundStyle((done ? Tokens.muted : Tokens.text).color)
                    if done { Text(FirstStepsCopy.doneLine).interText(13, .regular).foregroundStyle(Tokens.muted.color) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Icon(.chevronRightW22, size: 16, color: Tokens.muted.color)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            // CSS border-box: the 1 pt top border takes its own room.
            .padding(.top, index > 0 ? 1 : 0)
            .frame(minHeight: 48)
            .contentShape(Rectangle())
            .overlay(alignment: .top) {
                if index > 0 { Rectangle().fill(Tokens.border.color).frame(height: 1) }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(FirstStepsCopy.rowLabel(index, done: done))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("home.firstSteps.\(index + 1)")
    }
}
