package de.baupilot.designsystem

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.boundsInRoot
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.unit.dp
import de.baupilot.designsystem.components.ButtonSize
import de.baupilot.designsystem.components.CaptionedActionBar
import de.baupilot.designsystem.components.CountTile
import de.baupilot.designsystem.components.FilledButton
import de.baupilot.designsystem.components.FilledContainer
import de.baupilot.designsystem.components.ObjectChip
import de.baupilot.designsystem.components.ObjectChipState
import de.baupilot.designsystem.components.BaupilotOutlinedTextArea
import de.baupilot.designsystem.components.PhotoTile
import de.baupilot.designsystem.components.PhotoTileKind
import de.baupilot.designsystem.components.SegmentedButtons
import de.baupilot.designsystem.components.SegmentedProgress
import de.baupilot.designsystem.components.SignatureCard
import de.baupilot.designsystem.components.SignatureCardStyle
import de.baupilot.inspection.Extent
import de.baupilot.inspection.Point
import de.baupilot.inspection.SignatureStrokes
import de.baupilot.screens.signoff.SignatureStrokesSaver
import de.baupilot.snapshot.baupilotPaparazzi
import androidx.compose.runtime.saveable.SaverScope
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test

/** Geometry of the sign-off parts, measured from the layout (px = dp x 3) and the strokes saver. */
class ComponentMetricsSignOffTest {
    private val frames = FrameCapture()

    @get:Rule
    val paparazzi = baupilotPaparazzi(handler = frames)

    private val sizes = mutableMapOf<String, Pair<Int, Int>>()

    private fun Modifier.record(key: String): Modifier = onGloballyPositioned {
        sizes[key] = it.size.width to it.size.height
    }

    @Test
    fun ownerCardIs104AndCountTileIs114x() {
        paparazzi.snapshot {
            Column(Modifier.fillMaxWidth().padding(horizontal = 16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    CountTile("12", "geprüft", Tokens.surfaceContainerHigh, Tokens.text, Modifier.weight(1f).record("tile"))
                    CountTile("11", "in Ordnung", Tokens.okBg, Tokens.okFg, Modifier.weight(1f))
                    CountTile("1", "Mangel", Tokens.errBg, Tokens.errFg, Modifier.weight(1f))
                }
                SignatureCard(
                    SignatureCardStyle.Pending("Bauherr", "Zum Unterschreiben tippen", SignatureStrokes(Extent(0f, 0f)), {}),
                    Modifier.record("owner"),
                )
                SignatureCard(SignatureCardStyle.Signed("Handwerker", "Name", "Unterschrieben", "Unterschrift"), Modifier.record("signed"))
                CaptionedActionBar("Hinweis", Modifier.record("bar")) {
                    FilledButton("Protokoll abschließen", ButtonSize.Regular, FilledContainer.Primary)
                }
            }
        }

        assertEquals(104 * 3, sizes.getValue("owner").second)
        // padding 12 + 24 / 500 value + gap 2 + 13 label + padding 12 on a 390 dp screen minus 2 x 16 gutters
        assertEquals(114 * 3, sizes.getValue("tile").first)
        // signed tile: 1 border + padding 12 around the text column 14 + 2 + 19 + 2 + 15 = 52 (taller than the 48 sample)
        assertEquals(78 * 3, sizes.getValue("signed").second)
        // padding 12 + button 48 + gap 6 + one 12 sp caption line + padding 24: the caption line is 12 to 16 dp
        val caption = sizes.getValue("bar").second - (12 + 48 + 6 + 24) * 3
        assertEquals(14 * 3, caption)
    }

