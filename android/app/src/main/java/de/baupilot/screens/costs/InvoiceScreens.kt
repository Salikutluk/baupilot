package de.baupilot.screens.costs

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.data.CostModel
import de.baupilot.data.DocumentSuggestion
import de.baupilot.data.InvoiceModel
import de.baupilot.data.InvoiceTarget
import de.baupilot.data.SplitSource
import de.baupilot.data.TradeCost
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Icon
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotOutlinedTextField
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.ButtonSize
import de.baupilot.designsystem.components.FilledButton
import de.baupilot.designsystem.components.FilledContainer
import de.baupilot.designsystem.components.FilterChip
import de.baupilot.designsystem.components.InfoCallout
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.SectionHeader
import de.baupilot.designsystem.components.SectionHeaderStyle
import de.baupilot.designsystem.components.TextButton
import de.baupilot.screens.projects.Field
import de.baupilot.screens.projects.Frame
import de.baupilot.screens.projects.Note
import de.baupilot.screens.ScreenCopy.Costs as Copy

/** What „Rechnung prüfen“ shows: the invoice [documentId] of [trade]; [read] what this session read from its PDF (RE-D10). */
data class InvoiceScreenModel(
    val documentId: String,
    val title: String,
    val subtitle: String,
    val trade: TradeCost?,
    val amountCents: Long?,
    val read: DocumentSuggestion?,
    val final: Boolean,
)

/** The chip text of a target: „Nach Abnahme · 11.040 €“, „Schlussrechnung“, „Neuer Abschlag“. */
@Composable
fun TradeCost?.targetLabel(target: InvoiceTarget): String = when (target) {
    is InvoiceTarget.Payment -> this?.payments?.firstOrNull { it.id == target.id }
        ?.let { Copy.paymentChip(it.title, CostModel.sum(it.cents(awardCents))) }.orEmpty()
    InvoiceTarget.Final -> Copy.FINAL_INVOICE
    InvoiceTarget.New -> Copy.NEW_PAYMENT
}

