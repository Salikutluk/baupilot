package de.baupilot.screens.costs

import de.baupilot.designsystem.components.rememberFieldChecks
import de.baupilot.screens.FieldRules
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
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
import androidx.compose.ui.draw.clip
import androidx.compose.ui.layout.layout
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.data.CostKind
import de.baupilot.data.CostModel
import de.baupilot.data.FundingRecord
import de.baupilot.data.PaymentRecord
import de.baupilot.data.TradeCost
import de.baupilot.screens.BaupilotDateField
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Icon
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotCard
import de.baupilot.designsystem.components.BaupilotSwitch
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.ExtendedFab
import de.baupilot.designsystem.components.FabIcon
import de.baupilot.designsystem.components.FilterChip
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.SectionHeader
import de.baupilot.designsystem.components.SectionHeaderStyle
import de.baupilot.designsystem.components.SegmentedButtons
import de.baupilot.designsystem.components.StatusChip
import de.baupilot.designsystem.components.StatusChipColors
import de.baupilot.designsystem.components.StatusChipSize
import de.baupilot.designsystem.components.TextButton
import de.baupilot.designsystem.components.TitleStyle
import de.baupilot.screens.projects.Field
import de.baupilot.screens.projects.Frame
import de.baupilot.screens.projects.Note
import de.baupilot.screens.ScreenCopy.Costs as Copy

/** Whole percent of basis points for sums („70 %“, „100 % verplant“). */
fun wholePercent(bp: Long): String = CostModel.percent((bp + 50) / 100 * 100)

/** The paid share of the award in basis points (0 without an award). */
fun TradeCost.paidBp(): Long = awardCents?.takeIf { it > 0 }?.let { paidInstallmentsCents * 10_000 / it } ?: 0

/** „Abschläge“ (AndAbschlaege.dc.html, screen 61): paid so far, the installments, the final price row. */
@Composable
fun PaymentsScreen(
    trade: TradeCost,
    onBack: () -> Unit = {},
    onPayment: ((String) -> Unit)? = null,
    onFinalPrice: (() -> Unit)? = null,
    onAdd: (() -> Unit)? = null,
    /** docs/rechnungen.md: the Geldquellen, to name the groups a split payment came from. */
    sources: List<FundingRecord> = emptyList(),
) {
    val award = trade.awardCents
    val paid = trade.paidInstallmentsCents
    val paidCount = trade.payments.count { it.paid }
    val final = trade.cents.takeIf { trade.kind == CostKind.Paid }
    Box(Modifier.fillMaxSize().background(Tokens.bg.color()).testTag("screen.payments")) {
        Column(Modifier.fillMaxSize()) {
            BaupilotTopAppBar(
                title = trade.name, padding = BarPadding.Nav, navigation = Nav.Back(onClick = onBack),
                subtitle = Copy.paymentsSubtitle(trade.offerFirm, CostModel.sum(award ?: 0)), titleStyle = TitleStyle.LargeTall,
            )
            Column(
                Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())
                    .padding(start = 16.dp, end = 16.dp, top = 8.dp, bottom = 96.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp),
            ) {
                BaupilotCard(container = Tokens.surfaceContainer, modifier = Modifier.fillMaxWidth().testTag("payments.summary")) {
                    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                        Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                            Text14(Copy.PAID_SO_FAR, Tokens.muted, weight = 500)
                            BaupilotText(text = CostModel.sum(paid), size = 32.sp, lineHeight = 40.sp, color = Tokens.text, modifier = Modifier.testTag("payments.paid"))
                            Text14(Copy.paidShare(wholePercent(trade.paidBp()), paidCount, trade.payments.size), Tokens.muted)
                        }
                        val share = (trade.paidBp() / 10_000f).coerceIn(0f, 1f)
                        Box(Modifier.fillMaxWidth().height(8.dp).clip(RoundedCornerShape(4.dp)).background(Tokens.offTrack.color())) {
                            if (share > 0f) Box(Modifier.fillMaxWidth(share).height(8.dp).background(Tokens.primary.color()))
                        }
                        // AZ-A2: with a final price the rest is the final payment (final − paid), else award − paid.
                        Row(Modifier.fillMaxWidth().heightIn(min = 28.dp), horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
                            Text14(Copy.STILL_OPEN, Tokens.text, Modifier.weight(1f))
                            Text14(CostModel.sum(((final ?: award ?: 0) - paid).coerceAtLeast(0)), Tokens.text, Modifier.testTag("payments.open"))
                        }
                    }
                }
                Column {
                    Row(Modifier.fillMaxWidth().height(40.dp), verticalAlignment = Alignment.CenterVertically) {
                        SectionHeader(Copy.PAYMENTS, SectionHeaderStyle.Overview(), Modifier.weight(1f))
                        Text14(Copy.planned(wholePercent(trade.plannedBp)), Tokens.muted, Modifier.testTag("payments.planned"))
                    }
                    trade.payments.forEach { payment -> PaymentRow(payment, award, onPayment, sources) }
                }
                // The final price row sits 8 under the list (AndAbschlaege:57, margin-top -8 in a 16 gap).
                Column(
                    Modifier.layoutUp(8).fillMaxWidth().heightIn(min = 64.dp).testTag("payments.final")
                        .then(if (onFinalPrice != null) Modifier.clickable(onClick = onFinalPrice) else Modifier),
                ) {
                    Box(Modifier.fillMaxWidth().height(1.dp).background(Tokens.divider.color()))
                    Row(
                        Modifier.fillMaxWidth().heightIn(min = 63.dp),
                        horizontalArrangement = Arrangement.spacedBy(16.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                            BaupilotText(text = Copy.FINAL_ROW, size = 16.sp, color = Tokens.text)
                            Text14(final?.let { Copy.finalRowSub(CostModel.sum(it - paid)) } ?: Copy.FINAL_ROW_SUB, Tokens.muted)
                        }
                        if (final == null) {
                            StatusChip(Copy.BADGE_OPEN, StatusChipColors.Info, StatusChipSize.Badge)
                        } else {
                            BaupilotText(text = CostModel.sum(final), size = 16.sp, color = Tokens.text, maxLines = 1)
                        }
                    }
                }
                Note(Copy.PAYMENTS_NOTE, BaupilotIcon.Info)
            }
        }
        ExtendedFab(
            label = Copy.PAYMENT_ADD, icon = FabIcon.Plus, onClick = onAdd,
            modifier = Modifier.align(Alignment.BottomEnd).padding(end = 16.dp, bottom = 24.dp).testTag("payments.add"),
        )
    }
}

