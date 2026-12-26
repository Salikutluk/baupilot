package de.baupilot.schedule

import de.baupilot.app.HouseQuestions
import de.baupilot.data.Trade
import kotlin.math.floor

/** docs/ux-review-zeitplan.md ZP-3: exactly one chip, in this order of precedence. */
enum class ListStatus(val label: String) {
    Done("Erledigt"),
    Running("Läuft"),
    Optional("Optional"),
    Self("Eigenleistung"),
    Planned("Geplant"),
}

/** ZP-2: one row of the Zeitplan list. */
data class ScheduleListRow(
    val tradeId: String,
    val name: String,
    val status: ListStatus,
    val range: String,
    val firm: String,
) {
    /** ZP-7: „<Gewerk>, <Status>, <Monatsbereich>, <Firma>“. */
    val label: String get() = "$name, ${status.label}, $range, $firm"
}

/** ZP-1/ZP-5: the rows in plan order and the index of the first row below „Heute“ (`null`: no divider). */
data class ScheduleList(val rows: List<ScheduleListRow> = emptyList(), val todayIndex: Int? = null) {
    companion object {
        const val NO_DATE = "Noch ohne Termin"
        const val NO_FIRM = "Noch keine Firma"

        /**
         * [states] are the chart's row states ([ScheduleLayout]), [start] the Baubeginn (year·12 + month−1, `null`
         * unreadable), [today] the months since it, [firms] the awarded firm per trade, [self] the Eigenleistung trades.
         */
        fun make(
            trades: List<Trade>,
            states: Map<String, ScheduleState>,
            optional: Set<String>,
            self: Set<String>,
            firms: Map<String, String>,
            start: Int?,
            today: Double,
        ): ScheduleList {
            val rows = trades.map { trade ->
                val status = when {
                    states[trade.id] == ScheduleState.Done -> ListStatus.Done
                    states[trade.id] == ScheduleState.Running || states[trade.id] == ScheduleState.Overdue -> ListStatus.Running
                    trade.id in optional -> ListStatus.Optional
                    trade.id in self -> ListStatus.Self
                    else -> ListStatus.Planned
                }
                ScheduleListRow(
                    tradeId = trade.id,
                    name = trade.name,
                    status = status,
                    range = if (start == null) NO_DATE else HouseQuestions.range(trade.window, start),
                    firm = when {
                        trade.id in self -> ListStatus.Self.label
                        else -> firms[trade.id] ?: NO_FIRM
                    },
                )
            }
            val end = trades.maxOfOrNull { it.window.endMonth }
            val todayIndex = if (start == null || end == null || today < 0 || today > end) {
                null
            } else {
                val month = floor(today).toInt()
                trades.indexOfLast { HouseQuestions.lastMonth(it.window.endMonth) < month } + 1
            }
            return ScheduleList(rows, todayIndex)
        }
    }
}
