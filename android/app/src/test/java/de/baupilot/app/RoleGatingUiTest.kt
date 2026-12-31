package de.baupilot.app

import android.os.Looper
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.assert
import androidx.compose.ui.test.assertTextEquals
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import de.baupilot.BaupilotApplication
import de.baupilot.MainActivity
import de.baupilot.R
import de.baupilot.TestHandwerkerApplication
import de.baupilot.TestInvitedHandwerkerApplication
import de.baupilot.data.DocumentDetails
import de.baupilot.data.local.NewProject
import de.baupilot.screens.documents.DocumentDetailsScreen
import de.baupilot.text
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

private val disabled = SemanticsMatcher.keyIsDefined(SemanticsProperties.Disabled)
private val noClick = SemanticsMatcher.keyNotDefined(SemanticsActions.OnClick)

/** docs/ux-review-rollen.md RO-24b/c: a Handwerker in a real project (the demo and an unknown role keep everything). */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp", application = TestHandwerkerApplication::class)
class RoleGatingUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private fun await(condition: () -> Boolean) = rule.waitUntil(10_000) {
        shadowOf(Looper.getMainLooper()).idle()
        condition()
    }

    private fun exists(tag: String) = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()

    private fun tap(tag: String) {
        await { exists(tag) }
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    private fun logInToRealProject() {
        val repository = (RuntimeEnvironment.getApplication() as BaupilotApplication).services.repository
        runBlocking {
            repository.ensureSeeded()
            repository.createProject("pnew", NewProject("Haus", "Lindenweg 3", "01.03.2026", "Massiv"), null, null)
        }
        tap("login.submit")
    }

    @Test
    fun zeitplanLocksAddWithTheLineBelowTheBar() {
        logInToRealProject()
        tap("tab.schedule")
        await { exists("schedule.add.locked") }
        rule.onNodeWithTag("schedule.add.locked").assertTextEquals(RootToasts.TRADE_ADD_FORBIDDEN)
        rule.onNodeWithTag("schedule.add").assert(disabled).assert(noClick)
    }

    /** docs/ux-review-2-navigation.md NV-2/NV-A2: a Handwerker sees four tabs, no Kosten row, and none under the switcher sheet. */
    @Test
    fun aHandwerkerHasFourTabsWithoutKosten() {
        logInToRealProject()
        await { exists("screen.home") }
        listOf("tab.home", "tab.schedule", "tab.inspections", "tab.documents").forEach { assertTrue(it, exists(it)) }
        assertTrue(!exists("tab.costs") && !exists("home.costs"))
        tap("nav.project")
        await { exists("projects.sheet") }
        assertTrue(!exists("home.costs"))
    }

    /** docs/ux-review-2-demo.md DM-6 (decision G): no „Firma hinzufügen“, so the menu is empty and „…“ goes (RO-24c). */
    @Test
    fun aHandwerkerHasNoTradeMenu() {
        logInToRealProject()
        tap("home.trade.earthworks")
        await { exists("screen.trade.earthworks") }
        assertTrue(!exists("ph.Gewerk.more"))
        assertTrue(!exists("trade.menu"))
    }

    @Test
    fun withUnknownMembersTheFormStays() {
        // NoProjectService refuses `members`: unknown, so the form stays as today (RO-24a).
        logInToRealProject()
        tap("nav.avatar")
        tap("ph.Profil.row.1")
        await { exists("invite.email") }
        assertTrue(!exists("invite.locked"))
    }
}

/** RO-24d: someone who did not create the project sees the line instead of the invitation form. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp", application = TestInvitedHandwerkerApplication::class)
class InviteCreatorUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    @Test
    fun theLineReplacesTheForm() {
        val repository = (RuntimeEnvironment.getApplication() as BaupilotApplication).services.repository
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
        tap("nav.avatar")
        tap("ph.Profil.row.1")
        await { rule.onAllNodesWithTag("invite.locked").fetchSemanticsNodes().isNotEmpty() }
        rule.onNodeWithTag("invite.locked").assertTextEquals(RootToasts.INVITE_FORBIDDEN)
        rule.onNodeWithTag("invite.email").assertDoesNotExist()
        rule.onNodeWithTag("invite.send").assertDoesNotExist()
        rule.onNodeWithText("Anna Berger").assertExists()
    }
}

/** RO-24b „Angebot mit Preis“ and RO-24f: the screens with the lock / role line. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h891dp")
class RoleLinesTest {
    @get:Rule
    val rule = createComposeRule()

    @Test
    fun aLockedOfferPriceIsDisabledWithTheLine() {
        rule.setContent {
            DocumentDetailsScreen(
                details = DocumentDetails("offer", null), trades = emptyList(), onClose = {}, onSave = {},
                offerLocked = RootToasts.OFFER_PRICE_FORBIDDEN,
            )
        }
        rule.onNodeWithTag("document.details.note").assertTextEquals(RootToasts.OFFER_PRICE_FORBIDDEN)
        rule.onNodeWithText("Angebote mit Preis eintragen können Bauherr und Bauleitung.").assertExists()
    }

    @Test
    fun theRoleLineFollowsTheChoice() {
        rule.setContent { de.baupilot.screens.projects.InviteScreen(members = emptyList()) }
        rule.onNodeWithText(text(R.string.projekte_role_lines_3)).assertExists()
        rule.onNodeWithText("Bauherr").performClick()
        rule.onNodeWithText("Plant mit Ihnen Gewerke, Kosten und Budget.").assertExists()
        rule.onNodeWithText("Bauleitung").performClick()
        rule.onNodeWithText("Plant Gewerke und Termine, trägt Kosten und Angebote ein.").assertExists()
        rule.onNodeWithText(text(R.string.projekte_role_lines_1)).assertDoesNotExist()
    }
}

/** DM-6 (decision G): the trade menu for a non-lead role has no entry at all, „Firma hinzufügen“ included. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class TradeMenuRoleTest {
    @get:Rule
    val rule = createComposeRule()

    /** RO-24c for Eigenleistung (screen 58): without a lead role „…“ goes, as on the Gewerk screen. */
    @Test
    fun selfTradeWithoutLeadHasNoMore() {
        val self = de.baupilot.snapshot.TestAppData.load().selfTrades.values.first()
        rule.setContent { de.baupilot.screens.costs.SelfTradeScreen(self, onBack = {}, onMore = {}, showMore = false) }
        rule.waitForIdle()
        assertTrue(rule.onAllNodesWithTag("screen.trade.${self.tradeId}").fetchSemanticsNodes().isNotEmpty())
        assertTrue(rule.onAllNodesWithTag("ph.Gewerk.more").fetchSemanticsNodes().isEmpty())
    }

    @Test
    fun withoutLeadTheMenuIsEmpty() {
        rule.setContent { de.baupilot.screens.m10.TradeMenu(onDates = {}, onFirm = {}, onDismiss = {}, lead = false) }
        for (entry in listOf("done", "self", "optional", "dates", "firm", "delete")) {
            assertTrue(entry, rule.onAllNodesWithTag("trade.menu.$entry").fetchSemanticsNodes().isEmpty())
        }
    }
}
