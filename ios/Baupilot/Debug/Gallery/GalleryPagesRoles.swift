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
                AddButton(label: "Gewerk hinzufügen", action: nil)
            }
            .environment(\.tabHeader, context)
        }
        GalleryGroup("TabRootHeader · filled plus, long project, no name") {
            TabRootHeader(title: "Dokumente", sub: "26 Dokumente · 11 Gewerke") {
                AddButton(label: "Dokument hinzufügen", iconSize: 20, action: nil)
            }
            .environment(\.tabHeader, TabHeaderContext(project: "Mehrfamilienhaus mit Tiefgarage · Lange Straße 123"))
        }
        GalleryGroup("TabBar · four tabs (Handwerker)") {
            TabBar(tabs: [.overview, .schedule, .inspections, .documents], selected: .schedule, onSelect: { _ in })
        }
        GalleryGroup("BackBar · arrow (screens 65/66)") {
            BackBar(label: "Zurück", arrow: true, action: nil, trailing: .text("Überspringen", action: nil))
        }
    }
}
#endif

#if DEBUG
/// docs/ux-review-2-farbe.md FA-5…FA-7: every StatusChip kind, the heading tags, the add actions, the button rule and a
/// field with `fieldBorder` beside a switch that is off.
struct GalleryColourPage: View {
    private static let chips: [(String, StatusChip.Kind)] = [
        ("Erledigt", .done), ("Läuft", .running), ("Geplant", .planned), ("Optional", .optional),
        ("Eigenleistung", .selfWork), ("3 Tage überfällig", .overdue), ("Mangel", .finding),
        ("noch 21 Tage", .dueSoon), ("noch 28 Tage", .later), ("Offen", .neutral),
    ]

    var body: some View {
        GalleryGroup("StatusChip · 24 high, icon 12, radius 7, 12/600 (FA-5)") {
            FlowLayout(spacing: 8, lineSpacing: 8) {
                ForEach(Self.chips, id: \.0) { StatusChip($0.0, kind: $0.1) }
            }
        }
        GalleryGroup("StatusChip · heading tag 13/600, padding 6 10, radius 8") {
            HStack(spacing: 8) {
                StatusChip("Angebote einholen", kind: .running, size: .header)
                StatusChip("Eigenleistung", kind: .selfWork, size: .header)
            }
        }
        GalleryGroup("AddButton 44 surface/accent · AddRow (FA-7)") {
            HStack(spacing: 12) {
                AddButton(label: "Gewerk hinzufügen", action: nil)
                AddButton(label: "Dokument hinzufügen", iconSize: 20, action: nil)
                AddRow("Gewerk hinzufügen", action: nil).frame(height: 34)
            }
        }
        GalleryGroup("Primary · Secondary (fieldBorder) · SecondaryIcon · finding (FA-6)") {
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    SecondaryButton("Rückfrage", size: .medium, action: nil)
                    PrimaryButton("Beauftragen", size: .medium, action: nil)
                }
                HStack(spacing: 10) {
                    SecondaryIconButton(label: "Dokument hinzufügen", action: nil)
                    DefectButton("Mangel", size: .small, action: nil)
                }
            }
        }
        GalleryGroup("Field fieldBorder · switch off/on (FA-1)") {
            HStack(spacing: 12) {
                DisplayField(label: "Betrag", value: "86,40 €", border: Tokens.fieldBorder)
                IosToggle(isOn: false, accessibilityLabel: "Aus", action: {})
                IosToggle(isOn: true, accessibilityLabel: "An", action: {})
            }
        }
    }
}
#endif
