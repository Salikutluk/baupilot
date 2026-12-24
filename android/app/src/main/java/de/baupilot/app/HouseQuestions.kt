package de.baupilot.app

import de.baupilot.data.TradeWindow
import kotlin.math.roundToLong

/**
 * docs/haus-fragen.md „Fragen zum Bauvorhaben“ (screen 65): the chosen option per question, `-1` unanswered.
 * [basement], [earthworks], [roof], [pv] index the options of questions 1–4; [extras] holds question 5 per row
 * ([HouseQuestions.EXTRAS]): 0 Ja, 1 Optional, 2 Nein.
 */
data class HouseAnswers(
    val basement: Int = -1,
    val earthworks: Int = -1,
    val roof: Int = -1,
    val pv: Int = -1,
    val extras: List<Int> = HouseQuestions.EXTRA_DEFAULTS,
) {
    /** The answer of question [step] (1–4); question 5 has rows. */
    fun of(step: Int): Int = when (step) {
        1 -> basement
        2 -> earthworks
        3 -> roof
        4 -> pv
        else -> 0
    }

    fun with(step: Int, option: Int): HouseAnswers = when (step) {
        1 -> copy(basement = option)
        2 -> copy(earthworks = option)
        3 -> copy(roof = option)
        4 -> copy(pv = option)
        else -> this
    }

    /** For `rememberSaveable`: nine ints. */
    fun encode(): List<Int> = listOf(basement, earthworks, roof, pv) + extras

    companion object {
        /** The answers behind the prototype's screen 66 (AndZeitplanVorschau renderVals). */
        val SAMPLE = HouseAnswers(basement = 1, earthworks = 1, roof = 0, pv = 2, extras = listOf(0, 1, 2, 2, 2))

        val Saver: androidx.compose.runtime.saveable.Saver<HouseAnswers, List<Int>> =
            androidx.compose.runtime.saveable.Saver(save = { it.encode() }, restore = { decode(it) })

        fun decode(values: List<Int>): HouseAnswers =
            if (values.size != 4 + HouseQuestions.EXTRA_DEFAULTS.size) HouseAnswers()
            else HouseAnswers(values[0], values[1], values[2], values[3], values.drop(4))
    }
}

/** One trade of a plan: a live trade ([id]) or a new one (`null`). */
data class PlanTrade(val id: String?, val name: String, val window: TradeWindow = TradeWindow(0.0, 0.0), val optional: Boolean = false)

/** A standard trade that leaves the plan, with the reason screen 66 shows. */
data class RemovedTrade(val id: String, val name: String, val why: String)

/** The result of the answers: trades in order (phases 1…n), the removed ones and `projects.basement`. */
data class HousePlan(val trades: List<PlanTrade>, val removed: List<RemovedTrade>, val basement: String) {
    val optionalCount: Int get() = trades.count { it.optional }
}

/** docs/haus-fragen.md: the rules of the five questions (pure, shared by screen 66 and the write). */
object HouseQuestions {
    const val TOTAL = 5

    private const val EARTHWORKS = "earthworks"
    private const val CARPENTRY = "carpentry"
    private const val ROOFING = "roofing"
    private const val ELECTRICAL = "electrical"
    private const val SCREED = "screed"
    private const val PAINTING = "painting"
    private const val LANDSCAPING = "landscaping"

    /** Question 5 rows: Außenanlagen (a standard trade), then the new trades. */
    val EXTRAS = listOf("Außenanlagen", "Bodenleger", "Trockenbau", "Küche", "Treppe")
    val EXTRA_DEFAULTS = listOf(0, 2, 2, 2, 2)

    const val PV = "Photovoltaik"

    /** HF-A4: question 2 is asked only without a sure basement. */
    fun next(step: Int, answers: HouseAnswers): Int = if (step == 1 && answers.basement == 0) 3 else step + 1

