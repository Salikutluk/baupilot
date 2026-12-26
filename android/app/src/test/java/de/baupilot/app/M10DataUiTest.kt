package de.baupilot.app

import android.app.AlertDialog
import android.os.Looper
import android.widget.EditText
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTextClearance
import androidx.compose.ui.test.performTextInput
import de.baupilot.BaupilotApplication
import de.baupilot.MainActivity
import de.baupilot.data.local.Converters
import de.baupilot.sync.SyncTable
import kotlinx.coroutines.runBlocking
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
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

/** M10 (Fatih, 06.12.2026): Termine, Firma with contact and trade, own templates, Konto löschen, the empty state. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "w411dp-h3000dp")
class M10DataUiTest {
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
        val node = rule.onNodeWithTag(tag)
        runCatching { node.performScrollTo() }
        node.performClick()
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

    private fun field(table: SyncTable, id: String, key: String): String? = runBlocking {
        services.database.records().get(table.id, id)?.let { (Converters.stringToFields(it.fields)[key] as? JsonPrimitive)?.contentOrNull }
    }

    private fun promptAnswer(text: String) {
        await { ShadowAlertDialog.getLatestAlertDialog()?.isShowing == true }
        val dialog = ShadowAlertDialog.getLatestAlertDialog() as AlertDialog
        dialog.window!!.decorView.findViewWithTag<EditText>(PROMPT_TAG).setText(text)
        dialog.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        shadowOf(Looper.getMainLooper()).idle()
    }

    private fun openScreedMenu() {
        logIn()
        tap("home.trade.screed")
        await { exists("screen.trade.screed") }
        tap("ph.Gewerk.more")
    }

    /** UX-5: the dates come from the picker (typing is gone); an emptied field clears the date. */
    private fun pickDay(tag: String, day: String) {
        tap(tag)
        await { exists("date.picker") }
        rule.onNode(hasText(day, substring = true) and hasClickAction() and hasAnyAncestor(hasTestTag("date.picker"))).performClick()
        tap("date.ok")
    }

    @Test
    fun tradeDatesAreStoredAsIsoFromThePicker() {
        openScreedMenu()
        tap("trade.menu.dates")
        await { exists("screen.trade.dates") }
        // Empty fields open on this month.
        val month = java.time.YearMonth.now().toString()
        pickDay("trade.dates.0", "11")
        pickDay("trade.dates.1", "22")
        tap("trade.dates.2")
        tap("date.clear")
        tap("trade.dates.save")
        await { !exists("screen.trade.dates") }
        assertEquals("$month-11", field(SyncTable.Trades, "screed", "startDate"))
        assertEquals("$month-22", field(SyncTable.Trades, "screed", "endDate"))
        assertNull(field(SyncTable.Trades, "screed", "acceptanceDate"))
        assertEquals("true", field(SyncTable.Trades, "screed", "showInSchedule"))
    }

    @Test
    fun aFirmKeepsItsContactAndTrade() {
        openScreedMenu()
        tap("trade.menu.firm")
        type("trade.firm.0", "Estrich Nord GmbH")
        type("trade.firm.1", "Nina Nord")
        tap("trade.firm.save")
        await { !exists("screen.trade.firm") }
        val firm = runBlocking { services.database.records().list(SyncTable.Firms.id, services.repository.project().id) }
            .map { Converters.stringToFields(it.fields) }
            .first { (it["name"] as JsonPrimitive).content == "Estrich Nord GmbH" }
        assertEquals("Nina Nord", (firm["contact"] as JsonPrimitive).content)
        assertEquals("screed", (firm["tradeId"] as JsonPrimitive).content)
    }

    @Test
    fun anOwnTemplateIsAddedAndListedFirst() {
        logIn()
        tap("tab.inspections")
        tap("ph.AbnGewerke.vorlagen")
        tap("templates.add")
        promptAnswer("Fuge offen")
        promptAnswer("Silikonfuge an der Duschtasse offen.")
        await { rule.onAllNodes(hasText("Fuge offen")).fetchSemanticsNodes().isNotEmpty() }
        assertEquals(listOf("Fuge offen"), runBlocking { services.repository.templates() }.map { it.title })
    }

    @Test
    fun accountDeletionWithoutABackendFailsWithAHint() {
        logIn()
        tap("tab.profile")
        tap("ph.Profil.card")
        tap("profile.edit.account")
        rule.onNode(hasText("Konto löschen")).performClick()
        await { ShadowAlertDialog.getLatestAlertDialog()?.isShowing == true }
        (ShadowAlertDialog.getLatestAlertDialog() as AlertDialog).getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        await { ShadowToast.getTextOfLatestToast() == RootToasts.ACCOUNT_DELETE_FAILED }
        assertTrue(exists("screen.settings.account"))
    }

    /** A-P10: without a project the logged-in app shows the empty state, and „Bauvorhaben anlegen“ opens the form. */
    @Test
    fun withoutAProjectTheEmptyStateShows() {
        logIn()
        runBlocking { services.repository.deleteProject(services.repository.project().id) }
        await { exists("screen.empty") }
        tap("empty.create")
        await { exists("screen.project.new") }
    }

    /** M10A-D40: a stored profile photo replaces the initials on Profil. */
    @Test
    fun theProfilePhotoReplacesTheInitials() {
        logIn()
        val bitmap = android.graphics.Bitmap.createBitmap(8, 8, android.graphics.Bitmap.Config.ARGB_8888)
        services.files.avatarFile().outputStream().use { bitmap.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, it) }
        runBlocking { services.repository.bumpAvatar() }
        tap("tab.profile")
        await { exists("avatar.photo") }
    }
}
