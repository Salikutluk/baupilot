package de.baupilot.screens.costs

import androidx.compose.foundation.background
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
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.data.CostModel
import de.baupilot.data.FundingRecord
import de.baupilot.data.FundingSummary
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Icon
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotCard
import de.baupilot.designsystem.components.BaupilotOutlinedTextField
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.ExtendedFab
import de.baupilot.designsystem.components.FabIcon
import de.baupilot.designsystem.components.FilterChip
import de.baupilot.designsystem.components.rememberFieldChecks
import de.baupilot.screens.FieldRules
import de.baupilot.designsystem.components.InfoCallout
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.SectionHeader
import de.baupilot.designsystem.components.SectionHeaderStyle
import de.baupilot.designsystem.components.SegmentedButtons
import de.baupilot.designsystem.components.TextButton
import de.baupilot.designsystem.components.TitleStyle
import de.baupilot.screens.projects.Field
import de.baupilot.screens.projects.Frame
import de.baupilot.screens.projects.Note
import de.baupilot.screens.ScreenCopy.Costs as Copy

/** The icon of a Geldquelle's kind (AndBudget.dc.html `icons`). */
fun fundingIcon(kind: String): BaupilotIcon = when (kind) {
    FundingRecord.OWN -> BaupilotIcon.Euro
    FundingRecord.LOAN -> BaupilotIcon.Building
    FundingRecord.KFW -> BaupilotIcon.Home
    FundingRecord.GRANT -> BaupilotIcon.Contract
    FundingRecord.PRIVATE -> BaupilotIcon.UserProfile
    else -> BaupilotIcon.Receipt
}

/** „Finanzierung“ (AndBudget.dc.html, screen 56): the committed sum, its figures and the Geldquellen. */
@Composable
fun FundingScreen(
    sources: List<FundingRecord>,
    funding: FundingSummary,
    subtitle: String,
    onBack: () -> Unit = {},
    onSource: ((String) -> Unit)? = null,
    onAdd: (() -> Unit)? = null,
) {
    Box(Modifier.fillMaxSize().background(Tokens.bg.color()).testTag("screen.funding")) {
        Column(Modifier.fillMaxSize()) {
            BaupilotTopAppBar(
                title = Copy.FUNDING_TITLE, padding = BarPadding.Nav, navigation = Nav.Back(onClick = onBack),
                subtitle = subtitle, titleStyle = TitleStyle.LargeTall,
            )
            Column(
                Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())
                    .padding(start = 16.dp, end = 16.dp, top = 8.dp, bottom = 96.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp),
            ) {
                BaupilotCard(container = Tokens.surfaceContainer, modifier = Modifier.fillMaxWidth().testTag("funding.summary")) {
                    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                        Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
                            Text14(Copy.COMMITTED, Tokens.muted, weight = 500)
                            BaupilotText(text = CostModel.sum(funding.committedCents), size = 32.sp, lineHeight = 40.sp, color = Tokens.text, modifier = Modifier.testTag("funding.committed"))
                            Text14(Copy.groups(funding.ownCents, funding.loanCents, funding.otherCents), Tokens.muted)
                        }
                        Column {
                            listOfNotNull(
                                Triple(Copy.PLANNED, CostModel.sum(funding.plannedCents), "planned"),
                                Triple(Copy.NOT_DRAWN, CostModel.sum(funding.notDrawnCents), "notDrawn"),
                                Triple(Copy.OWN_LEFT, CostModel.sum(funding.ownLeftCents), "ownLeft"),
                                // docs/rechnungen.md: once a split payment used own money instead of a loan with a rate.
                                funding.savedInterestCents?.takeIf { it > 0 }?.let { Triple(Copy.SAVED_INTEREST, Copy.perYear(CostModel.sum(it)), "savedInterest") },
                            ).forEach { (label, value, tag) ->
                                Row(Modifier.fillMaxWidth().heightIn(min = 28.dp), horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
                                    Text14(label, Tokens.text, Modifier.weight(1f))
                                    Text14(value, Tokens.text, Modifier.testTag("funding.$tag"))
                                }
                            }
                        }
                    }
                }
                if (funding.loanNext) {
                    InfoCallout(Copy.LOAN_NEXT, Modifier.testTag("funding.loanNext"), BaupilotIcon.Info, Tokens.warnBg, Tokens.warnFg)
                }
                Column {
                    SectionHeader(Copy.SOURCES, SectionHeaderStyle.Overview(), Modifier.height(40.dp))
                    funding.shown(sources).forEach { source -> SourceRow(source, onSource) }
                }
                Note(Copy.FUNDING_HINT, BaupilotIcon.Info)
                Text14(Copy.BUDGET_NOTE, Tokens.muted, Modifier.padding(horizontal = 16.dp))
            }
        }
        ExtendedFab(
            label = Copy.SOURCE_ADD, icon = FabIcon.Plus, onClick = onAdd,
            modifier = Modifier.align(Alignment.BottomEnd).padding(end = 16.dp, bottom = 24.dp).testTag("funding.add"),
        )
    }
}

