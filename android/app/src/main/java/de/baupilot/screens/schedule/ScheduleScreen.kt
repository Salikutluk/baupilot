package de.baupilot.screens.schedule

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.ui.res.stringResource
import de.baupilot.R
import de.baupilot.designsystem.components.ButtonSize
import de.baupilot.designsystem.components.QuietLine
import de.baupilot.designsystem.components.FilledButton
import de.baupilot.designsystem.components.FilledContainer
import de.baupilot.designsystem.components.TextButton
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.app.AppRoute
import de.baupilot.app.ScheduleModel
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.AskRow
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotCard
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.LegendItem
import de.baupilot.designsystem.components.LegendShape
import de.baupilot.designsystem.components.ScheduleChart
import de.baupilot.designsystem.components.ScheduleLegend
import de.baupilot.designsystem.components.TabScreenScaffold
import de.baupilot.designsystem.components.TabHeader
import de.baupilot.designsystem.components.TabRootTopAppBar
import androidx.compose.ui.layout.layout
import de.baupilot.designsystem.components.TitleStyle
import de.baupilot.screens.ScreenCopy
import de.baupilot.designsystem.components.SegmentedButtons
import de.baupilot.designsystem.components.StatusChip
import de.baupilot.designsystem.components.StatusChipColors
import de.baupilot.designsystem.components.StatusChipSize
import de.baupilot.designsystem.Icon
import de.baupilot.schedule.ListStatus
import de.baupilot.schedule.ScheduleList
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.Alignment
import androidx.compose.ui.draw.clip
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import de.baupilot.designsystem.components.StatusKind

private typealias Copy = ScreenCopy.Zeitplan

sealed interface ScheduleAction {
    data class OpenTrade(val id: String) : ScheduleAction
    data object AddTrade : ScheduleAction
}

private val LEGEND @Composable get() = listOf(
    LegendItem(ScreenCopy.Zeitplan.LEGEND_DONE, Tokens.done),
    LegendItem(ScreenCopy.Zeitplan.LEGEND_RUNNING, Tokens.infoFg), // docs/ux-review-2-farbe.md FA-3: running is info
    LegendItem(ScreenCopy.Zeitplan.LEGEND_PLANNED, Tokens.plan),
    LegendItem(ScreenCopy.Zeitplan.LEGEND_ASK, Tokens.primary, LegendShape.Diamond),
)

private val OPTIONAL_LEGEND @Composable get() = LegendItem(ScreenCopy.Zeitplan.LEGEND_OPTIONAL, Tokens.muted, LegendShape.Dashed)

/**
 * Zeitplan (AndZeitplan.dc.html): title bar with the move-in subtitle, the ask card, the legend and the chart.
 * An ask row with a trade target opens that trade ("Estrich"); one without ("Fliesen & Maler") does nothing.
 */
