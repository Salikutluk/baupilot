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
 * docs/ux-review-2-erster-start.md through [MainActivity]: „Erste Schritte“ in a new real project (ES-1–ES-4) and the
 * example mode from Login and Konto erstellen (ES-5–ES-7); the demo shows neither.
 */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class FirstRunUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private val services get() = (RuntimeEnvironment.getApplication() as BaupilotApplication).services

    private fun exists(tag: String) = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()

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

    private fun newProject(open: Boolean = true) = runBlocking {
        services.repository.ensureSeeded()
        services.repository.createProject("pnew", NewProject("Haus", "Lindenweg 3", "März 2027", "Massiv"), null, null)
        if (open) services.repository.openFirstSteps("pnew")
    }

    @Test
    fun aNewProjectShowsTheStepsWhichOpenTheirTargets() {
        newProject()
        tap("login.submit")
        await { exists("home.firstSteps") }
        assertTrue(rule.onAllNodes(hasContentDescription("Erste Schritte, 0 von 4 erledigt")).fetchSemanticsNodes().isNotEmpty())
        assertTrue(rule.onAllNodes(hasContentDescription("Offen: Beteiligte einladen")).fetchSemanticsNodes().isNotEmpty())
        // ES-4: no Zeitplan card while the steps show.
        tap("tab.schedule")
        await { exists("screen.schedule") }
        assertFalse(exists("schedule.house"))
        tap("tab.home")
        // Step 1: the house questions; step 2: „Firma hinzufügen“ of Erdarbeiten; step 3: „Beteiligte einladen“.
        tap("home.firstSteps.1")
        await { shows("Frage 1 von 8") }
        rule.activityRule.scenario.onActivity { it.onBackPressedDispatcher.onBackPressed() }
        tap("home.firstSteps.2")
        await { exists("screen.trade.firm") }
        rule.activityRule.scenario.onActivity { it.onBackPressedDispatcher.onBackPressed() }
        tap("home.firstSteps.3")
        await { exists("screen.project.invite") }
    }

    @Test
    fun hidingRemovesTheStepsForGoodAndBringsBackTheZeitplanCard() {
        newProject()
        tap("login.submit")
        tap("home.firstSteps.hide")
        await { !exists("home.firstSteps") }
        assertEquals("hidden", runBlocking { services.database.state().get("firstSteps:pnew") })
        tap("tab.schedule")
        await { exists("schedule.house") }
    }

    @Test
    fun anAppliedPlanCountsAsTheFirstStep() {
        newProject()
        runBlocking { services.repository.applyHousePlan(HouseAnswers()) }
        tap("login.submit")
        await { exists("home.firstSteps") }
        assertTrue(rule.onAllNodes(hasContentDescription("Erledigt: Fragen zum Haus beantworten")).fetchSemanticsNodes().isNotEmpty())
        assertTrue(shows("1 von 4 erledigt"))
    }

    @Test
    fun anOlderOrJoinedProjectAndTheDemoShowNoSteps() {
        newProject(open = false)
        tap("login.submit")
        await { exists("screen.home") }
        assertFalse(exists("home.firstSteps"))
    }

    @Test
    fun theDemoShowsNoStepsNoStripNoBanner() {
        tap("login.submit")
        await { exists("screen.home") }
        assertFalse(exists("home.firstSteps"))
        assertFalse(exists("example.banner"))
        assertFalse(exists("sync.banner"))
    }

    @Test
    fun beispielAnsehenOpensTheExampleWithoutWritingAnything() {
        runBlocking { services.repository.ensureSeeded() }
        val before = runBlocking { services.database.records().projectIds() to services.database.outbox().all().size }
        tap("login.example")
        await { exists("example.banner") && exists("screen.home") }
        assertFalse(exists("home.firstSteps"))
        // ES-6: on every tab root, not on pushed pages.
        for (tab in listOf("tab.schedule", "tab.costs", "tab.inspections", "tab.documents")) {
            tap(tab)
            await { exists("example.banner") }
        }
        tap("tab.schedule")
        await { exists("screen.schedule") }
        tap("schedule.row.0")
        await { !exists("screen.schedule") && !exists("example.banner") }
        rule.activityRule.scenario.onActivity { activity -> activity.onBackPressedDispatcher.onBackPressed() }
        await { exists("example.banner") }
        // ES-7: the sheet shows only the example and „Eigenes Bauvorhaben anlegen“.
        tap("tab.home")
        tap("nav.project")
        await { exists("projects.sheet") }
        assertTrue(shows(text(R.string.first_run_sheet_sub)))
        assertTrue(shows(text(R.string.first_run_sheet_row_sub)))
        assertFalse(shows(text(R.string.projekte_invites)))
        rule.activityRule.scenario.onActivity { it.onBackPressedDispatcher.onBackPressed() }
        // Nothing was stored.
        assertEquals(before, runBlocking { services.database.records().projectIds() to services.database.outbox().all().size })
        // „Abmelden“ in Profil ends the example.
        tap("nav.avatar")
        tap("ph.Profil.row.7")
        await { exists("screen.login") }
        assertFalse(services.example.value)
    }

    @Test
    fun eigenesBauvorhabenAnlegenLeadsToKontoErstellen() {
        tap("login.example")
        tap("example.create")
        await { exists("screen.register") }
        assertFalse(services.example.value)
        // From Konto erstellen the example opens as well.
        tap("register.example")
        await { exists("example.banner") }
    }
}
