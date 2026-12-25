package de.baupilot.screens.costs

import de.baupilot.designsystem.components.EmptyState
import de.baupilot.designsystem.components.rememberFieldChecks
import de.baupilot.screens.FieldRules
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.paneTitle
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.data.CostKind
import de.baupilot.data.CostModel
import de.baupilot.data.CostSummary
import de.baupilot.data.ExpenseRecord
import de.baupilot.data.TradeCost
import de.baupilot.screens.BaupilotDateField
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.ColorToken
import de.baupilot.designsystem.Icon
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotCard
import de.baupilot.designsystem.components.BaupilotOutlinedTextField
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.ButtonSize
import de.baupilot.designsystem.components.ExtendedFab
import de.baupilot.designsystem.components.FabIcon
import de.baupilot.designsystem.components.FieldLook
import de.baupilot.designsystem.components.FilledButton
import de.baupilot.designsystem.components.FilledContainer
import de.baupilot.designsystem.components.InfoCallout
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.SectionHeader
import de.baupilot.designsystem.components.SectionHeaderStyle
import de.baupilot.designsystem.components.StatusChip
import de.baupilot.designsystem.components.StatusChipColors
import de.baupilot.designsystem.components.StatusChipSize
import de.baupilot.designsystem.components.TextButton
import de.baupilot.designsystem.components.TitleStyle
import de.baupilot.screens.projects.Field
import de.baupilot.screens.projects.Frame
import de.baupilot.screens.projects.Note
import de.baupilot.screens.ScreenCopy.Costs as Copy

/**
 * Chrome's line box of 14 px Roboto at the references' 3x scale: 49 device px with the baseline at 38 (ascent 39 + descent
 * 10, one moved down), where [de.baupilot.designsystem.RobotoMetrics] rounds at 1x to 16 and 12. The Kosten rows are
 * mostly 14 px text in min-height flex rows; without this each sits up to 1 dp too high (docs/kosten-endpreis.md).
 */
private val LINE_14 = (49f / 3f).sp
private val SHIFT_14 = (38f / 3f - 12f).dp

@Composable
internal fun Text14(text: String, color: ColorToken, modifier: Modifier = Modifier, weight: Int = 400) =
    BaupilotText(text = text, size = 14.sp, weight = weight, lineHeight = LINE_14, color = color, modifier = modifier.offset(y = SHIFT_14))

/** „Kosten“ (AndKosten.dc.html, screen 53): budget card, hint, the trades and the own expenses. */
@Composable
fun CostsScreen(
    summary: CostSummary,
    subtitle: String,
    onBack: () -> Unit = {},
    onBudget: (() -> Unit)? = null,
    onTrade: ((String) -> Unit)? = null,
    onExpense: ((String) -> Unit)? = null,
    onAdd: (() -> Unit)? = null,
) {
    Box(Modifier.fillMaxSize().background(Tokens.bg.color()).testTag("screen.costs")) {
        Column(Modifier.fillMaxSize()) {
            BaupilotTopAppBar(
                title = Copy.TITLE, padding = BarPadding.Nav, navigation = Nav.Back(onClick = onBack),
                subtitle = subtitle, titleStyle = TitleStyle.LargeTall,
            )
            Column(
                Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())
                    // Bottom: room for the FAB (bottom 24 + 56) over the last row.
                    .padding(start = 16.dp, end = 16.dp, top = 8.dp, bottom = 96.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp),
            ) {
                // docs/ux-review-feedback.md FB-19e: no money source, no offer and no payment yet.
                if (summary.isEmpty) {
                    EmptyState(
                        de.baupilot.screens.ScreenCopy.Empty.COSTS, de.baupilot.screens.ScreenCopy.Empty.COSTS_ACTION, onBudget,
                        Modifier.testTag("costs.empty"), actionTag = "costs.empty.action",
                    )
                } else {
                    // The hint sits 12 under the card (AndKosten:56, margin-top -4 in a 16 gap).
                    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                        BudgetCard(summary, onBudget)
                        val extra = summary.extraCents.takeIf { it != 0L }
                        Copy.note(summary.missing, extra?.let { CostModel.sum(Math.abs(it)) }, (extra ?: 0) > 0)?.let { note ->
                            InfoCallout(note, Modifier.testTag("costs.note"), BaupilotIcon.Info, Tokens.warnBg, Tokens.warnFg)
                        }
                    }
                    Column {
                        SectionHeader(Copy.TRADES, SectionHeaderStyle.Overview(), Modifier.height(40.dp))
                        summary.trades.forEach { trade -> TradeRow(trade, onTrade) }
                    }
                    if (summary.expenses.isNotEmpty()) {
                        Column {
                            SectionHeader(Copy.EXPENSES, SectionHeaderStyle.Overview(), Modifier.height(40.dp))
                            // docs/eigenleistung.md: the material of an Eigenleistung names its trade.
                            val selfNames = summary.trades.filter { it.kind == CostKind.Self }.associate { it.tradeId to it.name }
                            summary.expenses.forEach { expense -> ExpenseRow(expense, expense.tradeId?.let(selfNames::get), onExpense) }
                        }
                    }
                }
            }
        }
        ExtendedFab(
            label = Copy.ADD, icon = FabIcon.Plus, onClick = onAdd,
            modifier = Modifier.align(Alignment.BottomEnd).padding(end = 16.dp, bottom = 24.dp).testTag("costs.add"),
        )
    }
}

