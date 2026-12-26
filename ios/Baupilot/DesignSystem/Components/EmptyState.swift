import SwiftUI

/// docs/ux-review-feedback.md FB-19a: an empty list. One sentence (15 `muted`, line height 1.4, centred) and under it a
/// `SecondaryButton` with the next step, 16 apart; no illustration. It sits where the list would be: 32 from the top,
/// 24 from the sides of its slot.
public struct EmptyState: View {
    private let text: String
    private let action: String
    private let onAction: (() -> Void)?
    private let identifier: String

    public init(_ text: String, action: String, identifier: String, onAction: (() -> Void)?) {
        self.text = text
        self.action = action
        self.identifier = identifier
        self.onAction = onAction
    }

    public var body: some View {
        VStack(spacing: 16) {
            Text(text)
                .interText(15, .regular, lineHeight: .factor(1.4), lines: .greedy)
                .foregroundStyle(Tokens.muted.color)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
            SecondaryButton(action, size: .medium, action: onAction)
                .accessibilityIdentifier("\(identifier).action")
        }
        .padding(EdgeInsets(top: 32, leading: 24, bottom: 16, trailing: 24))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
    }
}
