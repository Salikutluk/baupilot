package de.baupilot.app

import android.os.Looper
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import de.baupilot.MainActivity
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/** M10 N4: the profile area through [MainActivity]. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "w411dp-h3000dp")
class M10ProfileUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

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

    /** „Bearbeiten“ opens „Profil bearbeiten“; the close button returns to Profil. */
    @Test
    fun editOpensProfileEditAndCloseReturns() {
        tap("login.submit")
        await { exists("screen.home") }
        tap("tab.profile")
        tap("ph.Profil.card")
        await { exists("screen.profile.edit") }
        rule.onNodeWithContentDescription("Schließen").performClick()
        await { exists("screen.profile") && !exists("screen.profile.edit") }
    }

    /** The note of „Profil bearbeiten“ opens Konto. */
    @Test
    fun noteOpensAccount() {
        tap("login.submit")
        await { exists("screen.home") }
        tap("tab.profile")
        tap("ph.Profil.card")
        tap("profile.edit.account")
        await { exists("screen.settings.account") }
    }

    /** M10 A-P1 (Fatih, 06.12.2026): „Alle“ at Benachrichtigungen and the row „Daten exportieren“ open their pages. */
    @Test
    fun notificationsAllAndExportRowOpenTheirPages() {
        tap("login.submit")
        await { exists("screen.home") }
        tap("tab.profile")
        tap("profile.notifications.all")
        await { exists("screen.settings.notifications") }
        rule.onNodeWithContentDescription("Zurück").performClick()
        await { exists("screen.profile") }
        tap("ph.Profil.row.6")
        await { exists("screen.settings.export") }
    }
}
