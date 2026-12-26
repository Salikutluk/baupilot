#if DEBUG
import SwiftUI

/// docs/ux-review-feedback.md FB-17b, FB-18a/b, FB-19a: the empty state, the sync banner and a checked form field.
struct GalleryStatesPage: View {
    var body: some View {
        GalleryGroup("EmptyState · 15 muted centred, SecondaryButton medium, gap 16, padding 32 24") {
            EmptyState(
                ScreenCopy.Empty.notifications, action: ScreenCopy.Empty.notificationsAction, identifier: "gallery.empty",
                onAction: nil)
        }
        GalleryGroup("SyncBanner · offline wSoft/wFg, waiting iSoft/iFg, 13, padding 7 20") {
            VStack(spacing: 8) {
                SyncBanner(SyncText.banner(offline: true, pending: 3) ?? "", offline: true)
                SyncBanner(SyncText.banner(offline: false, pending: 1) ?? "", offline: false)
            }
            .padding(.horizontal, -20)
        }
        GalleryGroup("M10Field · required „ *“, error 13 danger, border danger") {
            VStack(alignment: .leading, spacing: 16) {
                M10Field(label: "Name", value: "Einfamilienhaus Musterweg 12", required: true)
                M10Field(
                    label: "Betrag", value: "", text: .constant("12,3,4"), identifier: "gallery.amount", required: true,
                    error: FieldRules.Copy.amount)
            }
        }
    }
}
#endif
