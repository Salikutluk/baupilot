package de.baupilot.app

import android.app.AlertDialog
import android.os.Looper
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextClearance
import androidx.compose.ui.test.performTextInput
import de.baupilot.BaupilotApplication
import de.baupilot.MainActivity
import de.baupilot.screens.ScreenCopy
import de.baupilot.sync.SyncTable
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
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

/** M10 A-P2/A-P6: the M10 controls that now write, through the real [RootActions] and the local store. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "w411dp-h3000dp")
class M10WritesUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private val services get() = (RuntimeEnvironment.getApplication() as BaupilotApplication).services

    private fun exists(tag: String): Boolean = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()

    private fun await(condition: () -> Boolean) = rule.waitUntil(5_000) {
        shadowOf(Looper.getMainLooper()).idle()
        condition()
    }

    private fun tap(tag: String) {
        await { exists(tag) }
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    private fun type(tag: String, text: String) {
        await { exists(tag) }
        rule.onNodeWithTag(tag).performTextClearance()
        rule.onNodeWithTag(tag).performTextInput(text)
    }

    private fun logIn() {
        tap("login.submit")
        await { exists("screen.home") }
    }

    @Test
    fun profileSaveStoresNameAndPhoneAndTheProfileShowsThem() {
        logIn()
        tap("tab.profile")
        tap("ph.Profil.card")
        type("profile.edit.first", "Erika")
        type("profile.edit.last", "Muster")
        type("profile.edit.phone", "+49 171 7654321")
        tap("profile.edit.save")
        await { exists("screen.profile") && !exists("screen.profile.edit") }
        assertEquals(RootToasts.PROFILE_SAVED, ShadowToast.getTextOfLatestToast())
        val saved = runBlocking { services.repository.profile() }
        assertEquals("Erika Muster", saved?.name)
        assertEquals("+49 171 7654321", saved?.phone)
        await { rule.onAllNodesWithText("Erika Muster").fetchSemanticsNodes().isNotEmpty() }
    }

    @Test
    fun deletingATradeAsksFirstThenRemovesIt() {
        logIn()
        tap("home.trade.screed")
        await { exists("screen.trade.screed") }
        tap("ph.Gewerk.more")
        tap("trade.menu.delete")
        await { ShadowAlertDialog.getLatestAlertDialog() != null }
        val dialog = ShadowAlertDialog.getLatestAlertDialog()
        assertNotNull("system confirmation", dialog)
        dialog.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        await { !exists("screen.trade.screed") && !exists("trade.menu") }
        val row = runBlocking { services.database.records().get(SyncTable.Trades.id, "screed") }
        assertTrue("tombstone", row?.deleted == true)
        assertTrue(runBlocking { services.repository.trades() }.none { it.id == "screed" })
        assertTrue(runBlocking { services.database.outbox().all() }.any { it.tableId == "trades" && it.rowId == "screed" })
    }

    /** I17: the trade of the current phase (Fenster & Türen) is never deleted (only screed has a Gewerk menu today). */
    @Test
    fun theTradeOfTheCurrentPhaseIsNotDeleted() {
        logIn()
        val result = runBlocking { services.repository.deleteTrade("windows") }
        assertTrue(result is de.baupilot.capture.CaptureResult.Refused)
        assertTrue(runBlocking { services.repository.isPhaseTrade("windows") })
        assertTrue(runBlocking { services.database.records().get(SyncTable.Trades.id, "windows") }?.deleted == false)
    }

    @Test
    fun addingAFirmStoresItForTheProject() {
        logIn()
        tap("home.trade.screed")
        tap("ph.Gewerk.more")
        tap("trade.menu.firm")
        type("trade.firm.0", "Estrich Nord GmbH")
        type("trade.firm.2", "info@estrich-nord.example")
        type("trade.firm.3", "+49 40 123")
        tap("trade.firm.save")
        await { exists("screen.trade.screed") && !exists("screen.trade.firm") }
        val firm = runBlocking { services.repository.firms() }.firstOrNull { it.name == "Estrich Nord GmbH" }
        assertEquals("info@estrich-nord.example", firm?.email)
        assertEquals("+49 40 123", firm?.phone)
    }

    @Test
    fun aTemplateFillsANewDefect() {
        logIn()
        tap("tab.inspections")
        tap("ph.AbnGewerke.vorlagen")
        tap("templates.row.2")
        await { exists("screen.defect.new") }
        val text = ScreenCopy.M10Lists.TEMPLATE_ROWS[2].second
        await { rule.onAllNodes(hasText(text)).fetchSemanticsNodes().isNotEmpty() }
    }
}
