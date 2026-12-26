package de.baupilot.designsystem.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Tokens

/**
 * docs/ux-review-feedback.md FB-17b: the narrow strip above a main screen while the device is offline or changes
 * wait to be sent. Full width, padding 6 16, 13 / 18 text; offline in `warnBg` / `warnFg`, only waiting in `infoBg` /
 * `infoFg`. A polite live region: a screen reader reads it as a status when it appears or changes.
 */
@Composable
fun SyncBanner(text: String, offline: Boolean, modifier: Modifier = Modifier) {
    BaupilotText(
        text = text, size = 13.sp, lineHeight = 18.sp, color = if (offline) Tokens.warnFg else Tokens.infoFg,
        modifier = modifier.fillMaxWidth().background((if (offline) Tokens.warnBg else Tokens.infoBg).color())
            .heightIn(min = 32.dp).padding(horizontal = 16.dp, vertical = 7.dp)
            .semantics { liveRegion = LiveRegionMode.Polite },
    )
}
