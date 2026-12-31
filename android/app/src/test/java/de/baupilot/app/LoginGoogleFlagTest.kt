package de.baupilot.app

import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import de.baupilot.BuildConfig
import de.baupilot.screens.login.LoginScreen
import de.baupilot.snapshot.TestAppData
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/** UX-1: „Mit Google anmelden“ only with `baupilot.googleSignIn=true`; the default build hides it. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h891dp")
class LoginGoogleFlagTest {
    @get:Rule
    val rule = createComposeRule()

    @Test
    fun theDefaultBuildHasTheFlagOff() = assertFalse(BuildConfig.GOOGLE_SIGN_IN)

    @Test
    fun withoutTheFlagThereIsNoGoogleButton() {
        rule.setContent { LoginScreen(model = TestAppData.load().login, onGoogle = {}, showGoogle = false) }
        rule.onNodeWithTag("ph.Login.apple").assertDoesNotExist()
    }

    @Test
    fun withTheFlagTheButtonSignsIn() {
        var taps = 0
        rule.setContent { LoginScreen(model = TestAppData.load().login, onGoogle = { taps++ }, showGoogle = true) }
        rule.onNodeWithTag("ph.Login.apple").performClick()
        assertEquals(1, taps)
    }
}
