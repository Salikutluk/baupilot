package de.baupilot.screens.schedule

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import de.baupilot.designsystem.components.ButtonSize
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
import de.baupilot.designsystem.components.TitleStyle
import de.baupilot.screens.ScreenCopy

sealed interface ScheduleAction {
    data class OpenTrade(val id: String) : ScheduleAction
    data object AddTrade : ScheduleAction
}

private val LEGEND = listOf(
    LegendItem(ScreenCopy.Zeitplan.LEGEND_DONE, Tokens.done),
    LegendItem(ScreenCopy.Zeitplan.LEGEND_RUNNING, Tokens.primary),
    LegendItem(ScreenCopy.Zeitplan.LEGEND_PLANNED, Tokens.plan),
    LegendItem(ScreenCopy.Zeitplan.LEGEND_ASK, Tokens.primary, LegendShape.Diamond),
)

private val OPTIONAL_LEGEND = LegendItem(ScreenCopy.Zeitplan.LEGEND_OPTIONAL, Tokens.muted, LegendShape.Dashed)

/**
 * Zeitplan (AndZeitplan.dc.html): title bar with the move-in subtitle, the ask card, the legend and the chart.
 * An ask row with a trade target opens that trade ("Estrich"); one without ("Fliesen & Maler") does nothing.
 */
@Composable
fun ScheduleScreen(
    model: ScheduleModel,
    onAction: (ScheduleAction) -> Unit,
    canAdd: Boolean = false,
    onHouseQuestions: (() -> Unit)? = null,
    onHouseDismiss: (() -> Unit)? = null,
) {
    TabScreenScaffold(
        topBar = {
            BaupilotTopAppBar(
                title = ScreenCopy.Zeitplan.TITLE,
                subtitle = model.moveInLabel,
                // docs/gewerke-verwalten.md: „+“ (aria-label „Gewerk hinzufügen“), 24 `text`, stroke 2 (AndZeitplan:23).
                padding = BarPadding.TopLevelAction,
                titleStyle = TitleStyle.LargeTall,
                actions = listOf(
                    Action.Icon(
                        BaupilotIcon.Plus, ScreenCopy.TradeNew.ADD_LABEL, testTag = "schedule.add",
                        onClick = if (canAdd) ({ onAction(ScheduleAction.AddTrade) }) else null,
                        size = 24.dp, tint = Tokens.text,
                    ),
                ),
            )
        },
        spacing = 12.dp,
        modifier = Modifier.testTag("screen.schedule"),
    ) {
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
        // docs/haus-fragen.md: „Optional“ only when the plan has an optional trade.
        ScheduleLegend(if (model.layout.rows.any { it.optional }) LEGEND + OPTIONAL_LEGEND else LEGEND)
        ScheduleChart(model.layout, ScreenCopy.Zeitplan.TODAY, model.ariaLabel)
        if (model.awarded.isNotEmpty()) BaupilotCard(
            modifier = Modifier.fillMaxWidth(),
            padding = PaddingValues(horizontal = 16.dp, vertical = 12.dp),
        ) {
            BaupilotText(
                text = "Beauftragte Firmen", size = 14.sp, weight = 500, color = Tokens.okFg,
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
