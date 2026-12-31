package de.baupilot.designsystem.components

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.calculatePan
import androidx.compose.foundation.gestures.calculateZoom
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.input.pointer.positionChanged
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.CustomAccessibilityAction
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.customActions
import androidx.compose.ui.semantics.role
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import de.baupilot.R
import de.baupilot.designsystem.BaupilotIcon
import de.baupilot.designsystem.BaupilotText
import de.baupilot.designsystem.Icon
import de.baupilot.designsystem.Tokens
import java.io.File
import kotlin.math.abs

/** docs/ux-review-3.md UX3-11: zoom range and the double-tap step. */
const val PHOTO_MAX_ZOOM = 4f
const val PHOTO_DOUBLE_TAP_ZOOM = 2.5f

/** The longest edge a photo is decoded at for the full view. */
private const val FULL_EDGE = 2048

/**
 * docs/ux-review-3.md UX3-11, screen 76 (AndFotoAnsicht.dc.html): one photo of an item full width. Bar with „Schließen“
 * and „Foto i von n“; the photo fitted into a 560 high `well` area (zoom 1–4× by pinching, double tap 1× / 2.5×, drag
 * pans while zoomed, a swipe at 1× moves to the next or previous photo); the dots (none for one photo); title and
 * [sub]. A [files] entry that is null or not on this device shows the image symbol (FE-8).
 */
@Composable
fun PhotoViewer(
    files: List<File?>,
    index: Int,
    title: String,
    sub: String,
    onIndexChange: (Int) -> Unit,
    onClose: (() -> Unit)?,
    modifier: Modifier = Modifier,
) {
    val count = files.size
    val counter = stringResource(R.string.ds_photo_viewer_counter, index + 1, count)
    Column(modifier.fillMaxSize().background(Tokens.bg.color()).testTag("photo.viewer")) {
        BaupilotTopAppBar(
            title = counter,
            padding = BarPadding.Nav,
            navigation = Nav.Close(onClick = onClose, testTag = "photo.viewer.close"),
        )
        ZoomablePhoto(files.getOrNull(index), index, count, title, onIndexChange)
        Row(
            Modifier.fillMaxWidth().height(32.dp).clearAndSetSemantics { },
            horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            if (count > 1) repeat(count) { dot ->
                Box(Modifier.size(8.dp).background((if (dot == index) Tokens.primary else Tokens.outlineVariant).color(), CircleShape))
            }
        }
        Column(Modifier.fillMaxWidth().padding(start = 16.dp, end = 16.dp, top = 4.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            BaupilotText(text = title, size = 16.sp, weight = 500, color = Tokens.text)
            BaupilotText(text = sub, size = 14.sp, color = Tokens.muted)
        }
    }
}

@Composable
private fun ZoomablePhoto(file: File?, index: Int, count: Int, title: String, onIndexChange: (Int) -> Unit) {
    val bitmap = rememberPhotoThumbnail(file, FULL_EDGE)
    var scale by remember(index) { mutableFloatStateOf(1f) }
    var offset by remember(index) { mutableStateOf(Offset.Zero) }
    var size by remember { mutableStateOf(IntSize.Zero) }
    val change by rememberUpdatedState(onIndexChange)
    val swipeSlop = with(LocalDensity.current) { 48.dp.toPx() }
    fun clamp(o: Offset, s: Float) = Offset(
        o.x.coerceIn(-size.width * (s - 1) / 2, size.width * (s - 1) / 2),
        o.y.coerceIn(-size.height * (s - 1) / 2, size.height * (s - 1) / 2),
    )
    fun go(to: Int) {
        if (to in 0 until count) change(to)
    }
    val label = stringResource(R.string.ds_photo_viewer_label, index + 1, count, title)
    val next = stringResource(R.string.ds_photo_viewer_next)
    val previous = stringResource(R.string.ds_photo_viewer_previous)
    Box(
        Modifier.fillMaxWidth().height(560.dp).background(Tokens.well.color()).clipToBounds()
            .onSizeChanged { size = it }
            .testTag("photo.viewer.image")
            .clearAndSetSemantics {
                contentDescription = de.baupilot.a11y(label)
                role = Role.Image
                customActions = buildList {
                    if (index + 1 < count) add(CustomAccessibilityAction(next) { go(index + 1); true })
                    if (index > 0) add(CustomAccessibilityAction(previous) { go(index - 1); true })
                }
            }
            .pointerInput(index) {
                detectTapGestures(onDoubleTap = {
                    scale = if (scale > 1f) 1f else PHOTO_DOUBLE_TAP_ZOOM
                    offset = Offset.Zero
                })
            }
            .pointerInput(index, count) {
                awaitEachGesture {
                    awaitFirstDown(requireUnconsumed = false)
                    var swipe = 0f
                    do {
                        val event = awaitPointerEvent()
                        val zoom = event.calculateZoom()
                        val pan = event.calculatePan()
                        if (zoom != 1f || scale > 1f) {
                            // Zoomed (or zooming): the fingers move the photo, not the pages.
                            scale = (scale * zoom).coerceIn(1f, PHOTO_MAX_ZOOM)
                            offset = clamp(offset + pan, scale)
                            event.changes.forEach { if (it.positionChanged()) it.consume() }
                        } else {
                            swipe += pan.x
                            if (abs(swipe) > viewConfiguration.touchSlop) event.changes.forEach { it.consume() }
                        }
                    } while (event.changes.any { it.pressed })
                    if (scale <= 1f) {
                        offset = Offset.Zero
                        if (swipe <= -swipeSlop) go(index + 1) else if (swipe >= swipeSlop) go(index - 1)
                    }
                }
            },
        contentAlignment = Alignment.Center,
    ) {
        if (bitmap != null) {
            Image(
                bitmap = bitmap,
                contentDescription = null,
                contentScale = ContentScale.Fit,
                modifier = Modifier.fillMaxSize().graphicsLayer {
                    scaleX = scale
                    scaleY = scale
                    translationX = offset.x
                    translationY = offset.y
                },
            )
        } else {
            Icon(BaupilotIcon.Image, 48.dp, Tokens.muted.color())
        }
    }
}
