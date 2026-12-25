package de.baupilot.app

import android.app.AlertDialog
import android.content.Intent
import android.os.Looper
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasSetTextAction
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.assertTextEquals
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTextInput
import de.baupilot.BaupilotApplication
import de.baupilot.MainActivity
import de.baupilot.data.local.Converters
import de.baupilot.sync.SyncTable
import kotlinx.coroutines.runBlocking
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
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

/**
 * M9 W1, W2, W4–W8: each wired control through the real [RootActions] and the local store ([MainActivity] on the
 * Robolectric application). With `AppActions.None` the same controls stay without action (`PlaceholderUiTest`).
 */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "w411dp-h3000dp")
class M9ActionsUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private val services get() = (RuntimeEnvironment.getApplication() as BaupilotApplication).services

    private fun exists(tag: String): Boolean = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()

    private fun await(timeoutMillis: Long = 5_000, condition: () -> Boolean) {
        rule.waitUntil(timeoutMillis) {
            shadowOf(Looper.getMainLooper()).idle()
            condition()
        }
    }

    private fun awaitTag(tag: String) = await { exists(tag) }

    private fun tap(tag: String) {
        awaitTag(tag)
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    private fun logIn() = tap("login.submit").also { awaitTag("screen.home") }

    private fun fields(table: SyncTable, id: String): JsonObject? = runBlocking {
        services.database.records().get(table.id, id)?.let { Converters.stringToFields(it.fields) }
    }

    private fun field(table: SyncTable, id: String, key: String): String? =
        (fields(table, id)?.get(key) as? JsonPrimitive)?.contentOrNull

    private fun outgoing(): List<JsonObject> = runBlocking {
        val projectId = services.repository.project().id
        services.database.records().list(SyncTable.Outgoing.id, projectId).map { Converters.stringToFields(it.fields) }
    }

    private fun bell(label: String) =
        rule.onAllNodes(androidx.compose.ui.test.hasContentDescription(label)).fetchSemanticsNodes().isNotEmpty()

    private fun openCompare() {
        logIn()
        rule.onNode(hasText("Estrich") and hasClickAction()).performClick()
        tap("trade.compare")
        awaitTag("screen.compare.screed")
    }

    private fun openDefects() {
        logIn()
        tap("tab.inspections")
        tap("inspections.segment.defects")
        awaitTag("inspections.view.defects")
    }

    @Test
    fun w1SearchFiltersByTitleFirmAndMetaWithTheChip() {
        logIn()
        tap("tab.documents")
        rule.onNode(hasSetTextAction()).performTextInput("schmitt")
        await { !exists("documents.row.doc-offer-hahn") }
        assertTrue("firm (viewer issuer) matches", exists("documents.row.doc-contract-electrical"))
        assertEquals(1, rule.onAllNodesWithTag("documents.row.doc-contract-electrical").fetchSemanticsNodes().size)
        tap("documents.filter.offer")
        await { !exists("documents.row.doc-contract-electrical") }
        assertTrue(!exists("documents.row.doc-offer-wagner"))
    }

    @Test
    fun w2SwitchesAreStoredOnTheDevice() {
        logIn()
        tap("tab.profile")
        awaitTag("screen.profile")
        rule.onNodeWithContentDescription("Wochenrückblick").performClick()
        rule.onNodeWithContentDescription("Fristen & Termine").performClick()
        await { runBlocking { services.repository.preferences() } == mapOf("weeklyDigest" to true, "notifyDeadlines" to false) }
    }

    @Test
    fun w4ResolveMarksTheDefectResolvedAndItLeavesTheList() {
        openDefects()
        tap("ph.AbnMaengel.resolve.defect-shell-crack")
        // MA-22c: the confirmation with „Behoben am“ (today).
        tap("resolve.confirm")
        await { !exists("defect.defect-shell-crack") }
        assertEquals("resolved", field(SyncTable.Defects, "defect-shell-crack", "status"))
        assertNotNull(field(SyncTable.Defects, "defect-shell-crack", "resolvedAt"))
        assertEquals("demo", field(SyncTable.Defects, "defect-shell-crack", "resolvedBy"))
    }

    @Test
    fun w5DefectReminderWithoutFirmAddressOnlyHints() {
        openDefects()
        tap("ph.AbnMaengel.remind.defect-shell-crack")
        await { ShadowToast.getTextOfLatestToast() == RootToasts.NO_FIRM_EMAIL }
        assertEquals(emptyList<JsonObject>(), outgoing())
    }

    @Test
    fun w5OfferReminderQueuesAMailForTheFirm() {
        openCompare()
        tap("ph.Vergleich.remind")
        // MA-23a/c: the preview first, with the text of `composeMail`; only „Senden“ writes the row.
        await { exists("mail.preview") }
        val mail = FirmMail.compose(FirmMail.OFFER_REMINDER, "Bodenbau Lorenz", "Musterweg 12")!!
        rule.onNodeWithTag("mail.preview.subject").assertTextEquals(mail.subject)
        rule.onNodeWithTag("mail.preview.text").assertTextEquals(mail.content)
        assertEquals(emptyList<JsonObject>(), outgoing())
        tap("mail.preview.send")
        await { outgoing().isNotEmpty() }
        val row = outgoing().single()
        assertEquals(listOf("offer-reminder", "offer-lorenz", "firm-lorenz", "demo"), listOf("kind", "refId", "firmId", "createdBy").map {
            (row[it] as JsonPrimitive).content
        })
        await { ShadowToast.getTextOfLatestToast() == RootToasts.reminderQueued("Bodenbau Lorenz") }
    }

    @Test
    fun w6OpeningMarksReadAndMarkAllClearsTheBell() {
        logIn()
        rule.onNodeWithContentDescription("Mitteilungen, 2 neu").performClick()
        awaitTag("screen.notifications")
        tap("notification.notif-invoice-due")
        await { field(SyncTable.Notifications, "notif-invoice-due", "readAt") != null }
        assertEquals("false", field(SyncTable.Notifications, "notif-invoice-due", "unread"))
        // The row's target is the Dokumente tab; the bell on the overview now counts one.
        awaitTag("screen.documents")
        tap("tab.home")
        // The overview tab kept Mitteilungen on top; back shows the overview with its bell.
        if (exists("screen.notifications")) rule.activity.onBackPressedDispatcher.onBackPressed()
        await { bell("Mitteilungen, 1 neu") }
        rule.onNodeWithContentDescription("Mitteilungen, 1 neu").performClick()
        tap("ph.Mitteilungen.markall")
        await { field(SyncTable.Notifications, "notif-defect-overdue", "readAt") != null }
        rule.activity.onBackPressedDispatcher.onBackPressed()
        await { bell("Mitteilungen, 0 neu") }
    }

    @Test
    fun w7AwardAsksFirstThenAwardsLeavesTheOthersOpenAndQueuesTheAwardMail() {
        openCompare()
        tap("ph.Vergleich.award")
        val dialog = ShadowAlertDialog.getLatestAlertDialog()
        assertNotNull("system confirmation", dialog)
        assertEquals(emptyList<JsonObject>(), outgoing())
        dialog.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        // MA-23a: the award waits for „Senden“ in the preview.
        await { exists("mail.preview") }
        assertNull(field(SyncTable.Offers, "offer-wagner", "state"))
        tap("mail.preview.send")
        await { field(SyncTable.Offers, "offer-wagner", "state") == "awarded" }
        assertNull(field(SyncTable.Offers, "offer-hahn", "state"))
        assertNull(field(SyncTable.Offers, "offer-lorenz", "state"))
        assertEquals("Beauftragt", field(SyncTable.Trades, "screed", "statusLabel"))
        val mail = outgoing().single()
        assertEquals("award" to "firm-wagner", (mail["kind"] as JsonPrimitive).content to (mail["firmId"] as JsonPrimitive).content)
    }

    @Test
    fun ma23CancelledPreviewWritesNothing() {
        openCompare()
        tap("ph.Vergleich.award")
        ShadowAlertDialog.getLatestAlertDialog().getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        tap("mail.preview.cancel")
        await { !exists("mail.preview") }
        assertNull(field(SyncTable.Offers, "offer-wagner", "state"))
        assertEquals(emptyList<JsonObject>(), outgoing())
        tap("ph.Vergleich.remind")
        tap("mail.preview.cancel")
        await { !exists("mail.preview") }
        assertEquals(emptyList<JsonObject>(), outgoing())
    }

    @Test
    fun w7CancelledConfirmationChangesNothing() {
        openCompare()
        tap("ph.Vergleich.award")
        ShadowAlertDialog.getLatestAlertDialog().getButton(AlertDialog.BUTTON_NEGATIVE).performClick()
        rule.waitForIdle()
        assertEquals(null, field(SyncTable.Offers, "offer-wagner", "state"))
    }

    @Test
    fun w8AskOpensTheMailAppToTheFirm() {
        openCompare()
        tap("ph.Vergleich.ask")
        var intent: Intent? = null
        await {
            intent = shadowOf(rule.activity).nextStartedActivity
            intent != null
        }
        val mail = intent!!
        assertEquals(Intent.ACTION_SENDTO, mail.action)
        assertEquals("mailto", mail.data?.scheme)
        assertEquals(listOf("wagner@example.com"), mail.getStringArrayExtra(Intent.EXTRA_EMAIL)?.toList())
        assertTrue(mail.getStringExtra(Intent.EXTRA_SUBJECT)!!.contains("Estrichbau Wagner"))
    }
}
