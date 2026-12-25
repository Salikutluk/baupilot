package de.baupilot.app

import android.app.AlertDialog
import android.os.Looper
import android.widget.EditText
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import de.baupilot.BaupilotApplication
import de.baupilot.MainActivity
import de.baupilot.data.APPEARANCE_DARK
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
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

/** M10 open points without schema or visual changes: A-P5, W4 in Behobene Mängel, A-P3, Passwort ändern. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "w411dp-h3000dp")
class M10OpenPointsUiTest {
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

    private fun logIn() {
        tap("login.submit")
        await { exists("screen.home") }
    }

    private fun shown(text: String) = rule.onAllNodes(hasText(text)).fetchSemanticsNodes().isNotEmpty()

    private fun promptAnswer(text: String) {
        await { ShadowAlertDialog.getLatestAlertDialog() != null }
        val dialog = ShadowAlertDialog.getLatestAlertDialog() as AlertDialog
        dialog.window!!.decorView.findViewWithTag<EditText>(PROMPT_TAG).setText(text)
        dialog.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
        shadowOf(Looper.getMainLooper()).idle()
    }

    /** A-P5: the invoice hint shows the invoices (the fixture's invoice has no viewer or file). */
    @Test
    fun theDocumentsHintShowsTheInvoices() {
        logIn()
        tap("tab.documents")
        tap("ph.Dokumente.hint")
        await { exists("documents.row.doc-invoice-windows-2") && !exists("documents.row.doc-offer-wagner") }
    }

    /** W4 in N6: a defect resolved in the app heads „Behobene Mängel“; the fixture counts 3 earlier ones. */
    @Test
    fun aDefectResolvedInTheAppHeadsTheResolvedList() {
        logIn()
        tap("tab.inspections")
        tap("inspections.segment.defects")
        tap("ph.AbnMaengel.resolve.defect-shell-crack")
        // MA-22c: the confirmation with „Behoben am“ (today).
        tap("resolve.confirm")
        await { !exists("defect.defect-shell-crack") }
        tap("ph.AbnMaengel.resolved")
        await { exists("screen.defects.resolved") }
        val title = runBlocking { services.repository.resolvedDefectRows() }.first().first
        await { shown(title) && shown("4 behoben · 4 neueste") }
    }

    /** A-P3: Profil → Design stores the choice; the row names it. */
    @Test
    fun designStoresTheAppearance() {
        logIn()
        tap("tab.profile")
        tap("ph.Profil.row.5")
        await { ShadowAlertDialog.getLatestAlertDialog() != null }
        shadowOf(ShadowAlertDialog.getLatestAlertDialog()).clickOnItem(2)
        await { runBlocking { services.repository.appearance() } == APPEARANCE_DARK }
        await { shown("Dunkel") }
    }

    /** Konto → „Passwort ändern“: too short is refused; without a backend the change fails with a hint. */
    @Test
    fun passwordChangeAsksTwiceAndReports() {
        logIn()
        tap("tab.profile")
        tap("ph.Profil.card")
        tap("profile.edit.account")
        await { exists("screen.settings.account") }
        rule.onNode(hasText("Passwort ändern")).performClick()
        promptAnswer("alt-pw-123")
        promptAnswer("kurz")
        await { ShadowToast.getTextOfLatestToast() == RootToasts.PASSWORD_TOO_SHORT }
        rule.onNode(hasText("Passwort ändern")).performClick()
        promptAnswer("alt-pw-123")
        promptAnswer("neues-pw-123")
        await { ShadowToast.getTextOfLatestToast() == RootToasts.PASSWORD_FAILED }
        assertTrue(true)
        assertEquals(RootToasts.PASSWORD_FAILED, ShadowToast.getTextOfLatestToast())
    }
}
