package de.baupilot.app

import de.baupilot.data.CostModel
import de.baupilot.data.CostSummary
import de.baupilot.data.Defect
import java.time.LocalDate

/** One line of „Heute wichtig“ and what it opens; [payment] lines are for roles with costs only. */
data class ImportantItem(val text: String, val target: NavigationTarget, val payment: Boolean = false)

/**
 * docs/ux-review-maengel.md MA-21a/b (every project, docs/ux-review-2-demo.md DM-2/DM-3): the Übersicht card „Heute wichtig“ (at most three lines:
 * overdue defects oldest first, then the due inspection) and the Abnahmen badge (overdue defects + due inspections).
 * A due inspection is a trade whose inspection is under way (status `today`). docs/ux-review-2-felder.md FE-5: then
 * the due installments (unpaid, `dueDate` today or earlier; oldest first), which open the trade's „Abschläge“.
 */
object TodayImportant {
    const val TITLE = "Heute wichtig"
    const val MAX = 3

    private fun overdue(defects: List<Defect>) = defects.filter { it.urgency == DefectUrgency.Late.key }.sortedBy { it.deadline }

    private fun due(rows: List<InspectionTradeRow>) = rows.filter { it.status == InspectionStatus.Today }

    fun items(
        defects: List<Defect>,
        rows: List<InspectionTradeRow>,
        costs: CostSummary? = null,
        today: LocalDate? = null,
    ): List<ImportantItem> =
        (
            overdue(defects).map { ImportantItem("Mangel überfällig: ${it.title}", NavigationTarget.Defects) } +
                due(rows).take(1).map { row ->
                    ImportantItem("Prüfung fällig: ${row.name}", NavigationTarget.Push(row.target ?: AppRoute.Inspection(row.tradeId)))
                } +
                (if (costs != null && today != null) duePayments(costs, today) else emptyList())
            ).take(MAX)

    /** FE-5: „Abschlag fällig: <Gewerk> · <Betrag>“ (without a computable amount only the trade). */
    fun duePayments(costs: CostSummary, today: LocalDate): List<ImportantItem> =
        costs.trades.flatMap { trade -> trade.payments.map { trade to it } }
            .mapNotNull { (trade, payment) ->
                val due = payment.dueDate?.let { runCatching { LocalDate.parse(it) }.getOrNull() } ?: return@mapNotNull null
                if (payment.paid || due.isAfter(today)) null else Triple(trade, payment, due)
            }
            .sortedBy { it.third }
            .map { (trade, payment, _) ->
                val amount = if (payment.amountCents != null || trade.awardCents != null) " · " + CostModel.sum(payment.cents(trade.awardCents)) else ""
                ImportantItem("Abschlag fällig: ${trade.name}$amount", NavigationTarget.Push(AppRoute.TradePayments(trade.tradeId)), payment = true)
            }

    fun badge(defects: List<Defect>, rows: List<InspectionTradeRow>): Int = overdue(defects).size + due(rows).size

    /** The badge text: none at 0, „9+“ above nine. */
    fun badgeText(count: Int): String? = when {
        count <= 0 -> null
        count > 9 -> "9+"
        else -> "$count"
    }

    fun badgeLabel(count: Int): String = "Prüfungen, $count fällig"
}
