import SwiftUI

/// docs/ux-review-2-erster-start.md ES-6 (IosHome.dc.html, `state = 'beispiel'`): the example mode's strip over every
/// tab root, where the sync banner sits: `aSoft`, padding 0 12 0 20, gap 8, „Beispielprojekt“ 13/600 `aFg` and
/// „Eigenes Bauvorhaben anlegen“ (44 pt hit area, a 32 pt `accent` capsule, padding 0 12, r16, 13/600 `onAccent`).
struct ExampleBanner: View {
    var onCreate: () -> Void = {}

    var body: some View {
        HStack(spacing: 8) {
            Text(ExampleCopy.label).interText(13, .semibold).foregroundStyle(Tokens.aFg.color)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.updatesFrequently)
                .accessibilityIdentifier("example.banner")
            Button(action: onCreate) {
                Text(ExampleCopy.create).interText(13, .semibold).foregroundStyle(Tokens.onAccent.color)
                    .fixedSize()
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .background(Tokens.accent.color, in: RoundedRectangle(cornerRadius: 16))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("example.create")
        }
        .padding(.leading, 20)
        .padding(.trailing, 12)
        .background(Tokens.aSoft.color)
        .accessibilityElement(children: .contain)
    }
}

/// ES-5–ES-7 texts.
enum ExampleCopy {
    static let label = String(localized: "Beispielprojekt")
    static let create = String(localized: "Eigenes Bauvorhaben anlegen")
    static let lead = String(localized: "Erst umschauen?")
    static let open = String(localized: "Beispiel ansehen")
    static let switcherSub = String(localized: "Beispiel ohne Konto. Hier wird nichts gespeichert.")
    static let projectSub = String(localized: "Beispielprojekt · Baubeginn März 2026")
}

/// ES-5: „Erst umschauen? Beispiel ansehen“ under Login and Konto erstellen: 14 `muted`, the link 600 `accent`, centred,
/// at least 44 pt.
struct ExampleLink: View {
    let identifier: String
    var onTap: () -> Void = {}

    var body: some View {
        HStack(spacing: 0) {
            Text(ExampleCopy.lead + "\u{00A0}").interText(14, .regular).foregroundStyle(Tokens.muted.color)
            Button(action: onTap) {
                Text(ExampleCopy.open).interText(14, .semibold).foregroundStyle(Tokens.accent.color)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(ExampleCopy.open)
            .accessibilityIdentifier(identifier)
        }
        .frame(maxWidth: .infinity, minHeight: 44)
    }
}

/// ES-6: the example mode (RootView), read by the shell, the switcher and the Profil; `nil` outside it.
struct ExampleMode {
    /// „Eigenes Bauvorhaben anlegen“: ends the mode and opens „Konto erstellen“.
    var onCreate: () -> Void
    /// „Abmelden“: ends the mode and shows the login.
    var onEnd: () -> Void
}

private struct ExampleModeKey: EnvironmentKey {
    nonisolated(unsafe) static let defaultValue: ExampleMode? = nil
}

/// ES-5: opens the example mode from Login and Konto erstellen (RootView sets it; `nil` in snapshots).
private struct OpenExampleKey: EnvironmentKey {
    nonisolated(unsafe) static let defaultValue: (() -> Void)? = nil
}

extension EnvironmentValues {
    var exampleMode: ExampleMode? {
        get { self[ExampleModeKey.self] }
        set { self[ExampleModeKey.self] = newValue }
    }

    var openExample: (() -> Void)? {
        get { self[OpenExampleKey.self] }
        set { self[OpenExampleKey.self] = newValue }
    }
}