/** CSS `margin-top: -[dp]px`: drawn [dp] higher and [dp] shorter in its column. */
internal fun Modifier.layoutUp(dp: Int): Modifier = this.then(
    Modifier.layout { measurable, constraints ->
        val placeable = measurable.measure(constraints)
        val up = dp.dp.roundToPx()
        layout(placeable.width, (placeable.height - up).coerceAtLeast(0)) { placeable.place(0, -up) }
    },
)

/** docs/rechnungen.md, screen 61: „Eigenkapital + Darlehen“ for the groups of a split (in this order), `null` without one. */
@Composable
fun splitGroups(payment: PaymentRecord, sources: List<FundingRecord>): String? {
    val kinds = payment.splits.orEmpty().filter { it.cents > 0 }.mapNotNull { s -> sources.firstOrNull { it.id == s.fundingId } }
    return listOf(
        Copy.GROUP_OWN to kinds.any { it.kind == FundingRecord.OWN },
        Copy.GROUP_LOAN to kinds.any { it.isLoan },
        Copy.GROUP_OTHER to kinds.any { !it.isLoan && it.kind != FundingRecord.OWN },
    ).filter { it.second }.map { it.first }.takeIf { it.isNotEmpty() }?.joinToString(" + ")
}

/** docs/rechnungen.md, screen 62: „Eigenkapital 7.360 € · Sparkasse 7.360 €“ (first word of each source), `null` without a split. */
fun splitSummary(payment: PaymentRecord, sources: List<FundingRecord>): String? = payment.splits.orEmpty().filter { it.cents > 0 }
    .map { s -> (sources.firstOrNull { it.id == s.fundingId }?.title?.substringBefore(' ') ?: s.fundingId) + " " + CostModel.amount(s.cents) }
    .takeIf { it.isNotEmpty() }?.joinToString(" · ")

@Composable
private fun PaymentRow(payment: PaymentRecord, award: Long?, onPayment: ((String) -> Unit)?, sources: List<FundingRecord>) {
    val share = payment.percentBp?.let(CostModel::percent) ?: Copy.FIXED_SHARE
    Row(
        Modifier.fillMaxWidth().heightIn(min = 64.dp).testTag("payments.row.${payment.id}")
            .then(if (onPayment != null) Modifier.clickable { onPayment(payment.id) } else Modifier),
        horizontalArrangement = Arrangement.spacedBy(16.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        val ring = if (payment.paid) Tokens.primary else Tokens.outline
        Box(
            Modifier.size(24.dp).clip(CircleShape).then(if (payment.paid) Modifier.background(Tokens.primary.color()) else Modifier)
                .border(2.dp, ring.color(), CircleShape),
            contentAlignment = Alignment.Center,
        ) {
            if (payment.paid) Icon(BaupilotIcon.CheckW32, 14.dp, Tokens.onPrimary.color())
        }
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            BaupilotText(text = payment.title, size = 16.sp, color = Tokens.text)
            val sub = listOfNotNull(
                Copy.paymentSub(share, payment.paidAt?.let(CostModel::date), payment.dueDate?.let(CostModel::date)),
                splitGroups(payment, sources).takeIf { payment.paid },
                payment.invoiceCents?.let { Copy.invoiceSub(CostModel.amount(it)) },
            ).joinToString(" · ")
            val deviates = payment.invoiceCents?.let { Math.abs(it - payment.cents(award)) > de.baupilot.data.InvoiceModel.TOLERANCE_CENTS } == true
            Row(horizontalArrangement = Arrangement.spacedBy(4.dp), verticalAlignment = Alignment.CenterVertically) {
                Text14(sub, Tokens.muted, Modifier.weight(1f, fill = false))
                if (deviates) Icon(BaupilotIcon.AlertTriangleW22, 16.dp, Tokens.warnFg.color(), modifier = Modifier.testTag("payments.deviates.${payment.id}"))
            }
        }
        BaupilotText(
            text = CostModel.sum(payment.cents(award)), size = 16.sp, maxLines = 1,
            color = if (payment.paid) Tokens.text else Tokens.muted,
        )
    }
}

