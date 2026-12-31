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
import de.baupilot.R
import de.baupilot.data.local.NewProject
import de.baupilot.text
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
@Config(qualifiers = "+w411dp-h3000dp")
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

    /** The picker field's value (its state description; the field itself is hidden from semantics). */
    private fun monthState(): String =
        rule.onNodeWithTag("house.month").fetchSemanticsNode().config[androidx.compose.ui.semantics.SemanticsProperties.StateDescription]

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
        assertTrue(shows(text(R.string.house_questions_card_title)))
        tap("schedule.house.answer")
        await { shows("Frage 1 von 8") }
        tap("house.option.0")
        tap("house.next")
        tap("house.option.0")
        tap("house.next")
        tap("house.option.1")
        tap("house.next")
        await { shows("Frage 4 von 7") }
        tap("house.next")
        // FE-1: the Baubeginn is preset from the project and stays untouched.
        await { shows("Frage 5 von 7") }
        val startBefore = runBlocking { repository.project() }.constructionStart
        tap("house.next")
        // FE-2: an Einzug in January of this year, long before the plan ends.
        await { shows("Frage 6 von 7") }
        assertEquals(text(R.string.house_questions_pick_month), monthState())
        tap("house.month")
        await { exists("month.0") }
        tap("month.0")
        tap("month.ok")
        await { monthState().startsWith("Januar ") }
        tap("house.next")
        await { shows("Frage 7 von 7") }
        assertTrue(shows(text(R.string.house_questions_not_begun)))
        assertTrue(shows(text(R.string.house_questions_running_now)))
        // Rohbau runs now: Erdarbeiten before it is done afterwards.
        tap("house.progress.1")
        tap("house.next")
        await { exists("screen.house.plan") }
        assertTrue(shows("11 Gewerke"))
        assertTrue(shows("Mär – Apr 2027"))
        assertTrue(shows("Letztes Gewerk endet voraussichtlich"))
        // FE-3: the plan ends after the Einzug.
        assertTrue(exists("house.plan.late"))
        assertTrue(shows("Ihr Zeitplan endet nach dem geplanten Einzug im Januar "))

        // OB-39: Erdarbeiten optional, Photovoltaik from „+ Gewerk“.
        tap("house.plan.row.0")
        await { exists("house.choice") }
        assertTrue(shows(text(R.string.house_questions_choose_excluded)))
        tap("house.choice.1")
        await { shows("11 Gewerke · davon 1 optional") }
        tap("house.plan.add")
        await { exists("house.suggestion") }
        tap("house.suggestion.0")
        await { shows("12 Gewerke · davon 1 optional") }
        // Back to question 8 and forward again: the own choices stay.
        tap("nav.back")
        await { shows("Frage 7 von 7") }
        tap("house.next")
        await { shows("12 Gewerke · davon 1 optional") }

        tap("house.apply")
        await { exists("screen.house.done") }
        assertTrue(shows(text(R.string.house_questions_done_title)))
        assertTrue(shows("Angebote für Rohbau einholen"))
        val trades = runBlocking { repository.trades() }
        assertEquals("done", trades.first { it.id == "earthworks" }.scheduleState)
        assertTrue("earthworks" in runBlocking { repository.optionalTrades() })
        assertTrue(trades.any { it.name == "Photovoltaik" })
        assertFalse(runBlocking { repository.houseQuestionsOpen() })
        // FE-1/FE-2: only the changed Einzug is written, as „Januar <Jahr>“.
        val project = runBlocking { repository.project() }
        assertTrue(project.moveIn, project.moveIn.matches(Regex("Januar \\d{4}")))
        assertEquals(startBefore, project.constructionStart)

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
        assertTrue(shows(text(R.string.house_questions_profile_row)))
        tap("profile.house")
        await { shows("Frage 1 von 8") }
        tap("nav.text")
        await { exists("screen.profile") }
    }
}
