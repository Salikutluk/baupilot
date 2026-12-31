package de.baupilot.designsystem.components

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Icon
import de.baupilot.designsystem.Tokens

/**
 * docs/ux-review-2-scannen.md SC-4 (AndAusgabe.dc.html:54-64, „mit Beleg“): an attached file, min. 72 high, padding
 * 8 4 8 16, gap 4. Preview 56 × 56, radius 12 ([preview], else `surfaceContainer` with a 22 `muted` document icon), gap 16,
 * title 16 `text` on one line, [meta] 14 `muted`; preview and text open it together ([openLabel]). Right a 48 × 48
 * button with a 24 `muted` × ([removeLabel]).
 */
@Composable
fun AttachmentRow(
    title: String,
    meta: String,
    openLabel: String,
    removeLabel: String,
    modifier: Modifier = Modifier,
    preview: ImageBitmap? = null,
    onOpen: (() -> Unit)? = null,
    onRemove: (() -> Unit)? = null,
    tag: String = "attachment",
) {
    Row(
        modifier.fillMaxWidth().heightIn(min = 72.dp).padding(start = 16.dp, top = 8.dp, end = 4.dp, bottom = 8.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(4.dp),
    ) {
        Row(
            Modifier.weight(1f).pressable(onOpen).clearAndSetSemantics {
                contentDescription = de.baupilot.a11y(openLabel)
                role = Role.Button
                onOpen?.let { open -> onClick { open(); true } }
                testTag = "$tag.open"
            },
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            val shape = RoundedCornerShape(12.dp)
            Box(Modifier.size(56.dp).clip(shape).background(Tokens.surfaceContainer.color(), shape), contentAlignment = Alignment.Center) {
                if (preview != null) {
                    Image(preview, null, Modifier.size(56.dp), contentScale = ContentScale.Crop)
                } else {
                    Icon(BaupilotIcon.Document, 22.dp, Tokens.muted.color())
                }
            }
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                BaupilotText(text = title, size = 16.sp, color = Tokens.text, maxLines = 1, overflow = TextOverflow.Ellipsis)
                BaupilotText(text = meta, size = 14.sp, color = Tokens.muted)
            }
        }
        Box(
            Modifier.size(48.dp).pressable(onRemove).clearAndSetSemantics {
                contentDescription = de.baupilot.a11y(removeLabel)
                role = Role.Button
                onRemove?.let { remove -> onClick { remove(); true } }
                testTag = "$tag.remove"
            },
            contentAlignment = Alignment.Center,
        ) {
            Icon(BaupilotIcon.X, 24.dp, Tokens.muted.color())
        }
    }
}
