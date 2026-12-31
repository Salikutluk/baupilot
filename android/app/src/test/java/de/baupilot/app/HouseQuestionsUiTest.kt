package de.baupilot.app

import android.os.Looper
import androidx.activity.ComponentActivity
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.AndroidComposeTestRule
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.assert
import androidx.compose.ui.test.onNodeWithText
import androidx.test.ext.junit.rules.ActivityScenarioRule
import de.baupilot.BaupilotApplication
import de.baupilot.MainActivity
import de.baupilot.R
import de.baupilot.TestHandwerkerApplication
import de.baupilot.capture.StepStatus
import de.baupilot.data.local.NewProject
import de.baupilot.inspection.SignatureStrokes
import de.baupilot.text
import kotlinx.coroutines.runBlocking
import kotlinx.serialization.json.JsonObject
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
import org.robolectric.shadows.ShadowToast

/** Live actions that record „Zeitplan übernehmen“ and then go on like [RootActions] does. */
private class HouseActions : AppActions {
    val applied = mutableListOf<HouseAnswers>()

    /** UX-33: this many applies fail before one succeeds. */
    var failures = 0
    override val live: Boolean get() = true

    override val mayPlan: Boolean get() = true

    override fun applyHouseAnswers(answers: HouseAnswers, onDone: (String?) -> Unit, onFailed: () -> Unit) {
        applied += answers
        if (failures-- > 0) onFailed() else onDone("shell")
    }

    override fun logIn(email: String, password: String, onSuccess: () -> Unit) = onSuccess()
    override fun signOut(onDone: () -> Unit) = Unit
    override fun recordStep(route: AppRoute, part: String?, status: StepStatus?, values: JsonObject) = Unit
    override fun capturePhoto(route: AppRoute, part: String?, fromGallery: Boolean) = Unit
    override fun saveDefect(draft: DefectFormValues, below: AppRoute?) = Unit
    override fun finishSignOff(inspectionId: String, strokes: SignatureStrokes, craftsman: SignatureStrokes?, onSuccess: () -> Unit) = Unit
    override fun importDocument(tradeId: String?, kind: String?, onStored: (String) -> Unit) = Unit
}

