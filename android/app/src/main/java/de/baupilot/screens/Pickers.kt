package de.baupilot.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.wrapContentWidth
import androidx.compose.ui.draw.clip
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.paneTitle
import de.baupilot.R
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.Icon
import de.baupilot.designsystem.components.TextButtonSize
import androidx.compose.foundation.clickable
import androidx.compose.foundation.focusable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.DatePicker
import androidx.compose.material3.DatePickerDialog
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.material3.rememberDatePickerState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.error
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.components.BaupilotOutlinedTextField
import de.baupilot.designsystem.components.DialogCopy
import de.baupilot.designsystem.components.TextButton
import de.baupilot.designsystem.ColorToken
import de.baupilot.designsystem.Tokens
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.time.format.ResolverStyle

/*
 * UX-5: the date and month pickers. They use Material 3 dialogs, so they live with the screens, not in
 * designsystem/components (T-DS-4: components import no Material 3).
 */

/** The app has no MaterialTheme; the M3 dialogs get the app's tokens (light and dark) through this one. */
@Composable
fun DialogTheme(content: @Composable () -> Unit) {
    val scheme = lightColorScheme(
        primary = Tokens.primary.color(), onPrimary = Tokens.onPrimary.color(),
        primaryContainer = Tokens.primaryContainer.color(), onPrimaryContainer = Tokens.onPrimaryContainer.color(),
        secondaryContainer = Tokens.secondaryContainer.color(), onSecondaryContainer = Tokens.onSecondaryContainer.color(),
        surface = Tokens.surfaceContainerHigh.color(), onSurface = Tokens.text.color(), onSurfaceVariant = Tokens.muted.color(),
        surfaceContainerHigh = Tokens.surfaceContainerHigh.color(), surfaceContainerHighest = Tokens.surfaceContainerHigh.color(),
        surfaceContainer = Tokens.surfaceContainer.color(), outline = Tokens.outline.color(), outlineVariant = Tokens.outlineVariant.color(),
        error = Tokens.error.color(), onError = Tokens.onError.color(),
    )
    MaterialTheme(colorScheme = scheme, content = content)
}

/**
 * A read-only outlined field whose tap opens a dialog (UX-5): the field looks exactly like [BaupilotOutlinedTextField];
 * an overlay carries [testTag], the label and the value for TalkBack, and the click.
 */
@Composable
fun PickerField(
    label: String,
    value: String,
    testTag: String,
    modifier: Modifier = Modifier,
    placeholder: String = "",
    placeholderColor: ColorToken = Tokens.placeholder,
    /** FB-18: as on [BaupilotOutlinedTextField]; [fieldModifier] (focus of the form's checks) sits on the tap target. */
    required: Boolean = false,
    error: String? = null,
    fieldModifier: Modifier = Modifier,
    dialog: @Composable (close: () -> Unit) -> Unit,
) {
    var open by rememberSaveable { mutableStateOf(false) }
    Box(modifier) {
        BaupilotOutlinedTextField(
            label = label, value = value, onValueChange = {}, placeholder = placeholder, placeholderColor = placeholderColor,
            readOnly = true, modifier = Modifier.fillMaxWidth().clearAndSetSemantics {}, required = required, error = error,
        )
        Box(
            Modifier.matchParentSize().testTag(testTag)
                .semantics {
                    contentDescription = de.baupilot.a11y(label)
                    stateDescription = de.baupilot.a11y(value.ifEmpty { placeholder })
                    if (error != null) error(error)
                }
                .then(fieldModifier).focusable()
                .clickable(role = Role.Button) { open = true },
        )
    }
    if (open) dialog { open = false }
}

private val DAY: DateTimeFormatter = DateTimeFormatter.ofPattern("dd.MM.uuuu")
private val DAY_LENIENT: DateTimeFormatter = DateTimeFormatter.ofPattern("d.M.uuuu").withResolverStyle(ResolverStyle.STRICT)
private const val DAY_MS = 86_400_000L

/** „11.01.2027“ ↔ [LocalDate]; anything else `null`. */
fun germanDay(text: String): LocalDate? = runCatching { LocalDate.parse(text.trim(), DAY_LENIENT) }.getOrNull()

