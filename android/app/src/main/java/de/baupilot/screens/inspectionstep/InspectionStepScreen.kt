package de.baupilot.screens.inspectionstep

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.R
import de.baupilot.app.AppRoute
import de.baupilot.app.StepModel
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotLinearProgress
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.BaupilotVerticalStepper
import de.baupilot.designsystem.components.ButtonSize
import de.baupilot.designsystem.components.DetailScreenScaffold
import de.baupilot.designsystem.components.FilledButton
import de.baupilot.designsystem.components.FilledContainer
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.OutlinedButton
import de.baupilot.designsystem.components.PhotoTile
import de.baupilot.designsystem.components.PhotoTileKind
import de.baupilot.designsystem.components.Step
import de.baupilot.designsystem.components.StepState
import de.baupilot.designsystem.components.StepperVariant
import de.baupilot.designsystem.components.TitleStyle
import de.baupilot.designsystem.components.WindowLevelSketch
import de.baupilot.screens.ScreenCopy
import de.baupilot.app.MeasureInput
import de.baupilot.app.StepMeasure
import de.baupilot.app.StoredMeasure
import de.baupilot.designsystem.components.AddPillButton
import de.baupilot.designsystem.components.BaupilotOutlinedTextField
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.role
import androidx.compose.ui.text.input.KeyboardType
import kotlinx.serialization.json.JsonObject

/** Actions the Prüfschritt screen raises; the shell turns them into navigation. */
sealed interface StepAction {
    data class Open(val route: AppRoute) : StepAction

    /** "In Ordnung": the shell records the step as passed. */
    data object Ok : StepAction

    /** The Add tile of the photo grid: the shell starts the camera. */
    data object AddPhoto : StepAction

    /**
     * docs/ux-review-2-messschritte.md MS-6: „In Ordnung“ ([ok]) or „Mangel“ on a measuring step, with the checked
     * [values] for the same `recordStep`; „Mangel“ then opens the defect form like [Open].
     */
    data class Measured(val ok: Boolean, val values: JsonObject) : StepAction

    /** MS-4: „Tag <n> eintragen“ or a tap on day [day]'s row: the W15 dialog. */
    data class EnterDay(val day: Int) : StepAction

    /** docs/ux-review-3.md UX3-11: a tap on the step's photo [index] opens „Foto ansehen“ (screen 76). */
    data class ViewPhoto(val index: Int) : StepAction

    /** UX3-5: „Heizplan hinzufügen“ opens „Dokument hinzufügen“ (screen 74). */
    data object AddDocument : StepAction

    /** UX3-5: the row of the linked document opens it. */
    data class OpenDocument(val route: AppRoute) : StepAction
}

/**
 * Prüfschritt F8 (Nr. 12, AndAbnPruefung.dc.html): close bar with the counter, the 42 % progress bar and the
 * rail stepper. The current step carries the text, the photo grid (guide, photo with tick, add) and the two
 * buttons; "Mangel" opens the defect form, "In Ordnung" has no action. The grid is a row of weighted boxes
 * with canvases, because the stepper rows are measured with an intrinsic height and cannot hold a
 * subcomposing layout (R5).
 */
@Composable
fun InspectionStepScreen(
    model: StepModel,
    onClose: () -> Unit,
    modifier: Modifier = Modifier,
    onAction: (StepAction) -> Unit = {},
) {
    val route = model.route
    DetailScreenScaffold(
        topBar = {
            BaupilotTopAppBar(
                title = model.title,
                subtitle = model.subtitle,
                padding = BarPadding.NavCounter,
                navigation = Nav.Close(ScreenCopy.AbnPruefung.CLOSE, onClose),
                titleStyle = TitleStyle.Detail,
                trailingText = model.counter,
            )
        },
        contentPadding = PaddingValues(0.dp),
        spacing = 0.dp,
        modifier = modifier.testTag("screen.inspection.${route.tradeId}.${route.elementId}.step.${route.step}"),
    ) {
        BaupilotLinearProgress(progress = model.progress, modifier = Modifier.padding(horizontal = 16.dp))
        BaupilotVerticalStepper(
            steps = steps(model, onAction),
            variant = StepperVariant.Rail,
            modifier = Modifier.padding(start = 16.dp, top = 16.dp, end = 16.dp),
        )
    }
}

