package de.baupilot.app

import android.os.Looper
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.assertIsSelected
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import de.baupilot.MainActivity
import de.baupilot.screens.schedule.ScheduleAction
import de.baupilot.screens.schedule.ScheduleScreen
import de.baupilot.snapshot.TestAppData
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/** docs/ux-review-zeitplan.md through [MainActivity] (demo): the list opens trades, the segment switches the view. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class ScheduleListUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private fun exists(tag: String) = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()

    private fun await(condition: () -> Boolean) = rule.waitUntil(10_000) {
        shadowOf(Looper.getMainLooper()).idle()
        condition()
    }

    private fun tap(tag: String) {
        await { exists(tag) }
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    private fun openSchedule() {
        tap("login.submit")
        tap("tab.schedule")
        await { exists("screen.schedule") }
    }

    @Test
    fun aRowOpensItsTrade() {
        openSchedule()
        assertTrue(exists("schedule.today"))
        tap("schedule.row.7")
        await { exists("screen.trade.screed") }
    }

    @Test
    fun theSegmentSwitchesBetweenListAndBarsForTheSession() {
        openSchedule()
        rule.onNodeWithTag("schedule.view.list").assertIsSelected()
        tap("schedule.view.bars")
        await { !exists("schedule.row.0") }
        rule.onNodeWithTag("schedule.view.bars").assertIsSelected()
        assertTrue(exists("schedule.ask.0"))
        assertTrue(exists("schedule.add"))
        // Another tab and back: still „Balken“.
        tap("tab.home")
        tap("tab.schedule")
        await { exists("screen.schedule") }
        assertFalse(exists("schedule.row.0"))
        tap("schedule.view.list")
        await { exists("schedule.row.0") }
        assertTrue(exists("schedule.ask.0"))
        assertTrue(exists("schedule.add"))
    }
}

/** ZP-6/ZP-7 on the screen alone: „Beauftragte Firmen“ in both views, row labels and the „Heute“ heading. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class ScheduleListScreenTest {
    @get:Rule
    val rule = createComposeRule()

    private val model = TestAppData.load().schedule.copy(awarded = listOf(ScheduleAskRow("Estrich", "✓ Hahn", AppRoute.Trade("screed"))))

    private fun awardedOpens(bars: Boolean) {
        val opened = mutableListOf<String>()
        rule.setContent { ScheduleScreen(model, { if (it is ScheduleAction.OpenTrade) opened += it.id }, canAdd = true, bars = bars) }
        rule.onNodeWithTag("schedule.add").performClick()
        rule.onNodeWithTag("schedule.awarded.0").performScrollTo().performClick()
        assertEquals(listOf("screed"), opened)
    }

    @Test
    fun plusAndAwardedFirmsInTheList() = awardedOpens(bars = false)

    @Test
    fun plusAndAwardedFirmsInTheBars() = awardedOpens(bars = true)
}

@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class ScheduleListSemanticsTest {
    @get:Rule
    val rule = createComposeRule()

    @Test
    fun rowsCarryTheirLabelAndActionAndHeuteIsAHeading() {
        val model = TestAppData.load().schedule
        rule.setContent { ScheduleScreen(model, {}) }
        val row = rule.onNodeWithTag("schedule.row.0").fetchSemanticsNode()
        assertEquals(listOf("Erdarbeiten, Erledigt, Mär – Apr 2026, Tiefbau Schäfer"), row.config[SemanticsProperties.ContentDescription])
        assertEquals("Öffnet die Gewerk-Seite", row.config[androidx.compose.ui.semantics.SemanticsActions.OnClick].label)
        rule.onNode(SemanticsMatcher.keyIsDefined(SemanticsProperties.Heading)).assertExists()
        assertTrue(row.boundsInRoot.height >= 48f * row.layoutInfo.density.density)
    }
}
