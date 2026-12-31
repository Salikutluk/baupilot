import SwiftUI

/// 44 pt navigation bar: a back link with an optional trailing element, or the modal
/// cancel / title / confirm bar.
public struct BackBar: View {
    public enum Trailing {
        case none
        case counter(String)
        case note(String)
        case icon(BaupilotIcon, size: CGFloat, label: String, action: (() -> Void)?)
        case text(String, action: (() -> Void)?)
        /// A destructive text link in `err` („Löschen“, IosEigenerPruefpunkt:22).
        case destructive(String, action: (() -> Void)?)
        /// A text link like `.text` whose spoken label says more (docs/ux-review-3.md UX3-2 „Bericht“).
        case labeledText(String, label: String, action: (() -> Void)?)
    }

    private enum Mode {
        case back(label: String, chevron: Bool, arrow: Bool, action: (() -> Void)?, trailing: Trailing, trailingIdentifier: String?)
        case modal(
            cancel: String, title: String, confirm: String,
            onCancel: (() -> Void)?, onConfirm: (() -> Void)?,
            cancelIdentifier: String?, confirmIdentifier: String?)
    }

    private let mode: Mode

    /// `chevron: false` draws the leading link as text only (UX-34: „Später“ leaves a flow instead of going back).
    /// `arrow: true` draws the 12×20 arrow of IosHausFragen/IosZeitplanVorschau:20 (gap 4) instead of the 24 pt chevron.
    public init(
        label: String, chevron: Bool = true, arrow: Bool = false, action: (() -> Void)?, trailing: Trailing = .none,
        trailingIdentifier: String? = nil
    ) {
        mode = .back(
            label: label, chevron: chevron, arrow: arrow, action: action, trailing: trailing,
            trailingIdentifier: trailingIdentifier)
    }

    private init(mode: Mode) {
        self.mode = mode
    }

    public static func modal(
        cancel: String,
        title: String,
        confirm: String,
        onCancel: (() -> Void)? = nil,
        onConfirm: (() -> Void)? = nil,
        cancelIdentifier: String? = nil,
        confirmIdentifier: String? = nil
    ) -> BackBar {
        BackBar(
            mode: .modal(
                cancel: cancel, title: title, confirm: confirm,
                onCancel: onCancel, onConfirm: onConfirm,
                cancelIdentifier: cancelIdentifier, confirmIdentifier: confirmIdentifier))
    }

    public var body: some View {
        switch mode {
        case let .back(label, chevron, arrow, action, trailing, trailingIdentifier):
            HStack(spacing: 0) {
                Button(action: { action?() }) {
                    HStack(spacing: arrow ? 4 : 2) {
                        if chevron, arrow {
                            BackArrow()
                                .stroke(Tokens.accent.color, style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                                .frame(width: 12, height: 20)
                        } else if chevron {
                            Icon(.chevronLeftW24, size: 24, color: Tokens.accent.color)
                        }
                        Text(label)
                            .interText(17, .regular)
                            .foregroundStyle(Tokens.accent.color)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("nav.back")
                // The chevron's 24 box has 6 of air on the left; the 12×20 arrow and plain text start at the edge.
                .padding(.leading, chevron && !arrow ? -6 : 0)
                Spacer(minLength: 0)
                trailingView(trailing, identifier: trailingIdentifier)
            }
            .frame(height: 44)
        case let .modal(cancel, title, confirm, onCancel, onConfirm, cancelIdentifier, confirmIdentifier):
            HStack(spacing: 0) {
                Button(action: { onCancel?() }) {
                    Text(cancel)
                        .interText(17, .regular)
                        .foregroundStyle(Tokens.accent.color)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(cancelIdentifier ?? "")
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(title)
                    .interText(17, .semibold)
                    .foregroundStyle(Tokens.text.color)
                    .fixedSize()
                    .layoutPriority(1)
                    .accessibilityAddTraits(.isHeader)
                Button(action: { onConfirm?() }) {
                    Text(confirm)
                        .interText(17, .semibold)
                        .foregroundStyle(Tokens.accent.color)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(confirmIdentifier ?? "")
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .frame(height: 44)
        }
    }

    @ViewBuilder
    private func trailingView(_ trailing: Trailing, identifier: String?) -> some View {
        switch trailing {
        case .none:
            EmptyView()
        case let .counter(text):
            Text(text)
                .interText(15, .semibold)
                .foregroundStyle(Tokens.muted.color)
        case let .note(text):
            Text(text)
                .interText(15, .regular)
                .foregroundStyle(Tokens.muted.color)
        case let .icon(icon, size, label, action):
            Button(action: { action?() }) {
                Icon(icon, size: size, color: Tokens.accent.color)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label)
            .optionalIdentifier(identifier)
        case let .text(text, action), let .destructive(text, action):
            let destructive = if case .destructive = trailing { true } else { false }
            textLink(text, color: destructive ? Tokens.err.core : Tokens.accent, action: action, identifier: identifier)
        case let .labeledText(text, label, action):
            textLink(text, color: Tokens.accent, action: action, identifier: identifier)
                .accessibilityLabel(label)
        }
    }

    private func textLink(_ text: String, color: ColorToken, action: (() -> Void)?, identifier: String?) -> some View {
        Button(action: { action?() }) {
            Text(text)
                .interText(17, .regular)
                .foregroundStyle(color.color)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .optionalIdentifier(identifier)
    }
}

/// The 12×20 back arrow of IosHausFragen/IosZeitplanVorschau:20: `M10 2L2 10l8 8` (stroked by `BackBar`).
private struct BackArrow: Shape {
    func path(in rect: CGRect) -> Path {
        let x = rect.width / 12, y = rect.height / 20
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + 10 * x, y: rect.minY + 2 * y))
        path.addLine(to: CGPoint(x: rect.minX + 2 * x, y: rect.minY + 10 * y))
        path.addLine(to: CGPoint(x: rect.minX + 10 * x, y: rect.minY + 18 * y))
        return path
    }
}
