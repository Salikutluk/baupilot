package de.baupilot.designsystem.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.testTag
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
 * docs/ux-review-2-erster-start.md ES-9: with [retry] the failed variant: `errBg` / `errFg`, min. 48, padding
 * 0 4 0 16, gap 8, and the text button [retry] (48, padding 0 12, 14 / 500 `errFg`, tag `sync.retry`).
 * docs/willkommen-und-bestaetigung.md WB-3: [warn] draws the same strip in `warnBg` / `warnFg` (the e-mail reminder,
 * its button tagged [retryTag]).
 */
@Composable
fun SyncBanner(
    text: String,
    offline: Boolean,
    modifier: Modifier = Modifier,
    retry: String? = null,
    onRetry: (() -> Unit)? = null,
    warn: Boolean = false,
    retryTag: String = "sync.retry",
) {
    if (retry != null) {
        val fg = if (warn) Tokens.warnFg else Tokens.errFg
        Row(
            modifier.fillMaxWidth().background((if (warn) Tokens.warnBg else Tokens.errBg).color()).heightIn(min = 48.dp)
                .padding(start = 16.dp, end = 4.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            BaupilotText(
                text = text, size = 13.sp, lineHeight = 18.sp, color = fg,
                modifier = Modifier.weight(1f).padding(vertical = 7.dp).semantics { liveRegion = LiveRegionMode.Polite },
            )
            TextButton(retry, Modifier.testTag(retryTag), color = fg, onClick = onRetry)
        }
        return
    }
    BaupilotText(
        text = text, size = 13.sp, lineHeight = 18.sp, color = if (offline) Tokens.warnFg else Tokens.infoFg,
        modifier = modifier.fillMaxWidth().background((if (offline) Tokens.warnBg else Tokens.infoBg).color())
            .heightIn(min = 32.dp).padding(horizontal = 16.dp, vertical = 7.dp)
            .semantics { liveRegion = LiveRegionMode.Polite },
    )
}

/**
 * docs/ux-review-2-erster-start.md ES-6: the strip „Beispielprojekt“ above a tab root in the example mode. Min. 48,
 * `primaryContainer`, padding 0 8 0 16, gap 8; [label] 14 / 500 `onPrimaryContainer`; the button [action] (48 target,
 * visible 32, padding 0 12, radius 16, `primary`, 14 / 500 `onPrimary`). Tags `example.banner`, `example.create`.
 */
@Composable
fun ExampleBanner(label: String, action: String, onCreate: (() -> Unit)?, modifier: Modifier = Modifier) {
    Row(
        modifier.fillMaxWidth().background(Tokens.primaryContainer.color()).heightIn(min = 48.dp).padding(start = 16.dp, end = 8.dp)
            .testTag("example.banner"),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        BaupilotText(
            text = label, size = 14.sp, weight = 500, color = Tokens.onPrimaryContainer,
            modifier = Modifier.weight(1f).semantics { liveRegion = LiveRegionMode.Polite },
        )
        val shape = RoundedCornerShape(16.dp)
        Box(Modifier.heightIn(min = 48.dp).pressable(onCreate).testTag("example.create"), contentAlignment = Alignment.Center) {
            Box(Modifier.height(32.dp).clip(shape).background(Tokens.primary.color()).padding(horizontal = 12.dp), contentAlignment = Alignment.Center) {
                BaupilotText(text = action, size = 14.sp, weight = 500, color = Tokens.onPrimary, maxLines = 1)
            }
        }
    }
}
