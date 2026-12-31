package de.baupilot.app

import android.os.Looper
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import de.baupilot.BaupilotApplication
import de.baupilot.MainActivity
import de.baupilot.R
import de.baupilot.capture.DefectDraft
import de.baupilot.data.local.NewProject
import de.baupilot.screens.defectform.DefectFormScreen
import de.baupilot.screens.signoff.ProtocolReviewScreen
import de.baupilot.text
import java.time.LocalDate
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

/** docs/ux-review-maengel.md through [MainActivity]: Heute wichtig, the badge, the cards' actions and the review step. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class MaengelUiTest {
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

    private fun draft(id: String, deadline: LocalDate) = DefectDraft(
        id = id, tradeId = "earthworks", stepKey = null, elementId = null, title = "Mangel $id", description = "",
        severity = "Mittel", deadline = deadline, notifyByEmail = false, responsible = "",
    )

    @Test
    fun aRealProjectShowsHeuteWichtigTheBadgeAndResolvesEveryOpenCard() {
        runBlocking {
            services.repository.ensureSeeded()
            services.repository.createProject("pnew", NewProject("Haus", "Lindenweg 3", "März 2027", "Massiv"), null, null)
            // The test clock stands at 18.12.2026: one overdue, one later.
            services.repository.saveDefect(draft("df_" + "1".repeat(32), LocalDate.of(2026, 12, 10)))
            services.repository.saveDefect(draft("df_" + "2".repeat(32), LocalDate.of(2027, 1, 20)))
        }
        tap("login.submit")
        await { exists("home.important") }
        assertTrue(shows("Mangel überfällig: Mangel df_1"))
        assertFalse(exists("home.important.1"))
        assertTrue(rule.onAllNodes(hasTestTag("tab.inspections") and hasContentDescription("Prüfungen, 1 fällig")).fetchSemanticsNodes().isNotEmpty())

        tap("home.important.0")
        await { exists("ph.AbnMaengel.resolve.df_" + "2".repeat(32)) }
        assertTrue(exists("ph.AbnMaengel.remind.df_" + "2".repeat(32)))
        assertTrue(exists("ph.AbnMaengel.resolve.df_" + "1".repeat(32)))

        tap("ph.AbnMaengel.resolve.df_" + "1".repeat(32))
        await { exists("resolve.dialog") }
        assertTrue(shows(text(R.string.resolve_title)))
        // FE-6: the date field is one control („Behoben am, 18.12.2026“).
        assertTrue(rule.onAllNodes(hasContentDescription("18.12.2026", substring = true)).fetchSemanticsNodes().isNotEmpty())
        assertTrue(exists("resolve.photo.add"))
        tap("resolve.cancel")
        await { !exists("resolve.dialog") }
        tap("ph.AbnMaengel.resolve.df_" + "1".repeat(32))
        tap("resolve.confirm")
        await { !exists("ph.AbnMaengel.resolve.df_" + "1".repeat(32)) }
        assertEquals(1, runBlocking { services.repository.defects() }.size)
        // Nothing overdue any more: no card, no badge.
        tap("tab.home")
        await { exists("screen.home") && !exists("home.important") }
        assertFalse(rule.onAllNodes(hasContentDescription("Prüfungen, 1 fällig")).fetchSemanticsNodes().isNotEmpty())
    }

    @Test
    fun theDemoShowsCardBadgeAndActionsOnEveryOpenCard() {
        // docs/ux-review-2-demo.md DM-1 … DM-3: the demo shows „Heute wichtig“, the badge 2 and every card's actions.
        tap("login.submit")
        await { exists("screen.home") }
        assertTrue(exists("home.important"))
        assertTrue(rule.onAllNodes(hasContentDescription("Prüfungen, 2 fällig")).fetchSemanticsNodes().isNotEmpty())
        tap("tab.inspections")
        tap("inspections.segment.defects")
        await { exists("ph.AbnMaengel.resolve.defect-shell-crack") }
        assertTrue(exists("ph.AbnMaengel.resolve.defect-window-f2"))
        assertTrue(exists("ph.AbnMaengel.remind.defect-roof-verge"))
        tap("ph.AbnMaengel.resolve.defect-shell-crack")
        await { exists("resolve.dialog") }
        tap("resolve.cancel")
        await { !exists("resolve.dialog") }
        assertTrue(exists("ph.AbnMaengel.resolve.defect-shell-crack"))
    }
}

/** MA-16b and MA-22a on the screens alone. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class MaengelScreensTest {
    @get:Rule
    val rule = createComposeRule()

    private fun count(text: String) = rule.onAllNodes(hasText(text)).fetchSemanticsNodes().size

    @Test
    fun reviewShowsWhichSignaturesAreThereAndFinishes() {
        val model = de.baupilot.snapshot.TestAppData.load().signOffs.getValue("windows")
        var finished = 0
        rule.setContent { ProtocolReviewScreen(model, ownerSigned = false, craftsmanSigned = true, onBack = {}, onFinish = { finished++ }) }
        assertEquals(1, count(text(R.string.review_present)))
        assertEquals(1, count(text(R.string.review_missing)))
        assertEquals("13 geprüft", model.checked)
        assertEquals(1, count("${text(R.string.review_defects)} (1)"))
        rule.onNodeWithTag("review.finish").performClick()
        assertEquals(1, finished)
    }

    @Test
    fun vorlageEinfuegenFillsTheDescriptionFromTheChosenTemplate() {
        val form = de.baupilot.snapshot.TestAppData.load().defectForm
        rule.setContent {
            DefectFormScreen(model = form.copy(description = ""), loadTemplates = { ready -> ready(listOf("Riss" to "Riss im Putz.")) })
        }
        rule.onNodeWithTag("defect.template").performClick()
        rule.onNodeWithTag("defect.templates.0").performClick()
        assertEquals(1, count("Riss im Putz."))
    }
}