@Composable
private fun BudgetCard(summary: CostSummary, onBudget: (() -> Unit)?) {
    val budget = summary.budget?.takeIf { it.totalCents > 0 }
    BaupilotCard(container = Tokens.surfaceContainer, modifier = Modifier.fillMaxWidth().testTag("costs.budget")) {
        Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                Text14(Copy.BUDGET, Tokens.muted, weight = 500)
                Text14(
                    if (budget == null) Copy.ENTER_BUDGET else Copy.EDIT, Tokens.primary, weight = 500,
                    modifier = Modifier.testTag("costs.budget.edit")
                        .then(if (onBudget != null) Modifier.clickable(role = Role.Button, onClick = onBudget) else Modifier),
                )
            }
            if (budget != null) {
                Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    BaupilotText(text = CostModel.sum(budget.totalCents), size = 32.sp, lineHeight = 40.sp, color = Tokens.text)
                    Text14(
                        Copy.sources(
                            CostModel.sum(budget.ownCents), CostModel.sum(budget.loanCents),
                            budget.otherCents.takeIf { it > 0 }?.let(CostModel::sum),
                        ),
                        Tokens.muted,
                    )
                }
            }
            val parts = listOf(
                Triple(Copy.PAID, summary.paidCents, Tokens.primary as ColorToken),
                Triple(Copy.OPEN, summary.openCents, Tokens.track.home as ColorToken),
                Triple(Copy.CHEAPEST, summary.cheapestCents, Tokens.outline as ColorToken),
            ) + if (summary.hasSelf) listOf(Triple(Copy.SELF_OPEN, summary.selfOpenCents, Tokens.okFg as ColorToken)) else emptyList()
            // Shares of the budget, or of the forecast while there is none.
            val whole = (budget?.totalCents ?: summary.forecastCents).coerceAtLeast(1)
            Row(Modifier.fillMaxWidth().height(8.dp).clip(RoundedCornerShape(4.dp)).background(Tokens.offTrack.color())) {
                var used = 0f
                parts.forEach { (_, cents, color) ->
                    val share = (cents.toFloat() / whole).coerceIn(0f, 1f - used)
                    used += share
                    if (share > 0f) Box(Modifier.fillMaxWidth(share / (1f - used + share)).height(8.dp).background(color.color()))
                }
            }
            Column {
                parts.forEach { (label, cents, color) ->
                    Row(Modifier.fillMaxWidth().heightIn(min = 28.dp), horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
                        Box(Modifier.size(10.dp).background(color.color(), CircleShape))
                        Text14(label, Tokens.text, Modifier.weight(1f))
                        Text14(CostModel.sum(cents), Tokens.text)
                    }
                }
                Column(Modifier.padding(top = 4.dp)) {
                    Box(Modifier.fillMaxWidth().height(1.dp).background(Tokens.divider.color()))
                    Row(Modifier.fillMaxWidth().padding(top = 4.dp).heightIn(min = 32.dp), verticalAlignment = Alignment.CenterVertically) {
                        Text14(Copy.FORECAST, Tokens.text, Modifier.weight(1f), weight = 700)
                        Text14(CostModel.sum(summary.forecastCents), Tokens.text, Modifier.testTag("costs.forecast"), weight = 700)
                    }
                    // OB-40: the optional trades the forecast leaves out; no line without one.
                    if (summary.optional.isNotEmpty()) {
                        Text14(
                            Copy.optionalLine(summary.optional.map { (name, cents) -> name to cents?.let(CostModel::sum) }),
                            Tokens.muted, Modifier.padding(bottom = 4.dp).testTag("costs.optional"),
                        )
                    }
                }
                summary.bufferCents?.takeIf { budget != null }?.let { buffer ->
                    val color = if (buffer < 0) Tokens.error else Tokens.okFg
                    Row(Modifier.fillMaxWidth().heightIn(min = 28.dp), verticalAlignment = Alignment.CenterVertically) {
                        Text14(Copy.BUFFER, color, Modifier.weight(1f), weight = 500)
                        Text14(CostModel.sum(buffer), color, Modifier.testTag("costs.buffer"), weight = 500)
                    }
                }
            }
        }
    }
}

