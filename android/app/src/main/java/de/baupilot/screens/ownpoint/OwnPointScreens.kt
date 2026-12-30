package de.baupilot.screens.ownpoint

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.paneTitle
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.R
import de.baupilot.app.OwnPoint
import de.baupilot.app.OwnPoints
import de.baupilot.capture.StepStatus
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Icon
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotOutlinedTextArea
import de.baupilot.designsystem.components.BaupilotOutlinedTextField
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.ButtonSize
import de.baupilot.designsystem.components.DetailScreenScaffold
import de.baupilot.designsystem.components.FieldLook
import de.baupilot.designsystem.components.FilledButton
import de.baupilot.designsystem.components.FilledContainer
import de.baupilot.designsystem.components.Nav
import de.baupilot.designsystem.components.OutlinedButton
import de.baupilot.designsystem.components.PhotoTile
import de.baupilot.designsystem.components.PhotoTileKind
import de.baupilot.designsystem.components.TitleStyle

/** Texts of screens 59 and 60 (AndEigenerPruefpunkt.dc.html, AndFotoQuelle.dc.html) and of the „Eigene Prüfpunkte“ section. */
object OwnPointCopy {
    const val TITLE = "Eigener Prüfpunkt"
    val WHAT @Composable get() = stringResource(R.string.own_point_what)
    val DESCRIPTION @Composable get() = stringResource(R.string.own_point_description)
    val PHOTO @Composable get() = stringResource(R.string.own_point_photo)
    val HINT @Composable get() = stringResource(R.string.own_point_hint)
    val DELETE @Composable get() = stringResource(R.string.own_point_delete)
    val BACK @Composable get() = stringResource(R.string.own_point_back)
    val SECTION @Composable get() = stringResource(R.string.own_point_section)
    val ADD @Composable get() = stringResource(R.string.own_point_add)
    val SHEET_TITLE @Composable get() = stringResource(R.string.own_point_sheet_title)
    val CAMERA @Composable get() = stringResource(R.string.own_point_camera)
    val GALLERY @Composable get() = stringResource(R.string.own_point_gallery)

    @Composable fun photos(count: Int) = if (count == 0) stringResource(R.string.own_point_photos) else stringResource(R.string.own_point_photos_count, count)
}

/** What screen 59 shows: the saved point, or a new one ([existing] false) with the draft photos taken so far. */
data class OwnPointModel(val point: OwnPoint, val tradeName: String, val existing: Boolean)

sealed interface OwnPointAction {
    data class Save(val title: String, val text: String, val status: StepStatus) : OwnPointAction
    data object AddPhoto : OwnPointAction
    data object Delete : OwnPointAction

    /** docs/ux-review-3.md UX3-11: photo [index] tapped; [title] is the point's title as typed. */
    data class ViewPhoto(val index: Int, val title: String) : OwnPointAction
}

/**
 * Eigener Prüfpunkt (screen 59, AndEigenerPruefpunkt.dc.html): what was checked, the description, the photos with
 * the „Foto“ tile and the hint; the pinned bar with „Mangel“ and „In Ordnung“. The trash icon shows for a saved point.
 */
