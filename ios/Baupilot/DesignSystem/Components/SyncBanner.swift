import SwiftUI

/// docs/ux-review-feedback.md FB-17b: the narrow strip above a main screen while the device is offline or changes wait
/// to be sent. Full width, 13 text (line height 1.4), padding 7 20, at least 32 tall; offline `wSoft` / `wFg`, only
/// waiting `iSoft` / `iFg`. No icon: the icon set has only prototype shapes and none of them is a cloud. VoiceOver reads
/// it as a status (`.updatesFrequently`) and announces a new text.
public struct SyncBanner: View {
    private let text: String
    private let offline: Bool

    public init(_ text: String, offline: Bool) {
        self.text = text
        self.offline = offline
    }

    public var body: some View {
        Text(text)
            .interText(13, .regular, lineHeight: .factor(1.4), lines: .greedy)
            .foregroundStyle((offline ? Tokens.wFg.core : Tokens.iFg).color)
            .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.vertical, 7)
            .background((offline ? Tokens.wSoft : Tokens.iSoft).color)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.updatesFrequently)
            .accessibilityIdentifier("sync.banner")
            .onChange(of: text, initial: true) { _, new in AccessibilityNotification.Announcement(new).post() }
    }
}
