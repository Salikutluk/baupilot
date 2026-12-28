package de.baupilot.screens.compare

import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import de.baupilot.R
import de.baupilot.app.AppRoute
import de.baupilot.app.CompareModel
import de.baupilot.compare.columns
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.ActionRow
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.BottomActionBar
import de.baupilot.designsystem.components.ButtonSize
import de.baupilot.designsystem.components.ComparisonColumn
import de.baupilot.designsystem.components.ComparisonRow
import de.baupilot.designsystem.components.ComparisonSelection
import de.baupilot.designsystem.components.ComparisonTable
import de.baupilot.designsystem.components.DetailScreenScaffold
import de.baupilot.designsystem.components.FilledButton
import de.baupilot.designsystem.components.FilledContainer
import de.baupilot.designsystem.components.InfoCallout
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.OutlinedButton
import de.baupilot.designsystem.components.TitleStyle
import de.baupilot.screens.ScreenCopy

/**
 * Flex shares of the two bottom buttons (1 : 1.4). Chrome shares the 346 dp row as 145.33 and 200.67 dp and paints
 * the seam at 161.33 as 161, so the buttons are 145 and 201 dp wide.
 */
private const val ASK_WEIGHT = 145f
private const val AWARD_WEIGHT = 201f

/** Actions the comparison raises; the shell turns them into navigation. */
sealed interface CompareAction {
    data class OpenDocument(val id: String) : CompareAction
    data class Remind(val offerId: String) : CompareAction
    data class Ask(val offerId: String) : CompareAction
    data class Award(val offerId: String, val label: String) : CompareAction
}

/**
 * Angebote vergleichen (AndVergleich.dc.html): back bar with the trade line as subtitle, the comparison table,
 * the summary callout and the pending offer, with "Rückfrage" and the award button pinned to the bottom.
 * A column header whose offer has a document opens it through [onAction]; the other headers, the pending
 * offer's reminder and both bottom buttons are placeholders without action.
 */
@Composable
fun CompareScreen(
    model: CompareModel,
    onBack: () -> Unit,
    modifier: Modifier = Modifier,
    onAction: (CompareAction) -> Unit = {},
) {
    val widths = columns(358f, 16f, 10f, 104f)
    // A real project: the column the owner picked; the demo acts on the best column.
    var picked by rememberSaveable(model.tradeId) { mutableStateOf<Int?>(null) }
    val pick = picked?.takeIf { model.selectable && it < model.columns.size }
    val offerId = if (model.selectable) pick?.let { model.columns[it].offerId } else model.awardOfferId
    val awardLabel = pick?.let { stringResource(R.string.compare_award, model.columns[it].name).let { label -> if (label.length <= 22) label else stringResource(R.string.compare_award_short) } }
        ?: model.awardLabel
    val awardTitle = pick?.let { index ->
        val price = model.rows.firstOrNull()?.values?.getOrNull(index)
        if (price == null) stringResource(R.string.compare_award, model.columns[index].name)
        else stringResource(R.string.compare_award_for, model.columns[index].name, price)
    } ?: model.awardTitle ?: model.awardLabel
    DetailScreenScaffold(
        topBar = {
            BaupilotTopAppBar(
                title = model.title,
                padding = BarPadding.Nav,
                navigation = Nav.Back(onClick = onBack),
                subtitle = model.subtitle,
                titleStyle = TitleStyle.Detail,
            )
        },
        contentPadding = PaddingValues(start = 16.dp, top = 4.dp, end = 16.dp),
        spacing = 12.dp,
        modifier = modifier.testTag("screen.compare.${model.tradeId}"),
        bottomBar = {
            BottomActionBar {
                OutlinedButton(
                    label = model.askLabel,
                    modifier = Modifier.weight(ASK_WEIGHT).testTag("ph.Vergleich.ask"),
                    contentColor = Tokens.text, // FA-6: „Rückfrage“ is secondary
                    borderOutside = true,
                    onClick = offerId?.let { id -> { onAction(CompareAction.Ask(id)) } },
                )
                FilledButton(
                    label = awardLabel,
                    size = ButtonSize.Regular,
                    container = FilledContainer.Primary,
                    modifier = Modifier.weight(AWARD_WEIGHT).align(Alignment.Top).testTag("ph.Vergleich.award"),
                    onClick = offerId?.let { id -> { onAction(CompareAction.Award(id, awardTitle)) } },
                )
            }
        },
    ) {
        ComparisonTable(
            columns = model.columns.map { column ->
                val document = column.target as? AppRoute.Document
                ComparisonColumn(
                    name = column.name,
                    badge = if (column.best) ScreenCopy.Gewerk.BEST else null,
                    onClick = document?.let { target -> { onAction(CompareAction.OpenDocument(target.id)) } },
                    tag = "compare.column.${column.offerId}",
                )
            },
            rows = model.rows.map { ComparisonRow(it.label, it.a, it.b, it.strong, it.highlighted, it.values) },
            widths = widths,
            contentDescription = model.tableLabel,
            selection = if (model.selectable) ComparisonSelection(stringResource(R.string.compare_auswahl), pick) { picked = it } else null,
        )
        InfoCallout(model.note, container = Tokens.infoBg, content = Tokens.infoFg) // FA-2: info, not accent
        model.pending?.let { pending ->
            ActionRow(
                pending.firm,
                pending.text,
                model.remindLabel,
                Modifier.testTag("ph.Vergleich.remind"),
                onClick = { onAction(CompareAction.Remind(pending.offerId)) },
            )
        }
    }
}