/**
 * Width split of the two buttons (AndAbnPruefung.dc.html:62-63), measured on the reference: both are `flex: 1`, but
 * the `<a>` is content-box (its 2 border adds to its width) and the `<button>` keeps the browser's padding 6 + 6.
 * With 318 - 8 = 310 shared, each gets 148 plus its own extra: 150 for "Mangel", 160 for "In Ordnung".
 */
private const val DEFECT_BUTTON_WEIGHT = 150f
private const val OK_BUTTON_WEIGHT = 160f

private fun steps(model: StepModel, onAction: (StepAction) -> Unit): List<Step> {
    val current = model.current
    val done = model.done.mapIndexed { index, row ->
        Step(number = index + 1, title = row.label, state = StepState.Done, meta = row.meta)
    }
    val upcoming = model.next.mapIndexed { index, row ->
        // `n` is a JSON string; the position after the current step is the fallback for a non-numeric entry.
        Step(number = row.n.toIntOrNull() ?: (current.n + 1 + index), title = row.label, state = StepState.Open)
    }
    val now = Step(
        number = current.n,
        title = current.title,
        state = StepState.Current,
        body = { CurrentBody(model, onAction) },
    )
    return done + now + upcoming
}

@Composable
private fun CurrentBody(model: StepModel, onAction: (StepAction) -> Unit) {
    val current = model.current
    val measure = model.measure?.let { rememberMeasureFields(model.route, it) }
    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        BaupilotText(text = current.text, size = 14.sp, lineHeight = 20.sp, color = Tokens.muted)
        model.measure?.let { spec ->
            if (spec.spec.days) DayReadings(spec, onAction) else measure?.let { MeasureValueFields(spec, it) }
        }
        model.document?.let { StepDocumentBlock(it, onAction) }
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            val photos = model.photos
            if (photos == null) {
                PhotoTile(
                    kind = PhotoTileKind.Guide(model.guideLabel) { WindowLevelSketch() },
                    height = 80.dp,
                    modifier = Modifier.weight(1f),
                )
                PhotoTile(
                    kind = PhotoTileKind.Scene(current.photoCaption, checked = true),
                    height = 80.dp,
                    modifier = Modifier.weight(1f),
                )
            } else {
                repeat(photos.coerceAtMost(2)) { index ->
                    PhotoTile(
                        kind = PhotoTileKind.Icon(BaupilotIcon.Image),
                        height = 80.dp,
                        modifier = Modifier.weight(1f),
                        contentDescription = stringResource(R.string.inspection_step_foto_von, index + 1, photos),
                        file = model.photoFiles.getOrNull(index),
                        onClick = { onAction(StepAction.ViewPhoto(index)) },
                    )
                }
            }
            PhotoTile(
                kind = PhotoTileKind.Add(current.addPhotoLabel),
                height = 80.dp,
                modifier = Modifier.weight(1f).testTag("step.photo.add"),
                onClick = { onAction(StepAction.AddPhoto) },
            )
            // A created project's grid has three columns like the prototype's (AndMessschritt.dc.html:75).
            if (photos != null) repeat(2 - photos.coerceAtMost(2)) { Spacer(Modifier.weight(1f)) }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.Top) {
            OutlinedButton(
                label = model.defectLabel,
                modifier = Modifier.weight(DEFECT_BUTTON_WEIGHT).testTag("step.defect"),
                contentColor = Tokens.warnFg, // docs/ux-review-2-farbe.md FA-3: findings are amber
                icon = BaupilotIcon.AlertTriangleW22,
                borderOutside = true,
                onClick = {
                    val values = measure?.checked()
                    when {
                        measure == null -> onAction(StepAction.Open(model.defectTarget))
                        values != null -> onAction(StepAction.Measured(ok = false, values = values))
                    }
                },
            )
            FilledButton(
                label = model.okLabel,
                size = ButtonSize.Regular,
                container = FilledContainer.Primary,
                modifier = Modifier.weight(OK_BUTTON_WEIGHT).testTag("ph.AbnPruefung.ok"),
                icon = BaupilotIcon.CheckW30,
                onClick = {
                    val values = measure?.checked()
                    when {
                        measure == null -> onAction(StepAction.Ok)
                        values != null -> onAction(StepAction.Measured(ok = true, values = values))
                    }
                },
            )
        }
    }
}

