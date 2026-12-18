import SwiftUI

/// „Eigener Prüfschritt“: title and free text of a step the user adds to a trade's inspection. Photos and the result
/// follow on the step screen, like every other step.
struct OwnStepSheet: View {
    static let hint = "Fotos und das Ergebnis erfassen Sie im nächsten Schritt."

    let onCancel: () -> Void
    let onSave: (_ title: String, _ text: String) -> Void
    @State private var title = ""
    @State private var text = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                BackBar.modal(
                    cancel: "Abbrechen", title: "Prüfschritt", confirm: "Weiter", onCancel: onCancel,
                    onConfirm: { onSave(title, text) },
                    cancelIdentifier: "own.step.cancel", confirmIdentifier: "own.step.save")
                M10Field(label: "Titel", value: "", text: $title, identifier: "own.step.title",
                         prompt: "z. B. Fensterbank innen")
                TextAreaField(label: "Beschreibung", text: $text, rows: 5, border: Tokens.border.core, accessibilityLabel: "Beschreibung")
                    .accessibilityIdentifier("own.step.text")
                Text(Self.hint)
                    .interText(13, .regular, lineHeight: .factor(1.4), lines: .greedy)
                    .foregroundStyle(Tokens.muted.color)
            }
            .padding(20)
        }
        .scrollDismissesKeyboard(.interactively)
        .foregroundStyle(Tokens.text.color)
        .background(Tokens.bg.color)
        .accessibilityIdentifier("screen.own.step")
    }
}
