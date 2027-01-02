package de.baupilot.app

import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import de.baupilot.snapshot.TestAppData
import io.appwrite.exceptions.AppwriteException
import java.io.IOException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** docs/willkommen-und-bestaetigung.md WB-3: the reminder to confirm the e-mail address. */
@RunWith(RobolectricTestRunner::class)
class EmailReminderTest {
    @get:Rule
    val rule = createComposeRule()

    private fun exists(tag: String) = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()

    @Test
    fun onlyAnUnconfirmedAddressOfARealProjectShowsIt() {
        assertTrue(EmailReminder.shown(realProject = true, verified = false))
        assertFalse(EmailReminder.shown(realProject = true, verified = true))
        // Offline or an error: unknown, no strip.
        assertFalse(EmailReminder.shown(realProject = true, verified = null))
        // The demo project.
        assertFalse(EmailReminder.shown(realProject = false, verified = false))
    }

    @Test
    fun resendSaysWhatHappened() {
        assertEquals("Die E-Mail ist unterwegs.", RootToasts.verifyResult(null))
        assertEquals("Bitte später erneut versuchen.", RootToasts.verifyResult(AppwriteException("m", 429, "general_rate_limit_exceeded", "")))
        assertEquals("Bitte später erneut versuchen.", RootToasts.verifyResult(RuntimeException(AppwriteException("m", 429, "t", ""))))
        assertEquals(FailureTexts.OFFLINE, RootToasts.verifyResult(IOException("down")))
        assertEquals(FailureTexts.SERVER, RootToasts.verifyResult(AppwriteException("m", 503, "t", "")))
        assertEquals("Der Link konnte nicht angefordert werden.", RootToasts.verifyResult(AppwriteException("m", 400, "t", "")))
    }

    @Test
    fun theStripIsOnTheUebersichtOnlyAndASyncStripWins() {
        val data = TestAppData.load()
        var resent = 0
        var state by mutableStateOf(AppNavigationState(isLoggedIn = true))
        var sync by mutableStateOf<SyncStatus?>(null)
        var example by mutableStateOf<ExampleMode?>(null)
        val reminder = EmailReminder(onResend = { resent++ })
        rule.setContent {
            CompositionLocalProvider(LocalEmailReminder provides reminder, LocalSyncStatus provides sync, LocalExampleMode provides example) {
                BaupilotAppContent(state = state, onStateChange = { state = it }, data = data)
            }
        }
        assertTrue(exists("verify.banner"))
        rule.onNodeWithText("Bitte E-Mail-Adresse bestätigen.").assertExists()
        rule.onNodeWithTag("verify.resend").performClick()
        assertEquals(1, resent)

        // Another tab's root: no strip.
        state = state.select(AppTab.Schedule)
        rule.waitForIdle()
        assertFalse(exists("verify.banner"))
        state = state.select(AppTab.Home)
        rule.waitForIdle()
        assertTrue(exists("verify.banner"))

        // A sync strip takes its place.
        sync = SyncStatus(offline = true, pending = 0, lastSyncAt = null, clock = java.time.Clock.systemUTC())
        rule.waitForIdle()
        assertTrue(exists("sync.banner"))
        assertFalse(exists("verify.banner"))
        sync = null
        rule.waitForIdle()
        assertTrue(exists("verify.banner"))

        // Never with the example mode's strip.
        example = ExampleMode()
        rule.waitForIdle()
        assertTrue(exists("example.banner"))
        assertFalse(exists("verify.banner"))
    }
}
