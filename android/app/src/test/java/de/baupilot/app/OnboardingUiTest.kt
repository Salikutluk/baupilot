package de.baupilot.app

import android.os.Looper
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import de.baupilot.BaupilotApplication
import de.baupilot.MainActivity
import de.baupilot.data.local.NewProject
import de.baupilot.screens.ScreenCopy
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/**
 * docs/ux-review-onboarding.md through [MainActivity] and the real [RootActions]: the Zeitplan card (OB-35a/b), the
 * questions with question 6 (OB-36), the editable plan (OB-39), „Ihr Plan steht“ (OB-41a) and the Profil row (OB-35c).
 */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "w411dp-h3000dp")
class OnboardingUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private val repository get() = (RuntimeEnvironment.getApplication() as BaupilotApplication).services.repository

    private fun exists(tag: String) = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()
    /** UX-Review 2 NV-4: the project name is part of the switcher label „…, aktuell <Projekt>“. */
    private fun headerShows(project: String) =
        rule.onAllNodes(hasContentDescription(project, substring = true)).fetchSemanticsNodes().isNotEmpty()
    private fun shows(text: String) = rule.onAllNodes(hasText(text, substring = true)).fetchSemanticsNodes().isNotEmpty()

    private fun await(condition: () -> Boolean) = rule.waitUntil(10_000) {
        shadowOf(Looper.getMainLooper()).idle()
        condition()
    }

    private fun tap(tag: String) {
        await { exists(tag) }
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    private fun start(own: Boolean, tab: String) {
        if (own) runBlocking {
            repository.ensureSeeded()
            repository.createProject("pnew", NewProject("Haus", "Lindenweg 3", "März 2027", "Massiv"), null, null)
        }
        tap("login.submit")
        await { headerShows(if (own) "Haus · Lindenweg 3" else "Musterweg") }
        tap(tab)
    }

    @Test
    fun theCardLeadsThroughQuestionsAndPlanToTheFirstTrade() {
        start(own = true, tab = "tab.schedule")
        await { exists("schedule.house") }
        assertTrue(shows(ScreenCopy.HouseQuestions.CARD_TITLE))
        tap("schedule.house.answer")
        await { shows("Frage 1 von 6") }
        tap("house.option.0")
        tap("house.next")
        tap("house.option.0")
        tap("house.next")
        tap("house.option.1")
        tap("house.next")
        await { shows("Frage 4 von 5") }
        tap("house.next")
        await { shows("Frage 5 von 5") }
        assertTrue(shows(ScreenCopy.HouseQuestions.NOT_BEGUN))
        assertTrue(shows(ScreenCopy.HouseQuestions.RUNNING_NOW))
        // Rohbau runs now: Erdarbeiten before it is done afterwards.
        tap("house.progress.1")
        tap("house.next")
        await { exists("screen.house.plan") }
        assertTrue(shows("11 Gewerke"))
        assertTrue(shows("Mär – Apr 2027"))
        assertTrue(shows("Letztes Gewerk endet voraussichtlich"))

        // OB-39: Erdarbeiten optional, Photovoltaik from „+ Gewerk“.
        tap("house.plan.row.0")
        await { exists("house.choice") }
        assertTrue(shows(ScreenCopy.HouseQuestions.CHOOSE_EXCLUDED))
        tap("house.choice.1")
        await { shows("11 Gewerke · davon 1 optional") }
        tap("house.plan.add")
        await { exists("house.suggestion") }
        tap("house.suggestion.0")
        await { shows("12 Gewerke · davon 1 optional") }
        // Back to question 6 and forward again: the own choices stay.
        tap("nav.back")
        await { shows("Frage 5 von 5") }
        tap("house.next")
        await { shows("12 Gewerke · davon 1 optional") }

        tap("house.apply")
        await { exists("screen.house.done") }
        assertTrue(shows(ScreenCopy.HouseQuestions.DONE_TITLE))
        assertTrue(shows("Angebote für Rohbau einholen"))
        val trades = runBlocking { repository.trades() }
        assertEquals("done", trades.first { it.id == "earthworks" }.scheduleState)
        assertTrue("earthworks" in runBlocking { repository.optionalTrades() })
        assertTrue(trades.any { it.name == "Photovoltaik" })
        assertFalse(runBlocking { repository.houseQuestionsOpen() })

        tap("house.done.trade")
        await { exists("screen.trade.shell") }
        tap("nav.back")
        tap("tab.schedule")
        await { exists("screen.schedule") && !exists("schedule.house") }
    }

    @Test
    fun nichtMehrAnzeigenHidesTheCardForThisProject() {
        start(own = true, tab = "tab.schedule")
        await { exists("schedule.house") }
        tap("schedule.house.dismiss")
        await { !exists("schedule.house") }
        assertFalse(runBlocking { repository.houseQuestionsOpen() })
        assertTrue(runBlocking { repository.trades() }.size == 11)
    }

    @Test
    fun theDemoHasNeitherCardNorProfileRow() {
        start(own = false, tab = "tab.schedule")
        await { exists("screen.schedule") }
        assertFalse(exists("schedule.house"))
        tap("nav.avatar")
        await { exists("screen.profile") }
        assertFalse(exists("profile.house"))
    }

    @Test
    fun theProfileRowOpensTheQuestionsAlsoAfterApplying() {
        start(own = true, tab = "nav.avatar")
        runBlocking { repository.dismissHouseQuestions() }
        await { exists("profile.house") }
        assertTrue(shows(ScreenCopy.HouseQuestions.PROFILE_ROW))
        tap("profile.house")
        await { shows("Frage 1 von 6") }
        tap("nav.text")
        await { exists("screen.profile") }
    }
}
