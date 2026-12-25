import SwiftUI

/// Screen 70 „E-Mail-Vorschau“ (IosMailVorschau.dc.html:18-39, docs/ux-review-rollen.md MA-23a/b): a sheet over a
/// 40 % scrim, r14 top corners, `bg`, padding 8 20 34, 16 apart: the modal bar („Abbrechen“, title, „Senden“), „An“
/// (16 firm, 14 `muted` address), „Betreff“ (16) and „Text“ (r12 `surface` box, 15 / 1.4, read-only) with the quiet
/// line. Labels 13/600 `muted`. Only „Senden“ writes; „Abbrechen“ and the scrim close without writing.
struct MailPreviewSheet: View {
    let preview: MailPreview
    let onSend: () -> Void
    let onCancel: () -> Void

    var body: some View {
        ZStack(alignment: .bottom) {
            Tokens.scrim.color
                .onTapGesture(perform: onCancel)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 16) {
                BackBar.modal(
                    cancel: ScreenCopy.Mail.cancel, title: ScreenCopy.Mail.title, confirm: ScreenCopy.Mail.send,
                    onCancel: onCancel, onConfirm: onSend, cancelIdentifier: "mail.cancel", confirmIdentifier: "mail.send")
                VStack(alignment: .leading, spacing: 4) {
                    label(ScreenCopy.Mail.to)
                    Text(preview.firmName).interText(16, .regular).foregroundStyle(Tokens.text.color)
                    Text(preview.email).interText(14, .regular).foregroundStyle(Tokens.muted.color)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("mail.to")
                VStack(alignment: .leading, spacing: 4) {
                    label(ScreenCopy.Mail.subject)
                    Text(preview.mail.subject).interText(16, .regular, lines: .greedy)
                        .foregroundStyle(Tokens.text.color)
                        .accessibilityIdentifier("mail.subject")
                }
                VStack(alignment: .leading, spacing: 6) {
                    label(ScreenCopy.Mail.text)
                    Text(preview.mail.content).interText(15, .regular, lineHeight: .factor(1.4), lines: .greedy)
                        .foregroundStyle(Tokens.text.color)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(EdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14))
                        .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 12))
                        .accessibilityIdentifier("mail.content")
                    QuietLine(ScreenCopy.Mail.note, identifier: "mail.note")
                }
            }
            .padding(EdgeInsets(top: 8, leading: 20, bottom: 34, trailing: 20))
            .background(
                Tokens.bg.color,
                in: UnevenRoundedRectangle(topLeadingRadius: 14, topTrailingRadius: 14))
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityIdentifier("screen.mailPreview")
        }
        .ignoresSafeArea()
    }

    private func label(_ text: String) -> some View {
        Text(text).interText(13, .semibold).foregroundStyle(Tokens.muted.color)
    }
}
