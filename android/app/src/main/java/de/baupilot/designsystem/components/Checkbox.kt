package de.baupilot.designsystem.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.Icon
import de.baupilot.designsystem.Tokens

/**
 * Checkbox (AndRegistrieren.dc.html): an 18 box, radius 2, in a 48 touch target. Checked: `primary` fill with a 14
 * `onPrimary` tick (stroke 2.2). Unchecked: 2 `outline` border (Material 3 geometry; the prototype draws only the
 * checked state).
 */
@Composable
fun BaupilotCheckbox(
    checked: Boolean,
    contentDescription: String,
    onCheckedChange: (Boolean) -> Unit,
    modifier: Modifier = Modifier,
) {
    val shape = RoundedCornerShape(2.dp)
    Box(
        modifier = modifier
            .size(48.dp)
            .toggleable(value = checked, role = Role.Checkbox, onValueChange = onCheckedChange)
            .semantics { this.contentDescription = de.baupilot.a11y(contentDescription) },
        contentAlignment = Alignment.Center,
    ) {
        Box(
            Modifier.size(18.dp).then(
                if (checked) Modifier.background(Tokens.primary.color(), shape)
                else Modifier.border(2.dp, Tokens.outline.color(), shape),
            ),
            contentAlignment = Alignment.Center,
        ) {
            if (checked) Icon(BaupilotIcon.CheckW22, 14.dp, Tokens.onPrimary.color())
        }
    }
}
