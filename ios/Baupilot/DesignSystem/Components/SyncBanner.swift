import SwiftUI

/// docs/ux-review-feedback.md FB-17b: the narrow strip above a main screen while the device is offline or changes wait
/// to be sent. Full width, 13 text (line height 1.4), padding 7 20, at least 32 tall; offline `wSoft` / `wFg`, only
/// waiting `iSoft` / `iFg`. No icon: the icon set has only prototype shapes and none of them is a cloud. VoiceOver reads
/// it as a status (`.updatesFrequently`) and announces a new text.
/// docs/ux-review-2-erster-start.md ES-9: with `onRetry` the failed variant: `eSoft`, padding 0 12 0 20, gap 8, the 13
/// `eFg` text (padding 7 0) and „Erneut senden“ (44 pt hit area, a 32 pt capsule, padding 0 12, r16, 1 pt `eFg` border,
/// 13/600 `eFg`).
/// docs/willkommen-und-bestaetigung.md WB-3: `warn` draws the same strip in `wSoft` / `wFg` (the e-mail reminder,
/// identifiers `verify.banner` / `verify.resend`).
public struct SyncBanner: View {
    private let text: String
    private let offline: Bool
    private let onRetry: (() -> Void)?
    private let warn: Bool

    public init(_ text: String, offline: Bool, onRetry: (() -> Void)? = nil, warn: Bool = false) {
        self.text = text
        self.offline = offline
        self.onRetry = onRetry
        self.warn = warn
    }

    /// WB-3: the reminder's text.
    static let reminderText = String(localized: "Bitte E-Mail-Adresse bestätigen.")

    private var retryFg: ColorToken { warn ? Tokens.wFg.core : Tokens.eFg }

    /// The strip's fill, also behind the status bar.
    static func fill(offline: Bool, failed: Bool) -> ColorToken { failed ? Tokens.eSoft.core : offline ? Tokens.wSoft : Tokens.iSoft }

    public var body: some View {
        if let onRetry {
            HStack(spacing: 8) {
                label.padding(.vertical, 7)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button(action: onRetry) {
                    Text(SyncText.retry).interText(13, .semibold).foregroundStyle(retryFg.color)
                        .padding(.horizontal, 12)
                        .frame(height: 32)
                        // Circular corners: the default style drew stray bars at the ends of the 1 pt outline.
                        .overlay(Capsule(style: .circular).strokeBorder(retryFg.color, lineWidth: 1))
                        .fixedSize()
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .fixedSize(horizontal: true, vertical: false)
                .accessibilityIdentifier(warn ? "verify.resend" : "sync.retry")
            }
            .padding(.leading, 20)
            .padding(.trailing, 12)
            .background((warn ? Tokens.wSoft : Tokens.eSoft.core).color)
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
            .foregroundStyle((onRetry != nil ? retryFg : offline ? Tokens.wFg.core : Tokens.iFg).color)
            .accessibilityAddTraits(.updatesFrequently)
            .accessibilityIdentifier(warn ? "verify.banner" : "sync.banner")
            .onChange(of: text, initial: true) { _, new in AccessibilityNotification.Announcement(new).post() }
    }
}