/** MS-3/MS-5/MS-6: the texts of the measured and the target field, their shown errors and the values to save. */
private class MeasureFields(
    val measure: StepMeasure,
    val measured: MutableState<String>,
    val target: MutableState<String>,
    val errors: MutableState<Pair<String?, String?>>,
    val focus: Pair<FocusRequester, FocusRequester>,
) {
    private fun parse(text: String) = MeasureInput.parse(text, measure.spec.decimals)

    private fun errorOf(result: MeasureInput.Result) = (result as? MeasureInput.Result.Error)?.message

    fun check(field: Int) {
        val (m, t) = errors.value
        errors.value = if (field == 0) errorOf(parse(measured.value)) to t else m to errorOf(parse(target.value))
    }

    /**
     * Shows every error; the values when all fields are valid, else null (the focus moves to the first wrong field).
     * A [StepMeasure.locked] step saves no values (MS-D2).
     */
    fun checked(): JsonObject? {
        if (measure.locked) return JsonObject(emptyMap())
        val m = parse(measured.value)
        val t = if (measure.spec.target != null) parse(target.value) else MeasureInput.Result.Empty
        errors.value = errorOf(m) to errorOf(t)
        when {
            m is MeasureInput.Result.Error -> focus.first.requestFocusSafely()
            t is MeasureInput.Result.Error -> focus.second.requestFocusSafely()
            else -> return StoredMeasure.values(
                (m as? MeasureInput.Result.Value)?.stored, (t as? MeasureInput.Result.Value)?.stored, measure.spec.unit, measure.stored,
                // docs/ux-review-3.md UX3-5: the time of the reading (no timer, no judgement).
                now = if (measure.spec.time) java.time.Instant.now() else null,
            )
        }
        return null
    }

    private fun FocusRequester.requestFocusSafely() {
        try {
            requestFocus()
        } catch (e: IllegalStateException) {
            // Not attached (a read-only field); the error text still shows.
        }
    }
}

@Composable
private fun rememberMeasureFields(route: AppRoute, measure: StepMeasure): MeasureFields {
    val stored = measure.stored
    val measured = rememberSaveable(route, stored) { mutableStateOf(stored.measured?.let(MeasureInput::display).orEmpty()) }
    val target = rememberSaveable(route, stored) { mutableStateOf(stored.target?.let(MeasureInput::display).orEmpty()) }
    // A value that does not pass the check shows its error at once (only the gallery state „Fehler“ starts with one).
    val errors = remember(route, stored) {
        fun errorOf(text: String?) = text?.let { (MeasureInput.parse(MeasureInput.display(it), measure.spec.decimals) as? MeasureInput.Result.Error)?.message }
        mutableStateOf(errorOf(stored.measured) to errorOf(stored.target))
    }
    val focus = remember { FocusRequester() to FocusRequester() }
    return remember(measure, measured, target, errors) { MeasureFields(measure, measured, target, errors, focus) }
}

/** MS-3 (AndMessschritt.dc.html:37-56): two columns 8 apart, 8 more on top; without a target field the left one only. */
@Composable
private fun MeasureValueFields(measure: StepMeasure, fields: MeasureFields) {
    val spec = measure.spec
    val keyboard = KeyboardOptions(keyboardType = if (spec.decimals == 0) KeyboardType.Number else KeyboardType.Decimal)
    val (measuredError, targetError) = fields.errors.value
    Row(Modifier.padding(top = 8.dp), horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.Top) {
        MeasureField(spec.label, fields.measured, measuredError, spec.unit, keyboard, measure.locked, "step.measure.value", fields.focus.first) {
            fields.check(0)
        }
        val target = spec.target
        if (target != null) {
            MeasureField(target, fields.target, targetError, spec.unit, keyboard, measure.locked, "step.measure.target", fields.focus.second) {
                fields.check(1)
            }
        } else {
            Spacer(Modifier.weight(1f))
        }
    }
}

