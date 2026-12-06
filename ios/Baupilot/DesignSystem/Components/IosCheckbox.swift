import SwiftUI

/// Checkbox (IosRegistrieren.dc.html): a 24 box, radius 7. Checked: `accent` fill with a 16 `onAccent` tick (stroke 2.2).
/// Unchecked: 2 `border` outline on `surface`. The hit shape grows to 44 × 44 without moving the layout.
public struct IosCheckbox: View {
    private let isOn: Bool
    private let accessibilityLabel: String
    private let action: () -> Void

    public init(isOn: Bool, accessibilityLabel: String, action: @escaping () -> Void) {
        self.isOn = isOn
        self.accessibilityLabel = accessibilityLabel
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            ZStack {
                if isOn {
                    RoundedRectangle(cornerRadius: 7).fill(Tokens.accent.color)
                    Icon(.checkW22, size: 16, color: Tokens.onAccent.color)
                } else {
                    RoundedRectangle(cornerRadius: 7).fill(Tokens.surface.color)
                    RoundedRectangle(cornerRadius: 7).strokeBorder(Tokens.border.color, lineWidth: 2)
                }
            }
            .frame(width: 24, height: 24)
            .contentShape(MinimumHitShape())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(accessibilityLabel))
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
    }
}
