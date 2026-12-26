#if DEBUG
import SwiftUI

/// docs/ux-review-rollen.md RO-24b: a locked control with its quiet line, and the role line of „Beteiligte einladen“.
struct GalleryRolesPage: View {
    var body: some View {
        GalleryGroup("locked · 40 %, disabled; QuietLine 13 muted, line height 1.35") {
            VStack(alignment: .leading, spacing: 6) {
                PrimaryButton("Gewerk hinzufügen", action: {}).locked(true)
                QuietLine(AppAlert.tradeAddForbidden.rawValue)
            }
        }
        GalleryGroup("QuietLine · role line (RO-24f)") {
            QuietLine(ScreenCopy.Roles.lines[1])
        }
    }
}
#endif
