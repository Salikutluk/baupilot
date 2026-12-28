package de.baupilot.gallery

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.runtime.Composable
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import de.baupilot.R
import de.baupilot.app.SyncText
import androidx.compose.ui.Modifier
import de.baupilot.designsystem.components.OutlinedButton
import de.baupilot.designsystem.components.QuietLine
import de.baupilot.designsystem.components.locked
import de.baupilot.designsystem.components.BaupilotOutlinedTextField
import de.baupilot.designsystem.components.EmptyState
import de.baupilot.designsystem.components.SyncBanner
import de.baupilot.screens.FieldRules
import de.baupilot.screens.ScreenCopy

/** docs/ux-review-feedback.md (FB-17b, FB-18a/b, FB-19a): empty state, sync banner, required field and field error. */
@Composable
internal fun FeedbackPage() {
    Caption("EmptyState · Dokumente leer, Filter ohne Treffer")
    EmptyState(ScreenCopy.Empty.DOCUMENTS, ScreenCopy.Empty.DOCUMENTS_ACTION, onAction = {})
    EmptyState(ScreenCopy.Empty.FILTER, ScreenCopy.Empty.FILTER_ACTION, onAction = {})
    Caption("SyncBanner · offline mit 3, offline, 1 wartend")
    SyncBanner(SyncText.banner(offline = true, pending = 3)!!, offline = true)
    SyncBanner(SyncText.banner(offline = true, pending = 0)!!, offline = true)
    SyncBanner(SyncText.banner(offline = false, pending = 1)!!, offline = false)
    Caption("OutlinedTextField · Pflichtfeld, Pflichtfeld mit Fehler")
    Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
        BaupilotOutlinedTextField(label = "Betrag", value = "1.250,00", onValueChange = {}, placeholder = "", required = true)
        BaupilotOutlinedTextField(label = "Betrag", value = "12,5,0", onValueChange = {}, placeholder = "", required = true, error = FieldRules.AMOUNT)
        BaupilotOutlinedTextField(label = "E-Mail", value = "", onValueChange = {}, placeholder = "", required = true, error = FieldRules.EMAIL)
    }
}

/** docs/ux-review-rollen.md RO-24b: a locked button of the role and its quiet line. */
@Composable
internal fun RolesPage() {
    Caption("Gesperrt · Schaltfläche der Rolle mit stiller Zeile (RO-24b)")
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        OutlinedButton(ScreenCopy.TradeNew.ADD_LABEL, modifier = Modifier.locked())
        QuietLine(stringResource(R.string.root_trade_add_forbidden))
    }
}

/** docs/ux-review-2-erster-start.md ES-1 (day 1 and two done), ES-6 (example strip), ES-9 (failed: 2 and 1). */
@Composable
internal fun FirstRunPage() {
    val copy = ScreenCopy.FirstRun
    Caption("FirstStepsCard · Tag 1 (1 von 4), 2 von 4")
    for (done in listOf(listOf(true, false, false, false), listOf(true, true, false, false))) {
        de.baupilot.designsystem.components.FirstStepsCard(
            title = copy.STEPS_TITLE, progress = copy.progress(done.count { it }), hide = copy.HIDE, hideLabel = copy.HIDE_LABEL,
            doneLabel = copy.DONE, openLabel = copy.OPEN,
            steps = copy.STEPS.mapIndexed { index, title -> de.baupilot.designsystem.components.FirstStep(title, done[index]) },
            onStep = {}, onHide = {},
        )
    }
    Caption("ExampleBanner · Beispielprojekt (ES-6)")
    de.baupilot.designsystem.components.ExampleBanner(copy.EXAMPLE_BANNER, copy.CREATE_OWN, onCreate = {})
    Caption("SyncBanner · 2 und 1 fehlgeschlagen, Erneut senden (ES-9)")
    SyncBanner(SyncText.banner(offline = false, pending = 0, failed = 2)!!, offline = false, retry = SyncText.RETRY, onRetry = {})
    SyncBanner(SyncText.banner(offline = false, pending = 0, failed = 1)!!, offline = false, retry = SyncText.RETRY, onRetry = {})
}
