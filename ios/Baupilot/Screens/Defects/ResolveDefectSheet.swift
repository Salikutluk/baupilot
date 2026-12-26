import SwiftUI

/// docs/ux-review-maengel.md MA-22c: „Mangel als behoben markieren?“ with „Behoben am“ (today; a tap opens the UX-5
/// date picker), „Als behoben markieren“ and „Abbrechen“. A day after today is refused in place.
struct ResolveDefectSheet: View {
    let title: String
    let now: Date
    let onConfirm: (Date) -> Void
    let onCancel: () -> Void

    @State private var text: String
    @State private var error: String?

    init(title: String, now: Date, onConfirm: @escaping (Date) -> Void, onCancel: @escaping () -> Void) {
        self.title = title
        self.now = now
        self.onConfirm = onConfirm
        self.onCancel = onCancel
        _text = State(initialValue: DateEntry.day(removable: false).text(now))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(DefectResolve.title).interText(20, .bold, lines: .multi).foregroundStyle(Tokens.text.color)
                    .accessibilityAddTraits(.isHeader)
                Text(title).interText(15, .regular, lines: .multi).foregroundStyle(Tokens.muted.color)
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 12) {
                    Text(DefectResolve.dateLabel).interText(16, .regular).foregroundStyle(Tokens.text.color)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    DateEntryButton(
                        title: DefectResolve.dateLabel, entry: .day(removable: false), text: $text,
                        identifier: "defect.resolve.date"
                    ) {
                        Text(text).interText(16, .regular).foregroundStyle(Tokens.accent.color)
                            .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                    }
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 50)
                .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 14))
                if let error {
                    Text(error).interText(13, .regular, lines: .multi).foregroundStyle(Tokens.eFg.color)
                        .padding(.horizontal, 4)
                        .accessibilityIdentifier("defect.resolve.error")
                }
            }
            VStack(spacing: 8) {
                PrimaryButton(DefectResolve.confirm) { confirm() }
                    .accessibilityIdentifier("defect.resolve.confirm")
                SecondaryButton(DefectResolve.cancel) { onCancel() }
                    .accessibilityIdentifier("defect.resolve.cancel")
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.top, 24)
        .background(Tokens.bg.color.ignoresSafeArea())
        .onChange(of: text) { error = nil }
        .presentationDetents([.medium])
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("defect.resolve")
    }

    private func confirm() {
        guard let day = DateEntry.day(removable: false).date(text) else { return }
        if DefectResolve.isFuture(day, now: now) {
            error = DefectResolve.future
            return
        }
        onConfirm(day)
    }
}
