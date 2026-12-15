package de.baupilot.schedule

import de.baupilot.data.Trade
import de.baupilot.data.TradeWindow
import java.time.LocalDate
import org.junit.Assert.assertEquals
import org.junit.Test

class PlanShiftTest {
    private val march2026 = 2026 * 12 + 2

    @Test
    fun monthsAndDatesRoundTrip() {
        assertEquals(LocalDate.of(2026, 3, 1), PlanShift.date(march2026, 0.0))
        assertEquals(LocalDate.of(2027, 4, 1), PlanShift.date(march2026, 13.0))
        assertEquals(LocalDate.of(2027, 2, 18), PlanShift.date(march2026, 11.6)) // 0.6 · 28 = 16.8 → 17 days
        var day = LocalDate.of(2026, 3, 1)
        repeat(800) {
            assertEquals(day, PlanShift.date(march2026, PlanShift.month(march2026, day)))
            day = day.plusDays(1)
        }
    }

    @Test
    fun shiftMovesTheWindowByDaysAndNeverBeforeTheStart() {
        val moved = PlanShift.shift(march2026, TradeWindow(12.6, 14.0), -28)
        assertEquals(PlanShift.date(march2026, 14.0).minusDays(28), PlanShift.date(march2026, moved.endMonth))
        assertEquals(PlanShift.date(march2026, 12.6).minusDays(28), PlanShift.date(march2026, moved.startMonth))
        assertEquals(0.0, PlanShift.shift(march2026, TradeWindow(0.2, 1.0), -30).startMonth, 0.0)
    }

    @Test
    fun endPrefersTheStoredDate() {
        assertEquals(LocalDate.of(2027, 4, 1), PlanShift.end(march2026, TradeWindow(11.6, 13.0), null))
        assertEquals(LocalDate.of(2027, 3, 10), PlanShift.end(march2026, TradeWindow(11.6, 13.0), "2027-03-10"))
    }

    @Test
    fun followersAreLaterOpenTrades() {
        fun t(id: String, phase: Int, state: String = "planned", label: String? = null) =
            Trade(id, id, phase, TradeWindow(0.0, 1.0), state, false, statusLabel = label)
        val trades = listOf(t("a", 1), t("b", 2), t("c", 3, "done"), t("d", 4, label = "Abgenommen"), t("e", 5), t("f", 0))
        assertEquals(listOf("e"), PlanShift.followers(trades, "b").map { it.id })
        assertEquals(emptyList<Trade>(), PlanShift.followers(trades, "x"))
    }

    @Test
    fun durationsAndNames() {
        assertEquals("1 Tag", PlanShift.duration(-1))
        assertEquals("6 Tage", PlanShift.duration(6))
        assertEquals("1 Woche", PlanShift.duration(7))
        assertEquals("1 Woche", PlanShift.duration(-10))
        assertEquals("2 Wochen", PlanShift.duration(11))
        assertEquals("4 Wochen", PlanShift.duration(-28))
        assertEquals("A", PlanShift.names(listOf("A")))
        assertEquals("A und B", PlanShift.names(listOf("A", "B")))
        assertEquals("A, B und C", PlanShift.names(listOf("A", "B", "C")))
        assertEquals("A, B und 3 weitere Gewerke", PlanShift.names(listOf("A", "B", "C", "D", "E")))
    }

    /** The prototype's texts (AndPlanAnpassen.dc.html), earlier and later. */
    @Test
    fun dialogTexts() {
        val names = listOf("Fliesen", "Maler", "Außenanlagen")
        assertEquals(
            PlanShift.Dialog(
                "Folgende Gewerke vorziehen?",
                "Estrich ist am 15.12.2026 fertig, 4 Wochen früher als geplant. Fliesen, Maler und Außenanlagen auch 4 Wochen früher einplanen?",
                "Plan lassen",
                "Vorziehen",
            ),
            PlanShift.dialog("Estrich", LocalDate.of(2026, 12, 15), -28, names),
        )
        assertEquals(
            PlanShift.Dialog(
                "Folgende Gewerke verschieben?",
                "Estrich endet jetzt am 29.04.2027, 2 Wochen später als geplant. Fliesen, Maler und Außenanlagen auch 2 Wochen später einplanen?",
                "Plan lassen",
                "Verschieben",
            ),
            PlanShift.dialog("Estrich", LocalDate.of(2027, 4, 29), 14, names),
        )
    }
}