@Composable
private fun TradeRow(trade: TradeCost, onTrade: ((String) -> Unit)?) {
    val (sub, badge) = when (trade.kind) {
        CostKind.Paid -> Copy.subPaid(trade.offerCents?.let(CostModel::sum)) to trade.deltaCents?.let { delta ->
            CostModel.delta(delta) to when {
                delta > 0 -> StatusChipColors.Warn()
                delta < 0 -> StatusChipColors.Ok()
                else -> StatusChipColors.Neutral
            }
        }
        // docs/abschlagszahlungen.md: an open trade with installments shows how many are paid.
        CostKind.Open -> if (trade.payments.isEmpty()) {
            Copy.SUB_OPEN to (Copy.BADGE_OPEN to StatusChipColors.Info)
        } else {
            Copy.subPayments(trade.payments.count { it.paid }, trade.payments.size) to (Copy.badgePaid(wholePercent(trade.paidBp())) to StatusChipColors.Info)
        }
        CostKind.Forecast -> Copy.subForecast(trade.pricedOffers) to (Copy.BADGE_FORECAST to StatusChipColors.Neutral)
        CostKind.Missing -> Copy.SUB_MISSING to (Copy.BADGE_MISSING to StatusChipColors.Warn())
        CostKind.Self -> Copy.subSelf(CostModel.exact(trade.materialCents), trade.estimateCents?.let(::estimateText)) to
            (Copy.BADGE_SELF to StatusChipColors.Info)
    }
    Row(
        Modifier.fillMaxWidth().heightIn(min = 64.dp).testTag("costs.trade.${trade.tradeId}")
            .then(if (onTrade != null) Modifier.clickable { onTrade(trade.tradeId) } else Modifier),
        horizontalArrangement = Arrangement.spacedBy(16.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            BaupilotText(text = trade.name, size = 16.sp, color = Tokens.text)
            Text14(sub, Tokens.muted)
        }
        Column(horizontalAlignment = Alignment.End, verticalArrangement = Arrangement.spacedBy(4.dp)) {
            BaupilotText(
                text = trade.cents?.let(CostModel::sum) ?: Copy.NO_VALUE, size = 16.sp, maxLines = 1,
                color = if (trade.kind == CostKind.Paid) Tokens.text else Tokens.muted,
            )
            badge?.let { (text, colors) -> StatusChip(text, colors, StatusChipSize.Badge) }
        }
    }
}

@Composable
private fun ExpenseRow(expense: ExpenseRecord, selfTrade: String?, onExpense: ((String) -> Unit)?) {
    Row(
        Modifier.fillMaxWidth().heightIn(min = 64.dp).testTag("costs.expense.${expense.id}")
            .then(if (onExpense != null) Modifier.clickable { onExpense(expense.id) } else Modifier),
        horizontalArrangement = Arrangement.spacedBy(16.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            BaupilotText(text = expense.title, size = 16.sp, color = Tokens.text)
            Text14(listOfNotNull(expense.vendor, CostModel.date(expense.date), selfTrade).joinToString(" · "), Tokens.muted)
        }
        BaupilotText(text = CostModel.exact(expense.amountCents), size = 16.sp, color = Tokens.text, maxLines = 1)
    }
}

/** What „Ausgabe hinzufügen“ starts with: four field texts and the trade. */
data class ExpenseDraft(val fields: List<String>, val tradeId: String?) {
    companion object {
        val SAMPLE = ExpenseDraft(Copy.EXPENSE_SAMPLE, Copy.EXPENSE_SAMPLE_TRADE)

        fun of(expense: ExpenseRecord) = ExpenseDraft(
            listOf(expense.title, expense.vendor.orEmpty(), CostModel.exact(expense.amountCents), CostModel.date(expense.date)),
            expense.tradeId,
        )
    }
}