@Composable
fun OwnPointScreen(
    model: OwnPointModel,
    onBack: () -> Unit,
    modifier: Modifier = Modifier,
    onAction: (OwnPointAction) -> Unit = {},
) {
    val point = model.point
    var title by rememberSaveable(point.pointId) { mutableStateOf(point.title) }
    var text by rememberSaveable(point.pointId) { mutableStateOf(point.text) }
    DetailScreenScaffold(
        topBar = {
            BaupilotTopAppBar(
                title = OwnPointCopy.TITLE,
                subtitle = model.tradeName,
                padding = BarPadding.Modal,
                navigation = Nav.Back(onClick = onBack),
                titleStyle = TitleStyle.Detail,
                actions = if (model.existing) {
                    listOf(Action.Icon(BaupilotIcon.Trash, OwnPointCopy.DELETE, { onAction(OwnPointAction.Delete) }, "own.delete"))
                } else {
                    emptyList()
                },
            )
        },
        contentPadding = PaddingValues(start = 16.dp, top = 16.dp, end = 16.dp),
        spacing = 22.dp,
        modifier = modifier.testTag("screen.inspection.${point.tradeId}.own"),
        bottomBar = {
            Row(
                Modifier.fillMaxWidth().background(Tokens.surfaceContainer.color())
                    .padding(start = 16.dp, top = 12.dp, end = 16.dp, bottom = 24.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                OutlinedButton(
                    label = OwnPoints.DEFECT,
                    modifier = Modifier.weight(1f).testTag("own.defect"),
                    contentColor = Tokens.warnFg, // docs/ux-review-2-farbe.md FA-3: findings are amber
                    icon = BaupilotIcon.AlertTriangleW22,
                    onClick = { onAction(OwnPointAction.Save(title, text, StepStatus.DEFECT)) },
                )
                FilledButton(
                    label = OwnPoints.OK,
                    size = ButtonSize.Regular,
                    container = FilledContainer.Primary,
                    modifier = Modifier.weight(1f).testTag("own.ok"),
                    icon = BaupilotIcon.CheckW30,
                    onClick = { onAction(OwnPointAction.Save(title, text, StepStatus.OK)) },
                )
            }
        },
    ) {
        BaupilotOutlinedTextField(
            label = OwnPointCopy.WHAT,
            value = title,
            onValueChange = { title = it.take(OwnPoints.TITLE_MAX) },
            placeholder = "",
            modifier = Modifier.fillMaxWidth(),
            fieldModifier = Modifier.testTag("own.title"),
        )
        BaupilotOutlinedTextArea(
            label = OwnPointCopy.DESCRIPTION,
            value = text,
            onValueChange = { text = it.take(OwnPoints.TEXT_MAX) },
            look = FieldLook.Idle,
        )
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            // EP-A12 (M10-D5): label and hint drawn 2 px and 4 px lower, as in the approved reference, without moving the layout.
            BaupilotText(
                text = OwnPointCopy.photos(point.photos),
                size = 14.sp,
                weight = 500,
                color = Tokens.muted,
                modifier = Modifier.offset(y = (2f / 3f).dp),
            )
            val tiles: List<Int?> = (0 until point.photos).toList() + null
            tiles.chunked(3).forEach { row ->
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    row.forEach { index ->
                        if (index == null) {
                            PhotoTile(
                                kind = PhotoTileKind.Add(OwnPointCopy.PHOTO),
                                height = 80.dp,
                                modifier = Modifier.weight(1f).testTag("own.photo.add"),
                                onClick = { onAction(OwnPointAction.AddPhoto) },
                            )
                        } else {
                            PhotoTile(
                                kind = PhotoTileKind.Sample,
                                height = 80.dp,
                                modifier = Modifier.weight(1f),
                                contentDescription = stringResource(R.string.own_point_foto, index + 1),
                                file = point.photoFiles.getOrNull(index),
                                onClick = { onAction(OwnPointAction.ViewPhoto(index, title)) },
                            )
                        }
                    }
                    repeat(3 - row.size) { Spacer(Modifier.weight(1f)) }
                }
            }
        }
        BaupilotText(
            text = OwnPointCopy.HINT,
            size = 13.sp,
            lineHeight = 18.sp,
            color = Tokens.muted,
            modifier = Modifier.offset(y = (4f / 3f).dp),
        )
    }
}

/**
 * Foto hinzufügen (screen 60, AndFotoQuelle.dc.html): bottom sheet over the screen below with „Foto aufnehmen“ and
 * „Aus Galerie wählen“; a tap on the scrim closes it.
 */
@Composable
fun PhotoSourceSheet(onCamera: () -> Unit, onGallery: () -> Unit, onDismiss: () -> Unit) {
    SourceSheet(OwnPointCopy.SHEET_TITLE, "photo.source", onDismiss) {
        SheetRow(BaupilotIcon.Camera, OwnPointCopy.CAMERA, "photo.source.camera", onCamera)
        SheetRow(BaupilotIcon.Gallery, OwnPointCopy.GALLERY, "photo.source.gallery", onGallery)
    }
}

/** Texts of screen 74 (AndDokQuelle.dc.html). */
object DocumentSourceCopy {
    val TITLE @Composable get() = stringResource(R.string.document_source_title)
    val RECEIPT_TITLE @Composable get() = stringResource(R.string.document_source_receipt_title)
    val SCAN @Composable get() = stringResource(R.string.document_source_scan)
    val PHOTO @Composable get() = stringResource(R.string.document_source_photo)
    val FILE @Composable get() = stringResource(R.string.document_source_file)
}

/**
 * docs/ux-review-2-scannen.md SC-1, „Dokument hinzufügen“ (screen 74, AndDokQuelle.dc.html): the sheet of screen 60 with
 * „Dokument scannen“ (only where [canScan]), „Aus Galerie wählen“ and „Datei wählen“; [title] „Beleg hinzufügen“ over „Ausgabe“.
 */
