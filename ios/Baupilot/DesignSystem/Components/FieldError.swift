import SwiftUI

/// docs/ux-review-feedback.md FB-18a/b: the parts of a checked form field. A required field's label carries „ *“
/// (drawn only: VoiceOver reads the plain label); a field error is a 13 `danger` sentence under the field, whose border
/// turns `danger` too.
public enum FieldMark {
    /// The drawn label: „Name *“ for a required field.
    public static func label(_ label: String, required: Bool) -> String { required ? label + " *" : label }

    /// The border of a field with or without an error.
    public static func border(_ normal: ColorToken, error: String?) -> ColorToken { error == nil ? normal : Tokens.danger }
}

/// The error sentence under a field; hidden from VoiceOver, which reads it as the field's hint instead.
public struct FieldError: View {
    private let text: String

    public init(_ text: String) {
        self.text = text
    }

    public var body: some View {
        Text(text)
            .interText(13, .regular, lineHeight: .factor(1.35), lines: .greedy)
            .foregroundStyle(Tokens.danger.color)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityHidden(true)
    }
}
