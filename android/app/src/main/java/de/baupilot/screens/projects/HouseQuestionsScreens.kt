package de.baupilot.screens.projects

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.wrapContentHeight
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.ProgressBarRangeInfo
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.progressBarRangeInfo
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.app.HouseAnswers
import de.baupilot.app.HousePlan
import de.baupilot.app.HouseQuestions
import de.baupilot.app.PlanChoice
import de.baupilot.screens.ChoiceDialog
import de.baupilot.screens.MonthYearDialog
import de.baupilot.screens.PickerField
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.BottomActionBar
import de.baupilot.designsystem.components.ButtonSize
import de.baupilot.designsystem.components.FilledButton
import de.baupilot.designsystem.components.FilledContainer
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.TitleStyle
import de.baupilot.designsystem.components.dashedBorder
import de.baupilot.screens.ScreenCopy.HouseQuestions as Copy
import de.baupilot.designsystem.components.AddRow
import de.baupilot.designsystem.components.StatusChip
import de.baupilot.designsystem.components.StatusKind

/**
 * docs/haus-fragen.md „Fragen zum Bauvorhaben“ (AndHausFragen.dc.html, screen 65): question [step] with its options
 * (questions 1–4) or the Ja/Vielleicht/Nein rows (question 5). [onAnswer] picks an option of 1–4, [onExtra] a row's
 * segment; a null [onNext] (no answer yet, or no live actions) leaves „Weiter“ without action, drawn at 40 % without an
 * answer (UX-32). The bar has no title; question 1 leaves through „Später“, later ones go back with the arrow (UX-34);
 * „Frage n von N“ counts only asked questions (UX-31).
 */
