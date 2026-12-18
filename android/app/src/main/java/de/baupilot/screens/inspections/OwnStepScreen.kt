package de.baupilot.screens.inspections

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.sp
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotOutlinedTextArea
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.Nav
import de.baupilot.screens.projects.Body
import de.baupilot.screens.projects.Field
import de.baupilot.screens.projects.Frame

const val OWN_STEP_HINT = "Fotos und das Ergebnis erfassen Sie im nächsten Schritt."

/** „Eigener Prüfschritt“: title and free text of a step the user adds; photos and the result follow on the step screen. */
@Composable
fun OwnStepScreen(onClose: () -> Unit, onSave: (title: String, text: String) -> Unit) {
    var title by rememberSaveable { mutableStateOf("") }
    var text by rememberSaveable { mutableStateOf("") }
    Frame("screen.own.step") {
        BaupilotTopAppBar(
            title = "Prüfschritt", padding = BarPadding.Modal, navigation = Nav.Close(onClick = onClose),
            actions = listOf(Action.Text("Weiter", testTag = "own.step.save", onClick = { onSave(title, text) })),
        )
        Body(Modifier.weight(1f)) {
            Field("Titel", title, { title = it }, "own.step.title")
            BaupilotOutlinedTextArea(
                label = "Beschreibung", value = text, onValueChange = { text = it }, rows = 5,
                modifier = Modifier.testTag("own.step.text"),
            )
            BaupilotText(text = OWN_STEP_HINT, size = 14.sp, color = Tokens.muted)
        }
    }
}
