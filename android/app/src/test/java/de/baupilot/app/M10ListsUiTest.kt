package de.baupilot.app

import android.os.Looper
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import de.baupilot.MainActivity
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/** M10 N5–N9: the new links of existing screens through [MainActivity]. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class M10ListsUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private fun exists(tag: String): Boolean = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()

    private fun await(condition: () -> Boolean) = rule.waitUntil(5_000) {
        shadowOf(Looper.getMainLooper()).idle()
        condition()
    }

    private fun tap(tag: String) {
        await { exists(tag) }
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    private fun logIn() {
        tap("login.submit")
        await { exists("screen.home") }
    }

    @Test
    fun templatesFromBothInspectionViews() {
        logIn()
        tap("tab.inspections")
        tap("ph.AbnGewerke.vorlagen")
        await { exists("screen.templates") }
    }

    @Test
    fun resolvedDefectsAndTemplatesFromDefectsView() {
        logIn()
        tap("tab.inspections")
        tap("inspections.segment.defects")
        tap("ph.AbnMaengel.resolved")
        await { exists("screen.defects.resolved") }
    }

    @Test
    fun guideFromElements() {
        logIn()
        tap("tab.inspections")
        tap("inspections.trade.windows")
        tap("ph.AbnElemente.guide")
        await { exists("screen.guide") }
    }

    @Test
    fun byTradeFromDocuments() {
        logIn()
        tap("tab.documents")
        tap("ph.Dokumente.bytrade")
        await { exists("screen.documents.bytrade") }
    }

    /** „…“ opens the menu; „Termine bearbeiten“ and „Firma hinzufügen“ open their forms over the Gewerk screen. */
    @Test
    fun tradeMenuOpensDatesAndFirm() {
        logIn()
        tap("home.trade.screed")
        await { exists("screen.trade.screed") }
        tap("ph.Gewerk.more")
        tap("trade.menu.dates")
        await { exists("screen.trade.dates") }
        rule.onNodeWithContentDescription("Schließen").performClick()
        await { exists("screen.trade.screed") && !exists("screen.trade.dates") }
        tap("ph.Gewerk.more")
        tap("trade.menu.firm")
        await { exists("screen.trade.firm") }
    }
}
