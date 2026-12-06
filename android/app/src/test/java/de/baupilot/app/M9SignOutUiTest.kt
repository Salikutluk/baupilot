package de.baupilot.app

import android.app.AlertDialog
import android.os.Looper
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import de.baupilot.BaupilotApplication
import de.baupilot.MainActivity
import de.baupilot.capture.CaptureResult
import de.baupilot.capture.StepCapture
import de.baupilot.capture.StepKeys
import de.baupilot.capture.StepStatus
import de.baupilot.sync.SyncTable
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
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

/** M9 S3 (R25): signing out deletes the device's data; captures not yet sent are only discarded after asking. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "w411dp-h3000dp")
class M9SignOutUiTest {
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

    private val key = "windows/element/F8/step/3"

    private fun stepId(): String = runBlocking { StepKeys.recordId(services.repository.project().id, key) }

    private fun step() = runBlocking { services.database.records().get(SyncTable.Steps.id, stepId()) }

    private fun capture(): String {
        tap("login.submit")
        await { exists("screen.home") }
        val result = runBlocking { services.repository.recordStep(StepCapture(key, "windows", StepStatus.OK)) }
        assertTrue(result is CaptureResult.Ok)
        val projectId = runBlocking { services.repository.project().id }
        services.files.newPhotoFile(projectId, "ph_1").apply { parentFile?.mkdirs() }.writeText("jpeg")
        return projectId
    }

    private fun signOut() {
        tap("tab.profile")
        tap("ph.Profil.row.7")
    }

    @Test
    fun withAnEmptyOutboxTheDeviceIsWipedAndReseeded() {
        val projectId = capture()
        runBlocking { services.database.outbox().all().forEach { services.database.outbox().deleteBySeq(it.seq) } }
        signOut()
        await { exists("login.submit") }
        await { step() == null }
        assertFalse(services.files.projectDir(projectId).exists())
        // The bundled fixture is back, as on a new install.
        assertEquals(projectId, runBlocking { services.repository.project().id })
        assertNull(ShadowAlertDialog.getLatestAlertDialog())
    }

    @Test
    fun unsentCapturesAreOnlyDiscardedAfterAsking() {
        capture()
        signOut()
        val dialog = ShadowAlertDialog.getLatestAlertDialog() as AlertDialog?
        await { ShadowAlertDialog.getLatestAlertDialog() != null }
        val ask = (dialog ?: ShadowAlertDialog.getLatestAlertDialog()) as AlertDialog
        assertEquals(RootToasts.UNSENT_TITLE, shadowOf(ask).title)
        ask.getButton(AlertDialog.BUTTON_NEGATIVE).performClick()
        shadowOf(Looper.getMainLooper()).idle()
        assertTrue("cancel keeps the session", exists("screen.profile"))
        assertNotNull(step())
        assertNotNull(services.auth.cachedUserId)

        tap("ph.Profil.row.7")
        await { ShadowAlertDialog.getLatestAlertDialog() !== ask }
        (ShadowAlertDialog.getLatestAlertDialog() as AlertDialog).getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        await { exists("login.submit") }
        await { step() == null }
        assertTrue(runBlocking { services.database.outbox().all() }.isEmpty())
    }
}
