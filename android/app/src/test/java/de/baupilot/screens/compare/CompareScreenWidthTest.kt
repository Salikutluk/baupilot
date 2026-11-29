package de.baupilot.screens.compare

import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import de.baupilot.app.BaupilotAppContent
import de.baupilot.snapshot.ScreenCatalog
import de.baupilot.snapshot.TestAppData
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * The comparison table takes its width from the screen (AndVergleich.dc.html:28 content padding 16, :30
 * `104px minmax(0,1fr) minmax(0,1fr)` with gap 10 and row padding 16), not from the 390 dp design canvas. Each value
 * column header is `(screen - 2 x 16 - 2 x 16 - 104 - 2 x 10) / 2` wide: 93 dp at 374 dp, 101 dp at 390 dp.
 */
@RunWith(RobolectricTestRunner::class)
class CompareScreenWidthTest {
    @get:Rule
    val rule = createComposeRule()

    private fun valueColumnWidth(): Float {
        val data = TestAppData.load()
        val offerId = data.comparisons.getValue("screed").columns.first().offerId
        rule.setContent {
            BaupilotAppContent(state = ScreenCatalog.state("Vergleich"), onStateChange = {}, data = data)
        }
        val bounds = rule.onNodeWithTag("compare.column.$offerId").getUnclippedBoundsInRoot()
        return (bounds.right - bounds.left).value
    }

    @Test
    @Config(qualifiers = "w374dp-h844dp")
    fun valueColumnsFollowTheScreenWidth() {
        assertEquals(93f, valueColumnWidth(), 0.01f)
    }

    @Test
    @Config(qualifiers = "w390dp-h844dp")
    fun valueColumnsAreDesignWidthAt390() {
        assertEquals(101f, valueColumnWidth(), 0.01f)
    }
}
