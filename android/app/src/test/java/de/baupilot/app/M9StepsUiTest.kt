package de.baupilot.app

import android.app.AlarmManager
import android.app.AlertDialog
import android.content.Context
import android.os.Looper
import android.widget.EditText
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTextInput
import de.baupilot.BaupilotApplication
import de.baupilot.MainActivity
import de.baupilot.capture.StepKeys
import de.baupilot.data.local.Converters
import de.baupilot.data.local.SyncStateEntity
import de.baupilot.sync.SyncTable
import java.time.Instant
import java.time.ZoneId
import kotlinx.coroutines.runBlocking
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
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

/** M9 W3, W12–W20 through [MainActivity], the real [RootActions] and the local store. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class M9StepsUiTest {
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
        // Only nodes inside a scrolling column can scroll; bars and the login form cannot.
        runCatching { node.performScrollTo() }
        node.performClick()
        rule.waitForIdle()
    }

    private fun logIn() = tap("login.submit").also { await { exists("screen.home") } }

    private fun openTrade(tradeId: String) {
        logIn()
        tap("tab.inspections")
        tap("inspections.trade.$tradeId")
    }

    /** The record of the step of [route]: its values and status. */
    private fun step(route: AppRoute): JsonObject? = runBlocking {
        val projectId = services.repository.project().id
        services.database.records().get(SyncTable.Steps.id, StepKeys.recordId(projectId, StepKeys.of(route)!!))
            ?.let { Converters.stringToFields(it.fields) }
    }

    private fun values(route: AppRoute): JsonObject? = step(route)?.get("values") as? JsonObject

    private fun promptAnswer(text: String) {
        val dialog = ShadowAlertDialog.getLatestAlertDialog() as AlertDialog
        dialog.window!!.decorView.findViewWithTag<EditText>(PROMPT_TAG).setText(text)
        dialog.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        shadowOf(Looper.getMainLooper()).idle()
    }

    @Test
    fun w3ReminderIsStoredAndSchedulesTheYearlyAlarm() {
        openTrade("electrical")
        tap("electrical.row.0.1")
        val route = AppRoute.InspectionCheck("electrical", "smoke")
        tap("smoke.reminder")
        await { values(route)?.get("reminder") == JsonPrimitive(false) }
        val alarms = shadowOf(RuntimeEnvironment.getApplication().getSystemService(Context.ALARM_SERVICE) as AlarmManager)
        assertNull(alarms.peekNextScheduledAlarm())
        tap("smoke.reminder")
        await { values(route)?.get("reminder") == JsonPrimitive(true) }
        await { alarms.peekNextScheduledAlarm() != null }
        // Today is 18.12.2026 (test clock); the reminder is a year later at 09:00 in Berlin.
        val expected = java.time.LocalDate.of(2027, 12, 18).atTime(9, 0).atZone(ZoneId.of("Europe/Berlin")).toInstant()
        assertEquals(expected.toEpochMilli(), alarms.peekNextScheduledAlarm()!!.triggerAtTime)
    }

    @Test
    fun w12TheStartIsStoredOnOpeningAndTheEndReadingAsTyped() {
        openTrade("plumbing")
        tap("overview.row.0.1")
        val route = AppRoute.InspectionCheck("plumbing", "pressure")
        await { values(route)?.get("startedAt") != null }
        val start = Instant.parse((values(route)!!["startedAt"] as JsonPrimitive).content)
        rule.onNodeWithTag("pressure.end").performTextInput("9,8")
        await { values(route)?.get("endBar") == JsonPrimitive("9,8") }
        assertEquals(start.toString(), (values(route)!!["startedAt"] as JsonPrimitive).content)
    }

    @Test
    fun w13TilesToggleHollowAndTheResultCounts() {
        openTrade("tiles")
        tap("overview.row.1.0")
        val route = AppRoute.InspectionRoom("tiles", "bath")
        tap("tiles.tile.tile-1")
        await { values(route)?.get("hollow") is JsonArray && (values(route)!!["hollow"] as JsonArray).size == 3 }
        assertEquals(JsonPrimitive("tile-1"), (values(route)!!["hollow"] as JsonArray).first())
        await { rule.onAllNodes(hasText("3 Fliesen klingen hohl")).fetchSemanticsNodes().isNotEmpty() }
    }

    @Test
    fun w14AWallChipPicksTheWall() {
        openTrade("painting")
        tap("overview.row.0.0")
        val route = AppRoute.InspectionRoom("painting", "living")
        tap("paint.wall.3")
        await { values(route)?.get("wall") == JsonPrimitive("West") }
        tap("step.ok")
        await { step(route)?.get("status") == JsonPrimitive("ok") }
        assertEquals(JsonPrimitive("West"), values(route)?.get("wall"))
    }

    @Test
    fun w15DaySixIsAskedStoredAndTheButtonMovesOn() {
        openTrade("screed")
        tap("overview.row.1.0")
        val route = AppRoute.InspectionCheck("screed", "readiness")
        tap("readiness.action")
        promptAnswer("34")
        await { (values(route)?.get("days") as? JsonObject)?.get("6") == JsonPrimitive(34) }
        await { rule.onAllNodes(hasText("Tag 7 eintragen")).fetchSemanticsNodes().isNotEmpty() }
    }

    @Test
    fun w16ElectricalDefectIsStoredBeforeTheFormOpens() {
        openTrade("electrical")
        tap("electrical.row.1.0")
        tap("step.defect")
        await { exists("screen.defect.new") }
        await { step(AppRoute.InspectionRoom("electrical", "kitchen"))?.get("status") == JsonPrimitive("defect") }
    }

    @Test
    fun w17ChipsFilterAndAlleSixOpensTheFloor() {
        openTrade("windows")
        await { exists("inspection.element.F1") }
        tap("ph.AbnElemente.chip.2")
        await { !exists("inspection.element.F1") }
        assertTrue(exists("inspection.element.F2"))
        tap("ph.AbnElemente.chip.1")
        await { exists("inspection.element.F8") && exists("inspection.element.F9") }
        assertFalse(exists("inspection.element.F2"))
        tap("ph.AbnElemente.chip.0")
        assertFalse(exists("inspection.element.F4"))
        tap("ph.AbnElemente.more.0")
        await { exists("inspection.element.F4") && exists("inspection.element.F6") }
        assertFalse(exists("inspection.element.F10"))
    }

    @Test
    fun w18ForgotAsksForTheEmailAndNeedsTheResetPage() {
        tap("login.forgot")
        promptAnswer("bauherr@example.com")
        // The Robolectric application has no backend and no reset page.
        await { ShadowToast.getTextOfLatestToast() == RootToasts.NOT_CONFIGURED }
    }

    @Test
    fun w19GoogleIsHiddenWithoutTheBuildFlag() {
        // UX-1: the test build has `baupilot.googleSignIn` off; LoginGoogleFlagTest covers the button with the flag on.
        await { exists("login.submit") }
        assertFalse(exists("ph.Login.apple"))
    }

    @Test
    fun w20AnOfferWhoseDocumentHasAFileOpensIt() {
        runBlocking {
            services.repository.ensureSeeded()
            val projectId = services.repository.project().id
            services.files.documentFile(projectId, "doc-offer-hahn").apply { parentFile?.mkdirs() }.writeBytes(TINY_PDF)
            val row = services.database.records().get(SyncTable.Documents.id, "doc-offer-hahn")!!
            val fields = JsonObject(Converters.stringToFields(row.fields) + ("fileId" to JsonPrimitive("doc-offer-hahn")))
            services.database.records().upsert(row.copy(fields = Converters.fieldsToString(fields)))
            // Like a pull: the store's data version moves on, so the app (perhaps loaded already) reloads (F3).
            val version = services.database.state().get("dataVersion")?.toLongOrNull() ?: 0L
            services.database.state().put(SyncStateEntity("dataVersion", (version + 1).toString()))
        }
        logIn()
        rule.onNode(hasText("Estrich") and androidx.compose.ui.test.hasClickAction()).performClick()
        // The row links its document once the reload has the file; tapping before would do nothing.
        await {
            rule.onAllNodes(androidx.compose.ui.test.hasTestTag("trade.offer.offer-hahn") and androidx.compose.ui.test.hasClickAction())
                .fetchSemanticsNodes().isNotEmpty()
        }
        tap("trade.offer.offer-hahn")
        await { exists("screen.pdf.document.doc-offer-hahn") }
    }
}