@Composable
fun HouseQuestionsScreen(
    step: Int,
    answers: HouseAnswers,
    onBack: (() -> Unit)? = null,
    onSkip: (() -> Unit)? = null,
    onAnswer: ((Int) -> Unit)? = null,
    onExtra: ((row: Int, value: Int) -> Unit)? = null,
    onNext: (() -> Unit)? = null,
    progressTrades: List<Pair<String, String>> = emptyList(),
    onProgress: ((String?) -> Unit)? = null,
    /** FE-1/FE-2: the value of the month field of question 6 or 7 („März 2027“, `""` none) and its change. */
    month: String = "",
    onMonth: ((String) -> Unit)? = null,
    /** docs/ux-review-4.md UX4-A: a Fertighaus, the question „Wie weit baut Ihr Hausanbieter aus?“ comes first. */
    prefab: Boolean = false,
) {
    val question = if (step == HouseQuestions.PREFAB_STEP) {
        Copy.PREFAB
    } else {
        Copy.QUESTIONS.getOrNull(step - 1) ?: Copy.Question(Copy.PROGRESS_TITLE, "", emptyList())
    }
    val total = HouseQuestions.asked(answers, prefab)
    val position = HouseQuestions.position(step, answers, prefab)
    Frame("screen.house.questions") {
        BaupilotTopAppBar(
            title = "", padding = BarPadding.Nav,
            navigation = if (position == 1) Nav.Text(Copy.LATER, onBack) else Nav.Back(onClick = onBack),
            actions = listOf(Action.Text(Copy.SKIP, height = 48, onClick = onSkip, testTag = "house.skip")),
        )
        Body(Modifier.weight(1f)) {
            val progress = Copy.progress(position, total)
            Column(
                Modifier.fillMaxWidth().semantics {
                    contentDescription = progress
                    progressBarRangeInfo = ProgressBarRangeInfo(position.toFloat(), 0f..total.toFloat())
                },
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                BaupilotText(text = progress, size = 12.sp, weight = 500, color = Tokens.muted)
                Box(Modifier.fillMaxWidth().height(4.dp).background(Tokens.offTrack.color(), RoundedCornerShape(2.dp))) {
                    Box(Modifier.fillMaxWidth(position.toFloat() / total).height(4.dp).background(Tokens.primary.color(), RoundedCornerShape(2.dp)))
                }
            }
            Column(Modifier.padding(top = 8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                BaupilotText(text = question.title, size = 24.sp, lineHeight = 32.sp, color = Tokens.text)
                if (question.sub.isNotEmpty()) BaupilotText(text = question.sub, size = 14.sp, lineHeight = 20.sp, color = Tokens.muted)
            }
            if (step == HouseQuestions.START_STEP || step == HouseQuestions.MOVE_IN_STEP) {
                // FE-1/FE-2: the month field of „Bauvorhaben anlegen“ (UX-5 picker, „Entfernen“ empties it).
                val label = if (step == HouseQuestions.START_STEP) Copy.START else Copy.MOVE_IN
                PickerField(
                    label, month, "house.month", Modifier.fillMaxWidth().padding(top = 8.dp),
                    placeholder = Copy.PICK_MONTH, placeholderColor = Tokens.muted,
                ) { close ->
                    if (onMonth == null) {
                        close()
                    } else {
                        val now = java.time.YearMonth.now()
                        MonthYearDialog(
                            title = label, months = de.baupilot.screens.ScreenCopy.Projekte.MONTHS,
                            initial = de.baupilot.app.HouseQuestions.monthIndex(month), fallback = now.year * 12 + now.monthValue - 1,
                            optional = true, onValue = onMonth, onClose = close,
                        )
                    }
                }
            } else if (step == HouseQuestions.PROGRESS_STEP) {
                // OB-36: „Wir haben noch nicht begonnen“ or the trade that runs now, in plan order.
                Column(Modifier.fillMaxWidth().selectableGroup(), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    Option(Copy.NOT_BEGUN, "", answers.progress == null, "house.progress.none", onProgress?.let { { it(null) } })
                    BaupilotText(text = Copy.RUNNING_NOW, size = 14.sp, weight = 500, color = Tokens.muted, modifier = Modifier.padding(top = 4.dp))
                    Column(Modifier.fillMaxWidth()) {
                        progressTrades.forEachIndexed { index, (key, name) ->
                            ProgressRow(name, answers.progress == key, "house.progress.$index", onProgress?.let { { it(key) } })
                        }
                    }
                }
            } else if (question.options.isNotEmpty()) {
                Column(Modifier.selectableGroup(), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    question.options.forEachIndexed { index, (label, sub) ->
                        Option(label, sub, index == answers.of(step), "house.option.$index", onAnswer?.let { { it(index) } })
                    }
                }
            } else {
                Column(Modifier.fillMaxWidth()) {
                    HouseQuestions.EXTRAS.forEachIndexed { row, name ->
                        ExtraRow(name, Copy.EXTRA_SUBS[row], answers.extras.getOrElse(row) { 2 }, row, onExtra?.let { { value -> it(row, value) } })
                    }
                }
            }
        }
        val unanswered = question.options.isNotEmpty() && answers.of(step) < 0
        BottomActionBar {
            FilledButton(
                if (step != HouseQuestions.PROGRESS_STEP) Copy.NEXT else Copy.SHOW_PLAN, ButtonSize.Regular, FilledContainer.Primary,
                Modifier.weight(1f).alpha(if (unanswered) DISABLED_ALPHA else 1f).testTag("house.next"),
                onClick = onNext.takeUnless { unanswered },
            )
        }
    }
}

/** UX-32: „Weiter“ without an answer. */
private const val DISABLED_ALPHA = 0.4f

/** UX-33: „Zeitplan übernehmen“ idle, writing, or failed with a retry. */
enum class ApplyState { Idle, Working, Failed }

@Composable
private fun Option(label: String, sub: String, on: Boolean, tag: String, onClick: (() -> Unit)?) {
    val shape = RoundedCornerShape(12.dp)
    // border-box: the 72 include the border, the padding sits inside it.
    val line = if (on) 2.dp else 1.dp
    Row(
        Modifier.fillMaxWidth().heightIn(min = 72.dp).clip(shape)
            .then(if (on) Modifier.background(Tokens.secondaryContainer.color()) else Modifier)
            .border(line, (if (on) Tokens.primary else Tokens.outline).color(), shape) // FA-8: unselected cards `outline`
            .then(if (onClick != null) Modifier.selectable(selected = on, role = Role.RadioButton, onClick = onClick) else Modifier)
            .testTag(tag)
            .padding(horizontal = 16.dp + line, vertical = 12.dp + line),
        horizontalArrangement = Arrangement.spacedBy(16.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Radio(on)
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            BaupilotText(text = label, size = 16.sp, weight = 500, color = Tokens.text)
            if (sub.isNotEmpty()) BaupilotText(text = sub, size = 14.sp, color = Tokens.muted)
        }
    }
}

@Composable
private fun Radio(on: Boolean) {
    Box(
        Modifier.size(20.dp).border(2.dp, (if (on) Tokens.primary else Tokens.outline).color(), CircleShape),
        contentAlignment = Alignment.Center,
    ) {
        if (on) Box(Modifier.size(10.dp).background(Tokens.primary.color(), CircleShape))
    }
}

/** OB-36: one trade of question 6 (radio and name, 48 high, a 1 `divider` above). */
@Composable
private fun ProgressRow(name: String, on: Boolean, tag: String, onClick: (() -> Unit)?) {
    Column(Modifier.fillMaxWidth()) {
        Box(Modifier.fillMaxWidth().height(1.dp).background(Tokens.divider.color()))
        Row(
            Modifier.fillMaxWidth().heightIn(min = 48.dp)
                .then(if (onClick != null) Modifier.selectable(selected = on, role = Role.RadioButton, onClick = onClick) else Modifier)
                .testTag(tag),
            horizontalArrangement = Arrangement.spacedBy(16.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Radio(on)
            BaupilotText(text = name, size = 16.sp, color = Tokens.text, modifier = Modifier.weight(1f))
        }
    }
}

@Composable
private fun ExtraRow(name: String, sub: String, value: Int, row: Int, onPick: ((Int) -> Unit)?) {
    Column(Modifier.fillMaxWidth()) {
        Box(Modifier.fillMaxWidth().height(1.dp).background(Tokens.divider.color()))
        Row(
            Modifier.fillMaxWidth().heightIn(min = 64.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                BaupilotText(text = name, size = 16.sp, color = Tokens.text)
                BaupilotText(text = sub, size = 13.sp, color = Tokens.muted)
            }
            val shape = RoundedCornerShape(20.dp)
            Row(
                Modifier.height(40.dp).clip(shape).border(1.dp, Tokens.outline.color(), shape).padding(1.dp).selectableGroup()
                    .semantics { contentDescription = name },
            ) {
                Copy.SEGMENTS.forEachIndexed { index, label ->
                    val on = index == value
                    // Each segment draws its 1 `outline` left border, the first one too (as the prototype).
                    Box(Modifier.width(1.dp).fillMaxHeight().background(Tokens.outline.color()))
                    Box(
                        Modifier.fillMaxHeight().widthIn(min = 47.dp)
                            .then(if (on) Modifier.background(Tokens.secondaryContainer.color()) else Modifier)
                            .then(if (onPick != null) Modifier.selectable(selected = on, role = Role.RadioButton) { onPick(index) } else Modifier)
                            .testTag("house.extra.$row.$index")
                            .padding(horizontal = 10.dp),
                        contentAlignment = Alignment.Center,
                    ) {
                        BaupilotText(text = label, size = 13.sp, weight = 500, color = if (on) Tokens.onSecondaryContainer else Tokens.text)
                    }
                }
            }
        }
    }
}

/**
 * docs/haus-fragen.md „Ihr Zeitplan“ (AndZeitplanVorschau.dc.html, screen 66): the trades of [plan] numbered in order
 * with their month range (OB-38) and „Optional“ mark, „+ Gewerk“ (OB-39), the end line, the removed trades with the
 * reason, the note and „Zeitplan übernehmen“. A row opens the choice of [onChoose] (OB-39); a protected one (OB-35d)
 * shows its hint instead. [suggestions] feed „+ Gewerk“ ([onAdd]); without actions both draw without action.
 */
@Composable
fun HousePlanScreen(
    plan: HousePlan,
    onBack: (() -> Unit)? = null,
    onApply: (() -> Unit)? = null,
    applying: ApplyState = ApplyState.Idle,
    onChoose: ((key: String, choice: PlanChoice) -> Unit)? = null,
    suggestions: List<String> = emptyList(),
    onAdd: ((String) -> Unit)? = null,
) {
    var choosing by remember { mutableStateOf<Pair<String, String>?>(null) }
    var adding by remember { mutableStateOf(false) }
    Frame("screen.house.plan") {
        BaupilotTopAppBar(
            title = Copy.PLAN_TITLE, padding = BarPadding.Nav, navigation = Nav.Back(onClick = onBack),
            subtitle = Copy.planSub(plan.trades.size, plan.optionalCount), titleStyle = TitleStyle.LargeTall,
        )
        Column(
            Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState()).padding(horizontal = 16.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Column(Modifier.fillMaxWidth()) {
                plan.trades.forEachIndexed { index, trade ->
                    val open = onChoose.takeUnless { trade.locked }?.let { { choosing = trade.key to trade.name } }
                    PlanRow(
                        number = "${index + 1}", tag = "house.plan.row.$index", name = AnnotatedString(trade.name),
                        hint = trade.kept, provider = trade.provider, onClick = open,
                    ) {
                        // OB-A6: a 13 px line box centred in 36 sits at 10.5; the reference paints it half a dp lower than Compose.
                        BaupilotText(text = plan.range(trade), size = 13.sp, color = Tokens.muted, maxLines = 1, modifier = Modifier.offset(y = 0.5.dp))
                        // docs/ux-review-2-farbe.md FA-5: „Optional“ is the dashed status chip with the 12-dp plus.
                        if (trade.optional) StatusChip(Copy.OPTIONAL, StatusKind.Optional)
                    }
                }
                // OB-39 / FA-7: „+ Gewerk hinzufügen“ at the end of the list (the suggestions of „Gewerk hinzufügen“ not yet in the plan).
                if (onAdd == null || suggestions.isNotEmpty()) {
                    AddRow(Copy.ADD_TRADE, Modifier.testTag("house.plan.add"), onClick = onAdd?.let { { adding = true } })
                }
            }
            if (plan.footer.isNotEmpty()) {
                BaupilotText(text = plan.footer, size = 14.sp, color = Tokens.muted, modifier = Modifier.padding(top = 1.dp).testTag("house.plan.footer"))
            }
            // docs/ux-review-2-felder.md FE-3: the plan ends after the Einzug (role status: read as text).
            plan.late?.let { late ->
                Note(late, BaupilotIcon.AlertTriangle, warn = true, modifier = Modifier.padding(top = 4.dp).testTag("house.plan.late"))
            }
            if (plan.removed.isNotEmpty()) {
                BaupilotText(text = Copy.REMOVED, size = 14.sp, weight = 500, color = Tokens.muted, modifier = Modifier.padding(top = 8.dp))
                Column(Modifier.fillMaxWidth()) {
                    plan.removed.forEachIndexed { index, gone ->
                        val struck = AnnotatedString(gone.name, SpanStyle(textDecoration = TextDecoration.LineThrough))
                        PlanRow(
                            number = "", tag = "house.plan.removed.$index", name = struck, muted = true,
                            onClick = onChoose?.let { { choosing = gone.id to gone.name } },
                        ) {
                            BaupilotText(text = gone.why, size = 13.sp, color = Tokens.muted)
                        }
                    }
                }
            }
            Note(Copy.PLAN_NOTE, BaupilotIcon.Info, modifier = Modifier.padding(top = 8.dp))
            Spacer(Modifier.height(8.dp))
        }
        BottomActionBar {
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                if (applying == ApplyState.Failed) {
                    BaupilotText(
                        text = Copy.APPLY_FAILED, size = 14.sp, color = Tokens.error,
                        modifier = Modifier.testTag("house.apply.failed").semantics { liveRegion = LiveRegionMode.Polite },
                    )
                }
                val working = applying == ApplyState.Working
                FilledButton(
                    when (applying) {
                        ApplyState.Idle -> Copy.APPLY
                        ApplyState.Working -> Copy.APPLYING
                        ApplyState.Failed -> Copy.RETRY
                    },
                    ButtonSize.Regular, FilledContainer.Primary,
                    Modifier.alpha(if (working) DISABLED_ALPHA else 1f).testTag("house.apply"),
                    onClick = onApply.takeUnless { working },
                )
            }
        }
    }
    choosing?.let { (key, name) ->
        ChoiceDialog(
            title = name, tag = "house.choice",
            options = listOf(Copy.CHOOSE_FIXED, Copy.CHOOSE_OPTIONAL, Copy.CHOOSE_EXCLUDED),
            onPick = { index -> onChoose?.invoke(key, PlanChoice.entries[index]) },
            onClose = { choosing = null },
        )
    }
    if (adding) {
        ChoiceDialog(
            title = de.baupilot.screens.ScreenCopy.TradeNew.TITLE, tag = "house.suggestion", options = suggestions,
            onPick = { index -> onAdd?.invoke(suggestions[index]) },
            onClose = { adding = false },
        )
    }
}

@Composable
private fun PlanRow(
    number: String,
    tag: String,
    name: AnnotatedString,
    muted: Boolean = false,
    hint: String? = null,
    /**
     * docs/ux-review-4.md UX4-A: „Hausmontage · über Hausanbieter“ / „über Hausanbieter“ under the name (13 `muted`,
     * 6 below); the row stays 36 high and the two lines sit centred over it, as in the prototype.
     */
    provider: String? = null,
    onClick: (() -> Unit)? = null,
    trailing: @Composable () -> Unit,
) {
    Column(Modifier.fillMaxWidth().testTag(tag)) {
        Box(Modifier.fillMaxWidth().height(1.dp).background(Tokens.divider.color()))
        Row(
            Modifier.fillMaxWidth().heightIn(min = 36.dp)
                .then(if (onClick != null) Modifier.clickable(role = Role.Button, onClick = onClick) else Modifier)
                .semantics(mergeDescendants = true) {},
            horizontalArrangement = Arrangement.spacedBy(12.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Box(Modifier.width(20.dp).clearAndSetSemantics { }, contentAlignment = Alignment.CenterEnd) {
                if (number.isNotEmpty()) BaupilotText(text = number, size = 13.sp, color = Tokens.muted, textAlign = TextAlign.End)
            }
            if (provider != null && hint == null) {
                Column(Modifier.weight(1f).height(36.dp).wrapContentHeight(Alignment.CenterVertically, unbounded = true)) {
                    BaupilotText(text = name, size = 15.sp, color = if (muted) Tokens.muted else Tokens.text, maxLines = 1)
                    BaupilotText(text = provider, size = 13.sp, color = Tokens.muted, maxLines = 1, modifier = Modifier.padding(bottom = 6.dp))
                }
            } else {
                Column(Modifier.weight(1f).padding(vertical = if (hint != null) 4.dp else 0.dp)) {
                    BaupilotText(text = name, size = 15.sp, color = if (muted) Tokens.muted else Tokens.text, maxLines = 1)
                    // OB-35d: why a protected trade stays.
                    if (hint != null) BaupilotText(text = hint, size = 12.sp, color = Tokens.muted)
                }
            }
            trailing()
        }
    }
}
