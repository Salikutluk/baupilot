package de.baupilot.app

import android.os.Looper
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextReplacement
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

/** docs/ux-review-4.md UX4-A through [MainActivity] and the real [RootActions]: the Fertighaus path and the Hausanbieter. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "w411dp-h3000dp")
class UxReview4UiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private val repository get() = (RuntimeEnvironment.getApplication() as BaupilotApplication).services.repository

    private fun exists(tag: String) = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()
    private fun shows(text: String) = rule.onAllNodes(hasText(text, substring = true)).fetchSemanticsNodes().isNotEmpty()
    private fun headerShows(project: String) =
        rule.onAllNodes(hasContentDescription(project, substring = true)).fetchSemanticsNodes().isNotEmpty()

    private fun await(condition: () -> Boolean) = rule.waitUntil(10_000) {
        shadowOf(Looper.getMainLooper()).idle()
        condition()
    }

    private fun tap(tag: String) {
        await { exists(tag) }
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    private fun fertighaus() = runBlocking {
        repository.ensureSeeded()
        repository.createProject("pnew", NewProject("Haus", "Lindenweg 3", "März 2027", "Fertighaus"), null, null)
        repository.openFirstSteps("pnew")
    }

    @Test
    fun aFertighausAsksTheAusbaustufeFirstAndAppliesTheHausanbieter() {
        fertighaus()
        tap("login.submit")
        tap("home.firstSteps.1")
        await { shows("Frage 1 von 9") }
        assertTrue(shows(text(R.string.house_questions_q9_title)))
        assertTrue(shows(text(R.string.house_questions_later)))
        tap("house.option.1") // Technikfertig
        tap("house.next")
        await { shows("Frage 2 von 9") }
        assertTrue(shows(text(R.string.house_questions_q1_title)))
        // „Zurück“ from question 1 goes to the Fertighaus question with its answer.
        tap("nav.back")
        await { shows("Frage 1 von 9") }
        tap("house.next")
        for (option in listOf(1, 1, 0, 2)) {
            tap("house.option.$option")
            tap("house.next")
        }
        for (position in 6..9) {
            await { shows("Frage $position von 9") }
            tap("house.next")
        }
        await { exists("screen.house.plan") }
        assertTrue(shows("12 Gewerke · davon 1 optional"))
        assertTrue(shows("Bodenplatte"))
        assertTrue(shows(HouseQuestions.ASSEMBLY))
        tap("house.apply")
        await { exists("screen.house.done") }

        val provider = runBlocking { repository.provider() }!!
        assertEquals(Provider.NAME, provider.name)
        assertEquals(setOf("shell", "carpentry", "roofing", "windows", "electrical", "plumbing"), provider.trades)
    }

    @Test
    fun hausanbieterBearbeitenRenamesTheFirmInAllItsTrades() {
        fertighaus()
        runBlocking { repository.applyHousePlan(HouseAnswers.SAMPLE.copy(prefab = 0)) }
        tap("login.submit")
        await { headerShows("Haus · Lindenweg 3") }
        tap("home.trade.shell")
        await { exists("screen.trade.shell") }
        tap("ph.Gewerk.more")
        await { shows(text(R.string.m10_lists_menu_provider)) }
        assertFalse(shows(text(R.string.m10_lists_menu_firm)))
        tap("trade.menu.firm")
        await { exists("screen.trade.firm") }
        assertTrue(shows(text(R.string.m10_lists_provider_note)))
        assertTrue(rule.onAllNodes(hasText(text(R.string.m10_lists_firm_trade))).fetchSemanticsNodes().isEmpty())
        rule.onNodeWithTag("trade.firm.0").performTextReplacement("Musterhaus GmbH")
        tap("trade.firm.save")
        await { !exists("screen.trade.firm") }
        val offers = runBlocking { repository.offers(null) }.filter { it.meta.value == HouseQuestions.PROVIDER }
        assertEquals(4, offers.size)
        assertTrue(offers.all { it.firm == "Musterhaus GmbH" })
        assertEquals(listOf("Musterhaus GmbH"), runBlocking { repository.firms() }.map { it.name })
    }
}
