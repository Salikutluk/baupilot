package de.baupilot.schedule

import de.baupilot.data.Trade
import de.baupilot.data.TradeWindow
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.time.temporal.ChronoUnit
import kotlin.math.abs
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.roundToInt
import kotlin.math.roundToLong

/**
 * docs/gewerk-erledigt.md: months since the Baubeginn ↔ dates, and the texts of „Plan anpassen“. [start] is the
 * Baubeginn as `year·12 + month−1` (`RealProject.month`).
 */
object PlanShift {
    /** The day of month [m] counted from [start]: the 1st of month `start + floor(m)` plus the fraction of its days. */
    fun date(start: Int, m: Double): LocalDate {
        val whole = floor(m).toInt()
        val first = LocalDate.of(Math.floorDiv(start + whole, 12), Math.floorMod(start + whole, 12) + 1, 1)
        return first.plusDays(((m - whole) * first.lengthOfMonth()).roundToLong())
    }

    /** The month of [day] counted from [start]; `date(start, month(start, d)) == d`. */
    fun month(start: Int, day: LocalDate): Double =
        (day.year * 12 + day.monthValue - 1 - start) + (day.dayOfMonth - 1).toDouble() / day.lengthOfMonth()

    /** The effective end: the stored `endDate` (ISO), else the window's end. */
    fun end(start: Int, window: TradeWindow, endDate: String?): LocalDate =
        endDate?.let(::parse) ?: date(start, window.endMonth)

    /** The window moved by [days] (through the dates), never starting before the Baubeginn. */
    fun shift(start: Int, window: TradeWindow, days: Long): TradeWindow = TradeWindow(
        max(0.0, month(start, date(start, window.startMonth).plusDays(days))),
        max(0.0, month(start, date(start, window.endMonth).plusDays(days))),
    )

    /** Following open trades: a higher phase, neither done nor signed off. */
    fun followers(trades: List<Trade>, tradeId: String): List<Trade> {
        val phase = trades.firstOrNull { it.id == tradeId }?.phase ?: return emptyList()
        return trades.filter { it.phase > phase && it.scheduleState != DONE && it.statusLabel != SIGNED }.sortedBy { it.phase }
    }

    fun days(from: LocalDate, to: LocalDate): Long = ChronoUnit.DAYS.between(from, to)

    fun parse(iso: String): LocalDate? = try {
        LocalDate.parse(iso)
    } catch (e: java.time.format.DateTimeParseException) {
        null
    }

    /** „1 Tag“, „N Tage“ below a week, else rounded „1 Woche“/„N Wochen“. */
    fun duration(days: Int): String {
        val n = abs(days)
        if (n < 7) return if (n == 1) "1 Tag" else "$n Tage"
        val weeks = (n / 7.0).roundToInt()
        return if (weeks == 1) "1 Woche" else "$weeks Wochen"
    }

    /** „A“, „A und B“, „A, B und C“, „A, B und N weitere Gewerke“. */
    fun names(names: List<String>): String = when {
        names.size <= 1 -> names.joinToString()
        names.size <= 3 -> names.dropLast(1).joinToString(", ") + " und " + names.last()
        else -> "${names[0]}, ${names[1]} und ${names.size - 2} weitere Gewerke"
    }

    data class Dialog(val title: String, val body: String, val keep: String, val move: String)

    /** [days] < 0: earlier („vorziehen“), else later („verschieben“). [end] is the trade's new end. */
    fun dialog(trade: String, end: LocalDate, days: Int, followers: List<String>): Dialog {
        val span = duration(days)
        val date = end.format(GERMAN)
        val who = names(followers)
        return if (days < 0) {
            Dialog(
                "Folgende Gewerke vorziehen?",
                "$trade ist am $date fertig, $span früher als geplant. $who auch $span früher einplanen?",
                KEEP,
                "Vorziehen",
            )
        } else {
            Dialog(
                "Folgende Gewerke verschieben?",
                "$trade endet jetzt am $date, $span später als geplant. $who auch $span später einplanen?",
                KEEP,
                "Verschieben",
            )
        }
    }

    const val DONE = "done"
    const val SIGNED = "Abgenommen"
    const val KEEP = "Plan lassen"
    private val GERMAN: DateTimeFormatter = DateTimeFormatter.ofPattern("dd.MM.yyyy")
}