@Composable
fun ScheduleScreen(
    model: ScheduleModel,
    onAction: (ScheduleAction) -> Unit,
    canAdd: Boolean = false,
    /** docs/ux-review-rollen.md RO-24b: the role may not add trades; „+“ is locked and this line shows below the bar. */
    addLocked: String? = null,
    onHouseQuestions: (() -> Unit)? = null,
    onHouseDismiss: (() -> Unit)? = null,
    bars: Boolean = false,
    onView: ((bars: Boolean) -> Unit)? = null,
    header: TabHeader = TabHeader(),
) {
    TabScreenScaffold(
        topBar = {
            // docs/gewerke-verwalten.md: „+“ (aria-label „Gewerk hinzufügen“), 24 `text`, stroke 2 (AndZeitplan:23).
            TabRootTopAppBar(
                title = ScreenCopy.Zeitplan.TITLE,
                header = header,
                actions = listOf(
                    Action.Icon(
                        BaupilotIcon.Plus, ScreenCopy.TradeNew.ADD_LABEL, testTag = "schedule.add",
                        onClick = if (canAdd) ({ onAction(ScheduleAction.AddTrade) }) else null,
                        size = 24.dp, tint = Tokens.text, locked = addLocked != null,
                    ),
                ),
            )
        },
        spacing = 12.dp,
        modifier = Modifier.testTag("screen.schedule"),
    ) {
        // NV-11: „Einzug geplant …“ as the first content line (14 / 20 `muted`, margin-bottom -4 in the 12 gap).
        if (model.moveInLabel.isNotEmpty()) {
            BaupilotText(
                text = model.moveInLabel, size = 14.sp, lineHeight = 20.sp, color = Tokens.muted,
                modifier = Modifier.testTag("schedule.moveIn").layout { measurable, constraints ->
                    val placeable = measurable.measure(constraints)
                    layout(placeable.width, (placeable.height - 4.dp.roundToPx()).coerceAtLeast(0)) { placeable.place(0, 0) }
                },
            )
        }
        if (addLocked != null) QuietLine(addLocked, Modifier.testTag("schedule.add.locked"))
        // docs/ux-review-zeitplan.md ZP-1: „Liste | Balken“ under the title, „Liste“ by default (AndZeitplan:25).
        SegmentedButtons(
            items = listOf(Copy.VIEW_LIST, Copy.VIEW_BARS), selectedIndex = if (bars) 1 else 0, selectedPrefix = "",
            identifiers = listOf("schedule.view.list", "schedule.view.bars"),
            onSelect = { index -> onView?.invoke(index == 1) }, selectedIcon = BaupilotIcon.CheckW24,
        )
        // docs/ux-review-onboarding.md OB-35a: a real project's way back to the house questions (never in the demo).
        if (onHouseQuestions != null) HouseCard(onHouseQuestions, onHouseDismiss)
        // M10 A-P8: a real project without asks shows no ask card.
        if (model.asks.isNotEmpty()) BaupilotCard(
            container = Tokens.primaryContainer,
            modifier = Modifier.fillMaxWidth(),
            padding = PaddingValues(horizontal = 16.dp, vertical = 12.dp),
        ) {
            BaupilotText(
                text = ScreenCopy.Zeitplan.ASK_HEADING,
                size = 14.sp,
                weight = 500,
                color = Tokens.onPrimaryContainer,
                modifier = Modifier.padding(vertical = 4.dp),
            )
            model.asks.forEachIndexed { index, ask ->
                val trade = ask.target as? AppRoute.Trade
                AskRow(
                    title = ask.name,
                    subtitle = ask.sub,
                    onClick = trade?.let { { onAction(ScheduleAction.OpenTrade(it.id)) } },
                    modifier = Modifier.testTag("schedule.ask.$index"),
                )
            }
        }
        if (bars) {
            // docs/haus-fragen.md: „Optional“ only when the plan has an optional trade.
            ScheduleLegend(if (model.layout.rows.any { it.optional }) LEGEND + OPTIONAL_LEGEND else LEGEND)
            ScheduleChart(model.layout, ScreenCopy.Zeitplan.TODAY, model.ariaLabel)
        } else {
            ScheduleListView(model.list) { onAction(ScheduleAction.OpenTrade(it)) }
        }
        if (model.awarded.isNotEmpty()) BaupilotCard(
            modifier = Modifier.fillMaxWidth(),
            padding = PaddingValues(horizontal = 16.dp, vertical = 12.dp),
        ) {
            BaupilotText(
                text = stringResource(R.string.schedule_beauftragte_firmen), size = 14.sp, weight = 500, color = Tokens.okFg,
                modifier = Modifier.padding(vertical = 4.dp),
            )
            model.awarded.forEachIndexed { index, row ->
                val trade = row.target as? AppRoute.Trade
                AskRow(
                    title = row.name,
                    subtitle = row.sub,
                    onClick = trade?.let { { onAction(ScheduleAction.OpenTrade(it.id)) } },
                    modifier = Modifier.testTag("schedule.awarded.$index"),
                )
            }
        }
    }
}

