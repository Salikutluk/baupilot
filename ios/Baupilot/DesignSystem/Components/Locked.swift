import SwiftUI

/// docs/ux-review-rollen.md RO-24b: a control the role may not use stays visible, dimmed (40 %) and without action;
/// VoiceOver reads it as dimmed. Android: `Modifier.locked()`.
extension View {
    func locked(_ isLocked: Bool) -> some View {
        disabled(isLocked).opacity(isLocked ? 0.4 : 1)
    }
}

/// RO-24b/d/f, MA-23b: a quiet line under a control (13 regular `muted`, line height 18, IosMailVorschau.dc.html:37).
/// Android: `QuietLine` (13 / 18).
struct QuietLine: View {
    let text: String
    var identifier: String?

    init(_ text: String, identifier: String? = nil) {
        self.text = text
        self.identifier = identifier
    }

    var body: some View {
        Text(text)
            .interText(13, .regular, lineHeight: .factor(18.0 / 13.0), lines: .greedy)
            .foregroundStyle(Tokens.muted.color)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier(identifier ?? "quiet.line")
    }
}
