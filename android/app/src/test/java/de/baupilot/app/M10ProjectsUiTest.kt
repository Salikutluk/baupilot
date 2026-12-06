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

/** M10 N3: the project links of the Profil tab through [MainActivity]. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "w411dp-h3000dp")
class M10ProjectsUiTest {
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

    private fun openProfile() {
        tap("login.submit")
        await { exists("screen.home") }
        tap("tab.profile")
    }

    /** The project row opens „Bauvorhaben wechseln“; „Neues Bauvorhaben anlegen“ opens the form. */
    @Test
    fun projectRowOpensProjectsAndNew() {
        openProfile()
        tap("ph.Profil.row.0")
        await { exists("screen.projects") }
        tap("projects.new")
        await { exists("screen.project.new") }
        rule.onNodeWithContentDescription("Schließen").performClick()
        await { exists("screen.projects") && !exists("screen.project.new") }
    }

    /** „Beteiligte“ opens „Beteiligte einladen“. */
    @Test
    fun membersRowOpensInvite() {
        openProfile()
        tap("ph.Profil.row.1")
        await { exists("screen.project.invite") }
    }
}