@Composable
private fun SourceRow(source: FundingRecord, onSource: ((String) -> Unit)?) {
    Row(
        Modifier.fillMaxWidth().heightIn(min = 64.dp).testTag("funding.row.${source.id}")
            .then(if (onSource != null) Modifier.clickable { onSource(source.id) } else Modifier),
        horizontalArrangement = Arrangement.spacedBy(16.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Icon(fundingIcon(source.kind), 24.dp, Tokens.primary.color())
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            BaupilotText(text = source.title, size = 16.sp, color = Tokens.text)
            Text14(Copy.sourceSub(source), Tokens.muted)
        }
        BaupilotText(
            text = CostModel.sum(source.amountCents), size = 16.sp, maxLines = 1,
            color = if (source.committed) Tokens.text else Tokens.muted,
        )
    }
}

/** What „Geldquelle“ starts with; the texts are the field texts („380.000 €“, „3,45 %“, „15.02.2027“). */
data class FundingDraft(
    val kind: String,
    val title: String,
    val amount: String,
    val committed: Boolean,
    val drawn: String,
    val interest: String,
    val freeUntil: String,
) {
    val isLoan: Boolean get() = kind == FundingRecord.LOAN || kind == FundingRecord.KFW

    companion object {
        /** A new Geldquelle: most often a further loan (FI spec), committed. */
        val NEW = FundingDraft(FundingRecord.LOAN, "", "", true, "", "", "")

        /** The prototype's sample (snapshots only). */
        val SAMPLE = Copy.SOURCE_SAMPLE.let { FundingDraft(FundingRecord.LOAN, it[0], it[1], true, it[2], it[3], it[4]) }

        fun of(source: FundingRecord) = FundingDraft(
            source.kind, source.title, CostModel.sum(source.amountCents), source.committed,
            source.drawnCents?.let(CostModel::sum).orEmpty(), source.interestBp?.let(CostModel::percent).orEmpty(),
            source.freeUntil?.let(CostModel::date).orEmpty(),
        )
    }
}