/** docs/haus-fragen.md: the questions after „Bauvorhaben anlegen“ (screen 65) and the plan (screen 66). */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class HouseQuestionsUiTest {
    private val actions = HouseActions()
    private val host = LinkHost(actions)

    @get:Rule
    val rule: AndroidComposeTestRule<ActivityScenarioRule<ComponentActivity>, ComponentActivity> = host.rule

    private fun exists(tag: String) = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()
    /** UX-Review 2 NV-4: the project name is part of the switcher label „…, aktuell <Projekt>“. */
    private fun headerShows(project: String) =
        rule.onAllNodes(hasContentDescription(project, substring = true)).fetchSemanticsNodes().isNotEmpty()
    private fun shows(text: String) = rule.onAllNodes(hasText(text, substring = true)).fetchSemanticsNodes().isNotEmpty()

    private fun tap(tag: String) {
        rule.waitUntil(5_000) { exists(tag) }
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    private fun start() {
        host.start(AppNavigationState().logIn().open(AppRoute.HouseQuestions))
        rule.waitUntil(5_000) { shows("Frage 1 von 8") }
    }

    @Test
    fun weiterWaitsForAnAnswerAndABasementSkipsQuestionTwo() {
        start()
        // UX-32: no title in the bar, „Weiter“ without an answer has no action.
        assertFalse(shows("Ihr Bauvorhaben"))
        rule.onNodeWithTag("house.next").assert(SemanticsMatcher.keyNotDefined(SemanticsActions.OnClick))
        tap("house.next")
        assertTrue("no answer, no next question", shows("Frage 1 von 8"))
        tap("house.option.0")
        tap("house.next")
        // UX-31, OB-36: with a basement only seven questions are asked; Dachform is the second of them.
        assertTrue(shows("Frage 2 von 7"))
        assertTrue(shows("Welche Dachform ist geplant?"))
        tap("nav.back")
        assertTrue(shows("Frage 1 von 7"))
        tap("house.option.1")
        assertTrue(shows("Frage 1 von 8"))
        tap("house.next")
        assertTrue(shows("Frage 2 von 8"))
        assertTrue(shows("Vergeben Sie die Erdarbeiten an eine eigene Firma?"))
        assertTrue(shows("Nein, macht die Rohbaufirma mit"))
    }

    @Test
    fun theAnswersGiveThePlanAndZeitplanUebernehmenAppliesThem() {
        start()
        for (option in listOf(1, 1, 0, 2)) {
            tap("house.option.$option")
            tap("house.next")
        }
        assertTrue(shows("Frage 5 von 8"))
        tap("house.extra.1.1")
        tap("house.next")
        // FE-1/FE-2: Baubeginn (the project's month) and Einzug, „Weiter“ always active.
        assertTrue(shows("Frage 6 von 8"))
        assertTrue(shows("Wann soll es losgehen?"))
        tap("house.next")
        assertTrue(shows("Frage 7 von 8"))
        assertTrue(shows("Wann möchten Sie einziehen?"))
        tap("house.next")
        // OB-36: question 8, not begun by default.
        assertTrue(shows("Frage 8 von 8"))
        assertTrue(shows(text(R.string.house_questions_progress_title)))
        assertTrue(shows("Zeitplan ansehen"))
        tap("house.next")
        rule.waitUntil(5_000) { exists("screen.house.plan") }
        assertTrue(shows("12 Gewerke · davon 2 optional"))
        assertTrue(shows("keine Erdarbeiten"))
        tap("house.apply")
        assertEquals(listOf(HouseAnswers.SAMPLE), actions.applied)
        // OB-41a: „Ihr Plan steht“, then the first open trade's page.
        rule.waitUntil(5_000) { exists("screen.house.done") }
        assertTrue(shows("Angebote für Rohbau einholen"))
        tap("house.done.trade")
        rule.waitUntil(5_000) { exists("screen.trade.shell") }
    }

    @Test
    fun aFailedApplyOffersARetry() {
        actions.failures = 1
        start()
        for (option in listOf(1, 1, 0, 2)) {
            tap("house.option.$option")
            tap("house.next")
        }
        repeat(4) { tap("house.next") }
        rule.waitUntil(5_000) { exists("screen.house.plan") }
        tap("house.apply")
        rule.waitUntil(5_000) { exists("house.apply.failed") }
        assertTrue(shows(text(R.string.house_questions_apply_failed)))
        assertTrue(shows(text(R.string.house_questions_retry)))
        tap("house.apply")
        rule.waitUntil(5_000) { exists("screen.house.done") }
        assertEquals(2, actions.applied.size)
    }

    @Test
    fun backFromThePlanKeepsTheAnswers() {
        start()
        for (option in listOf(0, 1, 0)) {
            tap("house.option.$option")
            tap("house.next")
        }
        repeat(4) { tap("house.next") }
        rule.waitUntil(5_000) { exists("screen.house.plan") }
        assertTrue(shows("Flachdach"))
        tap("nav.back")
        // UX-31, OB-36: with a basement the last question is the seventh asked.
        rule.waitUntil(5_000) { shows("Frage 7 von 7") }
    }

    @Test
    fun ueberspringenGoesHomeAndWritesNothing() {
        start()
        tap("house.option.1")
        tap("house.next")
        tap("house.skip")
        rule.waitUntil(5_000) { exists("screen.home") }
        assertTrue(actions.applied.isEmpty())
    }

    @Test
    fun spaeterOnTheFirstQuestionGoesHome() {
        start()
        // UX-34: question 1 has „Später“ instead of the arrow.
        assertFalse(exists("nav.back"))
        assertTrue(shows(text(R.string.house_questions_later)))
        tap("nav.text")
        rule.waitUntil(5_000) { exists("screen.home") }
        assertTrue(actions.applied.isEmpty())
    }
}

/** docs/haus-fragen.md through the real [RootActions]: „Als optional markieren“ / „Fest einplanen“ in the Gewerk menu. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class TradeOptionalUiTest {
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

    private fun openMenu(own: Boolean) {
        if (own) runBlocking {
            repository.ensureSeeded()
            repository.createProject("pnew", NewProject("Haus", "Lindenweg 3", "01.03.2026", "Massiv"), null, null)
        }
        tap("login.submit")
        await { headerShows(if (own) "Haus · Lindenweg 3" else "Musterweg") }
        val trade = if (own) "earthworks" else "screed"
        tap("home.trade.$trade")
        await { exists("screen.trade.$trade") }
        tap("ph.Gewerk.more")
        // A row without action merges into the menu's scrim in the merged tree.
        await { rule.onAllNodesWithTag("trade.menu.optional", useUnmergedTree = true).fetchSemanticsNodes().isNotEmpty() }
    }

    @Test
    fun theMenuMarksATradeOptionalAndBack() {
        openMenu(own = true)
        assertTrue(shows("Als optional markieren"))
        tap("trade.menu.optional")
        await { !exists("trade.menu") }
        assertEquals(RootToasts.OPTIONAL_ON, ShadowToast.getTextOfLatestToast())
        assertEquals(setOf("earthworks"), runBlocking { repository.optionalTrades() })
        assertEquals(10, runBlocking { repository.project() }.phase.total)

        tap("ph.Gewerk.more")
        await { shows("Fest einplanen") }
        tap("trade.menu.optional")
        await { ShadowToast.getTextOfLatestToast() == RootToasts.OPTIONAL_OFF }
        assertEquals(emptySet<String>(), runBlocking { repository.optionalTrades() })
    }

    @Test
    fun theZeitplanShowsTheOptionalLegendOnlyWithAnOptionalTrade() {
        runBlocking {
            repository.ensureSeeded()
            repository.createProject("pnew", NewProject("Haus", "Lindenweg 3", "01.03.2026", "Massiv"), null, null)
        }
        tap("login.submit")
        await { headerShows("Haus · Lindenweg 3") }
        tap("tab.schedule")
        await { exists("screen.schedule") }
        // docs/ux-review-zeitplan.md: the legend belongs to „Balken“.
        tap("schedule.view.bars")
        assertFalse(shows("Optional"))
        runBlocking { repository.setTradeOptional("carpentry", true) }
        await { shows("Optional") }
    }

    @Test
    fun theDemoKeepsTheRowWithoutAction() {
        openMenu(own = false)
        val row = rule.onNodeWithTag("trade.menu.optional", useUnmergedTree = true)
        rule.onNodeWithText("Als optional markieren", useUnmergedTree = true).assertExists()
        row.assert(SemanticsMatcher.keyNotDefined(SemanticsActions.OnClick))
        assertEquals(emptySet<String>(), runBlocking { repository.optionalTrades() })
    }
}

/** HF-A9 / docs/ux-review-rollen.md RO-24c: a Handwerker's menu has no „Als optional markieren“; nothing is written. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp", application = TestHandwerkerApplication::class)
class TradeOptionalRoleUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private val repository get() = (RuntimeEnvironment.getApplication() as BaupilotApplication).services.repository

    @Test
    fun aHandwerkerIsRefused() {
        runBlocking {
            repository.ensureSeeded()
            repository.createProject("pnew", NewProject("Haus", "Lindenweg 3", "01.03.2026", "Massiv"), null, null)
        }
        fun await(condition: () -> Boolean) = rule.waitUntil(10_000) {
            shadowOf(Looper.getMainLooper()).idle()
            condition()
        }
        fun tap(tag: String) {
            await { rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty() }
            rule.onNodeWithTag(tag).performClick()
            rule.waitForIdle()
        }
        tap("login.submit")
        tap("home.trade.earthworks")
        await { rule.onAllNodesWithTag("screen.trade.earthworks").fetchSemanticsNodes().isNotEmpty() }
        // DM-6 (decision G): a Handwerker has no trade menu at all, so no „Als optional markieren“.
        assertTrue(rule.onAllNodesWithTag("ph.Gewerk.more").fetchSemanticsNodes().isEmpty())
        assertEquals(emptySet<String>(), runBlocking { repository.optionalTrades() })
    }
}