@Composable
private fun RowScope.MeasureField(
    label: String,
    text: MutableState<String>,
    error: String?,
    unit: String,
    keyboard: KeyboardOptions,
    locked: Boolean,
    tag: String,
    focus: FocusRequester,
    onBlur: () -> Unit,
) {
    BaupilotOutlinedTextField(
        label = label,
        value = text.value,
        onValueChange = { text.value = it },
        placeholder = ScreenCopy.Messschritt.OPTIONAL,
        placeholderColor = Tokens.muted,
        modifier = Modifier.weight(1f),
        fieldModifier = Modifier.focusRequester(focus).testTag(tag),
        readOnly = locked,
        error = error,
        suffix = unit,
        keyboardOptions = keyboard,
        thickError = true,
        onBlur = onBlur,
    )
}

/** MS-4 (AndMessschritt.dc.html:59-69): a row per day, then „Tag <n+1> eintragen“; read-only once signed (MS-D2). */
@Composable
private fun DayReadings(measure: StepMeasure, onAction: (StepAction) -> Unit) {
    val days = measure.stored.days.toSortedMap()
    if (days.isNotEmpty()) {
        Column {
            days.entries.forEachIndexed { index, (day, celsius) ->
                if (index > 0) Box(Modifier.fillMaxWidth().height(1.dp).background(Tokens.outlineVariant.color()))
                Row(
                    Modifier.fillMaxWidth().heightIn(min = 48.dp)
                        .then(if (measure.locked) Modifier else Modifier.clickable(role = Role.Button) { onAction(StepAction.EnterDay(day)) })
                        .testTag("step.measure.day.$day"),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    BaupilotText(text = ScreenCopy.Messschritt.day(day), size = 16.sp, color = Tokens.text, modifier = Modifier.weight(1f))
                    BaupilotText(text = "$celsius ${measure.stored.unit ?: measure.spec.unit}", size = 14.sp, color = Tokens.muted)
                }
            }
        }
    }
    if (!measure.locked) {
        val next = (days.keys.maxOrNull() ?: 0) + 1
        AddPillButton(ScreenCopy.Messschritt.addDay(next), Modifier.testTag("step.measure.addDay")) { onAction(StepAction.EnterDay(next)) }
    }
}

/**
 * docs/ux-review-3.md UX3-5 (AndMessschritt.dc.html:85-94): „<label> hinzufügen“ (outlined, 40 high, + 18) until a
 * document is linked, then its row (min. 48, document symbol 24 `muted`, gap 16, title 16) that opens it. After the
 * sign-off only the row stays.
 */
@Composable
private fun StepDocumentBlock(document: de.baupilot.app.StepDocument, onAction: (StepAction) -> Unit) {
    val title = document.title
    if (title == null) {
        if (!document.locked) {
            AddPillButton(stringResource(R.string.messschritt_add_document, document.label), Modifier.testTag("step.document.add")) {
                onAction(StepAction.AddDocument)
            }
        }
        return
    }
    val label = stringResource(R.string.messschritt_open_document, title)
    val target = document.target
    Row(
        Modifier.fillMaxWidth().heightIn(min = 48.dp)
            .testTag("step.document.open")
            .then(if (target != null) Modifier.clickable(role = Role.Button) { onAction(StepAction.OpenDocument(target)) } else Modifier)
            .clearAndSetSemantics {
                contentDescription = de.baupilot.a11y(label)
                role = Role.Button
                if (target != null) onClick { onAction(StepAction.OpenDocument(target)); true }
            },
        horizontalArrangement = Arrangement.spacedBy(16.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        de.baupilot.designsystem.Icon(BaupilotIcon.Document, 24.dp, Tokens.muted.color())
        BaupilotText(text = title, size = 16.sp, color = Tokens.text, modifier = Modifier.weight(1f))
    }
}