/** „Rechnung prüfen“ (AndRechnungPruefen.dc.html, screen 71). Both buttons get the chosen target and the amount. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun InvoiceCheckScreen(
    model: InvoiceScreenModel,
    onClose: () -> Unit = {},
    onPaid: ((InvoiceTarget, Long) -> Unit)? = null,
    onSave: ((InvoiceTarget, Long) -> Unit)? = null,
) {
    var amount by remember(model) { mutableStateOf(model.amountCents?.let(CostModel::amount).orEmpty()) }
    val cents = CostModel.parseInput(amount)
    var target by remember(model) {
        mutableStateOf(InvoiceModel.preselect(model.trade, model.documentId, model.amountCents, model.final || model.read?.final == true))
    }
    val targets = InvoiceModel.targets(model.trade, model.documentId)
    val checks = InvoiceModel.checks(model.trade, model.documentId, target, cents, model.read?.firm)
    val readCents = model.read?.amount?.movePointRight(2)?.toLong()
    Frame("screen.invoice") {
        BaupilotTopAppBar(title = Copy.INVOICE_TITLE, padding = BarPadding.Modal, navigation = Nav.Close(onClick = onClose))
        Box(Modifier.weight(1f).fillMaxWidth()) {
            Column(
                Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(start = 16.dp, end = 16.dp, bottom = 136.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp),
            ) {
                Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    BaupilotText(text = model.title, size = 16.sp, weight = 500, color = Tokens.text)
                    Text14(model.subtitle, Tokens.muted)
                }
                Column {
                    Field(Copy.INVOICE_AMOUNT, amount, { amount = it }, "invoice.amount")
                    if (readCents != null && readCents == cents) {
                        BaupilotText(
                            text = Copy.READ_NOTE, size = 12.sp, color = Tokens.muted,
                            modifier = Modifier.padding(start = 16.dp, end = 16.dp, top = 4.dp).testTag("invoice.read"),
                        )
                    }
                }
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text14(Copy.BELONGS_TO, Tokens.primary, weight = 500)
                    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        targets.forEachIndexed { index, t ->
                            FilterChip(
                                model.trade.targetLabel(t), selected = t == target, onClick = { target = t },
                                unselectedTextColor = Tokens.text, modifier = Modifier.testTag("invoice.chip.$index"),
                            )
                        }
                    }
                }
                Column(
                    Modifier.fillMaxWidth().background(Tokens.surfaceContainer.color(), RoundedCornerShape(12.dp)).padding(16.dp)
                        .testTag("invoice.checks"),
                    verticalArrangement = Arrangement.spacedBy(12.dp),
                ) {
                    Text14(Copy.CHECK, Tokens.text, weight = 500)
                    checks.forEach { row ->
                        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                            Icon(if (row.ok) BaupilotIcon.CheckCircleW24 else BaupilotIcon.AlertTriangleW22, 20.dp, (if (row.ok) Tokens.okFg else Tokens.warnFg).color())
                            BaupilotText(text = row.text, size = 14.sp, lineHeight = 20.sp, color = Tokens.text, modifier = Modifier.weight(1f))
                        }
                    }
                }
                // RE-A: the hint asks about a Nachtrag, so it needs an award to deviate from.
                if (model.trade?.awardCents != null && checks.any { !it.ok }) {
                    Note(Copy.ADDENDUM, BaupilotIcon.Info, warn = true, modifier = Modifier.testTag("invoice.hint"))
                }
            }
            BottomButtons(
                Copy.MARK_PAID, "invoice.paid", onPaid?.let { pay -> cents?.let { c -> { pay(target, c) } } },
                Copy.SAVE_ONLY, "invoice.save", onSave?.let { save -> cents?.let { c -> { save(target, c) } } },
            )
        }
    }
}

/** The prototypes' bottom bar (AndRechnungPruefen:58): padding 8 16 24, a filled and a text button, both 48 high. */
@Composable
private fun androidx.compose.foundation.layout.BoxScope.BottomButtons(
    primary: String,
    primaryTag: String,
    onPrimary: (() -> Unit)?,
    secondary: String,
    secondaryTag: String,
    onSecondary: (() -> Unit)?,
    extra: (@Composable ColumnScope.() -> Unit)? = null,
) {
    Column(
        Modifier.align(Alignment.BottomCenter).fillMaxWidth().background(Tokens.bg.color())
            .padding(start = 16.dp, end = 16.dp, top = 8.dp, bottom = 24.dp),
    ) {
        FilledButton(primary, ButtonSize.Compact, FilledContainer.Primary, Modifier.fillMaxWidth().testTag(primaryTag), onClick = onPrimary)
        TextButton(secondary, Modifier.fillMaxWidth().testTag(secondaryTag), onClick = onSecondary)
        extra?.invoke(this)
    }
}

/** What „Bezahlt aus“ starts with. [paidAt] „26.12.2026“; [initial] cents per funding id; [paid]: already paid (offers „Als offen markieren“). */
data class PayModel(
    val subtitle: String,
    val amountCents: Long,
    val rows: List<SplitSource>,
    val initial: Map<String, Long>,
    val paidAt: String,
    val paid: Boolean,
)

