import SwiftUI

/// Bottom tab bar: 84 tall, border-box including the 1 pt top border, five equal columns.
/// Taps only report the selection; navigation is the caller's job.
public struct TabBar: View {
    public enum Tab: CaseIterable {
        case overview, schedule, inspections, documents, profile

        var title: String {
            switch self {
            case .overview: return "Übersicht"
            case .schedule: return "Zeitplan"
            case .inspections: return "Abnahmen"
            case .documents: return "Dokumente"
            case .profile: return "Profil"
            }
        }

        /// UI-test hook (§5.6).
        var identifier: String {
            switch self {
            case .overview: return "tab.home"
            case .schedule: return "tab.schedule"
            case .inspections: return "tab.inspections"
            case .documents: return "tab.documents"
            case .profile: return "tab.profile"
            }
        }

        var icon: BaupilotIcon {
            switch self {
            case .overview: return .home
            case .schedule: return .calendar
            case .inspections: return .clipboardCheck
            case .documents: return .folder
            case .profile: return .user
            }
        }
    }

    private let selected: Tab
    private let border: ColorToken
    private let badges: [Tab: (text: String, label: String)]
    private let onSelect: (Tab) -> Void

    /// `badges` (docs/ux-review-maengel.md MA-21b): a count on a tab's icon and the tab's spoken label.
    public init(
        selected: Tab, border: ColorToken = Tokens.border.core, badges: [Tab: (text: String, label: String)] = [:],
        onSelect: @escaping (Tab) -> Void
    ) {
        self.selected = selected
        self.border = border
        self.badges = badges
        self.onSelect = onSelect
    }

    public var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(border.color)
                .frame(height: 1)
            HStack(alignment: .top, spacing: 0) {
                ForEach(Tab.allCases, id: \.self) { tab in
                    item(tab)
                }
            }
            .padding(.top, 8)
            .padding(.horizontal, 4)
            .padding(.bottom, 0)
            Spacer(minLength: 0)
        }
        .frame(height: 84, alignment: .top)
        .background(Tokens.bar.color)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Hauptnavigation")
    }

    private func item(_ tab: Tab) -> some View {
        let isSelected = tab == selected
        let color = isSelected ? Tokens.accent.color : Tokens.muted.color
        return Button(action: { onSelect(tab) }) {
            VStack(spacing: 4) {
                Icon(tab.icon, size: 24, color: color)
                    .overlay(alignment: .topTrailing) {
                        if let badge = badges[tab] {
                            // An 18 pt `danger` pill, 11/700 `onAccent`, its leading edge 6 pt past the icon's centre.
                            Text(badge.text).interText(11, .bold).foregroundStyle(Tokens.onAccent.color)
                                .padding(.horizontal, 5)
                                .frame(minWidth: 18, minHeight: 18)
                                .background(Tokens.danger.color, in: Capsule())
                                .fixedSize()
                                .offset(x: 12, y: -4)
                        }
                    }
                Text(tab.title)
                    .interText(10, .semibold)
                    .foregroundStyle(color)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .top)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(badges[tab]?.label ?? tab.title)
        .accessibilityIdentifier(tab.identifier)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
