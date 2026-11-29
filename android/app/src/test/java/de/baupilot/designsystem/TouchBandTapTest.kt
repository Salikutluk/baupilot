package de.baupilot.designsystem

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.TouchInjectionScope
import androidx.compose.ui.test.click
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.unit.dp
import de.baupilot.designsystem.components.Action
import de.baupilot.designsystem.components.BarPadding
import de.baupilot.designsystem.components.BaupilotSwitch
import de.baupilot.designsystem.components.BaupilotTopAppBar
import de.baupilot.designsystem.components.FilterChip
import de.baupilot.designsystem.components.ObjectCheckRow
import de.baupilot.designsystem.components.ObjectCheckTags
import de.baupilot.designsystem.components.ProtocolDocumentButton
import de.baupilot.designsystem.components.SegmentedButtons
import de.baupilot.designsystem.components.StepperTags
import de.baupilot.designsystem.components.TextLink
import de.baupilot.designsystem.components.ValueStepper
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/**
 * M1 §3 (D14, R11): `TouchTargetTest` reads `touchBoundsInRoot`; these tests tap. Each control is drawn smaller than
 * 48 dp and is tapped 1 px inside the band that Compose's minimum touch target adds around it, through the real
 * `AndroidComposeView` hit testing of Robolectric. The band is `(48 − drawn) / 2` per side, and a tap is placed in
 * node-local coordinates, so y is negative above the node.
 */
@RunWith(RobolectricTestRunner::class)
class TouchBandTapTest {
    @get:Rule
    val rule = createComposeRule()

    private var clicks = 0
    private val segmentClicks = IntArray(3)

    private fun content(block: @Composable () -> Unit) {
        rule.setContent { Box(Modifier.padding(24.dp)) { block() } }
    }

    /** Taps `tag` at the node-local offset that [position] computes (the scope is a `Density`). */
    private fun tap(tag: String, position: TouchInjectionScope.() -> Offset) {
        rule.onNodeWithTag(tag).performTouchInput { click(position()) }
        rule.waitForIdle()
    }

    /** 1 px inside the band above the node, horizontally at `x`. */
    private fun TouchInjectionScope.insideBandAbove(drawnDp: Float, x: Float = width / 2f) =
        Offset(x, -((48f - drawnDp) / 2f).dp.toPx() + 1f)

    @Test
    fun filterChipFiresInBand() {
        content { FilterChip("Alle", selected = false, onClick = { clicks++ }, modifier = Modifier.testTag("t")) }
        tap("t") { insideBandAbove(32f) }
        assertEquals(1, clicks)
    }

    @Test
    fun filterChipIgnoresTapBeyondBand() {
        content { FilterChip("Alle", selected = false, onClick = { clicks++ }, modifier = Modifier.testTag("t")) }
        tap("t") { Offset(width / 2f, -(((48f - 32f) / 2f).dp.toPx() + 2.dp.toPx())) }
        assertEquals(0, clicks)
    }

    @Test
    fun segmentFiresInBand() {
        content {
            SegmentedButtons(
                items = listOf("A", "B"), selectedIndex = 0, selectedPrefix = "✓ ", identifiers = listOf("a", "b"),
                onSelect = { clicks++ },
            )
        }
        tap("b") { insideBandAbove(42f) }
        assertEquals(1, clicks)
    }

    @Test
    fun segmentBandResolvesToTappedSegment() {
        content {
            SegmentedButtons(
                items = listOf("A", "B", "C"), selectedIndex = 0, selectedPrefix = "✓ ",
                identifiers = listOf("a", "b", "c"), onSelect = { segmentClicks[it]++ },
            )
        }
        tap("b") { insideBandAbove(42f) }
        assertEquals(listOf(0, 1, 0), segmentClicks.toList())
    }

    @Test
    fun switchFiresInBand() {
        content {
            BaupilotSwitch(
                checked = false, contentDescription = "s", onCheckedChange = { clicks++ },
                modifier = Modifier.testTag("t"),
            )
        }
        tap("t") { insideBandAbove(32f) }
        assertEquals(1, clicks)
    }

    @Test
    fun stepperButtonFiresInBand() {
        content {
            ValueStepper(
                label = "Höhe", value = "10", onDecrement = { clicks += 10 }, onIncrement = { clicks++ },
                tags = StepperTags("minus", "value", "plus"),
            )
        }
        // The 40 dp button has a 4 dp band; the tap above it and the one beside it (4 dp outwards) both land.
        tap("plus") { insideBandAbove(40f) }
        assertEquals(1, clicks)
        tap("plus") { Offset(width + 4.dp.toPx() - 1f, height / 2f) }
        assertEquals(2, clicks)
    }

    @Test
    fun protocolDocumentButtonFiresInBand() {
        content {
            ProtocolDocumentButton("Dokument", Tokens.text, { clicks++ }, Modifier.testTag("t"))
        }
        tap("t") { insideBandAbove(38f) }
        assertEquals(1, clicks)
    }

    @Test
    fun topBarTextActionFiresInBand() {
        content {
            BaupilotTopAppBar(
                title = "Titel", padding = BarPadding.TitleOnly,
                actions = listOf(Action.Text("Speichern", height = 40, onClick = { clicks++ }, testTag = "t")),
            )
        }
        tap("t") { insideBandAbove(40f) }
        assertEquals(1, clicks)
    }

    @Test
    fun textLinkFiresInBand() {
        content { TextLink("Mangel", Tokens.err, Modifier.testTag("t"), onClick = { clicks++ }) }
        tap("t") { insideBandAbove(44f) }
        assertEquals(1, clicks)
    }

    @Test
    fun verdictCellFiresInBand() {
        content {
            ObjectCheckRow(
                title = "Silikonfuge", hint = "Hinweis", ok = false, showsDivider = false,
                tags = ObjectCheckTags(ok = "ok", defect = "defect"), onDefect = { clicks++ },
            )
        }
        // The 40 dp cell has a 4 dp band; the row clips its 98 x 42 box, which must not clip the hit area.
        tap("defect") { insideBandAbove(40f, x = width / 2f) }
        assertEquals(1, clicks)
    }
}