/** „Geldquelle“ (AndGeldquelle.dc.html, screen 64); with [onDelete] the edit of an existing source. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun FundingSourceScreen(
    initial: FundingDraft,
    onClose: () -> Unit = {},
    onSave: ((FundingDraft) -> Unit)? = null,
    onDelete: (() -> Unit)? = null,
) {
    // AppData reloads after every write and pull (BaupilotRoot), so the initial values can change while the form is
    // open, e.g. the previous save landing late. The fields follow them only while nothing was changed here.
    var start by remember { mutableStateOf(initial) }
    var kind by remember(start) { mutableStateOf(start.kind) }
    var title by remember(start) { mutableStateOf(start.title) }
    var amount by remember(start) { mutableStateOf(start.amount) }
    var committed by remember(start) { mutableStateOf(start.committed) }
    var drawn by remember(start) { mutableStateOf(start.drawn) }
    var interest by remember(start) { mutableStateOf(start.interest) }
    var freeUntil by remember(start) { mutableStateOf(start.freeUntil) }
    val draft = FundingDraft(kind, title, amount, committed, drawn, interest, freeUntil)
    LaunchedEffect(initial, draft) { if (draft == start) start = initial }
    // docs/ux-review-feedback.md FB-18: „Bezeichnung“ and „Betrag“ are required; „Abgerufen“ (loans) must be an amount.
    val checks = rememberFieldChecks(3)
    fun errors() = listOf(
        FieldRules.required(title, FieldRules.SOURCE_TITLE),
        FieldRules.amount(amount),
        if (draft.isLoan) FieldRules.amount(drawn, optional = true) else null,
    )
    Frame("screen.fundingSource") {
        BaupilotTopAppBar(
            title = Copy.SOURCE_TITLE, padding = BarPadding.Modal, navigation = Nav.Close(onClick = onClose),
            actions = listOf(Action.Text(Copy.SAVE, testTag = "funding.save", onClick = onSave?.let { save -> { if (checks.submit(errors())) save(draft) } })),
        )
        Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())) {
            Column(Modifier.padding(start = 16.dp, end = 16.dp, top = 8.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Copy.KIND_LABELS.forEach { (key, label) ->
                        FilterChip(label, selected = kind == key, onClick = { kind = key }, modifier = Modifier.testTag("funding.kind.$key"))
                    }
                }
                val errors = errors()
                Field(Copy.FIELD_SOURCE, title, { title = it }, "funding.title", required = true, error = checks.shown(0, errors[0]), check = checks.field(0))
                // The suggestions sit 12 under the field (AndGeldquelle:30, margin-top -4 in a 16 gap).
                FlowRow(Modifier.layoutUp(4), horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Copy.SUGGESTIONS[kind].orEmpty().forEachIndexed { index, chip ->
                        FilterChip(chip, selected = title == chip, onClick = { title = chip }, modifier = Modifier.testTag("funding.chip.$index"))
                    }
                }
                Field(Copy.FIELD_AMOUNT, amount, { amount = it }, "funding.amount", required = true, error = checks.shown(1, errors[1]), check = checks.field(1))
                SegmentedButtons(
                    items = listOf(Copy.COMMITTED, Copy.PLANNED), selectedIndex = if (committed) 0 else 1, selectedPrefix = "",
                    identifiers = listOf("funding.committed", "funding.planned"), onSelect = { committed = it == 0 },
                    selectedIcon = BaupilotIcon.CheckW24,
                )
                if (draft.isLoan) {
                    Row(horizontalArrangement = Arrangement.spacedBy(16.dp)) {
                        listOf(Triple(Copy.FIELD_DRAWN, drawn, "drawn"), Triple(Copy.FIELD_INTEREST, interest, "interest")).forEach { (label, value, tag) ->
                            BaupilotOutlinedTextField(
                                label = label, value = value, placeholder = "",
                                onValueChange = { if (tag == "drawn") drawn = it else interest = it },
                                modifier = Modifier.weight(1f).padding(top = 8.dp),
                                fieldModifier = Modifier.testTag("funding.$tag").then(if (tag == "drawn") checks.field(2) else Modifier),
                                error = if (tag == "drawn") checks.shown(2, errors[2]) else null,
                            )
                        }
                    }
                    Field(Copy.FIELD_FREE_UNTIL, freeUntil, { freeUntil = it }, "funding.freeUntil")
                }
            }
            Note(Copy.SOURCE_NOTE, BaupilotIcon.Info, modifier = Modifier.padding(start = 16.dp, end = 16.dp, top = 24.dp))
            if (onDelete != null) {
                TextButton(Copy.DELETE, Modifier.padding(start = 4.dp, top = 8.dp).testTag("funding.delete"), color = Tokens.error, onClick = onDelete)
            }
        }
    }
}
