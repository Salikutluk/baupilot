package de.baupilot.app

import android.app.AlertDialog
import android.os.Looper
import androidx.compose.ui.test.assertTextEquals
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import de.baupilot.BaupilotApplication
import de.baupilot.MainActivity
import de.baupilot.R
import de.baupilot.TestOpenInvitationApplication
import de.baupilot.data.local.NewProject
import de.baupilot.text
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowAlertDialog
import org.robolectric.shadows.ShadowToast

/** „Beteiligte einladen“: an open invitation can be changed (the form is filled) and withdrawn. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "w411dp-h3000dp", application = TestOpenInvitationApplication::class)
class InvitationChangeUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private val app get() = RuntimeEnvironment.getApplication() as TestOpenInvitationApplication

    private fun exists(tag: String) = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()

    private fun await(condition: () -> Boolean) = rule.waitUntil(10_000) {
        shadowOf(Looper.getMainLooper()).idle()
        condition()
    }

    private fun tap(tag: String) {
        await { exists(tag) }
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    private fun openInvite() {
        val repository = (app as BaupilotApplication).services.repository
        runBlocking {
            repository.ensureSeeded()
            repository.createProject("pnew", NewProject("Haus", "Lindenweg 3", "01.03.2026", "Massiv"), null, null)
        }
        tap("login.submit")
        tap("nav.avatar")
        tap("ph.Profil.row.1")
        await { exists("invite.member.1") }
    }

    private fun choose(item: Int) {
        await { ShadowAlertDialog.getLatestAlertDialog()?.isShowing == true }
        shadowOf(ShadowAlertDialog.getLatestAlertDialog()).clickOnItem(item)
        shadowOf(Looper.getMainLooper()).idle()
    }

    @Test
    fun changeFillsTheFormWithTheInvitation() {
        openInvite()
        tap("invite.member.1")
        choose(0)
        await { exists("invite.replacing") }
        rule.onNodeWithTag("invite.replacing").assertTextEquals(text(R.string.projekte_invite_replacing, "anna.berger@example.com"))
        // The row and the filled e-mail field.
        assertEquals(2, rule.onAllNodesWithText("anna.berger@example.com", substring = false).fetchSemanticsNodes().size)
        rule.onNodeWithText(text(R.string.projekte_role_lines_2)).assertExists()
    }

    @Test
    fun withdrawAsksFirstAndRemovesTheInvitation() {
        openInvite()
        tap("invite.member.1")
        choose(2)
        await { (ShadowAlertDialog.getLatestAlertDialog() as? AlertDialog)?.getButton(AlertDialog.BUTTON_POSITIVE) != null }
        (ShadowAlertDialog.getLatestAlertDialog() as AlertDialog).getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        await { ShadowToast.getTextOfLatestToast() == RootToasts.INVITE_CANCELLED }
        assertEquals(listOf("m1"), app.cancelled.toList())
        await { !exists("invite.member.1") }
    }

    @Test
    fun theOwnRowHasNoChoices() {
        openInvite()
        tap("invite.member.0")
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(null, ShadowAlertDialog.getLatestAlertDialog())
    }
}
