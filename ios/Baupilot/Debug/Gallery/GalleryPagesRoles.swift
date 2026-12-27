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

/// docs/ux-review-2-navigation.md NV-3/NV-5: the tab-root header (switcher, title, actions, avatar), the avatar without a
/// name, and the four-tab bar of a Handwerker (NV-2).
struct GalleryNavigationPage: View {
    private let context = TabHeaderContext(project: "Einfamilienhaus · Musterweg 12", name: "Max Mustermann", initials: "MM")

    var body: some View {
        GalleryGroup("TabRootHeader · bell + avatar") {
            TabRootHeader(title: "Übersicht") {
                LargeTitleHeader.TrailingView(trailing: .bell(unread: true, label: "Mitteilungen, 2 neu", action: nil))
            }
            .environment(\.tabHeader, context)
        }
        GalleryGroup("TabRootHeader · plus + sub line") {
            TabRootHeader(title: "Zeitplan", sub: "Einzug geplant September 2027") {
                TabHeaderPlus(label: "Gewerk hinzufügen", action: nil)
            }
            .environment(\.tabHeader, context)
        }
        GalleryGroup("TabRootHeader · filled plus, long project, no name") {
            TabRootHeader(title: "Dokumente", sub: "26 Dokumente · 11 Gewerke") {
                TabHeaderPlus(label: "Dokument hinzufügen", filled: true, action: nil)
            }
            .environment(\.tabHeader, TabHeaderContext(project: "Mehrfamilienhaus mit Tiefgarage · Lange Straße 123"))
        }
        GalleryGroup("TabBar · four tabs (Handwerker)") {
            TabBar(tabs: [.overview, .schedule, .inspections, .documents], selected: .schedule, onSelect: { _ in })
        }
    }
}
#endif
