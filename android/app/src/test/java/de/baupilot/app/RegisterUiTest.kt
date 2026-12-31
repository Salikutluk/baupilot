package de.baupilot.app

import android.os.Looper
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTextClearance
import androidx.compose.ui.test.performTextInput
import de.baupilot.MainActivity
import org.junit.Assert.assertNull
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowToast

/** „Konto erstellen“ (screen 51): opened from Login, checks before the server, refusals as hints. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class RegisterUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private fun exists(tag: String) = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()

    private fun await(condition: () -> Boolean) = rule.waitUntil(5_000) {
        shadowOf(Looper.getMainLooper()).idle()
        condition()
    }

    private fun tap(tag: String) {
        await { exists(tag) }
        runCatching { rule.onNodeWithTag(tag).performScrollTo() }
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    private fun type(tag: String, text: String) {
        await { exists(tag) }
        rule.onNodeWithTag(tag).performTextClearance()
        rule.onNodeWithTag(tag).performTextInput(text)
    }

    private fun fill(password: String) {
        type("register.first", "Erika")
        type("register.last", "Muster")
        type("register.email", "erika@beispiel.de")
        type("register.password", password)
    }

    @Test
    fun theLoginLinkOpensTheFormAndAnmeldenReturns() {
        tap("ph.Login.create")
        await { exists("screen.register") }
        tap("register.login")
        await { exists("screen.login") && !exists("screen.register") }
    }

    @Test
    fun aShortPasswordIsRefusedBeforeTheServer() {
        tap("ph.Login.create")
        fill("kurz")
        tap("register.privacy")
        tap("register.submit")
        // docs/ux-review-feedback.md FB-18b: the rule stands under the field, no Toast.
        await {
            rule.onNodeWithTag("register.password").fetchSemanticsNode().config
                .getOrNull(androidx.compose.ui.semantics.SemanticsProperties.Error) == de.baupilot.screens.FieldRules.PASSWORD
        }
        assertNull(ShadowToast.getLatestToast())
    }

    @Test
    fun withoutConsentNothingHappensAndWithoutBackendAHintShows() {
        tap("ph.Login.create")
        fill("sicheres-pw-1")
        tap("register.submit")
        shadowOf(Looper.getMainLooper()).idle()
        assert(ShadowToast.getTextOfLatestToast() == null)
        tap("register.privacy")
        tap("register.submit")
        await { ShadowToast.getTextOfLatestToast() == RootToasts.NOT_CONFIGURED }
        assert(exists("screen.register"))
    }
}
