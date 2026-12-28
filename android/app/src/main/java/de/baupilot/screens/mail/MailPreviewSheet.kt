package de.baupilot.screens.mail

import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.paneTitle
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.R
import de.baupilot.app.MailPreview
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.ButtonSize
import de.baupilot.designsystem.components.FilledButton
import de.baupilot.designsystem.components.FilledContainer
import de.baupilot.designsystem.components.QuietLine
import de.baupilot.designsystem.components.TextButton

/** docs/ux-review-rollen.md MA-23 (screen 70, AndMailVorschau.dc.html). */
object MailPreviewCopy {
    val TITLE @Composable get() = stringResource(R.string.mail_preview_title)
    val TO @Composable get() = stringResource(R.string.mail_preview_to)
    val SUBJECT @Composable get() = stringResource(R.string.mail_preview_subject)
    val TEXT @Composable get() = stringResource(R.string.mail_preview_text)
    val NOTE @Composable get() = stringResource(R.string.mail_preview_note)
    val SEND @Composable get() = stringResource(R.string.mail_preview_send)
    val CANCEL @Composable get() = stringResource(R.string.mail_preview_cancel)
}

/**
 * „E-Mail-Vorschau“ (MA-23a/b): a bottom sheet over the screen that asked for the e-mail; the text is read-only. Only
 * [onSend] writes the `outgoing` row; [onCancel] (also the scrim) writes nothing.
 */
@Composable
fun MailPreviewSheet(preview: MailPreview, onSend: (() -> Unit)?, onCancel: () -> Unit) {
    val sheetTitle = MailPreviewCopy.TITLE
    Box(Modifier.fillMaxSize().testTag("mail.preview")) {
        Box(Modifier.fillMaxSize().background(Tokens.scrim.color()).pointerInput(onCancel) { detectTapGestures { onCancel() } })
        Column(
            Modifier.align(Alignment.BottomCenter).fillMaxWidth()
                .background(Tokens.surfaceContainerLow.color(), RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp))
                .pointerInput(Unit) { detectTapGestures { } }
                .semantics { paneTitle = sheetTitle }
                .padding(bottom = 24.dp),
        ) {
            Box(
                Modifier.align(Alignment.CenterHorizontally).padding(top = 22.dp, bottom = 14.dp).width(32.dp).height(4.dp)
                    .background(Tokens.outline.color(), RoundedCornerShape(2.dp)),
            )
            BaupilotText(
                text = MailPreviewCopy.TITLE, size = 16.sp, weight = 500, color = Tokens.text,
                modifier = Modifier.padding(start = 24.dp, end = 24.dp, bottom = 8.dp),
            )
            Column(Modifier.padding(horizontal = 24.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    Label(MailPreviewCopy.TO)
                    BaupilotText(text = preview.firmName, size = 16.sp, color = Tokens.text)
                    BaupilotText(text = preview.email, size = 14.sp, color = Tokens.muted)
                }
                Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    Label(MailPreviewCopy.SUBJECT)
                    BaupilotText(text = preview.mail.subject, size = 16.sp, color = Tokens.text, modifier = Modifier.testTag("mail.preview.subject"))
                }
                Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Label(MailPreviewCopy.TEXT)
                    BaupilotText(
                        text = preview.mail.content, size = 14.sp, lineHeight = 20.sp, color = Tokens.text,
                        modifier = Modifier.fillMaxWidth().background(Tokens.surfaceContainer.color(), RoundedCornerShape(12.dp))
                            .padding(horizontal = 16.dp, vertical = 12.dp).testTag("mail.preview.text"),
                    )
                }
                QuietLine(MailPreviewCopy.NOTE)
            }
            Row(
                Modifier.fillMaxWidth().padding(start = 24.dp, end = 24.dp, top = 16.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.End),
            ) {
                TextButton(MailPreviewCopy.CANCEL, Modifier.testTag("mail.preview.cancel"), onClick = onCancel)
                FilledButton(
                    MailPreviewCopy.SEND, ButtonSize.Compact, FilledContainer.Primary, Modifier.testTag("mail.preview.send"),
                    onClick = onSend, horizontalPadding = 24.dp,
                )
            }
        }
    }
}

@Composable
private fun Label(text: String) = BaupilotText(text = text, size = 12.sp, weight = 500, color = Tokens.muted)
