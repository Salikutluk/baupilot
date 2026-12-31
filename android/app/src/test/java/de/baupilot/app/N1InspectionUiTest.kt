package de.baupilot.app

import android.os.Looper
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import de.baupilot.BaupilotApplication
import de.baupilot.MainActivity
import de.baupilot.capture.StepKeys
import de.baupilot.sync.SyncTable
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertNotNull
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/**
 * M10 N1 (M10A-D49 ff.): with the provisional `fixtures/n1-content.json` the rows without a fixture route open their
 * checks, through [MainActivity], the real [RootActions] and the local store.
 */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class N1InspectionUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private val services get() = (RuntimeEnvironment.getApplication() as BaupilotApplication).services

    private fun exists(tag: String): Boolean = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()

    private fun await(tag: String) = rule.waitUntil(5_000) {
        shadowOf(Looper.getMainLooper()).idle()
        exists(tag)
    }

    private fun tap(tag: String) {
        await(tag)
        val node = rule.onNodeWithTag(tag)
        runCatching { node.performScrollTo() }
        node.performClick()
        rule.waitForIdle()
    }

    private fun back() {
        rule.activityRule.scenario.onActivity { it.onBackPressedDispatcher.onBackPressed() }
        rule.waitForIdle()
    }

    private fun openTrade(tradeId: String) {
        tap("login.submit")
        await("screen.home")
        tap("tab.inspections")
        tap("inspections.trade.$tradeId")
        await("screen.inspection.$tradeId")
    }

    @Test
    fun rohbauRowOpensItsCheckStepAndOkMovesOn() {
        openTrade("shell")
        tap("protocol.row.0.0")
        await("screen.inspection.shell.earthElectrode.step.1")
        tap("ph.AbnPruefung.ok")
        await("screen.inspection.shell.earthElectrode.step.2")
        val record = runBlocking {
            val projectId = services.repository.project().id
            val key = StepKeys.of(AppRoute.InspectionStep("shell", "earthElectrode", 1))!!
            services.database.records().get(SyncTable.Steps.id, StepKeys.recordId(projectId, key))
        }
        assertNotNull(record)
    }

    @Test
    fun windowF1OpensItsStep1() {
        openTrade("windows")
        tap("inspection.element.F1")
        await("screen.inspection.windows.F1.step.1")
    }

    @Test
    fun electricalRoomOpensElRaum() {
        openTrade("electrical")
        tap("electrical.row.1.1")
        await("screen.inspection.electrical.room.living")
    }

    /** Every row that gains a target from N1 (scripts/link-coverage.json), trade by trade, then back. */
    @Test
    fun everyN1RowOpensItsCheck() {
        val rows = mapOf(
            "shell" to listOf(
                "protocol.row.0.0" to "shell.earthElectrode.step.1",
                "protocol.row.0.1" to "shell.basementSealing.step.1",
                "protocol.row.1.1" to "shell.masonry.step.1",
                "protocol.row.1.2" to "shell.openings.step.1",
                "protocol.row.1.3" to "shell.lintels.step.1",
                "protocol.row.2.0" to "shell.reinforcement.step.1",
                "protocol.row.2.1" to "shell.deliveryNotes.step.1",
            ),
            "electrical" to listOf(
                "electrical.row.1.1" to "electrical.room.living",
                "electrical.row.1.2" to "electrical.room.bath",
                "electrical.row.2.0" to "electrical.protocol.step.1",
                "electrical.row.2.1" to "electrical.circuitList.step.1",
            ),
            "plumbing" to listOf(
                "overview.row.0.2" to "plumbing.insulation.step.1",
                "overview.row.1.0" to "plumbing.floorHeating.step.1",
                "overview.row.1.1" to "plumbing.heatPump.step.1",
                "overview.row.2.1" to "plumbing.room.guestWcKitchen",
            ),
            "screed" to listOf(
                "overview.row.0.0" to "screed.height.step.1",
                "overview.row.0.1" to "screed.edgeStrip.step.1",
                "overview.row.0.3" to "screed.cracks.step.1",
            ),
            "tiles" to listOf(
                "overview.row.0.0" to "tiles.showerSealing.step.1",
                "overview.row.0.1" to "tiles.wallSealing.step.1",
                "overview.row.1.1" to "tiles.room.guestWc",
                "overview.row.1.2" to "tiles.room.kitchen",
                "overview.row.1.3" to "tiles.room.hall",
                "overview.row.2.0" to "tiles.spareTiles.step.1",
            ),
            "painting" to listOf(
                "overview.row.0.1" to "painting.room.kitchen",
                "overview.row.0.2" to "painting.room.hall",
                "overview.row.1.0" to "painting.room.bedroom",
                "overview.row.1.1" to "painting.room.children",
                "overview.row.1.2" to "painting.room.bath",
            ),
            "windows" to listOf("F1", "F3", "F7", "F9").map { "inspection.element.$it" to "windows.$it.step.1" },
        )
        tap("login.submit")
        await("screen.home")
        tap("tab.inspections")
        for ((tradeId, links) in rows) {
            tap("inspections.trade.$tradeId")
            await("screen.inspection.$tradeId")
            for ((row, screen) in links) {
                tap(row)
                await("screen.inspection.$screen")
                back()
                await("screen.inspection.$tradeId")
            }
            if (tradeId == "windows") {
                // F4–F6 are behind „Alle 6“ (M9 W17).
                tap("ph.AbnElemente.more.0")
                for (id in listOf("F4", "F5", "F6")) {
                    tap("inspection.element.$id")
                    await("screen.inspection.windows.$id.step.1")
                    back()
                    await("screen.inspection.windows")
                }
            }
            back()
            await("inspections.view.trades")
        }
    }
}
