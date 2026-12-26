package de.baupilot.designsystem.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Tokens

/**
 * docs/ux-review-feedback.md FB-19a: an empty list. One sentence (14 / 20 `muted`, centred) and under it a
 * [TonalButton] with the next step; no illustration. It sits where the list would be, 32 from the top and 24 from the
 * sides of its slot.
 */
@Composable
fun EmptyState(text: String, action: String, onAction: (() -> Unit)?, modifier: Modifier = Modifier, actionTag: String? = null) {
    Column(
        modifier.fillMaxWidth().padding(start = 24.dp, end = 24.dp, top = 32.dp, bottom = 16.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        BaupilotText(text = text, size = 14.sp, lineHeight = 20.sp, color = Tokens.muted, textAlign = TextAlign.Center)
        TonalButton(action, Modifier.then(if (actionTag != null) Modifier.testTag(actionTag) else Modifier), onClick = onAction)
    }
}
