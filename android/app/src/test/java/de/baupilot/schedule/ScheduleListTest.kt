package de.baupilot.schedule

import de.baupilot.data.Trade
import de.baupilot.data.TradeWindow
import de.baupilot.snapshot.TestAppData
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** docs/ux-review-zeitplan.md ZP-2, ZP-3, ZP-5, ZP-7. */
class ScheduleListTest {
    private fun trade(id: String, a: Double, b: Double) = Trade(id, id, 0, TradeWindow(a, b), "planned", false)

    private val march2026 = 2026 * 12 + 2

    @Test
    fun theChipFollowsThePrecedence() {
        val trades = listOf(trade("a", 0.0, 1.0), trade("b", 1.0, 2.0), trade("c", 2.0, 3.0), trade("d", 3.0, 4.0), trade("e", 4.0, 5.0))
        val states = mapOf("a" to ScheduleState.Done, "b" to ScheduleState.Overdue, "c" to ScheduleState.Planned, "d" to ScheduleState.Planned, "e" to ScheduleState.Planned)
        // Done beats optional and Eigenleistung, running beats optional, optional beats Eigenleistung.
        val list = ScheduleList.make(trades, states, optional = setOf("a", "b", "c"), self = setOf("a", "c", "d"), firms = emptyMap(), start = march2026, today = 0.5)
        assertEquals(listOf(ListStatus.Done, ListStatus.Running, ListStatus.Optional, ListStatus.Self, ListStatus.Planned), list.rows.map { it.status })
        assertEquals(listOf("Eigenleistung", "Noch keine Firma", "Eigenleistung", "Eigenleistung", "Noch keine Firma"), list.rows.map { it.firm })
    }

    @Test
    fun theRowLabelNamesTradeStatusRangeAndFirm() {
        val list = ScheduleList.make(listOf(trade("Estrich", 11.6, 13.0)), emptyMap(), emptySet(), emptySet(), mapOf("Estrich" to "Estrichbau Wagner"), march2026, 9.6)
        assertEquals("Estrich, Geplant, Feb – Mär 2027, Estrichbau Wagner", list.rows.single().label)
        val undated = ScheduleList.make(listOf(trade("Estrich", 11.6, 13.0)), emptyMap(), emptySet(), emptySet(), emptyMap(), null, 9.6)
        assertEquals("Estrich, Geplant, Noch ohne Termin, Noch keine Firma", undated.rows.single().label)
        assertNull(undated.todayIndex)
    }

    @Test
    fun heuteSitsAfterTheLastTradeEndingBeforeThisMonth() {
        val trades = listOf(trade("a", 0.0, 1.5), trade("b", 1.5, 8.0), trade("c", 8.8, 9.5), trade("d", 9.4, 10.0))
        // Today in month 9: „c“ ends in month 9, so the divider comes before it.
        assertEquals(2, ScheduleList.make(trades, emptyMap(), emptySet(), emptySet(), emptyMap(), march2026, 9.6).todayIndex)
        // Before anything ends: at the top; outside the plan: none.
        assertEquals(0, ScheduleList.make(trades, emptyMap(), emptySet(), emptySet(), emptyMap(), march2026, 0.2).todayIndex)
        assertNull(ScheduleList.make(trades, emptyMap(), emptySet(), emptySet(), emptyMap(), march2026, 10.5).todayIndex)
        assertNull(ScheduleList.make(trades, emptyMap(), emptySet(), emptySet(), emptyMap(), march2026, -1.0).todayIndex)
    }

    @Test
    fun theDemoListMatchesThePrototype() {
        val list = TestAppData.load().schedule.list
        assertEquals(11, list.rows.size)
        assertEquals(3, list.todayIndex)
        assertEquals("Erdarbeiten, Erledigt, Mär – Apr 2026, Tiefbau Schäfer", list.rows[0].label)
        assertEquals("Fenster & Türen, Läuft, Dez 2026, Fensterbau Weber", list.rows[4].label)
        assertEquals("Sanitär & Heizung, Geplant, Jan – Mär 2027, Noch keine Firma", list.rows[6].label)
        assertEquals("Maler, Eigenleistung, Apr – Mai 2027, Eigenleistung", list.rows[9].label)
        assertEquals("Außenanlagen, Geplant, Jun – Aug 2027, Noch keine Firma", list.rows[10].label)
    }
}