/** „Bezahlt aus“ (AndBezahltAus.dc.html, screen 72). [onSave] gets the date text and the cents per Geldquelle. */
@Composable
fun PaidFromScreen(
    model: PayModel,
    onClose: () -> Unit = {},
    onSave: ((String, Map<String, Long>) -> Unit)? = null,
    onOpen: (() -> Unit)? = null,
) {
    var paidAt by remember(model) { mutableStateOf(model.paidAt) }
    val values = remember(model) {
        mutableStateMapOf<String, String>().apply { model.rows.forEach { put(it.source.id, CostModel.amount(model.initial[it.source.id] ?: 0)) } }
    }
    val parsed = model.rows.associate { row -> row.source.id to values[row.source.id].orEmpty().let { if (it.isBlank()) 0L else CostModel.parseNonNegative(it) } }
    val valid = parsed.values.all { it != null }
    val cents = parsed.mapValues { it.value ?: 0L }
    val total = cents.values.sum()
    val matches = model.rows.isEmpty() || (valid && total == model.amountCents)
    Frame("screen.paidFrom") {
        BaupilotTopAppBar(title = Copy.PAY_TITLE, padding = BarPadding.Modal, navigation = Nav.Close(onClick = onClose))
        Box(Modifier.weight(1f).fillMaxWidth()) {
            Column(
                Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(start = 16.dp, end = 16.dp, bottom = if (model.paid) 184.dp else 136.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp),
            ) {
                Text14(model.subtitle, Tokens.muted)
                Field(Copy.PAID_AT, paidAt, { paidAt = it }, "pay.paidAt")
                if (model.rows.isEmpty()) {
                    Note(Copy.NO_SOURCES, BaupilotIcon.Info, modifier = Modifier.testTag("pay.noSources"))
                } else {
                    Column {
                        SectionHeader(Copy.SOURCES_TITLE, SectionHeaderStyle.Overview(), Modifier.height(40.dp))
                        model.rows.forEach { row ->
                            val id = row.source.id
                            Row(
                                Modifier.fillMaxWidth().heightIn(min = 72.dp).testTag("pay.row.$id"),
                                horizontalArrangement = Arrangement.spacedBy(16.dp),
                                verticalAlignment = Alignment.CenterVertically,
                            ) {
                                Icon(fundingIcon(row.source.kind), 24.dp, Tokens.primary.color())
                                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                                    BaupilotText(text = row.source.title, size = 16.sp, color = Tokens.text)
                                    val left = CostModel.sum(row.leftCents)
                                    Text14(if (row.source.isLoan) Copy.leftLoan(left) else Copy.leftOwn(left), Tokens.muted)
                                }
                                BaupilotOutlinedTextField(
                                    label = row.source.title, value = values[id].orEmpty(), onValueChange = { values[id] = it }, placeholder = "",
                                    textColor = if (cents[id] == 0L) Tokens.muted else Tokens.text,
                                    minHeight = 48.dp, horizontalPadding = 12.dp, textAlign = TextAlign.End, floatingLabel = false,
                                    modifier = Modifier.width(104.dp), fieldModifier = Modifier.testTag("pay.value.$id"),
                                )
                            }
                        }
                        Column(Modifier.fillMaxWidth()) {
                            Box(Modifier.fillMaxWidth().height(1.dp).background(Tokens.divider.color()))
                            Row(
                                Modifier.fillMaxWidth().heightIn(min = 47.dp), horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically,
                            ) {
                                Text14(Copy.DISTRIBUTED, Tokens.muted)
                                val diff = model.amountCents - total
                                Text14(
                                    when {
                                        matches -> Copy.distributed(CostModel.amount(total), CostModel.amount(model.amountCents))
                                        !valid || diff > 0 -> Copy.toDistribute(CostModel.amount(Math.abs(diff)))
                                        else -> Copy.overDistributed(CostModel.amount(-diff))
                                    },
                                    if (matches) Tokens.text else Tokens.error, Modifier.testTag("pay.distributed"), weight = 500,
                                )
                            }
                        }
                    }
                    if (valid) {
                        InvoiceModel.saving(model.rows, cents)?.let { saving ->
                            InfoCallout(
                                Copy.saving(CostModel.amount(saving.ownCents), CostModel.sum(saving.cents), saving.loan.title, CostModel.percent(saving.loan.interestBp ?: 0)),
                                Modifier.testTag("pay.saving"), BaupilotIcon.CheckCircleW24, Tokens.okBg, Tokens.okFg, contentPadding = androidx.compose.foundation.layout.PaddingValues(16.dp),
                            )
                        }
                    }
                }
            }
            BottomButtons(
                Copy.SAVE_PAID, "pay.save", onSave?.takeIf { matches }?.let { save -> { save(paidAt, cents.filterValues { it > 0 }) } },
                Copy.CANCEL, "pay.cancel", onClose,
                extra = if (model.paid) ({ TextButton(Copy.MARK_OPEN, Modifier.fillMaxWidth().testTag("pay.open"), onClick = onOpen) }) else null,
            )
        }
    }
}
