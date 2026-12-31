package de.baupilot.app

import androidx.compose.ui.test.assertCountEquals
import androidx.compose.ui.test.assertIsOff
import androidx.compose.ui.test.assertIsOn
import androidx.compose.ui.test.assertIsSelected
import androidx.compose.ui.test.assertContentDescriptionEquals
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import de.baupilot.MainActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * Runs on the JVM under Robolectric (D12 stage b). Identifiers are the §5.6 test tags. The display is the 411 x 891 dp
 * phone the screens are laid out for (Robolectric's default 320 x 470 dp pushes the pinned bottom controls off screen).
 */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h891dp")
class AppNavigationUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private fun exists(tag: String): Boolean = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()

    private fun awaitScreen(tag: String) {
        rule.waitUntil(timeoutMillis = 5_000) { exists(tag) }
        rule.onNodeWithTag(tag).assertExists()
    }

    private fun logIn() {
        awaitScreen("login.submit")
        rule.onNodeWithTag("login.submit").performClick()
        awaitScreen("screen.home")
    }

    private fun systemBack() {
        rule.activityRule.scenario.onActivity { it.onBackPressedDispatcher.onBackPressed() }
        rule.waitForIdle()
    }

    private val tabScreens = listOf(
        "tab.home" to "screen.home",
        "tab.schedule" to "screen.schedule",
        "tab.costs" to "screen.costs",
        "tab.inspections" to "screen.inspections",
        "tab.documents" to "screen.documents",
    )

    @Test
    fun loginLeadsToOverview() {
        awaitScreen("login.submit")
        rule.onNodeWithTag("login.submit").performClick()
        awaitScreen("screen.home")
        rule.onAllNodesWithTag("screen.login").assertCountEquals(0)
    }

    @Test
    fun tabBarSwitchesAllFiveTabs() {
        logIn()
        // Visit every tab, then return to the first one, so each switch is checked from a different tab.
        (tabScreens + tabScreens.first()).forEach { (tab, screen) ->
            rule.onNodeWithTag(tab).performClick()
            awaitScreen(screen)
            tabScreens.map { it.second }.filter { it != screen }.forEach { other ->
                rule.onAllNodesWithTag(other).assertCountEquals(0)
            }
        }
    }

    @Test
    fun pushHidesTabBarAndBackReturnsToRoot() {
        logIn()
        rule.onNodeWithContentDescription("Mitteilungen, 2 neu").performClick()
        awaitScreen("screen.notifications")
        tabScreens.forEach { (tab, _) -> rule.onAllNodesWithTag(tab).assertCountEquals(0) }
        rule.onNodeWithTag("nav.back").performClick()
        awaitScreen("screen.home")
        tabScreens.forEach { (tab, _) -> rule.onNodeWithTag(tab).assertExists() }
    }

    @Test
    fun systemBackPopsPushedRoute() {
        logIn()
        rule.onNodeWithContentDescription("Mitteilungen, 2 neu").performClick()
        awaitScreen("screen.notifications")
        systemBack()
        awaitScreen("screen.home")
        rule.onAllNodesWithTag("screen.notifications").assertCountEquals(0)
    }

    @Test
    fun documentTileOpensDocumentsTab() {
        logIn()
        rule.onNode(hasText("Angebote")).performClick()
        awaitScreen("screen.documents")
        rule.onNodeWithTag("tab.documents").assertIsSelected()
        rule.onAllNodesWithTag("screen.home").assertCountEquals(0)
    }

    @Test
    fun profileSwitchSurvivesTabSwitch() {
        logIn()
        rule.onNodeWithTag("nav.avatar").performClick()
        awaitScreen("screen.profile")
        rule.onNodeWithContentDescription("Wochenrückblick").assertIsOff()
        rule.onNodeWithContentDescription("Wochenrückblick").performClick()
        rule.onNodeWithContentDescription("Wochenrückblick").assertIsOn()
        rule.onNodeWithTag("nav.back").performClick()
        awaitScreen("screen.home")
        rule.onNodeWithTag("nav.avatar").performClick()
        awaitScreen("screen.profile")
        rule.onNodeWithContentDescription("Wochenrückblick").assertIsOn()
    }

    /** docs/ux-review-2-navigation.md NV-8: the avatar of every tab root pushes Profil without the bar; back returns. */
    @Test
    fun avatarOfEveryTabRootOpensProfile() {
        logIn()
        tabScreens.forEach { (tab, screen) ->
            rule.onNodeWithTag(tab).performClick()
            awaitScreen(screen)
            rule.onNodeWithTag("nav.avatar").assertContentDescriptionEquals("Profil, Max Mustermann").performClick()
            awaitScreen("screen.profile")
            tabScreens.forEach { (other, _) -> rule.onAllNodesWithTag(other).assertCountEquals(0) }
            systemBack()
            awaitScreen(screen)
        }
    }

    /** NV-7: the switcher opens the sheet over the tab root; system back closes it; „Neues Bauvorhaben anlegen“ opens 35. */
    @Test
    fun switcherOpensProjectsSheet() {
        logIn()
        rule.onNodeWithTag("tab.costs").performClick()
        awaitScreen("screen.costs")
        rule.onNodeWithTag("nav.project")
            .assertContentDescriptionEquals("Kosten, Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12").performClick()
        awaitScreen("projects.sheet")
        systemBack()
        rule.waitUntil(timeoutMillis = 5_000) { !exists("projects.sheet") }
        awaitScreen("screen.costs")
        rule.onNodeWithTag("nav.project").performClick()
        awaitScreen("projects.sheet")
        rule.onNodeWithTag("projects.new").performClick()
        awaitScreen("screen.project.new")
        rule.onAllNodesWithTag("projects.sheet").assertCountEquals(0)
    }

    /** NV-10: the Kosten row of the phase card selects the Kosten tab and pushes nothing. */
    @Test
    fun homeCostsRowSelectsCostsTab() {
        logIn()
        rule.onNodeWithTag("home.costs").performClick()
        awaitScreen("screen.costs")
        rule.onNodeWithTag("tab.costs").assertIsSelected()
        rule.onAllNodesWithTag("nav.back").assertCountEquals(0)
    }

    @Test
    fun backAtTabRootIsNotConsumed() {
        logIn()
        var consumed = true
        rule.activityRule.scenario.onActivity { consumed = it.onBackPressedDispatcher.hasEnabledCallbacks() }
        assertFalse("back must not be consumed at a tab root (R14)", consumed)
        var finishing = false
        rule.activityRule.scenario.onActivity {
            it.onBackPressedDispatcher.onBackPressed()
            finishing = it.isFinishing
        }
        assertTrue("the system default finishes the activity", finishing)
    }

    @Test
    fun stateSurvivesRecreation() {
        logIn()
        rule.onNodeWithTag("tab.schedule").performClick()
        awaitScreen("screen.schedule")
        rule.activityRule.scenario.recreate()
        awaitScreen("screen.schedule")
        rule.onAllNodesWithTag("screen.login").assertCountEquals(0)
        rule.onNodeWithTag("tab.schedule").assertExists()
    }

    @Test
    fun homeAllOpensTheSchedule() {
        // UX-6: „Alle“ next to „Als Nächstes benötigt“ opens the Zeitplan (as iOS); the FAB is in M8ActionsUiTest.
        logIn()
        rule.onNodeWithText("Alle").performClick()
        rule.waitForIdle()
        assertEquals(true, exists("screen.schedule"))
        rule.onAllNodesWithTag("screen.home").assertCountEquals(0)
    }
}
