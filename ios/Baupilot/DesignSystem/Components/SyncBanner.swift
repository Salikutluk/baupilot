import SwiftUI

/// docs/ux-review-feedback.md FB-17b: the narrow strip above a main screen while the device is offline or changes wait
/// to be sent. Full width, 13 text (line height 1.4), padding 7 20, at least 32 tall; offline `wSoft` / `wFg`, only
/// waiting `iSoft` / `iFg`. No icon: the icon set has only prototype shapes and none of them is a cloud. VoiceOver reads
/// it as a status (`.updatesFrequently`) and announces a new text.
/// docs/ux-review-2-erster-start.md ES-9: with `onRetry` the failed variant: `eSoft`, padding 0 12 0 20, gap 8, the 13
/// `eFg` text (padding 7 0) and „Erneut senden“ (44 pt hit area, a 32 pt capsule, padding 0 12, r16, 1 pt `eFg` border,
/// 13/600 `eFg`).
public struct SyncBanner: View {
    private let text: String
    private let offline: Bool
    private let onRetry: (() -> Void)?

    public init(_ text: String, offline: Bool, onRetry: (() -> Void)? = nil) {
        self.text = text
        self.offline = offline
        self.onRetry = onRetry
    }

    /// The strip's fill, also behind the status bar.
    static func fill(offline: Bool, failed: Bool) -> ColorToken { failed ? Tokens.eSoft.core : offline ? Tokens.wSoft : Tokens.iSoft }

    public var body: some View {
        if let onRetry {
            HStack(spacing: 8) {
                label.padding(.vertical, 7)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button(action: onRetry) {
                    Text(SyncText.retry).interText(13, .semibold).foregroundStyle(Tokens.eFg.color)
                        .padding(.horizontal, 12)
                        .frame(height: 32)
                        // Circular corners: the default style drew stray bars at the ends of the 1 pt outline.
                        .overlay(Capsule(style: .circular).strokeBorder(Tokens.eFg.color, lineWidth: 1))
                        .fixedSize()
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .fixedSize(horizontal: true, vertical: false)
                .accessibilityIdentifier("sync.retry")
            }
            .padding(.leading, 20)
            .padding(.trailing, 12)
            .background(Tokens.eSoft.core.color)
            .accessibilityElement(children: .contain)
        } else {
            label
                .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.vertical, 7)
                .background(Self.fill(offline: offline, failed: false).color)
        }
    }

    private var label: some View {
        Text(text)
            .interText(13, .regular, lineHeight: .factor(1.4), lines: .greedy)
            .foregroundStyle((onRetry != nil ? Tokens.eFg : offline ? Tokens.wFg.core : Tokens.iFg).color)
            .accessibilityAddTraits(.updatesFrequently)
            .accessibilityIdentifier("sync.banner")
            .onChange(of: text, initial: true) { _, new in AccessibilityNotification.Announcement(new).post() }
    }
}
