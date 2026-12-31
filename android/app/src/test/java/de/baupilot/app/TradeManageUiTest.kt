package de.baupilot.app

import android.app.AlertDialog
import android.os.Looper
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextReplacement
import de.baupilot.BaupilotApplication
import de.baupilot.MainActivity
import de.baupilot.data.local.NewProject
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowAlertDialog
import org.robolectric.shadows.ShadowToast

/** docs/gewerke-verwalten.md through the real [RootActions]: the Zeitplan „+“ and deleting the phase trade. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class TradeManageUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private val repository get() = (RuntimeEnvironment.getApplication() as BaupilotApplication).services.repository

    private fun exists(tag: String): Boolean = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()

    /** UX-Review 2 NV-4: the project name is part of the switcher label „…, aktuell <Projekt>“. */
    private fun headerShows(project: String) =
        rule.onAllNodes(hasContentDescription(project, substring = true)).fetchSemanticsNodes().isNotEmpty()
    private fun shows(text: String): Boolean = rule.onAllNodes(hasText(text, substring = true)).fetchSemanticsNodes().isNotEmpty()

    private fun await(condition: () -> Boolean) = rule.waitUntil(10_000) {
        shadowOf(Looper.getMainLooper()).idle()
        condition()
    }

    private fun tap(tag: String) {
        await { exists(tag) }
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    private fun openOwnProject() {
        runBlocking {
            repository.ensureSeeded()
            repository.createProject("pnew", NewProject("Haus", "Lindenweg 3", "01.03.2026", "Massiv"), null, null)
        }
        tap("login.submit")
        await { headerShows("Haus · Lindenweg 3") }
    }

    @Test
    fun thePlusAddsATradeFromASuggestionAfterTheLastOne() {
        openOwnProject()
        tap("tab.schedule")
        tap("schedule.add")
        await { exists("screen.trade.new") && shows("Trockenbau") }
        rule.onNode(hasText("Trockenbau")).performClick()
        tap("trade.new.add")
        await { !exists("screen.trade.new") }
        assertEquals(RootToasts.TRADE_ADDED, ShadowToast.getTextOfLatestToast())
        val trades = runBlocking { repository.trades() }
        assertEquals("Trockenbau", trades.last().name)
        assertEquals(12, trades.last().phase)
    }

    @Test
    fun anEmptyOrDuplicateNameIsRefused() {
        openOwnProject()
        tap("tab.schedule")
        tap("schedule.add")
        tap("trade.new.add")
        assertEquals(RootToasts.NAME_MISSING, ShadowToast.getTextOfLatestToast())
        rule.onNodeWithTag("trade.new.name").performTextReplacement("Estrich")
        tap("trade.new.add")
        await { ShadowToast.getTextOfLatestToast() == RootToasts.TRADE_DUPLICATE }
        assertTrue(exists("screen.trade.new"))
        assertEquals(11, runBlocking { repository.trades() }.size)
    }

    @Test
    fun theTradeOfTheCurrentPhaseIsDeletedAfterTheNewQuestion() {
        openOwnProject()
        tap("home.trade.earthworks")
        tap("ph.Gewerk.more")
        tap("trade.menu.delete")
        await { ShadowAlertDialog.getLatestAlertDialog() != null }
        val dialog = ShadowAlertDialog.getLatestAlertDialog()
        assertEquals(RootToasts.tradeDeleteMessage("Erdarbeiten"), shadowOf(dialog).message.toString())
        dialog.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        await { !exists("screen.trade.earthworks") }
        val project = runBlocking { repository.project() }
        assertEquals("shell", project.phase.tradeId)
        assertFalse(runBlocking { repository.trades() }.any { it.id == "earthworks" })
    }
}
