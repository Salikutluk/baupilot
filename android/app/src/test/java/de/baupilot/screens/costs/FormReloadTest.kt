package de.baupilot.screens.costs

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextReplacement
import de.baupilot.data.FundingRecord
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * As [PaymentReloadTest] for „Ausgabe“, „Geldquelle“ and „Eigenleistung“: AppData reloads after every write and pull
 * (BaupilotRoot, dataVersion), and a reload that lands while the form is open must not undo what was changed in it;
 * before any change the form shows the reloaded values.
 */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "w411dp-h891dp")
class FormReloadTest {
    @get:Rule
    val rule = createComposeRule()

    private fun save(tag: String) {
        rule.waitForIdle()
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    // „Ausgabe“

    private val expense = ExpenseDraft(listOf("Bauschaum", "OBI", "42,15 €", "12.12.2026"), null)
    private val expenseFresh = expense.copy(fields = listOf("Bauschaum", "OBI", "42,15 €", "15.12.2026"))

    private fun openExpense(): Pair<(ExpenseDraft) -> Unit, () -> List<String>?> {
        var initial by mutableStateOf(expense)
        var saved: List<String>? = null
        rule.setContent { ExpenseScreen(initial, trades = emptyList(), editing = true, onSave = { fields, _ -> saved = fields }) }
        return { draft: ExpenseDraft -> initial = draft } to { saved }
    }

    @Test
    fun expenseReloadAfterAnEditKeepsTheEdit() {
        val (reload, saved) = openExpense()
        rule.onNodeWithTag("costs.expense.1").performTextReplacement("Hornbach")
        rule.waitForIdle()
        reload(expenseFresh)
        save("costs.expense.save")
        assertEquals(listOf("Bauschaum", "Hornbach", "42,15 €", "12.12.2026"), saved())
    }

    @Test
    fun expenseReloadBeforeAnyEditShowsTheNewValues() {
        val (reload, saved) = openExpense()
        reload(expenseFresh)
        save("costs.expense.save")
        assertEquals(expenseFresh.fields, saved())
    }

    // „Geldquelle“

    private val source = FundingDraft(FundingRecord.LOAN, "Sparkasse Baudarlehen", "442.000 €", true, "", "3,45 %", "")
    private val sourceFresh = source.copy(drawn = "50.000 €")

    private fun openSource(): Pair<(FundingDraft) -> Unit, () -> FundingDraft?> {
        var initial by mutableStateOf(source)
        var saved: FundingDraft? = null
        rule.setContent { FundingSourceScreen(initial, onSave = { saved = it }) }
        return { draft: FundingDraft -> initial = draft } to { saved }
    }

    @Test
    fun sourceReloadAfterAnEditKeepsTheEdit() {
        val (reload, saved) = openSource()
        rule.onNodeWithTag("funding.amount").performTextReplacement("450.000")
        rule.waitForIdle()
        reload(sourceFresh)
        save("funding.save")
        assertEquals(source.copy(amount = "450.000"), saved())
    }

    @Test
    fun sourceReloadBeforeAnyEditShowsTheNewValues() {
        val (reload, saved) = openSource()
        reload(sourceFresh)
        save("funding.save")
        assertEquals(sourceFresh, saved())
    }

    // „Eigenleistung“

    private fun openSelf(): Pair<(Boolean, String) -> Unit, () -> Pair<Boolean, String>?> {
        var initial by mutableStateOf(false to "")
        var saved: Pair<Boolean, String>? = null
        rule.setContent { SelfPerformedScreen("Maler", initial.first, initial.second, onSave = { self, estimate -> saved = self to estimate }) }
        return { self: Boolean, estimate: String -> initial = self to estimate } to { saved }
    }

    @Test
    fun selfReloadAfterAnEditKeepsTheEdit() {
        val (reload, saved) = openSelf()
        rule.onNodeWithTag("trade.self.estimate").performTextReplacement("1.200")
        rule.waitForIdle()
        reload(true, "3.500 €")
        save("trade.self.save")
        assertEquals(false to "1.200", saved())
    }

    @Test
    fun selfReloadBeforeAnyEditShowsTheNewValues() {
        val (reload, saved) = openSelf()
        reload(true, "3.500 €")
        save("trade.self.save")
        assertEquals(true to "3.500 €", saved())
    }
}
