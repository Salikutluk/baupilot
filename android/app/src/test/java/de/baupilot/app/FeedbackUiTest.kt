package de.baupilot.app

import android.os.Looper
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.assertIsFocused
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextReplacement
import de.baupilot.BaupilotApplication
import de.baupilot.MainActivity
import de.baupilot.R
import de.baupilot.TestOfflineApplication
import de.baupilot.data.local.NewProject
import de.baupilot.data.local.SyncStateEntity
import de.baupilot.screens.FieldRules
import de.baupilot.screens.costs.FundingDraft
import de.baupilot.screens.costs.FundingSourceScreen
import de.baupilot.screens.costs.ExpenseDraft
import de.baupilot.screens.costs.ExpenseScreen
import de.baupilot.screens.projects.RegisterScreen
import de.baupilot.sync.SyncEngine
import de.baupilot.text
import java.time.Instant
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowToast

/** docs/ux-review-feedback.md FB-18b on the forms alone: the error on leaving and on save, focus, no call. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class FieldChecksScreenTest {
    @get:Rule
    val rule = createComposeRule()

    /** UX-Review 2 NV-4: the project name is part of the switcher label „…, aktuell <Projekt>“. */
    private fun headerShows(project: String) =
        rule.onAllNodes(hasContentDescription(project, substring = true)).fetchSemanticsNodes().isNotEmpty()
    private fun shows(text: String) = rule.onAllNodes(hasText(text)).fetchSemanticsNodes().isNotEmpty()

    private fun error(tag: String): String? = rule.onNodeWithTag(tag).fetchSemanticsNode().config.getOrNull(SemanticsProperties.Error)

    @Test
    fun registerShowsAnErrorWhenAFieldIsLeftAndAllOnSaveWithFocusOnTheFirst() {
        var calls = 0
        rule.setContent { RegisterScreen(onRegister = { _, _, _, _ -> calls++ }, sample = false) }
        // Nothing before a field was left.
        assertNull(error("register.first"))
        rule.onNodeWithTag("register.first").performClick()
        rule.onNodeWithTag("register.email").performClick()
        rule.waitForIdle()
        assertEquals(FieldRules.NAME, error("register.first"))
        // The field still has the focus it got: leaving one field marks only that one.
        assertNull(error("register.email"))
        // Valid input takes the error away at once.
        rule.onNodeWithTag("register.first").performTextReplacement("Erika")
        rule.waitForIdle()
        assertNull(error("register.first"))
        // Save: every remaining error shows, the focus goes to the first faulty field, nothing is sent.
        rule.onNodeWithTag("register.privacy").performClick()
        rule.onNodeWithTag("register.submit").performClick()
        rule.waitForIdle()
        assertEquals(0, calls)
        assertEquals(FieldRules.EMAIL, error("register.email"))
        assertEquals(FieldRules.PASSWORD, error("register.password"))
        // The password rule as a sentence takes the hint's place.
        assertFalse(shows(text(R.string.registrieren_password_hint)))
        rule.onNodeWithTag("register.email").assertIsFocused()
        rule.onNodeWithTag("register.email").performTextReplacement("erika@beispiel.de")
        rule.onNodeWithTag("register.password").performTextReplacement("sicheres-pw-1")
        rule.waitForIdle()
        assertNull(error("register.email"))
        rule.onNodeWithTag("register.submit").performClick()
        assertEquals(1, calls)
    }

    @Test
    fun theSpokenLabelOfARequiredFieldHasNoStar() {
        // The drawn „ *“ is in the goldens (Registrieren, GalleryFeedback); TalkBack reads the label alone.
        rule.setContent { RegisterScreen(sample = false) }
        assertEquals(listOf("E-Mail"), rule.onNodeWithTag("register.email").fetchSemanticsNode().config[SemanticsProperties.ContentDescription])
    }

    @Test
    fun anEmptyExpenseNamesEachMissingFieldIncludingTheDate() {
        var saved = 0
        rule.setContent { ExpenseScreen(ExpenseDraft(listOf("", "", "", ""), null), emptyList(), onSave = { _, _ -> saved++ }) }
        rule.onNodeWithTag("costs.expense.save").performClick()
        rule.waitForIdle()
        assertEquals(0, saved)
        assertEquals(FieldRules.EXPENSE_TITLE, error("costs.expense.0"))
        assertNull(error("costs.expense.1"))
        assertEquals(FieldRules.AMOUNT_MISSING, error("costs.expense.2"))
        assertEquals(FieldRules.DATE, error("costs.expense.3"))
        rule.onNodeWithTag("costs.expense.0").assertIsFocused()
        rule.onNodeWithTag("costs.expense.2").performTextReplacement("zwölf")
        rule.waitForIdle()
        assertEquals(FieldRules.AMOUNT, error("costs.expense.2"))
    }

    @Test
    fun theFundingSourceNeedsATitleAndAnAmount() {
        val saved = mutableListOf<FundingDraft>()
        rule.setContent { FundingSourceScreen(FundingDraft.NEW, onSave = { saved += it }) }
        rule.onNodeWithTag("funding.drawn").performTextReplacement("viel")
        rule.onNodeWithTag("funding.save").performClick()
        rule.waitForIdle()
        assertTrue(saved.isEmpty())
        assertEquals(FieldRules.SOURCE_TITLE, error("funding.title"))
        assertEquals(FieldRules.AMOUNT_MISSING, error("funding.amount"))
        assertEquals(FieldRules.AMOUNT, error("funding.drawn"))
        rule.onNodeWithTag("funding.title").assertIsFocused()
        rule.onNodeWithTag("funding.title").performTextReplacement("Sparkasse")
        rule.onNodeWithTag("funding.amount").performTextReplacement("442.000")
        rule.onNodeWithTag("funding.drawn").performTextReplacement("")
        rule.onNodeWithTag("funding.save").performClick()
        assertEquals(listOf("Sparkasse"), saved.map { it.title })
    }
}