/** OB-35a: „Zeitplan an Ihr Haus anpassen“ with „Fragen beantworten“ and „Nicht mehr anzeigen“. */
@Composable
private fun HouseCard(onAnswer: () -> Unit, onDismiss: (() -> Unit)?) {
    val copy = ScreenCopy.HouseQuestions
    BaupilotCard(
        container = Tokens.primaryContainer,
        modifier = Modifier.fillMaxWidth().testTag("schedule.house"),
        padding = PaddingValues(16.dp),
    ) {
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            BaupilotText(text = copy.CARD_TITLE, size = 16.sp, weight = 500, color = Tokens.onPrimaryContainer)
            BaupilotText(text = copy.CARD_TEXT, size = 14.sp, lineHeight = 20.sp, color = Tokens.onPrimaryContainer)
            Column(Modifier.fillMaxWidth().padding(top = 4.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                FilledButton(copy.CARD_ANSWER, ButtonSize.Regular, FilledContainer.Primary, Modifier.fillMaxWidth().testTag("schedule.house.answer"), onClick = onAnswer)
                TextButton(copy.CARD_DISMISS, Modifier.fillMaxWidth().testTag("schedule.house.dismiss"), onClick = onDismiss)
            }
        }
    }
}

/**
 * ZP-1 … ZP-5, ZP-7 (AndZeitplan:48-75): the trades in plan order, „Heute“ before [ScheduleList.todayIndex]. A row is
 * min 64 high, padding 0 12, radius 12: the status mark in a 24 box, name 16 over „range · firm“ 13 `muted`, an H24
 * status chip and an 18 chevron. docs/ux-review-2-farbe.md FA-3: the running row is not tinted; its dot is `infoFg`
 * and its chip the blue „Läuft“ with the play icon.
 */
@Composable
private fun ScheduleListView(list: ScheduleList, onOpen: (String) -> Unit) {
    Column(Modifier.fillMaxWidth()) {
        list.rows.forEachIndexed { index, row ->
            if (index == list.todayIndex) TodayDivider()
            Row(
                Modifier.fillMaxWidth().heightIn(min = 64.dp).clip(RoundedCornerShape(12.dp))
                    .testTag("schedule.row.$index")
                    .clickable(role = Role.Button, onClickLabel = Copy.OPEN_TRADE) { onOpen(row.tradeId) }
                    .clearAndSetSemantics { contentDescription = de.baupilot.a11y(row.label) }
                    .padding(horizontal = 12.dp),
                horizontalArrangement = Arrangement.spacedBy(12.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Box(Modifier.size(24.dp), contentAlignment = Alignment.Center) {
                    when (row.status) {
                        ListStatus.Done -> Icon(BaupilotIcon.Check, 20.dp, Tokens.done.color())
                        ListStatus.Running -> Box(Modifier.size(12.dp).background(Tokens.infoFg.color(), CircleShape))
                        else -> Box(Modifier.size(12.dp).border(2.dp, Tokens.outline.color(), CircleShape))
                    }
                }
                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    BaupilotText(text = row.name, size = 16.sp, color = Tokens.text)
                    BaupilotText(
                        text = "${row.range} · ${row.firm}", size = 13.sp, color = Tokens.muted,
                        maxLines = 1, overflow = TextOverflow.Ellipsis,
                        // ZP-A6: the reference paints this line 1 dp lower (Chrome's line boxes in the flex column).
                        modifier = Modifier.offset(y = 1.dp).testTag("schedule.list.sub"),
                    )
                }
                StatusChip(row.status.label, row.status.kind)
                Icon(BaupilotIcon.ChevronRightW22, 18.dp, Tokens.muted.color())
            }
        }
    }
}

/** FA-5 (ZP-3): the status chip kind of a row. */
private val ListStatus.kind: StatusKind get() = when (this) {
    ListStatus.Done -> StatusKind.Done
    ListStatus.Running -> StatusKind.Running
    ListStatus.Optional -> StatusKind.Optional
    ListStatus.Self -> StatusKind.Self
    ListStatus.Planned -> StatusKind.Planned
}

/** ZP-5: „Heute“ 12 / 700 and a 2 `text` line, 32 high, padding 0 12; a heading for accessibility (ZP-7). */
@Composable
private fun TodayDivider() {
    Row(
        Modifier.fillMaxWidth().height(32.dp).semantics(mergeDescendants = true) { heading() }.testTag("schedule.today")
            .padding(horizontal = 12.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        BaupilotText(text = Copy.TODAY, size = 12.sp, weight = 700, color = Tokens.text)
        Box(Modifier.weight(1f).height(2.dp).background(Tokens.text.color()))
    }
}
