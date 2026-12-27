package de.baupilot.screens.home

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.ui.Alignment
import androidx.compose.ui.semantics.Role
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.Icon
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.Box
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.app.HomeModel
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotCard
import de.baupilot.designsystem.components.BaupilotLinearProgress
import de.baupilot.designsystem.components.BaupilotListItem
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.DocumentTile
import de.baupilot.designsystem.components.ExtendedFab
import de.baupilot.designsystem.components.FabIcon
import de.baupilot.designsystem.components.Leading
import de.baupilot.designsystem.components.ListItemHeight
import de.baupilot.designsystem.components.SectionHeader
import de.baupilot.designsystem.components.SectionHeaderStyle
import de.baupilot.designsystem.components.SectionLink
import de.baupilot.designsystem.components.TabScreenScaffold
import de.baupilot.designsystem.components.TabHeader
import de.baupilot.designsystem.components.TabRootTopAppBar
import de.baupilot.designsystem.components.TitleStyle
import de.baupilot.designsystem.components.Trailing
import de.baupilot.screens.ScreenCopy

sealed interface HomeAction {
    data object OpenNotifications : HomeAction
    data class OpenTrade(val id: String) : HomeAction
    /** UX-7: the tile's document kind (`null`: all). */
    data class OpenDocuments(val kind: String?) : HomeAction

    /** UX-6: „Alle“ next to „Als Nächstes benötigt“ opens the Zeitplan, as on iOS. */
    data object OpenSchedule : HomeAction

    /** UX-6: the „Dokument“ FAB starts the document import, as „Hochladen“ on Dokumente. */
    data object ImportDocument : HomeAction
}

/**
 * Übersicht (AndHome.dc.html): bell in the bar, phase card, the three trade rows, the 2 x 2 document grid and the
 * "Dokument" FAB. Trade rows open the trade, the bell opens the notifications, "Alle" the Zeitplan, each tile the
 * documents tab filtered to its kind (UX-6, UX-7); the FAB imports a document.
 */
@Composable
fun HomeScreen(
    model: HomeModel,
    onAction: (HomeAction) -> Unit,
    /** docs/kosten-endpreis.md (KO-D2): the „Kosten“ row of the phase card, only in the running app for bauherr/architekt. */
    onCosts: (() -> Unit)? = null,
    /** MA-21a (every project, DM-2): „Heute wichtig“ above everything; empty shows no card. */
    important: List<de.baupilot.app.ImportantItem> = emptyList(),
    onImportant: (de.baupilot.app.NavigationTarget) -> Unit = {},
    /** docs/ux-review-2-navigation.md NV-4/NV-5: switcher and avatar. */
    header: TabHeader = TabHeader(),
    /** docs/ux-review-2-erster-start.md ES-1/ES-4: under „Heute wichtig“, above the phase card; `null`: none. */
    firstSteps: de.baupilot.app.FirstSteps? = null,
    onFirstStep: ((Int) -> Unit)? = null,
    onHideFirstSteps: (() -> Unit)? = null,
) {
    TabScreenScaffold(
        topBar = {
            TabRootTopAppBar(
                title = ScreenCopy.Home.TITLE,
                header = header,
                actions = listOf(
                    Action.Bell(
                        label = model.notificationsAria,
                        badge = model.badge,
                        onClick = { onAction(HomeAction.OpenNotifications) },
                    ),
                ),
            )
        },
        spacing = 16.dp,
        modifier = Modifier.testTag("screen.home"),
        fab = {
            ExtendedFab(
                label = ScreenCopy.Home.DOCUMENT_FAB,
                icon = FabIcon.Plus,
                modifier = Modifier.testTag("ph.Home.dokument"),
                onClick = { onAction(HomeAction.ImportDocument) },
            )
        },
    ) {
        if (important.isNotEmpty()) ImportantCard(important, onImportant)
        if (firstSteps != null) {
            val copy = ScreenCopy.FirstRun
            de.baupilot.designsystem.components.FirstStepsCard(
                title = copy.STEPS_TITLE, progress = copy.progress(firstSteps.doneCount), hide = copy.HIDE, hideLabel = copy.HIDE_LABEL,
                doneLabel = copy.DONE, openLabel = copy.OPEN,
                steps = copy.STEPS.mapIndexed { index, title -> de.baupilot.designsystem.components.FirstStep(title, firstSteps.done[index]) },
                onStep = onFirstStep, onHide = onHideFirstSteps,
            )
        }
        PhaseCard(model, onCosts)
        Column {
            SectionHeader(ScreenCopy.Home.NEXT_NEEDED, SectionHeaderStyle.Overview(SectionLink(ScreenCopy.Home.ALL, { onAction(HomeAction.OpenSchedule) }, testTag = "ph.Home.alle")))
            // M10 A-P8: a real project without asks shows one muted line.
            if (model.trades.isEmpty()) {
                BaupilotListItem(
                    title = ScreenCopy.Home.NOTHING_NEEDED,
                    titleColor = Tokens.muted,
                    minHeight = ListItemHeight.H48,
                    horizontalPadding = 0.dp,
                    modifier = Modifier.testTag("home.nothingNeeded"),
                )
            }
            model.trades.forEach { trade ->
                BaupilotListItem(
                    title = trade.name,
                    subtitle = trade.`when`,
                    leading = Leading.Avatar.initials(trade.initial, Tokens.secondaryContainer, Tokens.onSecondaryContainer),
                    trailing = Trailing.StatusChip(trade.statusLabel, trade.colors),
                    minHeight = ListItemHeight.H64,
                    horizontalPadding = 0.dp,
                    onClick = { onAction(HomeAction.OpenTrade(trade.tradeId)) },
                    modifier = Modifier.testTag("home.trade.${trade.tradeId}"),
                )
            }
        }
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            SectionHeader(ScreenCopy.Home.DOCUMENTS, SectionHeaderStyle.Overview())
            model.docs.chunked(2).forEachIndexed { rowIndex, pair ->
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    pair.forEachIndexed { column, doc ->
                        Box(Modifier.weight(1f)) {
                            DocumentTile(
                                doc.icon,
                                doc.label,
                                doc.count,
                                onClick = { onAction(HomeAction.OpenDocuments(doc.kind)) },
                                modifier = Modifier.testTag("home.doc.${rowIndex * 2 + column}"),
                            )
                        }
                    }
                }
            }
        }
    }
}