/** FB-17, FB-18b, FB-19 through [MainActivity]: a real project (empty lists, sync status) and the demo (neither). */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class FeedbackUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private val services get() = (RuntimeEnvironment.getApplication() as BaupilotApplication).services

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

    private fun openRealProject() {
        runBlocking {
            services.repository.ensureSeeded()
            services.repository.createProject("pnew", NewProject("Haus", "Lindenweg 3", "März 2027", "Massiv"), null, null)
        }
        tap("login.submit")
        await { headerShows("Haus · Lindenweg 3") }
    }

    private fun pending() = runBlocking { services.database.outbox().all().count { it.state.name == "PENDING" } }

    @Test
    fun emptyListsOfARealProjectOfferTheNextStep() {
        openRealProject()
        tap("tab.documents")
        await { exists("documents.empty") }
        assertTrue(shows(text(R.string.empty_documents)))
        assertTrue(rule.onNodeWithTag("documents.empty.action").fetchSemanticsNode().config.contains(androidx.compose.ui.semantics.SemanticsActions.OnClick))

        tap("tab.inspections")
        tap("inspections.segment.defects")
        await { exists("defects.empty") }
        tap("defects.empty.action")
        await { exists("inspections.trade.earthworks") }

        tap("tab.home")
        tap("home.costs")
        await { exists("costs.empty") }
        assertTrue(shows(text(R.string.empty_costs)))
        tap("costs.empty.action")
        await { exists("screen.funding") }
        // UX-Review 2 NV-9: Finanzierung is pushed on the Kosten tab; back returns to its root.
        rule.activityRule.scenario.onActivity { it.onBackPressedDispatcher.onBackPressed() }
        await { exists("screen.costs") }
        tap("tab.home")
        await { exists("screen.home") }

        rule.onNode(hasContentDescription("Mitteilungen", substring = true) and hasClickAction()).performClick()
        await { exists("notifications.empty") }
        tap("notifications.empty.action")
        await { exists("screen.schedule") }
    }

    @Test
    fun aFieldErrorIsNoAlertAndNothingIsSaved() {
        openRealProject()
        tap("tab.home")
        tap("home.costs")
        tap("costs.add")
        await { exists("costs.expense.save") }
        val toasts = ShadowToast.shownToastCount()
        rule.onNodeWithTag("costs.expense.2").performTextReplacement("zwölf")
        tap("costs.expense.save")
        val error = { tag: String -> rule.onNodeWithTag(tag).fetchSemanticsNode().config.getOrNull(SemanticsProperties.Error) }
        assertEquals(FieldRules.EXPENSE_TITLE, error("costs.expense.0"))
        assertEquals(FieldRules.AMOUNT, error("costs.expense.2"))
        assertEquals(toasts, ShadowToast.shownToastCount())
        assertTrue(runBlocking { services.repository.costInputs() }.expenses.isEmpty())
    }

    @Test
    fun theBannerCountsTheWaitingChangesOnTheMainScreensOnly() {
        openRealProject()
        await { exists("sync.banner") }
        val count = pending()
        assertTrue(count > 0)
        assertTrue(shows(SyncText.banner(offline = false, pending = count)!!))
        // UX-Review 2: the Kosten tab root keeps the banner; a pushed screen (Profil) has none.
        tap("home.costs")
        await { exists("screen.costs") }
        assertTrue(exists("sync.banner"))
        tap("nav.avatar")
        await { exists("screen.profile") }
        assertFalse(exists("sync.banner"))
    }

    @Test
    fun profilShowsTheLastSyncOnlyInARealProject() {
        openRealProject()
        tap("nav.avatar")
        await { exists("profile.sync") }
        assertTrue(shows(SyncText.NEVER))
        val fiveMinutesAgo = Instant.parse("2026-12-18T08:55:00Z").toEpochMilli()
        runBlocking { services.database.state().put(SyncStateEntity(SyncEngine.LAST_SYNC_KEY, fiveMinutesAgo.toString())) }
        await { shows("Zuletzt synchronisiert vor 5 Min.") }
    }

    @Test
    fun theDemoHasNeitherBannerNorProfilLine() {
        tap("login.submit")
        await { exists("screen.home") }
        assertFalse(exists("sync.banner"))
        tap("nav.avatar")
        await { exists("screen.profile") }
        assertFalse(exists("profile.sync"))
    }
}

/** FB-17b offline: the banner says so, with the waiting changes. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp", application = TestOfflineApplication::class)
class FeedbackOfflineUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    @Test
    fun offlineTheBannerSaysTheChangesGoLater() {
        val services = (RuntimeEnvironment.getApplication() as BaupilotApplication).services
        runBlocking {
            services.repository.ensureSeeded()
            services.repository.createProject("pnew", NewProject("Haus", "Lindenweg 3", "März 2027", "Massiv"), null, null)
        }
        val exists = { tag: String -> rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty() }
        rule.waitUntil(10_000) { shadowOf(Looper.getMainLooper()).idle(); exists("login.submit") }
        rule.onNodeWithTag("login.submit").performClick()
        rule.waitUntil(10_000) { shadowOf(Looper.getMainLooper()).idle(); exists("sync.banner") }
        val count = runBlocking { services.database.outbox().all().count { it.state.name == "PENDING" } }
        assertTrue(rule.onAllNodes(hasText(SyncText.banner(offline = true, pending = count)!!)).fetchSemanticsNodes().isNotEmpty())
    }
}
