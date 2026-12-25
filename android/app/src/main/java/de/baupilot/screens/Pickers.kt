package de.baupilot.screens

import androidx.compose.foundation.background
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
                    contentDescription = label
                    stateDescription = value.ifEmpty { placeholder }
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
        AlertDialog(
            onDismissRequest = onClose,
            title = { BaupilotText(text = title, size = 24.sp, lineHeight = 32.sp, color = Tokens.text) },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        TextButton("‹", Modifier.testTag("month.prev").semantics { contentDescription = "Voriges Jahr" }, onClick = { year-- })
                        BaupilotText(
                            text = "$year", size = 16.sp, weight = 500, color = Tokens.text,
                            modifier = Modifier.weight(1f).testTag("month.year"),
                        )
                        TextButton("›", Modifier.testTag("month.next").semantics { contentDescription = "Nächstes Jahr" }, onClick = { year++ })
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
 * docs/ux-review-maengel.md MA-22c: „Mangel als behoben markieren?“ with the field „Behoben am“ (today, picker from
 * UX-5). [onConfirm] gets the chosen day; a day after [today] is refused at the field.
 */
@Composable
fun ResolveDefectDialog(today: LocalDate, onConfirm: (LocalDate) -> Unit, onClose: () -> Unit) {
    var day by remember { mutableStateOf(germanDay(today)) }
    var picking by remember { mutableStateOf(false) }
    val date = germanDay(day)
    val error = if (date == null || date.isAfter(today)) ResolveCopy.DATE_ERROR else null
    DialogTheme {
        AlertDialog(
            onDismissRequest = onClose,
            modifier = Modifier.testTag("resolve.dialog"),
            title = { BaupilotText(text = ResolveCopy.TITLE, size = 24.sp, lineHeight = 32.sp, color = Tokens.text) },
            // A row, not a text field: Compose never idles in tests while a field sits in a dialog window.
            text = {
                Column(
                    Modifier.fillMaxWidth().heightIn(min = 48.dp).testTag("resolve.date")
                        .semantics(mergeDescendants = true) { if (error != null) error(error) }
                        .clickable(role = Role.Button) { picking = true },
                    verticalArrangement = Arrangement.spacedBy(2.dp),
                ) {
                    BaupilotText(text = ResolveCopy.DATE, size = 12.sp, color = Tokens.muted)
                    BaupilotText(text = day, size = 16.sp, color = Tokens.text)
                    if (error != null) BaupilotText(text = error, size = 12.sp, color = Tokens.error)
                }
                if (picking) DayPickerDialog(day, { day = it }, { picking = false })
            },
            confirmButton = {
                TextButton(ResolveCopy.CONFIRM, Modifier.testTag("resolve.confirm"), onClick = {
                    if (date != null && error == null) {
                        onConfirm(date)
                        onClose()
                    }
                })
            },
            dismissButton = { TextButton(DialogCopy.CANCEL, Modifier.testTag("resolve.cancel"), onClick = onClose) },
        )
    }
}

object ResolveCopy {
    const val TITLE = "Mangel als behoben markieren?"
    const val DATE = "Behoben am"
    const val CONFIRM = "Als behoben markieren"
    const val DATE_ERROR = "Bitte wählen Sie ein Datum bis heute."
}
