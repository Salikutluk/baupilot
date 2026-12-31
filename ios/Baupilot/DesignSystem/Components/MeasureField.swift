import SwiftUI

/// docs/ux-review-2-messschritte.md MS-3/MS-5 (IosMessschritt.dc.html:44-55): the label 13/600 `muted` (one line,
/// ellipsis) 6 pt above a 48 pt field (r12, 1 pt `fieldBorder`, `surface`, insets 0 14, gap 6) with the value 16 `text`
/// („Optional“ in `muted` when empty) and the unit 16 `muted`. An error draws a 2 pt `err` border and the 13 `err` text
/// below. `text` `nil` shows `sample` (snapshots, read-only after the sign-off).
struct MeasureField: View {
    let label: String
    let unit: String
    var text: Binding<String>?
    var sample = ""
    var error: String?
    var decimals = 1
    var identifier: String?
    var focus: FocusState<String?>.Binding?

    private static let optional = String(localized: "Optional")

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // IosMessschritt:46 `white-space: nowrap; text-overflow: ellipsis`.
            Text(label).interText(13, .semibold, lines: .singleTruncating).foregroundStyle(Tokens.muted.color)
            HStack(spacing: 6) {
                value.frame(maxWidth: .infinity, alignment: .leading)
                Text(unit).interText(16, .regular).foregroundStyle(Tokens.muted.color).accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .frame(height: 48)
            .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(error == nil ? Tokens.fieldBorder.color : Tokens.err.core.color, lineWidth: error == nil ? 1 : 2)
            }
            if let error {
                Text(error).interText(13, .regular, lineHeight: .factor(1.35), lines: .block)
                    .foregroundStyle(Tokens.err.core.color)
            }
        }
    }

    @ViewBuilder
    private var value: some View {
        if let text {
            let field = TextField("", text: text, prompt: Text(Self.optional).foregroundStyle(Tokens.muted.color))
                .font(.inter(16, .regular))
                .foregroundStyle(Tokens.text.color)
                .keyboardType(decimals == 0 ? .numberPad : .decimalPad)
                .accessibilityLabel(label)
                .accessibilityValue(text.wrappedValue.isEmpty ? Self.optional : "\(text.wrappedValue) \(unit)")
                .accessibilityIdentifier(identifier ?? "")
            if let focus, let identifier { field.focused(focus, equals: identifier) } else { field }
        } else {
            Text(sample.isEmpty ? Self.optional : sample).interText(16, .regular)
                .foregroundStyle(sample.isEmpty ? Tokens.muted.color : Tokens.text.color)
                .accessibilityLabel("\(ContentText.shared.display(label)), \(sample.isEmpty ? Self.optional : "\(sample) \(unit)")")
                .accessibilityIdentifier(identifier ?? "")
        }
    }
}