    @Test
    fun segmentedProgressIs6HighAndSegmentedButtonsAre42() {
        paparazzi.snapshot {
            Column(Modifier.fillMaxWidth().padding(horizontal = 16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                SegmentedProgress(
                    segments = listOf(Tokens.primary, Tokens.primary, Tokens.outline),
                    height = 6.dp,
                    contentDescription = "Fortschritt",
                    modifier = Modifier.record("progress"),
                )
                SegmentedButtons(
                    items = listOf("Gering", "Mittel", "Kritisch"),
                    selectedIndex = 1,
                    selectedPrefix = "\u2713 ",
                    identifiers = listOf("a", "b", "c"),
                    onSelect = {},
                    modifier = Modifier.record("segments"),
                )
                BaupilotOutlinedTextArea("Beschreibung", "", {}, Modifier.record("area"))
            }
        }

        assertEquals(6 * 3, sizes.getValue("progress").second)
        assertEquals(358 * 3, sizes.getValue("progress").first)
        assertEquals(42 * 3, sizes.getValue("segments").second)
        // 3 rows x 22 line height + 2 x 16 padding
        assertEquals(98 * 3, sizes.getValue("area").second)
    }

    /**
     * AndAbnMangel:59: the selected, prefixed cell draws its label 1 dp (3 px) below an unselected cell's. Both cells read
     * "EEE" so the cap tops are comparable; the last "E" of each label is found from the cell's right ink edge.
     */
    @Test
    fun selectedPrefixedLabelSits1dpLower() {
        var bounds = androidx.compose.ui.geometry.Rect.Zero
        paparazzi.snapshot {
            Column(Modifier.fillMaxWidth().padding(horizontal = 16.dp)) {
                SegmentedButtons(
                    items = listOf("EEE", "EEE"),
                    selectedIndex = 0,
                    selectedPrefix = "\u2713 ",
                    identifiers = listOf("a", "b"),
                    onSelect = {},
                    modifier = Modifier.onGloballyPositioned { bounds = it.boundsInRoot() },
                )
            }
        }
        val image = frames.image ?: error("no frame")
        val cellWidth = (bounds.width / 2).toInt()
        fun lastLetterTop(cellLeft: Int): Int {
            // Sample the cell colour at mid height, clear of the rounded corners and the centred label.
            val background = image.getRGB(cellLeft + 30, ((bounds.top + bounds.bottom) / 2).toInt())
            val rows = (bounds.top.toInt() + 4) until (bounds.bottom.toInt() - 4)
            // The middle half of the cell: clear of the rounded border, the label is centred in it.
            val columns = (cellLeft + cellWidth / 4) until (cellLeft + cellWidth * 3 / 4)
            val right = columns.last { x -> rows.any { y -> image.getRGB(x, y) != background } }
            return rows.first { y -> (right - 12..right).any { x -> image.getRGB(x, y) != background } }
        }
        val selectedTop = lastLetterTop(bounds.left.toInt())
        val plainTop = lastLetterTop(bounds.left.toInt() + cellWidth)
        assertEquals(3, selectedTop - plainTop)
    }

    /**
     * AndMaRaum:54,91: an object chip whose label carries the tick ("Nord \u2713") draws that label 1 dp (3 px) below a
     * plain label's (Chrome's line box grows for the fallback glyph). Both chips read "Nord"; the first letter is
     * compared, because the tick follows the word.
     */
    @Test
    fun tickCarryingObjectChipLabelSits1dpLower() {
        var tickBounds = androidx.compose.ui.geometry.Rect.Zero
        var plainBounds = androidx.compose.ui.geometry.Rect.Zero
        paparazzi.snapshot {
            Row(Modifier.padding(horizontal = 16.dp), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                ObjectChip(
                    "Nord \u2713",
                    ObjectChipState.Done,
                    Modifier.onGloballyPositioned { tickBounds = it.boundsInRoot() },
                    showDoneIcon = false,
                )
                ObjectChip(
                    "Nord",
                    ObjectChipState.Done,
                    Modifier.onGloballyPositioned { plainBounds = it.boundsInRoot() },
                    showDoneIcon = false,
                )
            }
        }
        val image = frames.image ?: error("no frame")
        fun firstLetterTop(bounds: androidx.compose.ui.geometry.Rect): Int {
            // The chip fill, sampled at mid height inside the 12 dp padding, clear of the rounded corners.
            val background = image.getRGB(bounds.left.toInt() + 18, ((bounds.top + bounds.bottom) / 2).toInt())
            val columns = (bounds.left.toInt() + 36) until (bounds.left.toInt() + 44)
            return ((bounds.top.toInt() + 4) until (bounds.bottom.toInt() - 4))
                .first { y -> columns.any { x -> image.getRGB(x, y) != background } }
        }
        assertEquals(3, firstLetterTop(tickBounds) - firstLetterTop(plainBounds))
    }

    @Test
    fun photoTilesAre80And76High() {
        paparazzi.snapshot {
            Column(Modifier.fillMaxWidth().padding(horizontal = 16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    PhotoTile(PhotoTileKind.Scene("Fenster", checked = true), 80.dp, Modifier.weight(1f).record("scene"))
                    PhotoTile(PhotoTileKind.Add("Foto"), 80.dp, Modifier.weight(1f).record("add"))
                }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    PhotoTile(PhotoTileKind.Icon(BaupilotIcon.Image), 76.dp, Modifier.width(76.dp).record("icon"))
                    PhotoTile(PhotoTileKind.Add(null), 76.dp, Modifier.width(76.dp).record("camera"))
                }
            }
        }

        assertEquals(80 * 3, sizes.getValue("scene").second)
        assertEquals(80 * 3, sizes.getValue("add").second)
        // two weighted cells share 358 - 8 = 350 dp
        assertEquals(175 * 3, sizes.getValue("scene").first)
        assertEquals(76 * 3 to 76 * 3, sizes.getValue("icon"))
        assertEquals(76 * 3 to 76 * 3, sizes.getValue("camera"))
    }

    @Test
    fun saverRoundTripsStrokes() {
        val strokes = SignatureStrokes(Extent(358f, 104f))
            .begin(Point(1f, 2f)).extend(Point(3f, 4f)).end()
            .begin(Point(5f, 6f)).end()
        val saved = with(SignatureStrokesSaver) { SaverScope { true }.save(strokes) }!!
        val restored = SignatureStrokesSaver.restore(saved)!!

        assertEquals(strokes.bounds, restored.bounds)
        assertEquals(listOf(listOf(Point(1f, 2f), Point(3f, 4f)), listOf(Point(5f, 6f))), restored.strokes)
        assertEquals(false, restored.isDrawing)
    }
}

/** Keeps the last frame of a snapshot as an image (the metric tests otherwise measure through the layout tree). */
private class FrameCapture : app.cash.paparazzi.SnapshotHandler {
    var image: java.awt.image.BufferedImage? = null
        private set

    override fun newFrameHandler(
        snapshot: app.cash.paparazzi.Snapshot,
        frameCount: Int,
        fps: Int,
    ): app.cash.paparazzi.SnapshotHandler.FrameHandler = object : app.cash.paparazzi.SnapshotHandler.FrameHandler {
        override fun handle(image: java.awt.image.BufferedImage) {
            this@FrameCapture.image = image
        }

        override fun close() = Unit
    }

    override fun close() = Unit
}