/** MA-21a: a card with the title and one 48-high row per entry (chevron), each opening its target. */
@Composable
private fun ImportantCard(items: List<de.baupilot.app.ImportantItem>, onOpen: (de.baupilot.app.NavigationTarget) -> Unit) {
    BaupilotCard(modifier = Modifier.fillMaxWidth().testTag("home.important"), padding = PaddingValues(vertical = 8.dp)) {
        BaupilotText(
            text = de.baupilot.app.TodayImportant.TITLE,
            size = 14.sp,
            weight = 500,
            color = Tokens.primary,
            modifier = Modifier.padding(horizontal = 16.dp, vertical = 4.dp),
        )
        items.forEachIndexed { index, item ->
            BaupilotListItem(
                title = item.text,
                trailing = null,
                minHeight = ListItemHeight.H48,
                onClick = { onOpen(item.target) },
                modifier = Modifier.testTag("home.important.$index"),
            )
        }
    }
}

@Composable
private fun PhaseCard(model: HomeModel, onCosts: (() -> Unit)?) {
    if (onCosts == null) {
        BaupilotCard(container = Tokens.primaryContainer, modifier = Modifier.fillMaxWidth()) { PhaseContent(model) }
        return
    }
    // AndHome:40: the row spans the card's width and ends it (margin 2 -16 -16), with a 1 `track` line on top.
    BaupilotCard(container = Tokens.primaryContainer, modifier = Modifier.fillMaxWidth(), padding = PaddingValues(0.dp)) {
        Box(Modifier.padding(start = 16.dp, top = 16.dp, end = 16.dp)) { PhaseContent(model) }
        Column(Modifier.padding(top = 12.dp).fillMaxWidth().clickable(role = Role.Button, onClick = onCosts).testTag("home.costs")) {
            Box(Modifier.fillMaxWidth().height(1.dp).background(Tokens.track.home.color()))
            Row(
                Modifier.fillMaxWidth().heightIn(min = 48.dp).padding(horizontal = 16.dp),
                horizontalArrangement = Arrangement.spacedBy(12.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Icon(BaupilotIcon.Euro, 20.dp, Tokens.onPrimaryContainer.color())
                BaupilotText(text = ScreenCopy.Costs.HOME_ROW, size = 14.sp, weight = 500, color = Tokens.onPrimaryContainer, modifier = Modifier.weight(1f))
                BaupilotText(text = model.costsLabel, size = 14.sp, color = Tokens.onPrimaryContainer)
                Icon(BaupilotIcon.ChevronRight, 20.dp, Tokens.onPrimaryContainer.color())
            }
        }
    }
}

@Composable
private fun PhaseContent(model: HomeModel) {
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
            BaupilotText(
                text = ScreenCopy.Home.PHASE_KICKER,
                size = 14.sp,
                weight = 500,
                color = Tokens.onPrimaryContainer,
            )
            BaupilotText(
                text = model.phaseLabel,
                size = 14.sp,
                weight = 500,
                color = Tokens.onPrimaryContainer,
            )
        }
        BaupilotText(
            text = model.phaseTitle,
            size = 28.sp,
            lineHeight = 36.sp,
            color = Tokens.onPrimaryContainer,
        )
        BaupilotLinearProgress(model.progress, Tokens.track.home)
        BaupilotText(
            text = model.moveInLabel,
            size = 14.sp,
            color = Tokens.onPrimaryContainer,
        )
    }
}