@Composable
fun DocumentSourceSheet(
    onScan: () -> Unit,
    onPhoto: () -> Unit,
    onFile: () -> Unit,
    onDismiss: () -> Unit,
    title: String = DocumentSourceCopy.TITLE,
    canScan: Boolean = true,
) {
    SourceSheet(title, "documentSource", onDismiss) {
        if (canScan) SheetRow(BaupilotIcon.Camera, DocumentSourceCopy.SCAN, "documentSource.scan", onScan)
        SheetRow(BaupilotIcon.Gallery, DocumentSourceCopy.PHOTO, "documentSource.photo", onPhoto)
        SheetRow(BaupilotIcon.Document, DocumentSourceCopy.FILE, "documentSource.file", onFile)
    }
}

@Composable
private fun SourceSheet(title: String, tag: String, onDismiss: () -> Unit, rows: @Composable () -> Unit) {
    Box(Modifier.fillMaxSize().testTag(tag)) {
        // A tap on the scrim closes the sheet; screen readers close it with Back (the scrim has no label of its own).
        Box(
            Modifier.fillMaxSize().background(Tokens.scrim.color())
                .pointerInput(onDismiss) { detectTapGestures { onDismiss() } },
        )
        Column(
            Modifier.align(Alignment.BottomCenter).fillMaxWidth()
                .background(Tokens.surfaceContainerLow.color(), RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp))
                // Taps on the sheet's own blank area do not reach the scrim.
                .pointerInput(Unit) { detectTapGestures { } }
                .semantics { paneTitle = title }
                .padding(bottom = 32.dp),
        ) {
            Box(
                Modifier.align(Alignment.CenterHorizontally).padding(top = 22.dp, bottom = 14.dp).width(32.dp).height(4.dp)
                    .background(Tokens.outline.color(), RoundedCornerShape(2.dp)),
            )
            BaupilotText(
                text = title,
                size = 16.sp,
                weight = 500,
                color = Tokens.text,
                modifier = Modifier.padding(start = 24.dp, end = 24.dp, bottom = 8.dp),
            )
            rows()
        }
    }
}

@Composable
private fun SheetRow(icon: BaupilotIcon, label: String, tag: String, onClick: () -> Unit) {
    Row(
        Modifier.fillMaxWidth().heightIn(min = 56.dp).clickable(role = Role.Button, onClick = onClick)
            .padding(horizontal = 24.dp).testTag(tag),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        Icon(icon, 22.dp, Tokens.muted.color())
        BaupilotText(text = label, size = 16.sp, color = Tokens.text)
    }
}

/**
 * „Eigene Prüfpunkte“ on Abnahme abschließen (AndAbnSignatur.dc.html:52-68): a row per saved point (result icon,
 * title, „In Ordnung · 2 Fotos“, chevron) and „Prüfpunkt hinzufügen“.
 */
@Composable
fun OwnPointsSection(
    points: List<OwnPoint>,
    onOpen: (OwnPoint) -> Unit,
    onAdd: () -> Unit,
    modifier: Modifier = Modifier,
    canAdd: Boolean = true,
    rowPadding: androidx.compose.ui.unit.Dp = 0.dp,
    header: @Composable () -> Unit,
) {
    Column(modifier) {
        header()
        points.forEach { point ->
            Row(
                Modifier.fillMaxWidth().heightIn(min = 56.dp).clickable(role = Role.Button) { onOpen(point) }
                    .padding(horizontal = rowPadding).testTag("own.row.${point.pointId}"),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(16.dp),
            ) {
                if (point.status == StepStatus.DEFECT) {
                    Icon(BaupilotIcon.AlertTriangleW22, 22.dp, Tokens.warnFg.color())
                } else {
                    Icon(BaupilotIcon.CircleCheckW22, 22.dp, Tokens.okFg.color())
                }
                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    BaupilotText(text = point.title, size = 16.sp, color = Tokens.text)
                    BaupilotText(text = point.meta, size = 14.sp, color = Tokens.muted)
                }
                Icon(BaupilotIcon.ChevronRight, 22.dp, Tokens.muted.color())
            }
        }
        if (canAdd) Row(
            Modifier.fillMaxWidth().heightIn(min = 48.dp).clickable(role = Role.Button, onClick = onAdd)
                .padding(horizontal = rowPadding).testTag("own.add"),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            Icon(BaupilotIcon.Plus, 22.dp, Tokens.primary.color())
            BaupilotText(text = OwnPointCopy.ADD, size = 15.sp, weight = 500, color = Tokens.primary)
        }
    }
}
