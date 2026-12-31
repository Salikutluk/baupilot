package de.baupilot.designsystem.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.R
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Tokens

/**
 * UX-12: a tap on the value opens [showNumberPrompt] with [text] (the number without its unit); [onEnter] gets the
 * typed text of [showNumberPrompt] and clamps it to the stepper's range (an unreadable text changes nothing).
 */
data class StepperEntry(val text: String, val decimal: Boolean, val onEnter: (String) -> Unit)

/** „12“ → 12; anything else `null`. */
fun parseWhole(text: String): Int? = text.trim().toIntOrNull()

/** „1,5“ / „1.5“ / „2“ → tenths (15, 20), half up; anything else `null`. */
fun parseTenths(text: String): Int? = text.trim().replace(',', '.').toBigDecimalOrNull()
    ?.movePointRight(1)?.setScale(0, java.math.RoundingMode.HALF_UP)?.toInt()

/** „15“ tenths → „1,5“. */
fun tenthsText(tenths: Int): String = "${tenths / 10},${Math.abs(tenths % 10)}"

/** Test tags of a [ValueStepper]'s three parts. */
data class StepperTags(val decrement: String, val value: String, val increment: String)

/**
 * Minus / value / plus stepper (AndRohbauMasse:38-42): 48 inner + 1 `outline` border (50 tall, 150 wide with the
 * default [valueMinWidth]), radius 24, padding 0 4, gap 4. The 40 dp buttons are `secondaryContainer` circles with a
 * 20 glyph; the value is 16 / 500 ([valueSize]). With [fillsWidth] the stepper takes the width it is given and
 * spreads its parts (`justify-content: space-between`, no minimum value width; AndSanGefaelle:44).
 *
 * The buttons stay 40 dp in layout. Compose widens every pointer-input node's hit area to the view configuration's
 * minimum touch target (48 dp) without changing its size, so the touch target is ≥ 48 and the layout is untouched.
 */
@Composable
fun ValueStepper(
    label: String,
    value: String,
    onDecrement: (() -> Unit)?,
    onIncrement: (() -> Unit)?,
    modifier: Modifier = Modifier,
    valueMinWidth: Dp = 52.dp,
    tags: StepperTags? = null,
    fillsWidth: Boolean = false,
    valueSize: TextUnit = 16.sp,
    entry: StepperEntry? = null,
) {
    val context = LocalContext.current
    Row(
        modifier = modifier
            .then(if (fillsWidth) Modifier.fillMaxWidth() else Modifier)
            .heightIn(min = 50.dp)
            .border(1.dp, Tokens.outline.color(), RoundedCornerShape(24.dp))
            .padding(1.dp)
            .padding(horizontal = 4.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = if (fillsWidth) Arrangement.SpaceBetween else Arrangement.spacedBy(4.dp),
    ) {
        StepperButton("−", stringResource(R.string.ds_stepper_verringern, label), onDecrement, tags?.decrement)
        Box(
            modifier = Modifier
                .then(if (fillsWidth) Modifier else Modifier.defaultMinSize(minWidth = valueMinWidth))
                .then(if (tags != null) Modifier.testTag(tags.value) else Modifier)
                .then(
                    if (entry == null) Modifier
                    else Modifier.heightIn(min = 48.dp).clickable(role = Role.Button, onClickLabel = stringResource(R.string.ds_stepper_eingeben, label)) {
                        if (entry != null) showNumberPrompt(context, label, entry.text, entry.decimal, entry.onEnter)
                    },
                ),
            contentAlignment = Alignment.Center,
        ) {
            BaupilotText(text = value, size = valueSize, weight = 500, color = Tokens.text)
        }
        StepperButton("+", stringResource(R.string.ds_stepper_erhoehen, label), onIncrement, tags?.increment)
    }
}

@Composable
private fun StepperButton(glyph: String, description: String, onClick: (() -> Unit)?, tag: String?) {
    Box(
        modifier = Modifier
            .size(40.dp)
            .clip(RoundedCornerShape(20.dp))
            .background(Tokens.secondaryContainer.color())
            .then(if (onClick != null) Modifier.clickable(role = Role.Button, onClick = onClick) else Modifier)
            .semantics { contentDescription = de.baupilot.a11y(description) }
            .then(if (tag != null) Modifier.testTag(tag) else Modifier),
        contentAlignment = Alignment.Center,
    ) {
        BaupilotText(
            text = glyph,
            size = 20.sp,
            color = Tokens.onSecondaryContainer,
            modifier = Modifier.clearAndSetSemantics { },
        )
    }
}
