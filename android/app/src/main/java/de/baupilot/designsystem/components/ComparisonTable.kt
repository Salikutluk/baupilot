package de.baupilot.designsystem.components

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.border
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.R
import de.baupilot.compare.ComparisonWidths
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.ColorToken
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.wholeDpCentered

/** Column header of [ComparisonTable]: the [badge] sits above the [name]; without [onClick] the header is not a button. */
data class ComparisonColumn(
    val name: String,
    val badge: String? = null,
    val onClick: (() -> Unit)? = null,
    val tag: String? = null,
)

/** One table row; [strong] values are drawn at 500, [highlighted] rows are tinted. */
data class ComparisonRow(
    val label: String,
    val a: String,
    val b: String,
    val strong: Boolean,
    val highlighted: Boolean,
    /** One value per column. */
    val values: List<String> = listOf(a, b),
)

/** The „Auswahl“ row of a real project: one radio per column, nothing picked until the owner taps one. */
data class ComparisonSelection(val label: String, val selected: Int?, val onSelect: (Int) -> Unit)

/**
 * Comparison table (AndVergleich:22): `surfaceContainer`, radius 16, clipped. The header (padding 12 16 10, gap 10,
 * bottom-aligned) holds an empty label cell and the two [columns]: [ComparisonColumn.badge] as the neutral 12 / 500 tag (FA-3)
 * above the 14 / 500 name (line height 18, gap 4). Each row has a 1 `divider` line above it, a [rowMinHeight]
 * minimum, padding 0 16, a 13 `muted` label and 14 values at 500 ([ComparisonRow.strong]) or 400, on [highlight]
 * when [ComparisonRow.highlighted]. All widths come from [widths].
 */
@Composable
fun ComparisonTable(
    columns: List<ComparisonColumn>,
    rows: List<ComparisonRow>,
    widths: ComparisonWidths,
    contentDescription: String,
    modifier: Modifier = Modifier,
    rowMinHeight: Dp = 44.dp,
    highlight: ColorToken = Tokens.diff,
    selection: ComparisonSelection? = null,
) {
    // More than two offers: the table scrolls sideways at the same column widths.
    val scroll = if (columns.size > 2) Modifier.horizontalScroll(rememberScrollState()) else Modifier.fillMaxWidth()
    Column(
        modifier = modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(Tokens.Radius.card))
            .background(Tokens.surfaceContainer.color())
            .semantics { this.contentDescription = de.baupilot.a11y(contentDescription) }
            .then(scroll),
    ) {
        Row(
            modifier = Modifier.padding(start = 16.dp, top = 12.dp, end = 16.dp, bottom = 10.dp),
            verticalAlignment = Alignment.Bottom,
            horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            Box(Modifier.width(widths.label.dp))
            columns.forEach { HeaderCell(it, Modifier.width(widths.value.dp)) }
        }
        rows.forEach { TableRow(it, widths, rowMinHeight, highlight) }
        if (selection != null) SelectionRow(selection, columns, widths)
    }
}

@Composable
private fun SelectionRow(selection: ComparisonSelection, columns: List<ComparisonColumn>, widths: ComparisonWidths) {
    Column {
        Box(Modifier.width(rowWidth(columns.size, widths)).height(1.dp).background(Tokens.divider.color()))
        Row(
            modifier = Modifier.padding(horizontal = 16.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            BaupilotText(text = selection.label, size = 13.sp, color = Tokens.muted, modifier = Modifier.width(widths.label.dp))
            columns.forEachIndexed { index, column ->
                val picked = selection.selected == index
                Row(
                    modifier = Modifier
                        .width(widths.value.dp)
                        .heightIn(min = 48.dp)
                        .selectable(selected = picked, role = Role.RadioButton) { selection.onSelect(index) }
                        .semantics { this.contentDescription = de.baupilot.a11y(column.name) }
                        .testTag("compare.select.${column.name}"),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    val ring = if (picked) Tokens.primary else Tokens.muted
                    Box(Modifier.size(22.dp).border(2.dp, ring.color(), CircleShape), contentAlignment = Alignment.Center) {
                        if (picked) Box(Modifier.size(12.dp).clip(CircleShape).background(Tokens.primary.color()))
                    }
                    BaupilotText(
                        text = if (picked) stringResource(R.string.ds_comparison_gewaehlt) else stringResource(R.string.ds_comparison_waehlen), size = 14.sp, weight = if (picked) 500 else 400,
                        color = if (picked) Tokens.primary else Tokens.text,
                    )
                }
            }
        }
    }
}

/** The width of one table line: padding, label and value columns with their gaps. */
private fun rowWidth(columns: Int, widths: ComparisonWidths) =
    (32f + widths.label + columns * (widths.value + 10f)).dp

@Composable
private fun HeaderCell(column: ComparisonColumn, modifier: Modifier) {
    val tagged = if (column.tag != null) modifier.testTag(column.tag) else modifier
    val frame = if (column.onClick != null) {
        tagged.clickable(role = Role.Button, onClick = column.onClick)
    } else {
        tagged
    }
    Column(frame, verticalArrangement = Arrangement.spacedBy(4.dp)) {
        if (column.badge != null) {
            StatusChip(column.badge, StatusChipColors.Tag, StatusChipSize.Badge) // FA-3: neutral tag
        }
        BaupilotText(text = column.name, size = 14.sp, weight = 500, color = Tokens.text, lineHeight = 18.sp)
    }
}

@Composable
private fun TableRow(row: ComparisonRow, widths: ComparisonWidths, minHeight: Dp, highlight: ColorToken) {
    val weight = if (row.strong) 500 else 400
    val fill = if (row.highlighted) Modifier.background(highlight.color()) else Modifier
    Column {
        Box(Modifier.width(rowWidth(row.values.size, widths)).height(1.dp).background(Tokens.divider.color()))
        Row(
            modifier = Modifier.width(rowWidth(row.values.size, widths)).then(fill).heightIn(min = minHeight).padding(horizontal = 16.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            BaupilotText(
                text = row.label, size = 13.sp, color = Tokens.muted,
                modifier = Modifier.width(widths.label.dp).then(wholeDpCentered()),
            )
            row.values.forEach { value ->
                BaupilotText(
                    text = value, size = 14.sp, weight = weight, color = Tokens.text,
                    modifier = Modifier.width(widths.value.dp).then(wholeDpCentered()),
                )
            }
        }
    }
}
