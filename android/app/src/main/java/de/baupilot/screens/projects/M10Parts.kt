package de.baupilot.screens.projects

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Icon
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotListItem
import de.baupilot.designsystem.components.BaupilotOutlinedTextField
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.BottomActionBar
import de.baupilot.designsystem.components.ButtonSize
import de.baupilot.designsystem.components.FilledButton
import de.baupilot.designsystem.components.FilledContainer
import de.baupilot.designsystem.components.FilterChip
import de.baupilot.designsystem.components.InfoCallout
import de.baupilot.designsystem.components.Leading
import de.baupilot.designsystem.components.ListItemHeight
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.SectionHeader
import de.baupilot.designsystem.components.SectionHeaderStyle
import de.baupilot.designsystem.components.StatusChip
import de.baupilot.designsystem.components.StatusChipColors
import de.baupilot.designsystem.components.StatusChipSize
import de.baupilot.designsystem.components.TextButton
import de.baupilot.designsystem.components.TextButtonSize
import de.baupilot.designsystem.components.Trailing

/** Shared parts of the M10 screens (prototype spacing: body padding 8 16, gap 16; bottom bar 12 16 24). */

@Composable
internal fun Frame(tag: String, content: @Composable androidx.compose.foundation.layout.ColumnScope.() -> Unit) {
    Box(Modifier.fillMaxSize().background(Tokens.bg.color()).testTag(tag)) {
        Column(Modifier.fillMaxSize(), content = content)
    }
}

@Composable
internal fun Body(modifier: Modifier, content: @Composable androidx.compose.foundation.layout.ColumnScope.() -> Unit) {
    Column(
        modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(start = 16.dp, end = 16.dp, top = 8.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
        content = content,
    )
}

/** A row with the prototype's 1 `divider` top border when [line] is set. */
@Composable
internal fun Divided(line: Boolean, content: @Composable () -> Unit) {
    Column(Modifier.fillMaxWidth()) {
        if (line) Box(Modifier.fillMaxWidth().height(1.dp).background(Tokens.divider.color()))
        content()
    }
}

@Composable
internal fun Field(
    label: String,
    value: String,
    onChange: (String) -> Unit,
    tag: String,
    isPassword: Boolean = false,
    /** FB-18: the „ *“ marker, the error to show and the form's focus hook ([de.baupilot.designsystem.components.FieldChecks.field]). */
    required: Boolean = false,
    error: String? = null,
    check: Modifier = Modifier,
    readOnly: Boolean = false,
    modifier: Modifier = Modifier,
) {
    BaupilotOutlinedTextField(
        label = label, value = value, onValueChange = onChange, placeholder = "", isPassword = isPassword, readOnly = readOnly,
        modifier = modifier.fillMaxWidth().padding(top = 8.dp), fieldModifier = Modifier.testTag(tag).then(check),
        required = required, error = error,
    )
}

@Composable
internal fun Chips(label: String, options: List<String>, selected: Int, below: String? = null, onSelect: (Int) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        // `line-height: normal` of a 14 px Roboto label in the prototype (16.4).
        BaupilotText(text = label, size = 14.sp, weight = 500, color = Tokens.muted, lineHeight = 16.4.sp)
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            options.forEachIndexed { index, option ->
                FilterChip(
                    label = option, selected = index == selected, showCheck = index == selected,
                    onClick = { onSelect(index) }, unselectedTextColor = Tokens.text, selectedTextColor = Tokens.text,
                    // M10 prototypes: an 18 tick (stroke 2.2) and padding 0 12 on the selected chip.
                    checkIcon = BaupilotIcon.CheckW22, checkSize = 18.dp, checkPadding = PaddingValues(horizontal = 12.dp),
                )
            }
        }
        // docs/ux-review-rollen.md RO-24f: the quiet line below the choice (AndMitgliedEinladen:34).
        if (below != null) de.baupilot.designsystem.components.QuietLine(below)
    }
}

@Composable
internal fun Note(text: String, icon: BaupilotIcon, warn: Boolean = false, modifier: Modifier = Modifier) {
    InfoCallout(
        text = text, icon = icon, container = if (warn) Tokens.warnBg else Tokens.infoBg,
        content = if (warn) Tokens.warnFg else Tokens.infoFg, contentPadding = PaddingValues(16.dp), modifier = modifier,
    )
}

@Composable
internal fun Bar(label: String, tag: String, onClick: (() -> Unit)?) {
    BottomActionBar {
        FilledButton(label, ButtonSize.Regular, FilledContainer.Primary, Modifier.weight(1f).testTag(tag), onClick = onClick)
    }
}