/** „Ausgabe hinzufügen“ (AndAusgabe.dc.html, screen 54); with [onDelete] the edit of an existing expense. */
@Composable
fun ExpenseScreen(
    initial: ExpenseDraft,
    trades: List<Pair<String, String>>,
    editing: Boolean = false,
    onClose: () -> Unit = {},
    onSave: ((fields: List<String>, tradeId: String?) -> Unit)? = null,
    onDelete: (() -> Unit)? = null,
) {
    val values = remember(initial) { androidx.compose.runtime.mutableStateListOf(*initial.fields.toTypedArray()) }
    var tradeId by rememberSaveable(initial) { mutableStateOf(initial.tradeId) }
    var choosing by rememberSaveable { mutableStateOf(false) }
    // FB-18: what, amount and date are required (RootActions.saveExpense); „Wo?“ is optional.
    val checks = rememberFieldChecks(4)
    fun errors() = listOf(
        FieldRules.required(values[0], FieldRules.EXPENSE_TITLE), null, FieldRules.amount(values[2]), FieldRules.date(values[3]),
    )
    Frame("screen.costs.expense") {
        BaupilotTopAppBar(
            title = if (editing) Copy.EXPENSE_EDIT_TITLE else Copy.EXPENSE_TITLE, padding = BarPadding.Modal,
            navigation = Nav.Close(onClick = onClose),
            actions = listOf(
                Action.Text(
                    Copy.SAVE, testTag = "costs.expense.save",
                    onClick = onSave?.let { save -> { if (checks.submit(errors())) save(values.toList(), tradeId) } },
                ),
            ),
        )
        Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())) {
            Column(Modifier.padding(start = 16.dp, end = 16.dp, top = 8.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                val errors = errors()
                listOf(Copy.FIELD_TITLE, Copy.FIELD_VENDOR, Copy.FIELD_AMOUNT, Copy.FIELD_DATE).forEachIndexed { index, label ->
                    val error = checks.shown(index, errors[index])
                    if (index == 3) {
                        BaupilotDateField(
                            label, values[index], { values[index] = it }, "costs.expense.$index", Modifier.fillMaxWidth().padding(top = 8.dp),
                            required = true, error = error, fieldModifier = checks.field(index),
                        )
                    } else {
                        Field(label, values[index], { values[index] = it }, "costs.expense.$index", required = index != 1, error = error, check = checks.field(index))
                    }
                }
            }
            Box(Modifier.padding(vertical = 4.dp)) {
                Row(
                    Modifier.fillMaxWidth().heightIn(min = 56.dp).clickable { choosing = true }
                        .padding(horizontal = 16.dp, vertical = 8.dp).testTag("costs.expense.trade"),
                    horizontalArrangement = Arrangement.spacedBy(16.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                        BaupilotText(text = Copy.TRADE, size = 16.sp, color = Tokens.text)
                        BaupilotText(text = Copy.TRADE_SUB, size = 14.sp, lineHeight = 18.9.sp, color = Tokens.muted)
                    }
                    BaupilotText(text = trades.firstOrNull { it.first == tradeId }?.second ?: Copy.NO_TRADE, size = 14.sp, color = Tokens.muted)
                    Icon(BaupilotIcon.ChevronDown, 24.dp, Tokens.muted.color())
                }
                DropdownMenu(expanded = choosing, onDismissRequest = { choosing = false }) {
                    (listOf(null to Copy.NO_TRADE) + trades).forEach { (id, name) ->
                        DropdownMenuItem(
                            text = { BaupilotText(text = name, size = 16.sp, color = Tokens.text) },
                            onClick = {
                                tradeId = id
                                choosing = false
                            },
                            modifier = Modifier.testTag("costs.expense.trade.${id ?: "none"}"),
                        )
                    }
                }
            }
            Note(Copy.EXPENSE_NOTE, BaupilotIcon.Info, modifier = Modifier.padding(horizontal = 16.dp))
            if (onDelete != null) {
                TextButton(
                    Copy.DELETE, Modifier.padding(start = 4.dp, top = 8.dp).testTag("costs.expense.delete"),
                    color = Tokens.error, onClick = onDelete,
                )
            }
        }
    }
}

