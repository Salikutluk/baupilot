package de.baupilot.app

import de.baupilot.data.Defect
import de.baupilot.data.PlatformText
import de.baupilot.data.TemplateRecord
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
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
                ImportantItem("Abnahme fällig: Gewerk y", NavigationTarget.Push(AppRoute.Inspection("y"))),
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
        assertEquals("Abnahmen, 3 fällig", TodayImportant.badgeLabel(3))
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
}
