package de.baupilot.designsystem.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.PlatformTextStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.style.TextMotion
import androidx.compose.ui.text.style.LineHeightStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.ColorToken
import de.baupilot.designsystem.Roboto
import de.baupilot.designsystem.Tokens

/**
 * Multi-line outlined field in its focused look (AndAbnMangel.dc.html:35-38): 2 `primary` border, radius 4, text 16
 * with line height 22 and CSS padding 14 (16 from the outer edge), so [rows] lines are `rows * 22 + 32` tall
 * (98 for three). The 12 `primary` label sits at top -8, left 12 on a [notch] that hides the border behind it.
 * Like [BaupilotOutlinedTextField] the look is static: the prototype draws it regardless of real focus.
 */
@Composable
fun BaupilotOutlinedTextArea(
    label: String,
    value: String,
    onValueChange: (String) -> Unit,
    modifier: Modifier = Modifier,
    rows: Int = 3,
    notch: ColorToken = Tokens.bg,
    /** [FieldLook.Idle]: 1 `outline` border, `muted` label, min-height 120, padding 14 15, growing (AndEigenerPruefpunkt:47). */
    look: FieldLook = FieldLook.Focused,
) {
    val shape = RoundedCornerShape(4.dp)
    val idle = look == FieldLook.Idle
    val minHeight = if (idle) 120.dp else (rows * 22 + 32).dp
    Box(modifier.fillMaxWidth().heightIn(min = minHeight)) {
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .heightIn(min = minHeight)
                .border(if (idle) 1.dp else 2.dp, (if (idle) Tokens.outline else Tokens.primary).color(), shape)
                .padding(if (idle) PaddingValues(horizontal = 16.dp, vertical = 15.dp) else PaddingValues(16.dp)),
        ) {
            BasicTextField(
                value = value,
                onValueChange = onValueChange,
                minLines = if (idle) 1 else rows,
                maxLines = if (idle) Int.MAX_VALUE else rows,
                textStyle = TextStyle(
                    color = Tokens.text.color(),
                    fontSize = 16.sp,
                    lineHeight = 22.sp,
                    fontFamily = Roboto,
                    platformStyle = PlatformTextStyle(includeFontPadding = false),
                    textMotion = TextMotion.Animated,
                    lineHeightStyle = LineHeightStyle(
                        alignment = LineHeightStyle.Alignment.Center,
                        trim = LineHeightStyle.Trim.None,
                    ),
                ),
                cursorBrush = SolidColor(Tokens.primary.color()),
                modifier = Modifier.fillMaxWidth().semantics { contentDescription = de.baupilot.a11y(label) },
            )
        }
        Box(
            Modifier
                .offset(x = 12.dp, y = (-8).dp)
                .background(notch.color())
                .padding(horizontal = 4.dp),
        ) {
            BaupilotText(modifier = Modifier.clearAndSetSemantics {}, text = label, size = 12.sp, color = if (idle) Tokens.muted else Tokens.primary)
        }
    }
}