    /** UX-31: the number of questions asked: 4 after „Ja, mit Keller“ (question 2 falls away), else [TOTAL]. */
    fun asked(answers: HouseAnswers): Int = if (answers.basement == 0) TOTAL - 1 else TOTAL

    /** UX-31: the position of question [step] among the asked ones (1-based). */
    fun position(step: Int, answers: HouseAnswers): Int = if (answers.basement == 0 && step > 2) step - 1 else step

    /** The question before [step]; 0 leaves the questions. */
    fun previous(step: Int, answers: HouseAnswers): Int = if (step == 3 && answers.basement == 0) 1 else step - 1

    fun plan(trades: List<PlanTrade>, answers: HouseAnswers): HousePlan {
        val list = trades.toMutableList()
        val removed = mutableListOf<RemovedTrade>()

        fun remove(id: String, why: String, shift: Boolean) {
            val index = list.indexOfFirst { it.id == id }
            if (index < 0) return
            val trade = list.removeAt(index)
            removed += RemovedTrade(id, trade.name, why)
            if (!shift) return
            val months = trade.window.endMonth - trade.window.startMonth
            for (i in index until list.size) {
                val w = list[i].window
                list[i] = list[i].copy(window = TradeWindow(month(w.startMonth - months), month(w.endMonth - months)))
            }
        }

        fun optional(id: String) {
            val index = list.indexOfFirst { it.id == id }
            if (index >= 0) list[index] = list[index].copy(optional = true)
        }

        // HF-A5: one month from the predecessor's end, right after it (or after [behind] when that follows it); pushes nothing.
        fun add(name: String, after: String, optional: Boolean, behind: String? = null) {
            val predecessor = list.indexOfFirst { it.id == after }
            val base = list.getOrNull(predecessor) ?: list.lastOrNull()
            val start = base?.window?.endMonth ?: 0.0
            val follow = behind?.let { b -> list.indexOfFirst { it.id == null && it.name == b } }?.takeIf { it > predecessor }
            val at = when {
                predecessor < 0 -> list.size
                follow != null -> follow + 1
                else -> predecessor + 1
            }
            list.add(at, PlanTrade(null, name, TradeWindow(start, month(start + 1.0)), optional))
        }

        if (answers.basement != 0) when (answers.earthworks) {
            1 -> remove(EARTHWORKS, REASON_EARTHWORKS, shift = true)
            2 -> optional(EARTHWORKS)
        }
        when (answers.roof) {
            1 -> remove(CARPENTRY, REASON_FLAT_ROOF, shift = true)
            2 -> optional(CARPENTRY)
        }
        when (answers.extras.getOrElse(0) { 0 }) {
            1 -> optional(LANDSCAPING)
            2 -> remove(LANDSCAPING, REASON_NOT_PLANNED, shift = false)
        }
        if (answers.pv == 0 || answers.pv == 2) add(PV, ROOFING, optional = answers.pv == 2)
        val (floor, drywall, kitchen, stairs) = (1..4).map { answers.extras.getOrElse(it) { 2 } }
        if (drywall != 2) add(EXTRAS[2], ELECTRICAL, drywall == 1)
        if (stairs != 2) add(EXTRAS[4], SCREED, stairs == 1)
        if (floor != 2) add(EXTRAS[1], PAINTING, floor == 1)
        if (kitchen != 2) add(EXTRAS[3], PAINTING, kitchen == 1, behind = EXTRAS[1])
        val basement = when (answers.basement) {
            0 -> "yes"
            1 -> "no"
            2 -> "open"
            else -> ""
        }
        return HousePlan(list, removed, basement)
    }

    const val REASON_EARTHWORKS = "keine Erdarbeiten"
    const val REASON_FLAT_ROOF = "Flachdach"
    const val REASON_NOT_PLANNED = "nicht geplant"

    /** HF-A6: months to two decimals, never before the Baubeginn. */
    private fun month(value: Double): Double = (value.coerceAtLeast(0.0) * 100).roundToLong() / 100.0
}
