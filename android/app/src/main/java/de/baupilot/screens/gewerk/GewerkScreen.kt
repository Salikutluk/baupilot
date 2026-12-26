package de.baupilot.screens.gewerk

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import de.baupilot.app.AppRoute
import de.baupilot.app.GewerkModel
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotCard
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.BottomActionBar
import de.baupilot.designsystem.components.ButtonSize
import de.baupilot.designsystem.components.DetailScreenScaffold
import de.baupilot.designsystem.components.FactRow
import de.baupilot.designsystem.components.FilledButton
import de.baupilot.designsystem.components.FilledContainer
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.OfferItem
import de.baupilot.designsystem.components.StatusChip
import de.baupilot.designsystem.components.StatusChipColors
import de.baupilot.designsystem.components.TagChip
import de.baupilot.data.DocumentDetails
import de.baupilot.designsystem.components.TagChipStyle
import de.baupilot.designsystem.components.SectionHeader
import de.baupilot.designsystem.components.SectionHeaderStyle
import de.baupilot.screens.ScreenCopy

/**
 * Gewerk-Detail (AndGewerk.dc.html): back bar with overflow action, status and phase tags, the fact card, the
 * „Angebote (n)“ header and the offers, with „Angebot hinzufügen“ above the compare action pinned to the bottom (UX-6: the
 * tabs Termine/Notizen had no content and are gone; UX-11: the attach control is labelled). Offers and the compare
 * button follow their route through [onNavigate]; „Angebot hinzufügen“ raises [onAttach]; „…“ raises [onMore].
 */
@Composable
fun GewerkScreen(
    model: GewerkModel,
    onBack: () -> Unit,
    modifier: Modifier = Modifier,
    onNavigate: (AppRoute) -> Unit = {},
    onAttach: () -> Unit = {},
    /** M10 N9: „…“ opens the trade menu. */
    onMore: (() -> Unit)? = null,
    /** A real project's single offer: the bottom button awards it (offer id, confirmation question). */
    onAward: ((String, String) -> Unit)? = null,
) {
    val award = model.awardOfferId?.takeIf { model.compareTarget == null }
    DetailScreenScaffold(
        topBar = {
            BaupilotTopAppBar(
                title = model.title,
                padding = BarPadding.Nav,
                navigation = Nav.Back(onClick = onBack),
                actions = listOf(Action.Icon(BaupilotIcon.MoreVertical, model.moreLabel, onMore, testTag = "ph.Gewerk.more")),
            )
        },
        contentPadding = PaddingValues(start = 16.dp, top = 4.dp, end = 16.dp),
        spacing = 16.dp,
        modifier = modifier.testTag("screen.trade.${model.tradeId}"),
        bottomBar = {
            BottomActionBar {
              Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                FilledButton(
                    label = model.addLabel,
                    size = ButtonSize.Regular,
                    container = FilledContainer.Primary,
                    icon = BaupilotIcon.Paperclip,
                    primaryBackground = Tokens.secondaryContainer,
                    primaryContent = Tokens.onSecondaryContainer,
                    modifier = Modifier.testTag("ph.Gewerk.add"),
                    onClick = onAttach,
                )
                FilledButton(
                    label = if (award != null) ScreenCopy.Gewerk.AWARD else model.compareLabel,
                    size = ButtonSize.Regular,
                    container = FilledContainer.Primary,
                    modifier = Modifier.testTag("trade.compare"),
                    onClick = if (award != null) {
                        onAward?.let { act -> { act(award, model.awardTitle ?: ScreenCopy.Gewerk.AWARD) } }
                    } else {
                        model.compareTarget?.let { target -> { onNavigate(target) } }
                    },
                )
              }
            }
        },
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            val firm = model.awardedFirm
            if (firm != null) StatusChip("${DocumentDetails.AWARDED}: $firm", StatusChipColors.Ok(Tokens.okBg.gewerk))
            else TagChip(model.statusLabel, TagChipStyle.Filled)
            TagChip(model.phaseLabel, TagChipStyle.Outlined)
        }
        BaupilotCard(padding = PaddingValues(0.dp)) {
            model.facts.forEach { fact -> FactRow(fact.icon, fact.label, fact.value) }
        }
        SectionHeader(model.offersLabel, SectionHeaderStyle.Overview())
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            model.offers.forEach { offer ->
                OfferItem(
                    firm = offer.firm,
                    meta = offer.meta,
                    price = offer.price,
                    best = offer.best || (model.awardedFirm != null && offer.firm == model.awardedFirm),
                    bestLabel = if (model.awardedFirm != null && offer.firm == model.awardedFirm) DocumentDetails.AWARDED else model.bestLabel,
                    pending = offer.pending,
                    bestBackground = Tokens.okBg.gewerk,
                    onClick = offer.target?.let { target -> { onNavigate(target) } },
                    modifier = Modifier.testTag("trade.offer.${offer.id}"),
                )
            }
        }
    }
}
