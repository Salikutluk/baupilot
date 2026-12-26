package de.baupilot.designsystem.components

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.semantics.disabled
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.sp
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Tokens

/**
 * docs/ux-review-rollen.md RO-24b: a control the role may not use, at the M3 disabled opacity (38 %) and announced as
 * disabled; give it no click.
 */
fun Modifier.locked(locked: Boolean = true): Modifier =
    if (locked) alpha(0.38f).semantics { disabled() } else this

/** RO-24b/d: the quiet line below a locked control (or once at the end of its section), 13/18 `muted`. */
@Composable
fun QuietLine(text: String, modifier: Modifier = Modifier) =
    BaupilotText(text = text, size = 13.sp, lineHeight = 18.sp, color = Tokens.muted, modifier = modifier.fillMaxWidth())
