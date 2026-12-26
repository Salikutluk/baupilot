import SwiftUI

enum NotificationsAction {
    case open(NavigationTarget)
    /// M9 W6.
    case markRead(String)
    case markAll([String])
}

/// Mitteilungen (IosMitteilungen.dc.html): back bar with "Alle gelesen", title, one card of rows per group.
struct NotificationsScreen: View {
    let model: NotificationsModel
    let backLabel: String
    let onBack: () -> Void
    let onAction: (NotificationsAction) -> Void
    /// M9 W6: with live actions every row marks itself read when opened, and "Alle gelesen" acts.
    var live = false

    private var unreadIds: [String] { model.groups.flatMap(\.items).filter(\.unread).map(\.id) }

    var body: some View {
        ScreenScaffold(kind: .detailNoBar, sectionSpacing: .regular) {
            BackBar(
                label: backLabel, action: onBack,
                trailing: .text(model.markAllLabel, action: live ? { onAction(.markAll(unreadIds)) } : nil),
                trailingIdentifier: "ph.Mitteilungen.markall")
            Text(model.title)
                .interText(32, .bold, tracking: -0.6)
                .foregroundStyle(Tokens.text.color)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            // docs/ux-review-feedback.md FB-19c.
            if model.groups.allSatisfy(\.items.isEmpty) {
                EmptyState(
                    ScreenCopy.Empty.notifications, action: ScreenCopy.Empty.notificationsAction,
                    identifier: "notifications.empty", onAction: { onAction(.open(.tab(.schedule))) })
            }
            ForEach(model.groups.filter { !$0.items.isEmpty }, id: \.title) { group in
                section(group)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen.notifications")
    }

    private func section(_ group: NotificationsModel.Group) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(group.title, style: .caps(inset: 4))
            Card(padding: EdgeInsets()) {
                VStack(spacing: 0) {
                    ForEach(Array(group.items.enumerated()), id: \.element.id) { index, item in
                        row(item, index: index)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func row(_ item: NotificationsModel.Item, index: Int) -> some View {
        let tile = ScreenCopy.Mitteilungen.tile(item.kind)
        NotificationRow(
            icon: tile.icon, iconBackground: tile.background, iconForeground: tile.foreground,
            title: item.title, when: item.when, text: item.text, unread: item.unread,
            showsDivider: index > 0, action: action(item))
        .accessibilityIdentifier("notification.\(item.id)")
    }

    private func action(_ item: NotificationsModel.Item) -> (() -> Void)? {
        if live {
            return {
                onAction(.markRead(item.id))
                if let target = item.target { onAction(.open(target)) }
            }
        }
        guard let target = item.target else { return nil }
        return { onAction(.open(target)) }
    }
}