/** What „Abschlag“ starts with. [value] is „40 %“ or „14.720,00 €“, [paidAt] „28.11.2026“, [dueDate] (FE-4) the same or `""`. */
data class PaymentDraft(
    val title: String,
    val fixed: Boolean,
    val value: String,
    val paid: Boolean,
    val paidAt: String,
    val dueDate: String = "",
) {
    companion object {
        /** A new installment: not paid yet, „Bezahlt am“ prefilled with [today] (AZ-A3). */
        fun new(today: String) = PaymentDraft("", false, "", false, today)

        fun of(payment: PaymentRecord, today: String) = PaymentDraft(
            payment.title,
            payment.percentBp == null && payment.amountCents != null,
            payment.percentBp?.let(CostModel::percent) ?: payment.amountCents?.let(CostModel::exact).orEmpty(),
            payment.paid,
            payment.paidAt?.let(CostModel::date) ?: today,
            payment.dueDate?.let(CostModel::date).orEmpty(),
        )
    }
}

/**
 * „Abschlag“ (AndAbschlag.dc.html, screen 62); with [onDelete] the edit of an existing installment. [otherBp] is the
 * share the trade's other installments already plan, for the over-100 % hint.
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun PaymentScreen(
    initial: PaymentDraft,
    awardCents: Long?,
    firm: String?,
    otherBp: Long = 0,
    onClose: () -> Unit = {},
    onSave: ((PaymentDraft) -> Unit)? = null,
    onDelete: (() -> Unit)? = null,
    /** docs/rechnungen.md (RE-D9): the „Bezahlt aus“ summary of a paid installment of a project with Geldquellen; opens screen 72. */
    paidFrom: String? = null,
    onPaidFrom: (() -> Unit)? = null,
) {
    // AppData reloads after every write and pull (BaupilotRoot), so [initial] can change while the form is open, e.g.
    // the previous save landing late. The fields follow it only while nothing was changed here: a reload never undoes
    // an edit („Entfernen“ on the due date, then the old date back on save).
    var start by remember { mutableStateOf(initial) }
    var title by rememberSaveable(start) { mutableStateOf(start.title) }
    var fixed by rememberSaveable(start) { mutableStateOf(start.fixed) }
    var value by rememberSaveable(start) { mutableStateOf(start.value) }
    var paid by rememberSaveable(start) { mutableStateOf(start.paid) }
    var paidAt by rememberSaveable(start) { mutableStateOf(start.paidAt) }
    var dueDate by rememberSaveable(start) { mutableStateOf(start.dueDate) }
    val current = PaymentDraft(title, fixed, value, paid, paidAt, dueDate)
    LaunchedEffect(initial, current) { if (current == start) start = initial }
    val record = PaymentRecord(
        "", "", title,
        percentBp = if (fixed) null else CostModel.parsePercent(value),
        amountCents = if (fixed) CostModel.parseInput(value) else null,
    )
    // FB-18: what for, the share or amount, and the date once paid (RootActions.savePayment).
    val checks = rememberFieldChecks(3)
    fun errors() = listOf(
        FieldRules.required(title, FieldRules.PAYMENT_TITLE),
        if (fixed) FieldRules.amount(value) else FieldRules.share(value),
        if (paid) FieldRules.date(paidAt) else null,
    )
    Frame("screen.payment") {
        BaupilotTopAppBar(
            title = Copy.PAYMENT_TITLE, padding = BarPadding.Modal, navigation = Nav.Close(onClick = onClose),
            actions = listOf(
                Action.Text(
                    Copy.SAVE, testTag = "payment.save",
                    onClick = onSave?.let { save -> { if (checks.submit(errors())) save(current) } },
                ),
            ),
        )
        Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())) {
            Column(Modifier.padding(start = 16.dp, end = 16.dp, top = 8.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                val errors = errors()
                Field(Copy.PAYMENT_FIELD, title, { title = it }, "payment.title", required = true, error = checks.shown(0, errors[0]), check = checks.field(0))
                // The chips sit 12 under the field (AndAbschlag:29, margin-top -4 in a 16 gap).
                FlowRow(Modifier.layoutUp(4), horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Copy.PAYMENT_CHIPS.forEachIndexed { index, chip ->
                        FilterChip(chip, selected = title == chip, onClick = { title = chip }, modifier = Modifier.testTag("payment.chip.$index"))
                    }
                }
                SegmentedButtons(
                    items = listOf(Copy.MODE_PERCENT, Copy.MODE_FIXED), selectedIndex = if (fixed) 1 else 0, selectedPrefix = "",
                    identifiers = listOf("payment.mode.percent", "payment.mode.fixed"), onSelect = { fixed = it == 1 },
                    selectedIcon = BaupilotIcon.CheckW24,
                )
                Column {
                    Field(
                        if (fixed) Copy.FIELD_AMOUNT else Copy.FIELD_SHARE, value, { value = it }, "payment.value",
                        required = true, error = checks.shown(1, errors[1]), check = checks.field(1),
                    )
                    if (awardCents != null) {
                        val converted = if (fixed) record.amountCents?.let { wholePercent(record.shareBp(awardCents)) } else record.percentBp?.let { CostModel.sum(record.cents(awardCents)) }
                        converted?.let {
                            BaupilotText(
                                text = Copy.shareOf(it, CostModel.sum(awardCents), firm), size = 12.sp, color = Tokens.muted,
                                modifier = Modifier.padding(start = 16.dp, end = 16.dp, top = 4.dp).testTag("payment.converted"),
                            )
                        }
                        val total = otherBp + record.shareBp(awardCents)
                        if (total > 10_000) {
                            Note(Copy.overPlanned(wholePercent(total)), BaupilotIcon.Info, warn = true, modifier = Modifier.padding(top = 12.dp).testTag("payment.over"))
                        }
                    }
                }
                // FE-4: optional, the day picker with „Entfernen“; „Bezahlt“ leaves it as it is.
                BaupilotDateField(Copy.DUE_AT, dueDate, { dueDate = it }, "payment.dueDate", Modifier.fillMaxWidth().padding(top = 8.dp), optional = true)
            }
            Column(Modifier.padding(top = 8.dp)) {
                Row(
                    Modifier.fillMaxWidth().heightIn(min = 72.dp).padding(horizontal = 16.dp, vertical = 8.dp),
                    horizontalArrangement = Arrangement.spacedBy(16.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                        BaupilotText(text = Copy.PAID_SWITCH, size = 16.sp, color = Tokens.text)
                        BaupilotText(text = Copy.PAID_SWITCH_SUB, size = 14.sp, lineHeight = 18.9.sp, color = Tokens.muted)
                    }
                    BaupilotSwitch(checked = paid, contentDescription = Copy.PAID_SWITCH, onCheckedChange = { paid = it }, modifier = Modifier.testTag("payment.paid"))
                }
                if (paid) {
                    Box(Modifier.padding(horizontal = 16.dp)) {
                        BaupilotDateField(
                            Copy.PAID_AT, paidAt, { paidAt = it }, "payment.paidAt", Modifier.fillMaxWidth().padding(top = 8.dp),
                            required = true, error = checks.shown(2, errors()[2]), fieldModifier = checks.field(2),
                        )
                    }
                }
                if (paid && paidFrom != null) {
                    Row(
                        Modifier.fillMaxWidth().heightIn(min = 72.dp).testTag("payment.paidFrom")
                            .then(if (onPaidFrom != null) Modifier.clickable(onClick = onPaidFrom) else Modifier)
                            .padding(horizontal = 16.dp, vertical = 8.dp),
                        horizontalArrangement = Arrangement.spacedBy(16.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                            BaupilotText(text = Copy.PAID_FROM, size = 16.sp, color = Tokens.text)
                            Text14(paidFrom, Tokens.muted)
                        }
                        Icon(BaupilotIcon.ChevronRight, 24.dp, Tokens.muted.color())
                    }
                }
            }
            // AndAbschlag:70: the note sits 16 under the „Bezahlt aus“ row, else 24 under the section.
            Note(Copy.PAYMENT_NOTE, BaupilotIcon.Info, modifier = Modifier.padding(start = 16.dp, end = 16.dp, top = if (paid && paidFrom != null) 16.dp else 24.dp))
            if (onDelete != null) {
                TextButton(Copy.DELETE, Modifier.padding(start = 4.dp, top = 8.dp).testTag("payment.delete"), color = Tokens.error, onClick = onDelete)
            }
        }
    }
}
