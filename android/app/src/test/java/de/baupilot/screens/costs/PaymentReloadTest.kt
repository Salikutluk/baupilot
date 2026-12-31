package de.baupilot.screens.costs

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * „Abschlag“ is fed from AppData, which reloads after every write (BaupilotRoot, dataVersion). A reload that lands while
 * the form is open must not undo what was changed in it (CostsUiTest.dueInstallmentShowsOnTheOverviewAndInTheList,
 * flaky in the full run: „Entfernen“, then the late reload of the previous save put the due date back).
 */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "w411dp-h891dp")
class PaymentReloadTest {
    @get:Rule
    val rule = createComposeRule()

    private val stale = PaymentDraft("Nach Abnahme", false, "30 %", false, "18.12.2026", "27.11.2026")
    private val fresh = stale.copy(dueDate = "22.11.2026")

    private fun open(): Pair<(PaymentDraft) -> Unit, () -> PaymentDraft?> {
        var initial by mutableStateOf(stale)
        var saved: PaymentDraft? = null
        rule.setContent { PaymentScreen(initial, awardCents = 3680000L, firm = "Fensterbau Weber", onSave = { saved = it }) }
        return { draft: PaymentDraft -> initial = draft } to { saved }
    }

    @Test
    fun aReloadAfterAnEditKeepsTheEdit() {
        val (reload, saved) = open()
        rule.onNodeWithTag("payment.dueDate").performClick()
        rule.onNodeWithTag("date.clear").performClick()
        rule.waitForIdle()
        reload(fresh)
        rule.waitForIdle()
        rule.onNodeWithTag("payment.save").performClick()
        rule.waitForIdle()
        assertEquals("", saved()?.dueDate)
    }

    @Test
    fun aReloadBeforeAnyEditShowsTheNewValues() {
        val (reload, saved) = open()
        reload(fresh)
        rule.waitForIdle()
        rule.onNodeWithTag("payment.save").performClick()
        rule.waitForIdle()
        assertEquals(fresh, saved())
    }
}
