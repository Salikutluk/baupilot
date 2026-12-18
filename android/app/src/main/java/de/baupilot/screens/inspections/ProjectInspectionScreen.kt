package de.baupilot.screens.inspections

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import de.baupilot.app.AppRoute
import de.baupilot.app.ElementStatus
import de.baupilot.app.ProjectInspectionModel
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotListItem
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.BottomActionBar
import de.baupilot.designsystem.components.ButtonSize
import de.baupilot.designsystem.components.DetailScreenScaffold
import de.baupilot.designsystem.components.FilledButton
import de.baupilot.designsystem.components.FilledContainer
import de.baupilot.designsystem.components.ListItemHeight
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.OutlinedButton
import de.baupilot.designsystem.components.SectionHeader
import de.baupilot.designsystem.components.SectionHeaderStyle
import de.baupilot.designsystem.components.StatusChipColors
import de.baupilot.designsystem.components.TitleStyle
import de.baupilot.designsystem.components.Trailing

/** The inspection of a trade in a created project: its checks and the sign-off (not in the prototype). */
@Composable
fun ProjectInspectionScreen(
    model: ProjectInspectionModel,
    onBack: () -> Unit,
    onOpen: (AppRoute) -> Unit,
    onProtocol: () -> Unit,
    /** „Eigener Prüfschritt“; null (snapshots, demo) shows no button. */
    onAddStep: ((title: String, text: String, done: () -> Unit) -> Unit)? = null,
) {
    var adding by rememberSaveable { mutableStateOf(false) }
    if (adding && onAddStep != null) {
        Dialog(onDismissRequest = { adding = false }, properties = DialogProperties(usePlatformDefaultWidth = false)) {
            OwnStepScreen(onClose = { adding = false }, onSave = { title, text -> onAddStep(title, text) { adding = false } })
        }
    }
    DetailScreenScaffold(
        topBar = {
            BaupilotTopAppBar(
                title = model.title,
                subtitle = model.subtitle,
                padding = BarPadding.Nav,
                navigation = Nav.Back(onClick = onBack),
                titleStyle = TitleStyle.Detail,
            )
        },
        contentPadding = PaddingValues(0.dp),
        spacing = 0.dp,
        modifier = Modifier.testTag("screen.inspection.${model.tradeId}"),
        bottomBar = {
            if (model.signed || model.canSign) {
                BottomActionBar {
                    FilledButton(
                        label = if (model.signed) "Protokoll ansehen" else "Abnahme abschließen",
                        size = ButtonSize.Regular,
                        container = FilledContainer.Primary,
                        modifier = Modifier.weight(1f)
                            .testTag(if (model.signed) "project.inspection.protocol" else "project.inspection.sign"),
                        onClick = { if (model.signed) onProtocol() else onOpen(AppRoute.SignOff(model.tradeId)) },
                    )
                }
            }
        },
    ) {
        Column(Modifier.padding(vertical = 4.dp)) {
            SectionHeader("Prüfungen", SectionHeaderStyle.Settings)
            model.rows.forEach { row ->
                BaupilotListItem(
                    title = row.name,
                    subtitle = row.sub,
                    trailing = Trailing.StatusChip(row.statusLabel, row.status.chip()),
                    minHeight = ListItemHeight.H64,
                    onClick = { onOpen(row.target) },
                    modifier = Modifier.testTag("project.inspection.${row.id}"),
                )
            }
            if (onAddStep != null && !model.signed) {
                OutlinedButton(
                    label = "Eigenen Prüfschritt hinzufügen",
                    modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 12.dp)
                        .testTag("project.inspection.addStep"),
                    onClick = { adding = true },
                )
            }
        }
    }
}

private fun ElementStatus.chip(): StatusChipColors = when (this) {
    ElementStatus.Ok -> StatusChipColors.Ok()
    ElementStatus.Defect -> StatusChipColors.Error
    ElementStatus.Now -> StatusChipColors.Running
    ElementStatus.Open -> StatusChipColors.Open
}
