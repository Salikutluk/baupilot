package de.baupilot.app

import de.baupilot.data.Defect

/** One line of „Heute wichtig“ and what it opens. */
data class ImportantItem(val text: String, val target: NavigationTarget)

/**
 * docs/ux-review-maengel.md MA-21a/b (every project, docs/ux-review-2-demo.md DM-2/DM-3): the Übersicht card „Heute wichtig“ (at most three lines:
 * overdue defects oldest first, then the due inspection) and the Abnahmen badge (overdue defects + due inspections).
 * A due inspection is a trade whose inspection is under way (status `today`). Installments have no due date, so the
 * third kind („Abschlag fällig“) has nothing to show yet.
 */
object TodayImportant {
    const val TITLE = "Heute wichtig"
    const val MAX = 3

    private fun overdue(defects: List<Defect>) = defects.filter { it.urgency == DefectUrgency.Late.key }.sortedBy { it.deadline }

    private fun due(rows: List<InspectionTradeRow>) = rows.filter { it.status == InspectionStatus.Today }

    fun items(defects: List<Defect>, rows: List<InspectionTradeRow>): List<ImportantItem> =
        (
            overdue(defects).map { ImportantItem("Mangel überfällig: ${it.title}", NavigationTarget.Defects) } +
                due(rows).take(1).map { row ->
                    ImportantItem("Abnahme fällig: ${row.name}", NavigationTarget.Push(row.target ?: AppRoute.Inspection(row.tradeId)))
                }
            ).take(MAX)

    fun badge(defects: List<Defect>, rows: List<InspectionTradeRow>): Int = overdue(defects).size + due(rows).size

    /** The badge text: none at 0, „9+“ above nine. */
    fun badgeText(count: Int): String? = when {
        count <= 0 -> null
        count > 9 -> "9+"
        else -> "$count"
    }

    fun badgeLabel(count: Int): String = "Abnahmen, $count fällig"
}
