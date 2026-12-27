import SwiftUI

/// docs/ux-review-2-navigation.md NV-3/NV-5: what every tab root shows in its header, set once by the shell.
/// The default (empty project, no actions) draws the prototype's look without behaviour.
public struct TabHeaderContext {
    /// „Einfamilienhaus · Musterweg 12“; the project of the switcher.
    public var project: String
    /// „Max Mustermann“; the avatar's spoken name. Empty: the avatar shows `ic_user`.
    public var name: String
    public var initials: String
    public var onProject: (() -> Void)?
    public var onAvatar: (() -> Void)?

    public init(
        project: String = "", name: String = "", initials: String = "", onProject: (() -> Void)? = nil,
        onAvatar: (() -> Void)? = nil
    ) {
        self.project = project
        self.name = name
        self.initials = initials
        self.onProject = onProject
        self.onAvatar = onAvatar
    }
}

private struct TabHeaderContextKey: EnvironmentKey {
    static var defaultValue: TabHeaderContext { TabHeaderContext() }
}

public extension EnvironmentValues {
    var tabHeader: TabHeaderContext {
        get { self[TabHeaderContextKey.self] }
        set { self[TabHeaderContextKey.self] = newValue }
    }
}

/// The header of a tab root (IosHome:18-31, IosZeitplan:18-29): the project switcher (15/600 `text`, ellipsis, 16 pt
/// `accent` chevron, ≥ 44 high), then the 32/700 title with the page actions and the 44 pt avatar (`aSoft`, initials
/// 15/700 `aFg`), 8 apart; an optional 13/600 `muted` line under the title (NV-11, NV-12).
public struct TabRootHeader<Actions: View>: View {
    private let title: String
    private let sub: String?
    private let actions: Actions
    @Environment(\.tabHeader) private var context

    public init(title: String, sub: String? = nil, @ViewBuilder actions: () -> Actions) {
        self.title = title
        self.sub = sub
        self.actions = actions()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { context.onProject?() } label: {
                HStack(spacing: 4) {
                    // IosHome:20 `white-space: nowrap; text-overflow: ellipsis`: one line with an ellipsis; past `.large`
                    // the name wraps (the accessibility audit reports a truncating line as clipped text).
                    Text(context.project).interText(15, .semibold)
                        .foregroundStyle(Tokens.text.color)
                    Icon(.chevronDown, size: 16, color: Tokens.accent.color)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Bauvorhaben wechseln, aktuell \(context.project)")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("nav.project")
            HStack(spacing: 8) {
                Text(title)
                    .interText(32, .bold, tracking: -0.6)
                    .foregroundStyle(Tokens.text.color)
                    .accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity, alignment: .leading)
                actions
                TabHeaderAvatar(name: context.name, initials: context.initials, action: context.onAvatar)
            }
            if let sub {
                Text(sub).interText(13, .semibold).foregroundStyle(Tokens.muted.color)
            }
        }
    }
}

public extension TabRootHeader where Actions == EmptyView {
    init(title: String, sub: String? = nil) {
        self.init(title: title, sub: sub) { EmptyView() }
    }
}

/// NV-5: 44 pt `aSoft` circle with the initials (15/700 `aFg`); without a name the `ic_user` icon.
struct TabHeaderAvatar: View {
    let name: String
    let initials: String
    let action: (() -> Void)?

    var body: some View {
        Button { action?() } label: {
            Group {
                if name.isEmpty || initials.isEmpty {
                    Icon(.user, size: 20, color: Tokens.aFg.color)
                } else {
                    Text(initials).interText(15, .bold).foregroundStyle(Tokens.aFg.color)
                }
            }
            .frame(width: 44, height: 44)
            .background(Tokens.aSoft.color, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name.isEmpty ? "Profil" : "Profil, \(name)")
        .accessibilityIdentifier("nav.avatar")
    }
}

/// The round page actions of the header: 44 pt `surface` with a 22 pt `accent` plus (IosZeitplan:24, IosKosten),
/// or the filled `accent` one (IosDokumente).
public struct TabHeaderPlus: View {
    private let label: String
    private let filled: Bool
    private let action: (() -> Void)?

    public init(label: String, filled: Bool = false, action: (() -> Void)?) {
        self.label = label
        self.filled = filled
        self.action = action
    }

    public var body: some View {
        Button { action?() } label: {
            Icon(.plusW24, size: filled ? 20 : 22, color: (filled ? Tokens.onAccent : Tokens.accent).color)
                .frame(width: 44, height: 44)
                .background((filled ? Tokens.accent : Tokens.surface).color, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
