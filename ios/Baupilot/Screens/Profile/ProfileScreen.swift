import SwiftUI

enum ProfileAction {
    case signOut
    /// M9 W2: a settings switch changed (prefs key, new state).
    case toggle(String, Bool)
    /// M10 A-P3 (live only): „Darstellung“ asks System, Hell or Dunkel.
    case appearance
}

/// Profil (IosProfil.dc.html): the content of the page sheet (docs/ux-review-2-navigation.md NV-8): „Fertig“, title,
/// profile card and three settings groups. The card and the link
/// rows have no action except Abmelden (`ProfileAction.signOut`); toggles flip local, non-persisted state seeded from the fixture (D16).
struct ProfileScreen: View {
    let model: ProfileModel

    /// Owned by the shell, so the switches keep their state while the tab's view is rebuilt.
    @Binding var toggles: [String: Bool]

    var onAction: (ProfileAction) -> Void = { _ in }
    /// M10: the card opens „Profil bearbeiten“; Projekt, Beteiligte and Daten exportieren open their pages.
    var onM10: ((M10Screen) -> Void)?
    /// docs/ux-review-feedback.md FB-17a: „Zuletzt synchronisiert …“ under the list; `nil` in the demo and snapshots.
    var syncLine: String?
    /// NV-8: „Fertig“ closes the sheet.
    var onDone: () -> Void = {}

    private static let m10Rows: [String: M10Screen] = ["0.0": .projektWechseln, "0.2": .mitgliedEinladen, "2.1": .datenexport]

    /// Switch states seeded from the fixture's `checked` values.
    static func initialToggles(for model: ProfileModel) -> [String: Bool] {
        var initial: [String: Bool] = [:]
        for (groupIndex, group) in model.groups.enumerated() {
            for (rowIndex, row) in group.rows.enumerated() where row.isToggle {
                initial[key(groupIndex, rowIndex)] = row.checked ?? false
            }
        }
        return initial
    }

    private static func key(_ group: Int, _ row: Int) -> String { "\(group).\(row)" }

    private func isOn(_ group: Int, _ row: Int) -> Binding<Bool> {
        let key = Self.key(group, row)
        let prefKey = model.groups.indices.contains(group) && model.groups[group].rows.indices.contains(row)
            ? model.groups[group].rows[row].prefKey : nil
        return Binding(get: { toggles[key] ?? false }, set: { on in
            toggles[key] = on
            if let prefKey { onAction(.toggle(prefKey, on)) }
        })
    }

    @ViewBuilder
    private var profileCard: some View {
        if let onM10 {
            Button { onM10(.profilBearbeiten) } label: { card }
                .buttonStyle(.plain)
                .accessibilityIdentifier("ph.Profil.card")
        } else {
            card.accessibilityIdentifier("ph.Profil.card")
        }
    }

    private var card: some View {
        Card(style: .standard, padding: EdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14)) {
            HStack(spacing: 12) {
                Avatar(initials: model.initials, size: .s48, photo: model.photo.flatMap { UIImage(contentsOfFile: $0.path) })
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.name)
                        .interText(17, .semibold)
                        .foregroundStyle(Tokens.text.color)
                    Text(model.contact)
                        .interText(14, .regular)
                        .foregroundStyle(Tokens.muted.color)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Icon(.chevronRightW22, size: 16, color: Tokens.muted.color)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func trailing(_ row: ProfileModel.Row, group: Int, index: Int) -> SettingsRow.Trailing {
        if row.isToggle { return .toggle(isOn: isOn(group, index)) }
        if row.isLink { return .link(value: row.value) }
        return .none
    }

    private func section(_ group: ProfileModel.Group, index groupIndex: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            // M10 I-P2: „Alle“ at Benachrichtigungen opens Benachrichtigungen (Android M10A-D29).
            SectionHeader(group.title, style: group.link.map { link in
                .caps(inset: 14, link: .init(
                    title: link, size: 13, action: onM10.map { open in { open(.benachrichtigungen) } },
                    identifier: "profile.notifications.all"))
            } ?? .caps)
            Card(style: .standard, padding: EdgeInsets()) {
                VStack(spacing: 0) {
                    ForEach(Array(group.rows.enumerated()), id: \.offset) { index, row in
                        let isSignOut = row.label == ScreenCopy.Profil.signOutRow
                        SettingsRow(
                            label: row.label,
                            trailing: trailing(row, group: groupIndex, index: index),
                            tone: isSignOut ? .danger : .regular,
                            showsDivider: index > 0,
                            identifier: row.isToggle ? "profile.switch.\(groupIndex).\(index)" : "ph.Profil.row.\(groupIndex).\(index)",
                            action: isSignOut ? { onAction(.signOut) }
                                : row.label == ScreenCopy.Profil.appearanceRow && onM10 != nil ? { onAction(.appearance) }
                                : m10Action(groupIndex, index))
                    }
                }
            }
        }
    }

    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 18) {
                // IosProfil:22-24: a 56 high row with „Fertig“ (17/600 `accent`, ≥ 44), margin-bottom -14.
                Button(action: onDone) {
                    Text(ScreenCopy.Profil.done).interText(17, .semibold).foregroundStyle(Tokens.accent.color)
                        .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("profile.done")
                .frame(maxWidth: .infinity, minHeight: 56, alignment: .trailing)
                .padding(.bottom, -14)
                // M10 I-P2: „Hilfe“ beside the title (margin -12 in the prototype: the 44 pt hit area leaves the row height).
                LargeTitleHeader(title: ScreenCopy.Profil.title)
                    .overlay(alignment: .trailing) {
                        LargeTitleHeader.TrailingView(
                            trailing: .link(text: ScreenCopy.Profil.help, action: onM10.map { open in { open(.hilfe) } }),
                            identifier: "profile.help")
                    }
                profileCard
                ForEach(Array(model.groups.enumerated()), id: \.offset) { index, group in
                    section(group, index: index)
                }
                if let syncLine {
                    Text(syncLine).interText(13, .regular).foregroundStyle(Tokens.muted.color)
                        .padding(.horizontal, 14)
                        .padding(.top, -6)
                        .accessibilityIdentifier("profile.sync")
                }
            }
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            .padding(EdgeInsets(
                top: ProfileSheetLayout.top, leading: Tokens.Layout.gutter, bottom: 34, trailing: Tokens.Layout.gutter))
        }
        .scrollIndicators(.hidden)
        .background(Tokens.bg.color)
        .foregroundStyle(Tokens.text.color)
        // The page fills the sheet's stack and starts at the sheet's edge (`ProfileSheetLayout`).
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.profile")
    }

    private func m10Action(_ group: Int, _ row: Int) -> (() -> Void)? {
        // docs/ux-review-onboarding.md OB-35c: „Fragen zum Bauvorhaben“ (real projects only) opens the questions.
        let label = model.groups[safe: group]?.rows[safe: row]?.label
        guard let onM10, let screen = label == HausCopy.profileRow ? .hausFragen : Self.m10Rows[Self.key(group, row)] else { return nil }
        return { onM10(screen) }
    }
}
