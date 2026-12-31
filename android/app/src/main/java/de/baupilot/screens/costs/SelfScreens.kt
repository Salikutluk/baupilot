package de.baupilot.screens.costs

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.data.CostModel
import de.baupilot.data.ExpenseRecord
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotCard
import de.baupilot.designsystem.components.BaupilotOutlinedTextField
import de.baupilot.designsystem.components.BaupilotSwitch
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.BottomActionBar
import de.baupilot.designsystem.components.ButtonSize
import de.baupilot.designsystem.components.DetailScreenScaffold
import de.baupilot.designsystem.components.FactRow
import de.baupilot.designsystem.components.FilledButton
import de.baupilot.designsystem.components.FilledContainer
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.StatusChip
import de.baupilot.designsystem.components.StatusChipColors
import de.baupilot.designsystem.components.TagChip
import de.baupilot.designsystem.components.TagChipStyle
import de.baupilot.designsystem.components.TonalIconButton
import de.baupilot.screens.ScreenCopy
import de.baupilot.screens.projects.Frame
import de.baupilot.screens.projects.Note
import de.baupilot.screens.ScreenCopy.Costs as Copy
import de.baupilot.designsystem.components.SecondaryIconButton
import de.baupilot.designsystem.components.StatusChipSize

/** An estimate for the field: whole euros as „3.500 €“, else with cents. */
fun estimateText(cents: Long): String = if (cents % 100 == 0L) CostModel.sum(cents) else CostModel.exact(cents)

/** „Eigenleistung · Maler“ (AndEigenleistung.dc.html, screen 57): the switch and the optional material estimate. */
@Composable
fun SelfPerformedScreen(
    tradeName: String,
    initialSelf: Boolean,
    initialEstimate: String,
    onClose: () -> Unit = {},
    onSave: ((self: Boolean, estimate: String) -> Unit)? = null,
) {
    // AppData reloads after every write and pull (BaupilotRoot), so the initial values can change while the form is
    // open, e.g. the previous save landing late. The fields follow them only while nothing was changed here.
    val initial = initialSelf to initialEstimate
    var start by remember { mutableStateOf(initial) }
    var self by rememberSaveable(start) { mutableStateOf(start.first) }
    var estimate by rememberSaveable(start) { mutableStateOf(start.second) }
    val current = self to estimate
    LaunchedEffect(initial, current) { if (current == start) start = initial }
    Frame("screen.trade.self") {
        BaupilotTopAppBar(
            title = Copy.selfTitle(tradeName), padding = BarPadding.Modal, navigation = Nav.Close(onClick = onClose),
            actions = listOf(Action.Text(Copy.SAVE, testTag = "trade.self.save", onClick = onSave?.let { save -> { save(self, estimate) } })),
        )
        Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())) {
            Column(Modifier.padding(start = 16.dp, end = 16.dp, top = 8.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                Row(
                    Modifier.fillMaxWidth().heightIn(min = 56.dp).padding(vertical = 8.dp),
                    horizontalArrangement = Arrangement.spacedBy(16.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                        BaupilotText(text = Copy.SELF_SWITCH, size = 16.sp, color = Tokens.text)
                        BaupilotText(text = Copy.SELF_SWITCH_SUB, size = 14.sp, lineHeight = 18.9.sp, color = Tokens.muted)
                    }
                    BaupilotSwitch(
                        checked = self, contentDescription = Copy.SELF_SWITCH, onCheckedChange = { self = it },
                        modifier = Modifier.testTag("trade.self.switch"),
                    )
                }
                Column {
                    BaupilotOutlinedTextField(
                        label = Copy.SELF_ESTIMATE, value = estimate, onValueChange = { estimate = it }, placeholder = "",
                        modifier = Modifier.fillMaxWidth().padding(top = 8.dp), fieldModifier = Modifier.testTag("trade.self.estimate"),
                    )
                    BaupilotText(
                        text = Copy.SELF_ESTIMATE_HELP, size = 12.sp, color = Tokens.muted,
                        modifier = Modifier.padding(start = 16.dp, end = 16.dp, top = 4.dp),
                    )
                }
            }
            Note(Copy.selfNote(tradeName), BaupilotIcon.Info, modifier = Modifier.padding(start = 16.dp, end = 16.dp, top = 16.dp))
        }
    }
}

/** What „Gewerk in Eigenleistung“ (screen 58) shows; docs/eigenleistung.md. */
data class SelfTradeModel(
    val tradeId: String,
    val name: String,
    val phaseLabel: String,
    val window: String,
    val materialCents: Long,
    val estimateCents: Long?,
    /** The trade's expenses, newest first. */
    val material: List<ExpenseRecord>,
) {
    /** Share of the estimate bought, in whole percent (rounded); `null` without an estimate. */
    val percent: Int? get() = estimateCents?.takeIf { it > 0 }?.let { ((materialCents * 100.0) / it).let(Math::round).toInt() }
}