fun germanDay(date: LocalDate): String = date.format(DAY)

/**
 * UX-5: a „TT.MM.JJJJ“ field that opens the M3 date picker (on the field's date, else this month). „OK“ writes the
 * chosen day as „dd.MM.yyyy“; with [optional] „Entfernen“ empties the field.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun BaupilotDateField(
    label: String,
    value: String,
    onValueChange: (String) -> Unit,
    testTag: String,
    modifier: Modifier = Modifier,
    optional: Boolean = false,
    placeholder: String = "",
    placeholderColor: ColorToken = Tokens.placeholder,
    required: Boolean = false,
    error: String? = null,
    fieldModifier: Modifier = Modifier,
) {
    PickerField(label, value, testTag, modifier, placeholder, placeholderColor, required, error, fieldModifier) { close ->
        DayPickerDialog(value, onValueChange, close, optional)
    }
}

/** The M3 date picker of [BaupilotDateField], on [value]'s day (else this month); „OK“ gives „dd.MM.yyyy“. */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun DayPickerDialog(value: String, onValueChange: (String) -> Unit, close: () -> Unit, optional: Boolean = false) {
    // The picker works in UTC days.
    val state = rememberDatePickerState(initialSelectedDateMillis = germanDay(value)?.let { it.toEpochDay() * DAY_MS })
    DialogTheme {
        DatePickerDialog(
            onDismissRequest = close,
            confirmButton = {
                TextButton(DialogCopy.OK, Modifier.testTag("date.ok"), onClick = {
                    state.selectedDateMillis?.let { onValueChange(germanDay(LocalDate.ofEpochDay(Math.floorDiv(it, DAY_MS)))) }
                    close()
                })
            },
            dismissButton = {
                Row {
                    if (optional) {
                        TextButton(DialogCopy.CLEAR, Modifier.testTag("date.clear"), onClick = {
                            onValueChange("")
                            close()
                        })
                    }
                    TextButton(DialogCopy.CANCEL, Modifier.testTag("date.cancel"), onClick = close)
                }
            },
        ) {
            DatePicker(state = state, modifier = Modifier.testTag("date.picker"))
        }
    }
}

/**
 * UX-5: month and year in one dialog (year with ‹ ›, twelve months). „OK“ gives `months[m] + " " + year`;
 * [initial] is the month to start on as year·12 + month−1 (an unreadable field starts on [fallback]).
 */
@Composable
fun MonthYearDialog(
    title: String,
    months: List<String>,
    initial: Int?,
    fallback: Int,
    optional: Boolean,
    onValue: (String) -> Unit,
    onClose: () -> Unit,
) {
    var year by remember { mutableIntStateOf((initial ?: fallback) / 12) }
    var month by remember { mutableIntStateOf(if (initial != null) initial % 12 else -1) }
    DialogTheme {
        val prevYear = stringResource(R.string.picker_voriges_jahr)
        val nextYear = stringResource(R.string.picker_naechstes_jahr)
        AlertDialog(
            onDismissRequest = onClose,
            title = { BaupilotText(text = title, size = 24.sp, lineHeight = 32.sp, color = Tokens.text) },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        TextButton("‹", Modifier.testTag("month.prev").semantics { contentDescription = de.baupilot.a11y(prevYear) }, onClick = { year-- })
                        BaupilotText(
                            text = "$year", size = 16.sp, weight = 500, color = Tokens.text,
                            modifier = Modifier.weight(1f).testTag("month.year"),
                        )
                        TextButton("›", Modifier.testTag("month.next").semantics { contentDescription = de.baupilot.a11y(nextYear) }, onClick = { year++ })
                    }
                    months.chunked(3).forEachIndexed { row, three ->
                        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            three.forEachIndexed { column, name ->
                                val index = row * 3 + column
                                val chosen = index == month
                                Box(
                                    Modifier.weight(1f).heightIn(min = 48.dp)
                                        .background(
                                            (if (chosen) Tokens.primary else Tokens.surfaceContainerHigh).color(),
                                            RoundedCornerShape(24.dp),
                                        )
                                        .testTag("month.$index")
                                        .semantics { selected = chosen }
                                        .clickable(role = Role.Button) { month = index }
                                        .padding(horizontal = 4.dp),
                                    contentAlignment = Alignment.Center,
                                ) {
                                    BaupilotText(text = name.take(3), size = 14.sp, weight = 500, color = if (chosen) Tokens.onPrimary else Tokens.text)
                                }
                            }
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(DialogCopy.OK, Modifier.testTag("month.ok"), onClick = {
                    if (month >= 0) onValue("${months[month]} $year")
                    onClose()
                })
            },
            dismissButton = {
                Row {
                    if (optional) {
                        TextButton(DialogCopy.CLEAR, Modifier.testTag("month.clear"), onClick = {
                            onValue("")
                            onClose()
                        })
                    }
                    TextButton(DialogCopy.CANCEL, Modifier.testTag("month.cancel"), onClick = onClose)
                }
            },
        )
    }
}


