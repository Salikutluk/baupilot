package de.baupilot.app

import de.baupilot.data.Defect
import de.baupilot.data.PlatformText
import de.baupilot.data.TemplateRecord
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/ux-review-maengel.md MA-21a/b (Heute wichtig, badge) and MA-22a (Vorlage einfügen). */
class MaengelLogicTest {
    private fun defect(id: String, deadline: String, urgency: String) =
        Defect(id, "shell", PlatformText("Rohbau", "ROHBAU"), "Mangel $id", deadline, "", "", urgency, "")

    private fun row(id: String, status: InspectionStatus) =
        InspectionTradeRow(id, "Gewerk $id", "", status, "", AppRoute.Inspection(id))

    @Test
    fun importantListsOverdueDefectsOldestFirstThenTheDueInspectionAtMostThree() {
        val defects = listOf(defect("b", "2026-12-10", "late"), defect("a", "2026-12-01", "late"), defect("c", "2027-01-10", "soon"))
        val rows = listOf(row("x", InspectionStatus.Planned), row("y", InspectionStatus.Today), row("z", InspectionStatus.Today))
        assertEquals(
            listOf(
                ImportantItem("Mangel überfällig: Mangel a", NavigationTarget.Defects),
                ImportantItem("Mangel überfällig: Mangel b", NavigationTarget.Defects),
                ImportantItem("Prüfung fällig: Gewerk y", NavigationTarget.Push(AppRoute.Inspection("y"))),
            ),
            TodayImportant.items(defects, rows),
        )
        val many = (1..4).map { defect("$it", "2026-12-0$it", "late") }
        assertEquals(3, TodayImportant.items(many, rows).size)
        assertEquals(emptyList<ImportantItem>(), TodayImportant.items(emptyList(), listOf(row("x", InspectionStatus.Accepted))))
        // Badge: overdue defects + due inspections.
        assertEquals(4, TodayImportant.badge(defects, rows))
    }

    @Test
    fun badgeTextStartsAtOneAndCapsAtNinePlus() {
        assertNull(TodayImportant.badgeText(0))
        assertEquals("1", TodayImportant.badgeText(1))
        assertEquals("9", TodayImportant.badgeText(9))
        assertEquals("9+", TodayImportant.badgeText(10))
        assertEquals("Prüfungen, 3 fällig", TodayImportant.badgeLabel(3))
    }

    @Test
    fun templatesOfTheTradeComeFirstAndFillOrAppend() {
        val own = listOf(TemplateRecord("t1", "Eigen Rohbau", "Text 1", "shell"), TemplateRecord("t2", "Eigen Fenster", "Text 2", "windows"))
        val choices = TemplateOrder.of(own, "windows", "Fenster & Türen")
        assertEquals(listOf("Eigen Fenster", "Flügel schließt nicht dicht", "Eigen Rohbau"), choices.take(3).map { it.first })
        assertEquals(8, choices.size)
        assertEquals("Neu", TemplateOrder.insert("  ", "Neu"))
        assertEquals("Alt\nNeu", TemplateOrder.insert("Alt\n", "Neu"))
    }

    // ---- docs/ux-review-2-felder.md FE-5 ----

    private val today = java.time.LocalDate.of(2026, 12, 18)

    private fun costs(vararg payments: de.baupilot.data.PaymentRecord, award: Long? = 3_680_000) = de.baupilot.data.CostSummary(
        trades = listOf(
            de.baupilot.data.TradeCost(
                "windows", "Fenster & Türen", de.baupilot.data.CostKind.Open, award, award, "Weber", award != null, 1,
                payments = payments.toList(),
            ),
        ),
        expenses = emptyList(), paidCents = 0, openCents = 0, cheapestCents = 0, sources = emptyList(), extraCents = 0,
    )

    private fun pay(id: String, due: String?, paid: String? = null, bp: Long? = 3000, cents: Long? = null) =
        de.baupilot.data.PaymentRecord(id, "windows", id, percentBp = bp, amountCents = cents, paidAt = paid, dueDate = due)

    @Test
    fun duePaymentsAreTodayOrOverdueUnpaidOldestFirst() {
        val items = TodayImportant.duePayments(
            costs(pay("future", "2026-12-19"), pay("today", "2026-12-18"), pay("old", "2026-12-01", bp = 1000), pay("paid", "2026-12-01", paid = "2026-12-02"), pay("none", null)),
            today,
        )
        assertEquals(listOf("Abschlag fällig: Fenster & Türen · 3.680 €", "Abschlag fällig: Fenster & Türen · 11.040 €"), items.map { it.text })
        assertEquals(NavigationTarget.Push(AppRoute.TradePayments("windows")), items.first().target)
        assertTrue(items.all { it.payment })
    }

    @Test
    fun aDuePaymentWithoutAmountNamesOnlyTheTrade() {
        val items = TodayImportant.duePayments(costs(pay("x", "2026-12-18"), award = null), today)
        assertEquals(listOf("Abschlag fällig: Fenster & Türen"), items.map { it.text })
    }

    @Test
    fun paymentsComeAfterDefectsAndInspectionsAndCountTowardsThree() {
        val defects = listOf(defect("a", "2026-12-01", "late"), defect("b", "2026-12-02", "late"))
        val rows = listOf(row("windows", InspectionStatus.Today))
        val items = TodayImportant.items(defects, rows, costs(pay("x", "2026-12-18")), today)
        assertEquals(3, items.size)
        assertTrue(items.none { it.payment })
        // The badge counts only defects and inspections (MA-21b).
        assertEquals(TodayImportant.badge(defects, rows), 3)
        val one = TodayImportant.items(emptyList(), rows, costs(pay("x", "2026-12-18")), today)
        assertEquals(listOf(false, true), one.map { it.payment })
    }
}