/** „Maler“ in Eigenleistung (AndGewerkEigen.dc.html, screen 58): facts, the material bought and „Material hinzufügen“. */
@Composable
fun SelfTradeScreen(
    model: SelfTradeModel,
    onBack: () -> Unit,
    onMore: (() -> Unit)? = null,
    onAttach: () -> Unit = {},
    onAdd: (() -> Unit)? = null,
    onExpense: ((String) -> Unit)? = null,
    /** RO-24c, docs/ux-review-2-demo.md DM-6: false drops „…“ (the role's trade menu would be empty). */
    showMore: Boolean = true,
) {
    DetailScreenScaffold(
        topBar = {
            BaupilotTopAppBar(
                title = model.name, padding = BarPadding.Nav, navigation = Nav.Back(onClick = onBack),
                actions = if (showMore) listOf(Action.Icon(BaupilotIcon.MoreVertical, ScreenCopy.Gewerk.MORE, onMore, testTag = "ph.Gewerk.more")) else emptyList(),
            )
        },
        contentPadding = PaddingValues(start = 16.dp, top = 4.dp, end = 16.dp),
        spacing = 16.dp,
        modifier = Modifier.testTag("screen.trade.${model.tradeId}"),
        bottomBar = {
            BottomActionBar {
                SecondaryIconButton(BaupilotIcon.Plus, Copy.ATTACH, Modifier.testTag("ph.Gewerk.add"), onClick = onAttach)
                FilledButton(
                    label = Copy.MATERIAL_ADD, size = ButtonSize.Regular, container = FilledContainer.Primary,
                    modifier = Modifier.weight(1f).testTag("trade.self.material.add"), onClick = onAdd,
                )
            }
        },
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            // docs/ux-review-2-farbe.md FA-5: head tag in the Eigenleistung role with the 12-dp user icon.
            StatusChip(Copy.SELF_CHIP, StatusChipColors.Self, StatusChipSize.H32Body, icon = BaupilotIcon.UserW26)
            TagChip(model.phaseLabel, TagChipStyle.Outlined)
        }
        BaupilotCard(padding = PaddingValues(0.dp)) {
            FactRow(BaupilotIcon.Calendar, Copy.FACT_WINDOW, model.window)
            FactRow(BaupilotIcon.Clock, Copy.FACT_MATERIAL, CostModel.exact(model.materialCents), Modifier.testTag("trade.self.material"))
            FactRow(BaupilotIcon.Wrench, Copy.FACT_ESTIMATE, model.estimateCents?.let(::estimateText) ?: Copy.NO_VALUE)
        }
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(Modifier.fillMaxWidth().height(32.dp), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                BaupilotText(text = Copy.MATERIAL, size = 16.sp, weight = 500, color = Tokens.primary)
                val percent = model.percent
                val estimate = model.estimateCents
                if (percent != null && estimate != null) {
                    BaupilotText(text = Copy.materialProgress(percent, estimateText(estimate)), size = 14.sp, color = Tokens.muted)
                }
            }
            model.estimateCents?.takeIf { it > 0 }?.let { estimate ->
                val share = (model.materialCents.toFloat() / estimate).coerceIn(0f, 1f)
                Box(Modifier.fillMaxWidth().height(4.dp).background(Tokens.secondaryContainer.color(), RoundedCornerShape(2.dp))) {
                    if (share > 0f) Box(Modifier.fillMaxWidth(share).height(4.dp).background(Tokens.plFg.color(), RoundedCornerShape(2.dp)))
                }
            }
            model.material.forEach { expense ->
                Row(
                    Modifier.fillMaxWidth().heightIn(min = 64.dp).testTag("trade.self.expense.${expense.id}")
                        .then(if (onExpense != null) Modifier.clickable { onExpense(expense.id) } else Modifier),
                    horizontalArrangement = Arrangement.spacedBy(16.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                        BaupilotText(text = expense.title, size = 16.sp, color = Tokens.text)
                        BaupilotText(
                            text = listOfNotNull(expense.vendor, CostModel.date(expense.date)).joinToString(" · "),
                            size = 14.sp, color = Tokens.muted,
                        )
                    }
                    BaupilotText(text = CostModel.exact(expense.amountCents), size = 16.sp, weight = 500, color = Tokens.text, maxLines = 1)
                }
            }
        }
    }
}
