package de.baupilot.app

import android.os.Looper
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextReplacement
import androidx.compose.ui.test.performTouchInput
import de.baupilot.BaupilotApplication
import de.baupilot.MainActivity
import de.baupilot.R
import de.baupilot.data.CostModel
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
import org.robolectric.shadows.ShadowAlertDialog
import org.robolectric.shadows.ShadowToast

/** docs/kosten-endpreis.md: Endpreis after the sign-off, an own expense and the budget, through the real [RootActions]. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class CostsUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private val services get() = (RuntimeEnvironment.getApplication() as BaupilotApplication).services
    private val repository get() = services.repository

    private fun exists(tag: String): Boolean = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()

    /** UX-Review 2 NV-4: the project name is part of the switcher label „…, aktuell <Projekt>“. */
    private fun headerShows(project: String) =
        rule.onAllNodes(hasContentDescription(project, substring = true)).fetchSemanticsNodes().isNotEmpty()
    private fun shows(text: String): Boolean = rule.onAllNodes(hasText(text, substring = true)).fetchSemanticsNodes().isNotEmpty()

    private fun await(condition: () -> Boolean) = rule.waitUntil(10_000) {
        shadowOf(Looper.getMainLooper()).idle()
        condition()
    }

    private fun tap(tag: String) {
        await { exists(tag) }
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    private fun type(tag: String, text: String) {
        await { exists(tag) }
        rule.onNodeWithTag(tag).performTextReplacement(text)
    }

    /** UX-5: the date field's picker, day [day] of the month it shows, „OK“. */
    private fun pickDay(tag: String, day: String) {
        tap(tag)
        await { exists("date.picker") }
        rule.onNode(hasText(day, substring = true) and hasClickAction() and hasAnyAncestor(hasTestTag("date.picker"))).performClick()
        tap("date.ok")
    }

    /** UX-8: the system confirmation before a delete; [confirm] taps „Löschen“, else „Abbrechen“. */
    private fun answerDelete(title: String, confirm: Boolean) {
        await { ShadowAlertDialog.getLatestAlertDialog()?.isShowing == true }
        val dialog = ShadowAlertDialog.getLatestAlertDialog() as android.app.AlertDialog
        assertEquals(title, shadowOf(dialog).title.toString())
        assertEquals(RootToasts.TRADE_DELETE_CONFIRM, dialog.getButton(android.app.AlertDialog.BUTTON_POSITIVE).text.toString())
        assertEquals("Abbrechen", dialog.getButton(android.app.AlertDialog.BUTTON_NEGATIVE).text.toString())
        dialog.getButton(if (confirm) android.app.AlertDialog.BUTTON_POSITIVE else android.app.AlertDialog.BUTTON_NEGATIVE).performClick()
        shadowOf(Looper.getMainLooper()).idle()
    }

    private fun summary() = runBlocking { CostModel.summary(repository.costInputs()) }

    @Test
    fun finalPriceAfterSignOffThenExpenseAndBudgetMakeTheForecast() {
        runBlocking {
            repository.ensureSeeded()
            repository.createProject("pnew", NewProject("Haus", "Lindenweg 3", "01.03.2026", "Massiv"), null, null)
        }
        tap("login.submit")
        await { headerShows("Haus · Lindenweg 3") }

        // Sign off Erdarbeiten; the sheet asks for the final price (no offer: empty, no hint).
        tap("tab.inspections")
        tap("inspections.trade.earthworks")
        // One checked step and a defect (as in OwnProjectUiTest) make the trade ready to sign.
        tap("project.inspection.pit")
        await { exists("screen.inspection.earthworks.pit.step.1") }
        tap("ph.AbnPruefung.ok")
        await { exists("screen.inspection.earthworks.pit.step.2") }
        tap("step.defect")
        tap("defect.save")
        await { exists("project.inspection.sign") }
        tap("project.inspection.sign")
        await { exists("sign.owner") }
        rule.onNodeWithTag("sign.owner").performTouchInput {
            down(Offset(width * 0.2f, height * 0.5f))
            moveTo(Offset(width * 0.8f, height * 0.5f))
            up()
        }
        tap("sign.finish")
        // MA-16b: „Protokoll prüfen“ comes first.
        tap("review.finish")
        await { exists("costs.finalPrice") }
        assertFalse(exists("costs.finalPrice.delta"))
        type("costs.finalPrice.field", "15.380,00 €")
        tap("costs.finalPrice.save")
        await { !exists("costs.finalPrice") }
        assertEquals(RootToasts.FINAL_PRICE_SAVED, ShadowToast.getTextOfLatestToast())
        assertEquals(1538000L, runBlocking { repository.costInputs() }.finalPrices["earthworks"])

        // The sheet closes onto the sign-off's target; back to the tab bar, then Home → Kosten: an own expense.
        await { exists("project.inspection.protocol") }
        while (!exists("tab.home")) {
            rule.activityRule.scenario.onActivity { it.onBackPressedDispatcher.onBackPressed() }
            rule.waitForIdle()
        }
        tap("tab.home")
        tap("home.costs")
        await { exists("screen.costs") }
        tap("costs.add")
        type("costs.expense.0", "Bauschaum")
        type("costs.expense.1", "OBI")
        type("costs.expense.2", "42,15")
        tap("costs.expense.save")
        await { exists("screen.costs") && !exists("costs.expense.save") }
        assertEquals(1538000L + 4215L, summary().paidCents)

        // UX-5, UX-8: the date comes from the picker; deleting asks first, „Abbrechen“ keeps the expense.
        val foam = runBlocking { repository.costInputs() }.expenses.single { it.title == "Bauschaum" }
        tap("costs.expense.${foam.id}")
        pickDay("costs.expense.3", "15")
        tap("costs.expense.delete")
        answerDelete(RootToasts.EXPENSE_DELETE_TITLE, confirm = false)
        assertTrue(exists("costs.expense.save"))
        tap("costs.expense.save")
        await { exists("screen.costs") && !exists("costs.expense.save") }
        assertTrue(runBlocking { repository.costInputs() }.expenses.single { it.id == foam.id }.date.endsWith("-15"))
        tap("costs.expense.${foam.id}")
        tap("costs.expense.delete")
        answerDelete(RootToasts.EXPENSE_DELETE_TITLE, confirm = true)
        await { exists("screen.costs") && !exists("costs.expense.save") }
        assertTrue(runBlocking { repository.costInputs() }.expenses.none { it.id == foam.id })
        assertEquals(1538000L, summary().paidCents)

        // docs/finanzierung.md: Finanzierung → Eigenkapital 250.000 + Sparkasse 442.000, then a planned 20.000 from the parents.
        tap("costs.budget.edit")
        await { exists("screen.funding") }
        tap("funding.add")
        tap("funding.kind.own")
        type("funding.title", "Eigenkapital")
        type("funding.amount", "250.000")
        tap("funding.save")
        await { exists("screen.funding") && !exists("funding.save") }
        tap("funding.add")
        tap("funding.chip.0")
        type("funding.amount", "442.000")
        type("funding.interest", "3,45")
        tap("funding.save")
        await { exists("screen.funding") && !exists("funding.save") && shows("692.000 €") }
        tap("funding.add")
        tap("funding.kind.private")
        tap("funding.chip.0")
        type("funding.amount", "20.000")
        tap("funding.planned")
        tap("funding.save")
        await { exists("screen.funding") && !exists("funding.save") && shows("Geplant") }
        val summary = summary()
        assertEquals(listOf("Eigenkapital", "Sparkasse Baudarlehen", "Eltern"), summary.sources.map { it.title })
        assertEquals(69200000L, summary.funding().committedCents)
        assertEquals(69200000L - summary.forecastCents, summary.bufferCents)
        rule.activityRule.scenario.onActivity { it.onBackPressedDispatcher.onBackPressed() }
        await { exists("screen.costs") }
        await { shows(CostModel.sum(summary.forecastCents)) && shows(CostModel.sum(summary.bufferCents!!)) }
        await { shows(CostModel.sum(summary.bufferCents!! + 2000000)) }
    }

    /** docs/abschlagszahlungen.md: Kosten → Fenster & Türen → a paid installment of 10 %, then deleted again. */
    @Test
    fun paidInstallmentMovesMoneyFromOpenToPaid() {
        runBlocking { repository.ensureSeeded() }
        tap("login.submit")
        tap("home.costs")
        await { exists("screen.costs") }
        val before = summary()
        tap("costs.trade.windows")
        await { exists("screen.payments") && shows("25.760 €") }
        tap("payments.add")
        await { exists("screen.payment") }
        tap("payment.chip.2")
        type("payment.value", "10")
        await { shows("= 3.680 € von 36.800 € (Auftrag Fensterbau Weber)") }
        tap("payment.paid")
        pickDay("payment.paidAt", "18")
        tap("payment.save")
        await { exists("screen.payments") && !exists("screen.payment") }
        assertEquals(RootToasts.PAYMENT_SAVED, ShadowToast.getTextOfLatestToast())
        val after = summary()
        assertEquals(before.paidCents + 368000L, after.paidCents)
        assertEquals(before.openCents - 368000L, after.openCents)
        assertEquals(before.forecastCents, after.forecastCents)
        await { shows("110 % verplant") }

        val added = runBlocking { repository.costInputs() }.payments.single { it.title == "Geschoss fertig" }
        assertTrue(added.paidAt!!.endsWith("-18"))
        tap("payments.row.${added.id}")
        tap("payment.delete")
        answerDelete(RootToasts.PAYMENT_DELETE_TITLE, confirm = false)
        assertTrue(exists("screen.payment"))
        tap("payment.delete")
        answerDelete(RootToasts.PAYMENT_DELETE_TITLE, confirm = true)
        await { exists("screen.payments") && !exists("screen.payment") }
        assertEquals(before.paidCents, summary().paidCents)
    }

    /**
     * docs/ux-review-2-felder.md FE-4/FE-5: „Nach Abnahme“ is due today: the Übersicht names it, its row says
     * „fällig am“; a due date picked in „Abschlag“ is stored as ISO and „Entfernen“ clears it.
     */
    @Test
    fun dueInstallmentShowsOnTheOverviewAndInTheList() {
        runBlocking { repository.ensureSeeded() }
        tap("login.submit")
        await { shows("Abschlag fällig: Fenster & Türen · 11.040 €") }
        tap("home.costs")
        await { exists("screen.costs") }
        tap("costs.trade.windows")
        await { exists("screen.payments") && shows("30 % · fällig am 18.12.2026") }
        tap("payments.row.pay-windows-2")
        await { exists("screen.payment") }
        pickDay("payment.dueDate", "22")
        tap("payment.save")
        await { exists("screen.payments") && !exists("screen.payment") }
        val due = runBlocking { repository.costInputs() }.payments.single { it.id == "pay-windows-2" }.dueDate
        assertTrue(due!!, due.endsWith("-22"))
        // Paid stays „bezahlt am“; the due date stays as it is.
        assertTrue(shows("40 % · bezahlt am 28.11.2026"))
        tap("payments.row.pay-windows-2")
        tap("payment.dueDate")
        tap("date.clear")
        tap("payment.save")
        await { exists("screen.payments") && !exists("screen.payment") }
        assertEquals(null, runBlocking { repository.costInputs() }.payments.single { it.id == "pay-windows-2" }.dueDate)
    }

    /** docs/rechnungen.md: Dokumente → the demo invoice → „Rechnung prüfen“ → „Bezahlt aus“ 50/50, then Finanzierung counts it. */
    @Test
    fun demoInvoiceIsCheckedAndPaidFromTwoSources() {
        runBlocking { repository.ensureSeeded() }
        tap("login.submit")
        tap("tab.documents")
        tap("documents.row.doc-invoice-windows-2")
        await { exists("screen.invoice") && shows("7.360 € mehr als vereinbart (30 % = 11.040 €)") && exists("invoice.hint") }
        tap("invoice.paid")
        await { exists("screen.paidFrom") && shows("noch 54.840 € übrig") }
        // Prefilled with own money; changed by hand to 50/50 like the prototype.
        type("pay.value.fund-own", "9.200")
        await { shows("Noch 9.200 € verteilen") }
        type("pay.value.fund-sparkasse", "9.200 €")
        await { shows("18.400 € von 18.400 €") && shows("spart ca. 317 € Zinsen im Jahr") }
        type("pay.paidAt", "26.12.2026")
        tap("pay.save")
        await { !exists("screen.paidFrom") && !exists("screen.invoice") }
        assertEquals(RootToasts.PAID_SAVED, ShadowToast.getTextOfLatestToast())
        val paid = runBlocking { repository.costInputs() }.payments.single { it.id == "pay-windows-3" }
        assertEquals("2026-12-26", paid.paidAt)
        assertEquals("doc-invoice-windows-2" to 1840000L, paid.documentId to paid.invoiceCents)
        val f = summary().funding()
        assertEquals("425.440 €", CostModel.sum(f.notDrawnCents))
        assertEquals(25392L + 31740L, f.savedInterestCents)
    }

    /** docs/eigenleistung.md: Gewerk-Menü → Eigenleistung with an estimate, then „Material hinzufügen“ with the trade chosen. */
    @Test
    fun selfPerformedTradeCountsItsMaterial() {
        runBlocking {
            repository.ensureSeeded()
            repository.createProject("pnew", NewProject("Haus", "Lindenweg 3", "01.03.2026", "Massiv"), null, null)
        }
        tap("login.submit")
        await { headerShows("Haus · Lindenweg 3") }
        tap("home.trade.earthworks")
        tap("ph.Gewerk.more")
        await { shows(text(R.string.m10_lists_menu_self)) }
        tap("trade.menu.self")
        await { exists("screen.trade.self") }
        type("trade.self.estimate", "5.000")
        tap("trade.self.save")
        await { exists("trade.self.material.add") }
        assertEquals(RootToasts.SELF_SAVED, ShadowToast.getTextOfLatestToast())
        assertEquals(mapOf("earthworks" to 500000L), runBlocking { repository.costInputs() }.selfTrades)

        tap("trade.self.material.add")
        await { exists("costs.expense.0") && shows("Erdarbeiten") }
        type("costs.expense.0", "Kies")
        type("costs.expense.2", "120,00")
        tap("costs.expense.save")
        await { exists("trade.self.material.add") && shows("Kies") }
        assertEquals(listOf("earthworks"), runBlocking { repository.costInputs() }.expenses.map { it.tradeId })
        val summary = summary()
        assertEquals(500000L - 12000L, summary.selfOpenCents)
        assertEquals(12000L, summary.paidCents)

        tap("ph.Gewerk.more")
        await { shows(text(R.string.m10_lists_menu_self_edit)) }
    }
}
