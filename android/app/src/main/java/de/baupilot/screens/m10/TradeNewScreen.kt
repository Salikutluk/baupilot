package de.baupilot.screens.m10

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.screens.BaupilotDateField
import de.baupilot.designsystem.components.BaupilotOutlinedTextField
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.Nav
import de.baupilot.screens.projects.Body
import de.baupilot.screens.projects.Chips
import de.baupilot.screens.projects.Field
import de.baupilot.screens.projects.Frame
import de.baupilot.screens.projects.Note
import java.util.Locale
import de.baupilot.screens.ScreenCopy.TradeNew as Copy

/**
 * docs/gewerke-verwalten.md „Gewerk hinzufügen“ (AndGewerkHinzufuegen.dc.html, screen 63): name, suggestions (a tap
 * fills the name), „Einordnen nach“ over [trades], optional Beginn/Ende („dd.MM.yyyy“) and the note.
 */
@Composable
fun TradeNewScreen(
    onClose: () -> Unit = {},
    /** [after] is an index into [trades], `-1` without trades. */
    onAdd: ((name: String, after: Int, start: String, end: String) -> Unit)? = null,
    suggestions: List<String> = Copy.EXTRA,
    trades: List<String> = listOf(Copy.SAMPLE_AFTER),
    initialAfter: Int = trades.lastIndex,
    sample: Boolean = true,
) {
    var name by rememberSaveable { mutableStateOf(if (sample) Copy.SAMPLE_NAME else "") }
    var start by rememberSaveable { mutableStateOf(if (sample) Copy.SAMPLE_START else "") }
    var end by rememberSaveable { mutableStateOf("") }
    var after by rememberSaveable { mutableIntStateOf(initialAfter) }
    var choosing by rememberSaveable { mutableStateOf(false) }
    val key = name.trim().lowercase(Locale.GERMAN)
    Frame("screen.trade.new") {
        BaupilotTopAppBar(
            title = Copy.TITLE, padding = BarPadding.Modal, navigation = Nav.Close(onClick = onClose),
            actions = listOf(
                Action.Text(Copy.ADD, testTag = "trade.new.add", onClick = onAdd?.let { add -> { add(name, after, start, end) } }),
            ),
        )
        Body(Modifier.weight(1f)) {
            Field(Copy.NAME, name, { name = it }, "trade.new.name")
            Chips(Copy.SUGGESTIONS, suggestions, suggestions.indexOfFirst { it.lowercase(Locale.GERMAN) == key }) { name = suggestions[it] }
            Box {
                BaupilotOutlinedTextField(
                    label = Copy.AFTER, value = trades.getOrNull(after).orEmpty(), onValueChange = {}, placeholder = "",
                    readOnly = true, trailingIcon = BaupilotIcon.ArrowDropDown, trailingColor = Tokens.text,
                    modifier = Modifier.fillMaxWidth().padding(top = 8.dp),
                )
                val afterLabel = Copy.AFTER
                Box(
                    Modifier.matchParentSize().testTag("trade.new.after")
                        .semantics { contentDescription = de.baupilot.a11y("$afterLabel: ${trades.getOrNull(after).orEmpty()}") }
                        .clickable { if (trades.isNotEmpty()) choosing = true },
                )
                DropdownMenu(expanded = choosing, onDismissRequest = { choosing = false }) {
                    trades.forEachIndexed { index, trade ->
                        DropdownMenuItem(
                            text = { BaupilotText(text = trade, size = 16.sp, color = Tokens.text) },
                            onClick = {
                                after = index
                                choosing = false
                            },
                            modifier = Modifier.testTag("trade.new.after.$index"),
                        )
                    }
                }
            }
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                listOf(Triple(Copy.START, start, "start"), Triple(Copy.END, end, "end")).forEach { (label, value, tag) ->
                    BaupilotDateField(
                        label = label, value = value, placeholder = Copy.OPEN, placeholderColor = Tokens.muted, optional = true,
                        onValueChange = { if (tag == "start") start = it else end = it },
                        modifier = Modifier.weight(1f).padding(top = 8.dp), testTag = "trade.new.$tag",
                    )
                }
            }
            Note(Copy.NOTE, BaupilotIcon.Info)
        }
    }
}
