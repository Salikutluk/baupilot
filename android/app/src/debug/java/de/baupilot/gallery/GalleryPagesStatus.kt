package de.baupilot.gallery

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.AddPillButton
import de.baupilot.designsystem.components.BaupilotOutlinedTextField
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.components.AddButton
import de.baupilot.designsystem.components.AddRow
import de.baupilot.designsystem.components.AttachmentRow
import de.baupilot.designsystem.components.ButtonSize
import de.baupilot.designsystem.components.FilledButton
import de.baupilot.designsystem.components.FilledContainer
import de.baupilot.designsystem.components.SecondaryButton
import de.baupilot.designsystem.components.SecondaryIconButton
import de.baupilot.designsystem.components.StatusChip
import de.baupilot.designsystem.components.StatusChipColors
import de.baupilot.designsystem.components.StatusChipSize
import de.baupilot.designsystem.components.StatusKind

/** docs/ux-review-2-farbe.md FA-5 … FA-7: every status chip kind, the head tags, the add styles and the button rule. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun StatusPage() {
    Caption("StatusChip · 24 hoch, Icon 12, Radius 8, 500 (FA-5)")
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        StatusChip("Erledigt", StatusKind.Done)
        StatusChip("Läuft", StatusKind.Running)
        StatusChip("Geplant", StatusKind.Planned)
        StatusChip("Optional", StatusKind.Optional)
        StatusChip("Eigenleistung", StatusKind.Self)
        StatusChip("Überfällig", StatusKind.Overdue)
        StatusChip("Befund", StatusKind.Finding)
        StatusChip("Bald fällig", StatusKind.DueSoon)
        StatusChip("Später", StatusKind.Later)
        StatusChip("Offen", StatusKind.Neutral)
    }
    Caption("Kopf-Tags · 32 hoch, Abstand 6, Icon 12 · Günstigstes neutral")
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        StatusChip("Läuft", StatusChipColors.Info, StatusChipSize.H32Body, icon = BaupilotIcon.PlayW26)
        StatusChip("Eigenleistung", StatusChipColors.Self, StatusChipSize.H32Body, icon = BaupilotIcon.UserW26)
        StatusChip("Günstigstes", StatusChipColors.Tag, StatusChipSize.Badge)
    }
    Caption("AddButton · in der Leiste (FA-7)")
    AddButton("Angebot hinzufügen")
    Caption("AddRow · am Listenende (FA-7)")
    AddRow("Gewerk hinzufügen")
    Caption("Knopf-Regel · primär, sekundär, destruktiv (FA-6)")
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        FilledButton("Vergeben", ButtonSize.Compact, FilledContainer.Primary)
        SecondaryButton("Rückfrage", size = ButtonSize.Compact)
        FilledButton("Löschen", ButtonSize.Compact, FilledContainer.Error)
    }
    Caption("SecondaryIconButton · 56, Radius 16")
    SecondaryIconButton(BaupilotIcon.Plus, "Dokument hinzufügen")
}

/** docs/ux-review-2-scannen.md SC-4 (AndAusgabe.dc.html:51-64): the add row without line and the attached receipt. */
@Composable
internal fun ReceiptPage() {
    Caption("AddRow · ohne Linie, Innenabstand 0 16 (SC-4)")
    AddRow("Beleg hinzufügen", onClick = {}, divider = false)
    Caption("AttachmentRow · Vorschau-Platzhalter, Titel einzeilig, Entfernen 48")
    AttachmentRow("Beleg · Fliesenkleber und Silikon", "PDF · 12.12.2026", "Beleg ansehen, Beleg · Fliesenkleber und Silikon", "Beleg entfernen")
    AttachmentRow(
        "Beleg · Kabel, Dosen, Abzweigkästen und Klemmen für das Obergeschoss", "PDF · 17.12.2026",
        "Beleg ansehen", "Beleg entfernen",
    )
}

/** docs/ux-review-2-messschritte.md MS-3/MS-4/MS-5: the outlined field with a unit, its error and „Tag n eintragen“. */
@Composable
internal fun MeasureFieldPage() {
    Caption("OutlinedTextField · Einheit als Suffix, leer „Optional“ in muted")
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        BaupilotOutlinedTextField("Gemessen", "1,4", {}, "Optional", Modifier.weight(1f), suffix = "%", placeholderColor = Tokens.muted)
        BaupilotOutlinedTextField("Soll laut Installateur", "", {}, "Optional", Modifier.weight(1f), suffix = "%", placeholderColor = Tokens.muted)
    }
    Caption("Fehler · Rahmen 2, Text 12 error")
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        BaupilotOutlinedTextField(
            "Gemessen", "1,45", {}, "Optional", Modifier.weight(1f), suffix = "%", placeholderColor = Tokens.muted,
            error = "Höchstens 1 Nachkommastelle.", thickError = true,
        )
        Spacer(Modifier.weight(1f))
    }
    Caption("AddPillButton · 40 hoch, Radius 20, + 18")
    AddPillButton("Tag 4 eintragen")
}

/** docs/ux-review-3.md UX3-11 (AndFotoAnsicht.dc.html): the viewer without the file (image symbol), counter, dots, title. */
@Composable
internal fun PhotoViewerPage() {
    Caption("PhotoViewer · Leiste 64, Fläche 560 well, Punkte 8 / Abstand 8, Titel 16/500, Unterzeile 14 muted")
    androidx.compose.foundation.layout.Box(Modifier.fillMaxWidth().height(740.dp)) {
        de.baupilot.designsystem.components.PhotoViewer(
            files = listOf(null, null), index = 0, title = "Ortgang links nicht verklebt", sub = "Foto vom Mangel · Dachdecker",
            onIndexChange = {}, onClose = {},
        )
    }
}