/** „Budget“ (AndBudget.dc.html, screen 56): three amounts and their sum. */
@Composable
fun BudgetScreen(
    initial: List<String>,
    onClose: () -> Unit = {},
    onSave: ((own: String, loan: String, other: String) -> Unit)? = null,
) {
    val values = remember(initial) { androidx.compose.runtime.mutableStateListOf(*initial.toTypedArray()) }
    val total = values.sumOf { text -> if (text.isBlank()) 0L else CostModel.parseInput(text) ?: 0L }
    // FB-18: no field is required (empty is 0 €), but what is entered must be an amount (RootActions.saveBudget).
    val checks = rememberFieldChecks(3)
    fun errors() = values.map { FieldRules.amount(it, optional = true) }
    Frame("screen.costs.budget") {
        BaupilotTopAppBar(
            title = Copy.BUDGET_TITLE, padding = BarPadding.Modal, navigation = Nav.Close(onClick = onClose),
            actions = listOf(
                Action.Text(
                    Copy.SAVE, testTag = "costs.budget.save",
                    onClick = onSave?.let { save -> { if (checks.submit(errors())) save(values[0], values[1], values[2]) } },
                ),
            ),
        )
        Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())) {
            Column(Modifier.padding(start = 16.dp, end = 16.dp, top = 8.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                val errors = errors()
                listOf(Copy.FIELD_OWN, Copy.FIELD_LOAN, Copy.FIELD_OTHER).forEachIndexed { index, label ->
                    BaupilotOutlinedTextField(
                        label = label, value = values[index], onValueChange = { values[index] = it },
                        placeholder = if (index == 2) Copy.OTHER_PLACEHOLDER else "", placeholderColor = Tokens.muted,
                        modifier = Modifier.fillMaxWidth().padding(top = 8.dp),
                        fieldModifier = Modifier.testTag("costs.budget.$index").then(checks.field(index)),
                        error = checks.shown(index, errors[index]),
                    )
                }
                Row(
                    Modifier.fillMaxWidth().heightIn(min = 56.dp).background(Tokens.surfaceContainer.color(), RoundedCornerShape(12.dp))
                        .padding(horizontal = 16.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    BaupilotText(text = Copy.TOTAL, size = 16.sp, weight = 500, color = Tokens.text, modifier = Modifier.weight(1f))
                    BaupilotText(text = CostModel.sum(total), size = 16.sp, weight = 500, color = Tokens.text, modifier = Modifier.testTag("costs.budget.total"))
                }
            }
            Note(Copy.BUDGET_NOTE, BaupilotIcon.Info, modifier = Modifier.padding(start = 16.dp, end = 16.dp, top = 16.dp))
        }
    }
}

/** The trade's numbers for „Endpreis eintragen“. */
data class FinalPriceModel(
    val tradeName: String,
    val firm: String?,
    val offerCents: Long?,
    val awarded: Boolean,
    val finalCents: Long?,
    /** docs/abschlagszahlungen.md: the paid installments (count and sum). */
    val paidInstallments: Int = 0,
    val paidInstallmentsCents: Long = 0,
) {
    /** The field's first text: the final price, else the offer (awarded, else cheapest), else empty. */
    val prefill: String get() = (finalCents ?: offerCents)?.let(CostModel::exact).orEmpty()

    val from: String? get() = offerCents?.let(CostModel::sum)?.let { offer ->
        when {
            finalCents != null -> Copy.offerWas(offer)
            awarded -> Copy.prefilledFromOrder(offer)
            else -> Copy.prefilledFromCheapest(offer)
        }
    }

    companion object {
        fun of(trade: TradeCost) = FinalPriceModel(
            trade.name, trade.offerFirm, trade.offerCents, trade.offerAwarded, trade.cents.takeIf { trade.kind == CostKind.Paid },
            trade.payments.count { it.paid }, trade.paidInstallmentsCents,
        )
    }
}

/**
 * „Endpreis eintragen“ (AndEndpreis.dc.html, screen 55): a bottom sheet over the screen below. The delta hint shows
 * once the value differs from the offer. „Später eintragen“ closes without saving.
 */
