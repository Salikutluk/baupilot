package de.baupilot.app

import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import de.baupilot.MainActivity
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * F2–F4 end to end through [RootActions] and the local store: "In Ordnung" stores the step, opens the next open
 * step, the element list follows the stored steps within the session (F3), and after the last step the flow returns
 * to the element list.
 */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h891dp")
class LiveDataUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private fun exists(tag: String): Boolean = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()

    private fun await(tag: String) = rule.waitUntil(timeoutMillis = 5_000) { exists(tag) }

    private fun tap(tag: String) {
        await(tag)
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    private fun openStep3() {
        tap("login.submit")
        tap("tab.inspections")
        tap("inspections.trade.windows")
        await("screen.inspection.windows")
        await("inspection.element.F8")
        rule.onNodeWithTag("inspection.element.F8").performScrollTo().performClick()
        await("screen.inspection.windows.F8.step.3")
    }

    @Test
    fun okOpensTheNextStepAndTheLastReturnsToTheElements() {
        openStep3()
        for (step in 3..5) {
            tap("ph.AbnPruefung.ok")
            await("screen.inspection.windows.F8.step.${step + 1}")
        }
        tap("ph.AbnPruefung.ok")
        await("screen.inspection.windows")
        // F2/F3: the stored steps count F8 as checked, without leaving the app.
        rule.waitUntil(timeoutMillis = 5_000) {
            rule.onAllNodesWithText("8 von 12 geprüft").fetchSemanticsNodes().isNotEmpty()
        }
    }

    @Test
    fun theElementListShowsTheNextStepAfterBack() {
        openStep3()
        tap("ph.AbnPruefung.ok")
        await("screen.inspection.windows.F8.step.4")
        rule.activity.onBackPressedDispatcher.onBackPressed()
        await("screen.inspection.windows")
        rule.waitUntil(timeoutMillis = 5_000) { rule.onAllNodesWithText("Schritt 4/6").fetchSemanticsNodes().isNotEmpty() }
    }
}
