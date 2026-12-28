import SwiftUI

/// docs/ux-review-2-farbe.md FA-7: the header's add action, a round 44 pt `surface` button with an `accent` plus
/// (stroke 2.4): 22 pt on Zeitplan and Kosten (IosZeitplan:24, IosKosten), 20 pt on Dokumente (IosDokumente:27).
public struct AddButton: View {
    private let label: String
    private let iconSize: CGFloat
    private let action: (() -> Void)?

    public init(label: String, iconSize: CGFloat = 22, action: (() -> Void)?) {
        self.label = label
        self.iconSize = iconSize
        self.action = action
    }

    public var body: some View {
        Button { action?() } label: {
            Icon(.plusW24, size: iconSize, color: Tokens.accent.color)
                .frame(width: 44, height: 44)
                .background(Tokens.surface.color, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// FA-7: the add row of a list, „+ <Objekt> hinzufügen“: a 20 pt plus (stroke 2.4) and 16/600 `accent`, gap 12
/// (IosZeitplanVorschau:33). The caller sets height and insets.
public struct AddRow: View {
    private let title: String
    private let action: (() -> Void)?
    private let spacing: CGFloat

    public init(_ title: String, spacing: CGFloat = 12, action: (() -> Void)?) {
        self.title = title
        self.spacing = spacing
        self.action = action
    }

    public var body: some View {
        Button { action?() } label: {
            HStack(spacing: spacing) {
                Icon(.plusW24, size: 20, color: Tokens.accent.color)
                Text(title).interText(16, .semibold).foregroundStyle(Tokens.accent.color)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