@Composable
fun FinalPriceSheet(
    model: FinalPriceModel,
    initial: String = model.prefill,
    onSave: ((String) -> Unit)? = null,
    onLater: () -> Unit = {},
) {
    var text by rememberSaveable(initial) { mutableStateOf(initial) }
    val delta = model.offerCents?.let { offer -> CostModel.parseInput(text)?.let { it - offer } }?.takeIf { it != 0L }
    Box(Modifier.fillMaxSize().background(Tokens.scrim.color()).testTag("costs.finalPrice")) {
        Column(
            Modifier.align(Alignment.BottomCenter).fillMaxWidth()
                .background(Tokens.surfaceContainerLow.color(), RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp))
                .semantics { paneTitle = Copy.FINAL_TITLE }
                .padding(start = 24.dp, end = 24.dp, bottom = 24.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            Box(
                Modifier.align(Alignment.CenterHorizontally).padding(top = 22.dp, bottom = 6.dp).width(32.dp).height(4.dp)
                    .background(Tokens.outline.color(), RoundedCornerShape(2.dp)),
            )
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                BaupilotText(text = Copy.FINAL_TITLE, size = 24.sp, lineHeight = 32.sp, color = Tokens.text)
                BaupilotText(text = Copy.finalQuestion(model.firm, model.tradeName), size = 14.sp, lineHeight = 20.sp, color = Tokens.muted)
            }
            Column(Modifier.padding(top = 8.dp)) {
                BaupilotOutlinedTextField(
                    label = Copy.FINAL_FIELD, value = text, onValueChange = { text = it }, placeholder = "",
                    look = FieldLook.Focused, notch = Tokens.surfaceContainerLow,
                    modifier = Modifier.fillMaxWidth(), fieldModifier = Modifier.testTag("costs.finalPrice.field"),
                )
                model.from?.let { BaupilotText(text = it, size = 12.sp, color = Tokens.muted, modifier = Modifier.padding(start = 16.dp, end = 16.dp, top = 4.dp)) }
            }
            if (delta != null) {
                val more = delta > 0
                Row(
                    Modifier.fillMaxWidth().background((if (more) Tokens.warnBg else Tokens.okBg).color(), RoundedCornerShape(12.dp))
                        .padding(horizontal = 16.dp, vertical = 12.dp).testTag("costs.finalPrice.delta"),
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    val color = if (more) Tokens.warnFg else Tokens.okFg
                    // „weniger“: the same arrow turned down (the prototype draws only „mehr“).
                    Icon(BaupilotIcon.ArrowUpRight, 20.dp, color.color(), modifier = if (more) Modifier else Modifier.rotate(90f))
                    BaupilotText(
                        text = Copy.finalDelta(CostModel.sum(Math.abs(delta)), more), size = 14.sp, color = color,
                        maxLines = 2, overflow = TextOverflow.Ellipsis,
                    )
                }
            }
            // docs/abschlagszahlungen.md: what was paid in installments and the final payment of the entered price.
            val entered = CostModel.parseInput(text)
            if (model.paidInstallments > 0 && entered != null) {
                Column(
                    Modifier.fillMaxWidth().background(Tokens.surfaceContainerHigh.color(), RoundedCornerShape(12.dp))
                        .padding(horizontal = 16.dp, vertical = 12.dp).testTag("costs.finalPrice.payments"),
                    verticalArrangement = Arrangement.spacedBy(4.dp),
                ) {
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                        BaupilotText(text = Copy.alreadyPaid(model.paidInstallments), size = 14.sp, lineHeight = 20.sp, color = Tokens.muted)
                        BaupilotText(text = CostModel.sum(model.paidInstallmentsCents), size = 14.sp, lineHeight = 20.sp, color = Tokens.text)
                    }
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                        BaupilotText(text = Copy.FINAL_PAYMENT, size = 14.sp, lineHeight = 20.sp, weight = 500, color = Tokens.text)
                        BaupilotText(
                            text = CostModel.sum(entered - model.paidInstallmentsCents), size = 14.sp, lineHeight = 20.sp, weight = 500,
                            color = Tokens.text, modifier = Modifier.testTag("costs.finalPrice.rest"),
                        )
                    }
                }
            }
            // „Später eintragen“ sits 8 under the button (AndEndpreis:36, margin-top -8 in a 16 gap).
            Column(Modifier.padding(top = 8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                FilledButton(
                    Copy.FINAL_SAVE, ButtonSize.Compact, FilledContainer.Primary, Modifier.fillMaxWidth().testTag("costs.finalPrice.save"),
                    onClick = onSave?.let { save -> { save(text) } },
                )
                TextButton(Copy.FINAL_LATER, Modifier.fillMaxWidth().testTag("costs.finalPrice.later"), onClick = onLater)
            }
        }
    }
}