/**
 * docs/ux-review-onboarding.md OB-39: a list choice with [title] (the trade's name, or „Gewerk hinzufügen“), one
 * 48-high row per option and „Abbrechen“. A pick calls [onPick] with its index, then [onClose].
 */
@Composable
fun ChoiceDialog(title: String, tag: String, options: List<String>, onPick: (Int) -> Unit, onClose: () -> Unit) {
    DialogTheme {
        AlertDialog(
            onDismissRequest = onClose,
            modifier = Modifier.testTag(tag),
            title = { BaupilotText(text = title, size = 24.sp, lineHeight = 32.sp, color = Tokens.text) },
            text = {
                Column(Modifier.fillMaxWidth().verticalScroll(androidx.compose.foundation.rememberScrollState())) {
                    options.forEachIndexed { index, option ->
                        Box(
                            Modifier.fillMaxWidth().heightIn(min = 48.dp).testTag("$tag.$index")
                                .clickable(role = Role.Button) {
                                    onPick(index)
                                    onClose()
                                },
                            contentAlignment = Alignment.CenterStart,
                        ) {
                            BaupilotText(text = option, size = 16.sp, color = Tokens.text)
                        }
                    }
                }
            },
            confirmButton = {},
            dismissButton = { TextButton(DialogCopy.CANCEL, Modifier.testTag("$tag.cancel"), onClick = onClose) },
        )
    }
}

/**
 * docs/ux-review-maengel.md MA-22c and docs/ux-review-2-felder.md FE-6 (AndBehobenMarkieren.dc.html, screen 73):
 * „Mangel als behoben markieren?“ over the screen below (scrim 32 %): „Behoben am“ (today, picker from UX-5; a day
 * after [today] is refused at the field), then „Foto hinzufügen“ ([onAddPhoto]) or, with [photo], its thumbnail with
 * „Foto entfernen“ ([onRemovePhoto]). Drawn in the layout (not a window) like „E-Mail-Vorschau“; [onConfirm] gets the
 * chosen day, null actions draw the controls without action. [photo] `true` without a [photoFile] shows the placeholder.
 */
@Composable
fun ResolveDefectDialog(
    today: LocalDate,
    onConfirm: ((LocalDate) -> Unit)?,
    onClose: () -> Unit,
    photo: Boolean = false,
    photoFile: java.io.File? = null,
    onAddPhoto: (() -> Unit)? = null,
    onRemovePhoto: (() -> Unit)? = null,
    /** docs/ux-review-3.md UX3-11: the preview opens „Foto ansehen“. */
    onViewPhoto: (() -> Unit)? = null,
) {
    var day by rememberSaveable { mutableStateOf(germanDay(today)) }
    var picking by remember { mutableStateOf(false) }
    val date = germanDay(day)
    val error = if (date == null || date.isAfter(today)) ResolveCopy.DATE_ERROR else null
    val resolveTitle = ResolveCopy.TITLE
    val dateLabel = ResolveCopy.DATE
    val removePhotoLabel = ResolveCopy.REMOVE_PHOTO
    Box(Modifier.fillMaxSize()) {
        Box(Modifier.fillMaxSize().background(Tokens.scrim.color()).pointerInput(onClose) { detectTapGestures { onClose() } })
        Column(
            Modifier.align(Alignment.Center).padding(horizontal = 39.dp).fillMaxWidth()
                .background(Tokens.surfaceContainerHigh.color(), RoundedCornerShape(28.dp))
                .pointerInput(Unit) { detectTapGestures { } }
                .semantics { paneTitle = resolveTitle }
                .testTag("resolve.dialog")
                .padding(24.dp),
        ) {
            BaupilotText(text = ResolveCopy.TITLE, size = 24.sp, lineHeight = 32.sp, color = Tokens.text)
            Column(
                Modifier.padding(top = 16.dp).fillMaxWidth().heightIn(min = 48.dp).testTag("resolve.date")
                    .clickable(role = Role.Button) { picking = true }
                    .clearAndSetSemantics {
                        contentDescription = de.baupilot.a11y("$dateLabel, $day")
                        if (error != null) error(error)
                    },
                verticalArrangement = Arrangement.spacedBy(2.dp, Alignment.CenterVertically),
            ) {
                BaupilotText(text = ResolveCopy.DATE, size = 12.sp, color = Tokens.muted)
                BaupilotText(text = day, size = 16.sp, color = Tokens.text)
                if (error != null) BaupilotText(text = error, size = 12.sp, color = Tokens.error)
            }
            if (!photo) {
                Row(
                    Modifier.padding(top = 8.dp).fillMaxWidth().height(48.dp).testTag("resolve.photo.add")
                        .then(if (onAddPhoto != null) Modifier.clickable(role = Role.Button, onClick = onAddPhoto) else Modifier),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Icon(BaupilotIcon.PlusW22, 20.dp, Tokens.primary.color())
                    BaupilotText(text = ResolveCopy.ADD_PHOTO, size = 14.sp, weight = 500, color = Tokens.primary)
                }
            } else {
                Row(
                    Modifier.padding(top = 8.dp).fillMaxWidth().testTag("resolve.photo"),
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    de.baupilot.designsystem.components.PhotoTile(
                        de.baupilot.designsystem.components.PhotoTileKind.Icon(BaupilotIcon.Image), 56.dp, Modifier.size(56.dp),
                        fill = Tokens.surfaceContainer, contentDescription = ResolveCopy.PHOTO, file = photoFile,
                        onClick = onViewPhoto,
                    )
                    BaupilotText(text = ResolveCopy.PHOTO, size = 16.sp, color = Tokens.text, modifier = Modifier.weight(1f))
                    Box(
                        Modifier.offset(x = 12.dp).size(48.dp).testTag("resolve.photo.remove")
                            .then(if (onRemovePhoto != null) Modifier.clickable(role = Role.Button, onClick = onRemovePhoto) else Modifier)
                            .semantics { contentDescription = de.baupilot.a11y(removePhotoLabel) },
                        contentAlignment = Alignment.Center,
                    ) {
                        Icon(BaupilotIcon.X, 24.dp, Tokens.muted.color())
                    }
                }
            }
            // The prototype's buttons never wrap (white-space: nowrap) and overflow to the left when the row is too narrow.
            Row(
                Modifier.padding(top = 24.dp).fillMaxWidth().wrapContentWidth(Alignment.End, unbounded = true),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                TextButton(DialogCopy.CANCEL, Modifier.testTag("resolve.cancel"), size = TextButtonSize.Compact40, onClick = onClose)
                TextButton(
                    ResolveCopy.CONFIRM, Modifier.testTag("resolve.confirm"), size = TextButtonSize.Compact40,
                    onClick = onConfirm?.let { confirm ->
                        {
                            if (date != null && error == null) {
                                confirm(date)
                                onClose()
                            }
                        }
                    },
                )
            }
        }
        if (picking) DayPickerDialog(day, { day = it }, { picking = false })
    }
}

object ResolveCopy {
    val TITLE @Composable get() = stringResource(R.string.resolve_title)
    val ADD_PHOTO @Composable get() = stringResource(R.string.resolve_add_photo)
    val PHOTO @Composable get() = stringResource(R.string.resolve_photo)
    val REMOVE_PHOTO @Composable get() = stringResource(R.string.resolve_remove_photo)
    val DATE @Composable get() = stringResource(R.string.resolve_date)
    val CONFIRM @Composable get() = stringResource(R.string.resolve_confirm)
    val DATE_ERROR @Composable get() = stringResource(R.string.resolve_date_error)
}
