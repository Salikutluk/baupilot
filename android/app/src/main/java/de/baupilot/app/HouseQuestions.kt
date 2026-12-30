package de.baupilot.app

import de.baupilot.data.TradeWindow
import java.util.Locale
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.roundToInt
import kotlin.math.roundToLong

/** docs/ux-review-onboarding.md OB-39: what the user picked for a trade of „Ihr Zeitplan“. */
enum class PlanChoice { Fixed, Optional, Excluded }

/**
 * OB-39: the user's own choice for a trade. [included] is whether the answers had the trade in the plan when the
 * choice was made; when a changed answer moves it in or out, the answers decide again (a choice stays for trades
 * that are still in the plan, or still out of it).
 */
data class PlanOverride(val choice: PlanChoice, val included: Boolean)

/**
 * docs/haus-fragen.md „Fragen zum Bauvorhaben“ (screen 65): the chosen option per question, `-1` unanswered.
 * [basement], [earthworks], [roof], [pv] index the options of questions 1–4; [extras] holds question 5 per row
 * ([HouseQuestions.EXTRAS]): 0 Ja, 1 Vielleicht, 2 Nein. [progress] is question 6 (OB-36): the key of the trade that
 * runs now, `null` „Wir haben noch nicht begonnen“. [overrides] (by trade key) and [added] (names outside the standard
 * list and the new trades, in order) are the user's own choices on screen 66 (OB-39).
 */
data class HouseAnswers(
    val basement: Int = -1,
    val earthworks: Int = -1,
    val roof: Int = -1,
    val pv: Int = -1,
    val extras: List<Int> = HouseQuestions.EXTRA_DEFAULTS,
    val progress: String? = null,
    val overrides: Map<String, PlanOverride> = emptyMap(),
    val added: List<String> = emptyList(),
    /**
     * docs/ux-review-2-felder.md FE-1/FE-2: Baubeginn and Einzug of questions 6 and 7 („März 2027“, `""` cleared);
     * `null` while untouched: the project's stored value stands ([HousePlanInput.startLabel]).
     */
    val start: String? = null,
    val moveIn: String? = null,
    /**
     * docs/ux-review-4.md UX4-A: „Wie weit baut Ihr Hausanbieter aus?“ (only asked for a Fertighaus): 0 Ausbauhaus,
     * 1 Technikfertig, 2 Belagsfertig, 3 Schlüsselfertig, 4 Weiß ich noch nicht, `-1` unanswered (= 4).
     */
    val prefab: Int = -1,
) {
    /** The answer of question [step] (1–4); question 5 has rows, question 6 always has one. */
    fun of(step: Int): Int = when (step) {
        1 -> basement
        2 -> earthworks
        3 -> roof
        4 -> pv
        HouseQuestions.PREFAB_STEP -> prefab
        else -> 0
    }

    fun with(step: Int, option: Int): HouseAnswers = when (step) {
        1 -> copy(basement = option)
        2 -> copy(earthworks = option)
        3 -> copy(roof = option)
        4 -> copy(pv = option)
        HouseQuestions.PREFAB_STEP -> copy(prefab = option)
        else -> this
    }

    /** For `rememberSaveable`: strings only. */
    fun encode(): List<String> =
        (listOf(basement, earthworks, roof, pv) + extras).map { it.toString() } +
            listOf(PROGRESS + progress.orEmpty()) +
            overrides.map { (key, o) -> "$OVERRIDE${o.choice.name}|${o.included}|$key" } +
            added.map { ADDED + it } +
            listOfNotNull(start?.let { START + it }, moveIn?.let { MOVE_IN + it }) +
            listOf(PREFAB + prefab)

    companion object {
        private const val PROGRESS = "p:"
        private const val OVERRIDE = "o:"
        private const val ADDED = "a:"
        private const val START = "s:"
        private const val MOVE_IN = "m:"
        private const val PREFAB = "f:"

        /** The answers behind the prototype's screen 66 (AndZeitplanVorschau renderVals). */
        val SAMPLE = HouseAnswers(basement = 1, earthworks = 1, roof = 0, pv = 2, extras = listOf(0, 1, 2, 2, 2, 2, 2, 2, 2))

        /** The rows of question 5 before UX-Review 4 (UX4-B): a saved state with only these still decodes. */
        private const val OLD_EXTRAS = 5

        /**
         * docs/ux-review-3.md UX3-14: [SAMPLE] as screen 66 shows it without actions, from Baubeginn März 2027 and without
         * an Einzug (the demo project's own Baubeginn März 2026 stays).
         */
        val SHOWN_SAMPLE = SAMPLE.copy(start = SAMPLE_START, moveIn = "")

        /** UX3-14: the sample values of questions 6 and 7 (AndHausFragen renderVals, as on iOS). */
        const val SAMPLE_START = "März 2027"
        const val SAMPLE_MOVE_IN = "Mai 2028"

        val Saver: androidx.compose.runtime.saveable.Saver<HouseAnswers, ArrayList<String>> =
            androidx.compose.runtime.saveable.Saver(save = { ArrayList(it.encode()) }, restore = { decode(it) })

        fun decode(values: List<String>): HouseAnswers {
            // UX4-B: the leading numbers are questions 1–4 and the rows of question 5; an older state has fewer rows
            // (5 before UX-Review 4), the missing ones keep their default (Nein).
            val numbers = values.takeWhile { it.toIntOrNull() != null }.map { it.toInt() }
            if (numbers.size < 4 + OLD_EXTRAS || numbers.size > 4 + HouseQuestions.EXTRA_DEFAULTS.size) return HouseAnswers()
            val extras = numbers.drop(4) + HouseQuestions.EXTRA_DEFAULTS.drop(numbers.size - 4)
            val rest = values.drop(numbers.size)
            val overrides = rest.filter { it.startsWith(OVERRIDE) }.mapNotNull { text ->
                val parts = text.removePrefix(OVERRIDE).split('|', limit = 3)
                val choice = PlanChoice.entries.firstOrNull { it.name == parts.getOrNull(0) } ?: return@mapNotNull null
                val included = parts.getOrNull(1)?.toBooleanStrictOrNull() ?: return@mapNotNull null
                val key = parts.getOrNull(2) ?: return@mapNotNull null
                key to PlanOverride(choice, included)
            }.toMap()
            return HouseAnswers(
                numbers[0], numbers[1], numbers[2], numbers[3], extras,
                progress = rest.firstOrNull { it.startsWith(PROGRESS) }?.removePrefix(PROGRESS)?.takeIf { it.isNotEmpty() },
                overrides = overrides,
                added = rest.filter { it.startsWith(ADDED) }.map { it.removePrefix(ADDED) },
                start = rest.firstOrNull { it.startsWith(START) }?.removePrefix(START),
                moveIn = rest.firstOrNull { it.startsWith(MOVE_IN) }?.removePrefix(MOVE_IN),
                prefab = rest.firstOrNull { it.startsWith(PREFAB) }?.removePrefix(PREFAB)?.toIntOrNull() ?: -1,
            )
        }
    }
}

/**
 * One trade of a plan: a live trade ([id]) or a new one (`null`). [key] identifies it across answers: the standard
 * trade's id, else its name. [kept] is the OB-35d hint („bleibt, weil …“) of a protected trade, which stays as it is;
 * [locked] trades (protected ones and the user's own, OB-35d) offer no choice on screen 66.
 */
data class PlanTrade(
    val id: String?,
    val name: String,
    val window: TradeWindow = TradeWindow(0.0, 0.0),
    val optional: Boolean = false,
    val key: String = id ?: name,
    val kept: String? = null,
    val locked: Boolean = kept != null,
    /** docs/ux-review-4.md UX4-A: „Hausmontage · über Hausanbieter“ or „über Hausanbieter“ (Fertighaus), else `null`. */
    val provider: String? = null,
)

/** A trade that leaves the plan, with the reason screen 66 shows; [id] is its key, [liveId] its live trade, if any. */
data class RemovedTrade(val id: String, val name: String, val why: String, val liveId: String? = null)

/**
 * OB-35d: a live trade of the project as the plan sees it. [reason] is the hint of a protected trade (done, firm,
 * offers, payments, inspections or documents), `null` when the answers may change it.
 */
data class LiveTrade(val id: String, val name: String, val window: TradeWindow, val optional: Boolean, val reason: String? = null)

/**
 * The result of the answers: trades in order (phases 1…n), the removed ones and `projects.basement`. [start] is the
 * Baubeginn as year·12 + month−1 (`null`: none readable, OB-38); [progress] the valid key of question 6.
 */
data class HousePlan(
    val trades: List<PlanTrade>,
    val removed: List<RemovedTrade>,
    val basement: String,
    val start: Int? = null,
    val progress: String? = null,
    /** FE-3: the Einzug as year·12 + month−1 (`null`: none readable). */
    val moveIn: Int? = null,
    /** FE-3: the Einzug as the user gave it („Mai 2028“), for the warning. */
    val moveInText: String = "",
) {
    val optionalCount: Int get() = trades.count { it.optional }

    /** UX4-A: the trades the Hausanbieter takes (each gets an awarded offer of the firm „Hausanbieter“). */
    val providerTrades: List<PlanTrade> get() = trades.filter { it.provider != null }

    /** OB-38: the month range (or, without a Baubeginn, the duration) of [trade]. */
    fun range(trade: PlanTrade): String = HouseQuestions.range(trade.window, start)

    /** OB-38: the line under the list; the end counts the fixed trades (optional ones count once they are fixed). */
    val footer: String
        get() {
            val end = endMonth ?: return if (start == null) HouseQuestions.NO_START else ""
            return HouseQuestions.LAST_ENDS + HouseQuestions.monthName(end, long = true)
        }

    /** OB-38: the month (year·12 + month−1) in which the last counted trade ends; `null` without a Baubeginn or trades. */
    val endMonth: Int?
        get() {
            val start = start ?: return null
            val counted = trades.filter { !it.optional }.ifEmpty { trades }
            val end = counted.maxOfOrNull { it.window.endMonth } ?: return null
            return start + HouseQuestions.lastMonth(end)
        }

    /** FE-3: „Ihr Zeitplan endet nach dem geplanten Einzug im …“ when the end month is after the Einzug, else `null`. */
    val late: String?
        get() {
            val end = endMonth ?: return null
            val moveIn = moveIn ?: return null
            return if (end > moveIn) HouseQuestions.late(moveInText) else null
        }

    /** The trades before the running one of question 6 (OB-36: they are marked done). */
    val before: List<PlanTrade>
        get() = progress?.let { key -> trades.takeWhile { it.key != key } }.orEmpty()

    /** OB-41a: the running trade of question 6, else the first fixed one that is not [done] (live ids). */
    fun firstOpen(done: Set<String>): PlanTrade? =
        progress?.let { key -> trades.firstOrNull { it.key == key } }
            ?: trades.firstOrNull { !it.optional && (it.id == null || it.id !in done) }
}

/** docs/haus-fragen.md: the rules of the questions (pure, shared by screen 65, screen 66 and the write). */
object HouseQuestions {
    /** OB-36: question 8 „Wie weit sind Sie?“ is the last (FE-1/FE-2: 6 Baubeginn, 7 Einzug before it). */
    const val TOTAL = 8

    /** Question 5 („Was gehört noch dazu?“), 6 Baubeginn, 7 Einzug and 8 (OB-36). */
    const val EXTRAS_STEP = 5
    const val START_STEP = 6
    const val MOVE_IN_STEP = 7
    const val PROGRESS_STEP = 8

    /** docs/ux-review-4.md UX4-A: the Fertighaus question, asked first (step 9 as in the prototype, so 1–8 stay). */
    const val PREFAB_STEP = 9

    /** UX4-A: `projects.construction` of a Fertighaus. */
    const val PREFAB_CONSTRUCTION = "Fertighaus"

    /** FE-3: the warning under the end line. */
    fun late(moveIn: String) = "Ihr Zeitplan endet nach dem geplanten Einzug im $moveIn."

    /** FE-1/FE-2: a stored month (any readable spelling) as „März 2027“; unreadable or empty → `""`. */
    fun monthIndex(text: String): Int? = RealProject.month(text)

    fun monthLabel(stored: String): String = RealProject.month(stored)?.let { monthName(it, long = true) }.orEmpty()

    private const val EARTHWORKS = "earthworks"
    private const val CARPENTRY = "carpentry"
    private const val ROOFING = "roofing"
    private const val ELECTRICAL = "electrical"
    private const val SCREED = "screed"
    private const val PAINTING = "painting"
    private const val LANDSCAPING = "landscaping"
    private const val SHELL = "shell"
    private const val WINDOWS = "windows"
    private const val PLUMBING = "plumbing"
    private const val TILES = "tiles"

    /**
     * Question 5 rows: Außenanlagen (a standard trade), then the new trades. VORLÄUFIG (docs/ux-review-4.md): the last
     * four rows (UX4-B) are a draft without expert review; their trades use the general checks and own points.
     */
    val EXTRAS = listOf(
        "Außenanlagen", "Bodenleger", "Trockenbau", "Küche", "Treppe",
        "Innenputz", "Außenputz/Fassade", "Innentüren", "Garage/Carport",
    )
    val EXTRA_DEFAULTS = listOf(0, 2, 2, 2, 2, 2, 2, 2, 2)

    /**
     * VORLÄUFIG (docs/ux-review-4.md): UX4-A, the trade before the house of a Fertighaus by question 1 (name, months):
     * „Keller“ with a basement, „Bodenplatte“ without, „Bodenplatte/Keller“ while open or unanswered.
     */
    fun base(answers: HouseAnswers): Pair<String, Double> = when (answers.basement) {
        0 -> BASE_NAMES[1] to 2.0
        1 -> BASE_NAMES[0] to 1.0
        else -> BASE_NAMES[2] to 1.0
    }
    private val BASE_NAMES = listOf("Bodenplatte", "Keller", "Bodenplatte/Keller")

    const val ASSEMBLY = "Hausmontage · über Hausanbieter"
    const val PROVIDER = "über Hausanbieter"

    /** UX4-A: the hull trades that share the one month „Hausmontage“. */
    private val ASSEMBLED = listOf(SHELL, CARPENTRY, ROOFING, WINDOWS)

    /**
     * VORLÄUFIG (docs/ux-review-4.md): UX4-A, the trades „über Hausanbieter“ per Ausbaustufe (standard ids, new trades
     * by name), each stage including the ones before. Ausbauhaus, Weiß ich noch nicht and unanswered take the hull.
     */
    private val STAGES = listOf(
        ASSEMBLED + "Außenputz/Fassade",
        listOf(ELECTRICAL, PLUMBING),
        listOf(SCREED, "Innenputz", "Trockenbau"),
        listOf(TILES, PAINTING, "Bodenleger", "Innentüren", "Treppe"),
    )

    /** UX4-A: the keys of the trades the Hausanbieter takes at the answer [prefab]. */
    fun covered(prefab: Int): Set<String> = STAGES.take((prefab.takeIf { it in 0..3 } ?: 0) + 1).flatten().toSet()

    const val PV = "Photovoltaik"

    /** The trades the answers may add (not standard trades). */
    private val NEW_TRADES = listOf(PV) + EXTRAS.drop(1)

    /** UX4-A: the first question: the Fertighaus question when [prefab], else question 1. */
    fun first(prefab: Boolean): Int = if (prefab) PREFAB_STEP else 1

    /** HF-A4: question 2 is asked only without a sure basement; UX4-A: the Fertighaus question leads to question 1. */
    fun next(step: Int, answers: HouseAnswers): Int = when {
        step == PREFAB_STEP -> 1
        step == 1 && answers.basement == 0 -> 3
        else -> step + 1
    }

    /**
     * UX-31, OB-36: the number of questions asked: 7 after „Ja, mit Keller“ (question 2 falls away), else [TOTAL];
     * UX4-A: one more for a Fertighaus ([prefab]).
     */
    fun asked(answers: HouseAnswers, prefab: Boolean = false): Int =
        (if (answers.basement == 0) TOTAL - 1 else TOTAL) + if (prefab) 1 else 0

    /** UX-31: the position of question [step] among the asked ones (1-based); UX4-A: the Fertighaus question is 1. */
    fun position(step: Int, answers: HouseAnswers, prefab: Boolean = false): Int {
        if (step == PREFAB_STEP) return 1
        val base = if (answers.basement == 0 && step > 2) step - 1 else step
        return base + if (prefab) 1 else 0
    }

    /** The question before [step]; 0 leaves the questions (UX4-A: before question 1 comes the Fertighaus question). */
    fun previous(step: Int, answers: HouseAnswers, prefab: Boolean = false): Int = when {
        step == PREFAB_STEP -> 0
        step == 1 && prefab -> PREFAB_STEP
        step == 3 && answers.basement == 0 -> 1
        else -> step - 1
    }

    /** The choice the answers give the trade [key] (a standard id or a new trade's name), before the user's own. */
    fun answerChoice(key: String, answers: HouseAnswers): PlanChoice {
        fun row(index: Int) = when (answers.extras.getOrElse(index) { EXTRA_DEFAULTS[index] }) {
            0 -> PlanChoice.Fixed
            1 -> PlanChoice.Optional
            else -> PlanChoice.Excluded
        }
        return when (key) {
            EARTHWORKS -> when {
                answers.basement == 0 -> PlanChoice.Fixed
                answers.earthworks == 1 -> PlanChoice.Excluded
                answers.earthworks == 2 -> PlanChoice.Optional
                else -> PlanChoice.Fixed
            }
            CARPENTRY -> when (answers.roof) {
                1 -> PlanChoice.Excluded
                2 -> PlanChoice.Optional
                else -> PlanChoice.Fixed
            }
            LANDSCAPING -> row(0)
            PV -> when (answers.pv) {
                0 -> PlanChoice.Fixed
                2 -> PlanChoice.Optional
                else -> PlanChoice.Excluded
            }
            in NEW_TRADES -> row(EXTRAS.indexOf(key))
            else -> PlanChoice.Fixed
        }
    }

    /** OB-39: the user's choice wins while the answers keep the trade where it was when it was made. */
    fun choice(key: String, answers: HouseAnswers): PlanChoice {
        val byAnswers = answerChoice(key, answers)
        val own = answers.overrides[key] ?: return byAnswers
        return if (own.included == (byAnswers != PlanChoice.Excluded)) own.choice else byAnswers
    }

    /** OB-39: [answers] with the user's [choice] for the trade [key]. */
    fun choose(answers: HouseAnswers, key: String, choice: PlanChoice): HouseAnswers =
        answers.copy(overrides = answers.overrides + (key to PlanOverride(choice, answerChoice(key, answers) != PlanChoice.Excluded)))

    /**
     * OB-39 „+ Gewerk“: [name] comes fixed into the plan: a standard or new trade at its place, any other name at the
     * end. [template] is the standard list.
     */
    fun add(answers: HouseAnswers, name: String, template: List<PlanTrade>): HouseAnswers {
        val standard = template.firstOrNull { it.name.equals(name, ignoreCase = true) }
        val known = NEW_TRADES.firstOrNull { it.equals(name, ignoreCase = true) }
        return when {
            standard != null -> choose(answers, standard.key, PlanChoice.Fixed)
            known != null -> choose(answers, known, PlanChoice.Fixed)
            answers.added.any { it.equals(name, ignoreCase = true) } -> answers
            else -> answers.copy(added = answers.added + name)
        }
    }

    /** OB-39: the suggestions of „Gewerk hinzufügen“ ([all]) without the trades the [plan] already has. */
    fun suggestions(all: List<String>, plan: HousePlan): List<String> {
        val present = plan.trades.map { it.name.lowercase(Locale.GERMAN) }.toSet()
        return all.distinctBy { it.lowercase(Locale.GERMAN) }.filter { it.lowercase(Locale.GERMAN) !in present }
    }

    /**
     * The plan of [answers] over the standard list [template] (ids, names, windows). With [live] (the project's trades)
     * it is the plan for that project (OB-35d): live trades are matched by id, else by name; protected ones stay as
     * they are with their hint, the user's own trades always stay, and new trades of an earlier plan that the answers
     * drop are removed.
     */
    fun plan(
        template: List<PlanTrade>,
        answers: HouseAnswers,
        live: List<LiveTrade>? = null,
        start: Int? = null,
        moveIn: String = "",
        /** docs/ux-review-4.md UX4-A: the project is a Fertighaus (`projects.construction`). */
        prefab: Boolean = false,
    ): HousePlan {
        val list = template.map { it.copy(optional = false) }.toMutableList()
        val removed = mutableListOf<RemovedTrade>()

        // Standard trades: removed (HF-A6: Erdarbeiten and Zimmerer move the followers on), optional or fixed.
        for (trade in template) {
            val index = list.indexOfFirst { it.key == trade.key }
            if (index < 0) continue
            val byAnswers = answerChoice(trade.key, answers)
            when (choice(trade.key, answers)) {
                PlanChoice.Excluded -> {
                    val gone = list.removeAt(index)
                    // OB-39: a trade the user takes out moves nothing.
                    val own = byAnswers != PlanChoice.Excluded
                    val shifts = !own && (trade.key == EARTHWORKS || trade.key == CARPENTRY)
                    val why = when {
                        own -> REASON_NOT_PLANNED
                        trade.key == EARTHWORKS -> REASON_EARTHWORKS
                        trade.key == CARPENTRY -> REASON_FLAT_ROOF
                        else -> REASON_NOT_PLANNED
                    }
                    removed += RemovedTrade(trade.key, gone.name, why)
                    if (shifts) {
                        val months = gone.window.endMonth - gone.window.startMonth
                        for (i in index until list.size) {
                            val w = list[i].window
                            list[i] = list[i].copy(window = TradeWindow(month(w.startMonth - months), month(w.endMonth - months)))
                        }
                    }
                }
                PlanChoice.Optional -> list[index] = list[index].copy(optional = true)
                PlanChoice.Fixed -> Unit
            }
        }

        if (prefab) prefabricate(list, removed, answers)

        // HF-A7: one month from the predecessor's end, right after it (or after the last of [behind] that follows it); pushes nothing.
        fun add(name: String, after: String?, optional: Boolean, behind: List<String> = emptyList()) {
            val predecessor = after?.let { a -> list.indexOfFirst { it.key == a } } ?: -1
            val base = list.getOrNull(predecessor) ?: list.lastOrNull()
            val begin = base?.window?.endMonth ?: 0.0
            val follow = list.indexOfLast { it.id == null && it.name in behind }.takeIf { it > predecessor }
            val at = when {
                predecessor < 0 -> list.size
                follow != null -> follow + 1
                else -> predecessor + 1
            }
            list.add(at, PlanTrade(null, name, TradeWindow(begin, month(begin + 1.0)), optional))
        }

        fun extra(name: String, after: String, behind: List<String> = emptyList()) {
            when (choice(name, answers)) {
                // OB-39: one the user took out stays visible under „Nicht im Zeitplan“, so it can come back.
                PlanChoice.Excluded -> if (answerChoice(name, answers) != PlanChoice.Excluded) removed += RemovedTrade(name, name, REASON_NOT_PLANNED)
                PlanChoice.Optional -> add(name, after, optional = true, behind = behind)
                PlanChoice.Fixed -> add(name, after, optional = false, behind = behind)
            }
        }
        extra(PV, ROOFING)
        extra(EXTRAS[2], ELECTRICAL)
        extra(EXTRAS[4], SCREED)
        extra(EXTRAS[1], PAINTING)
        extra(EXTRAS[3], PAINTING, behind = listOf(EXTRAS[1]))
        // VORLÄUFIG (docs/ux-review-4.md) UX4-B: Innenputz after Sanitär & Heizung, Außenputz/Fassade after Fenster & Türen,
        // Innentüren after Maler behind Bodenleger and Küche, Garage/Carport after Außenanlagen.
        extra(EXTRAS[5], PLUMBING)
        extra(EXTRAS[6], WINDOWS)
        extra(EXTRAS[7], PAINTING, behind = listOf(EXTRAS[1], EXTRAS[3]))
        extra(EXTRAS[8], LANDSCAPING)
        // OB-39: any other added name at the end, one month.
        for (name in answers.added) {
            if (list.none { it.name.equals(name, ignoreCase = true) }) add(name, null, optional = false)
        }

        val basement = when (answers.basement) {
            0 -> "yes"
            1 -> "no"
            // docs/ux-review-2-erster-start.md ES-2: a skipped question 1 writes „open“, as on iOS (applied = not empty).
            else -> "open"
        }
        val (merged, gone) = if (live == null) list to removed else merge(list, removed, live, template)
        // UX4-A: the trades of the Ausbaustufe that the answers may still change (OB-35d: a protected one stays as it is).
        val covered = if (prefab) covered(answers.prefab) else emptySet()
        val trades = merged.map { trade ->
            if (trade.kept != null || trade.key !in covered) trade else trade.copy(provider = if (trade.key in ASSEMBLED) ASSEMBLY else PROVIDER)
        }
        val progress = answers.progress?.takeIf { key -> trades.any { it.key == key } }
        // FE-1/FE-2: the answers of questions 6 and 7 win over the stored Baubeginn and Einzug.
        val begin = if (answers.start != null) RealProject.month(answers.start) else start
        val moveInText = answers.moveIn ?: monthLabel(moveIn)
        return HousePlan(trades, gone, basement, begin, progress, RealProject.month(moveInText), moveInText)
    }

    /**
     * VORLÄUFIG (docs/ux-review-4.md) UX4-A, on the standard trades before the new ones are placed: Bodenplatte/Keller
     * comes before the house at the Rohbau's start; Rohbau, Zimmerer, Dachdecker and Fenster & Türen (those in the
     * plan) share one month „Hausmontage“ right after it, and every later trade moves on by the months saved (end of
     * the last hull trade minus the end of the Hausmontage).
     */
    private fun prefabricate(list: MutableList<PlanTrade>, removed: MutableList<RemovedTrade>, answers: HouseAnswers) {
        val hull = list.filter { it.key in ASSEMBLED }
        if (hull.isEmpty()) return
        val first = list.indexOfFirst { it.key in ASSEMBLED }
        val anchor = (hull.firstOrNull { it.key == SHELL } ?: hull.first()).window.startMonth
        val lastEnd = hull.maxOf { it.window.endMonth }
        val (name, months) = base(answers)
        val baseChoice = choice(name, answers)
        val begin = if (baseChoice == PlanChoice.Excluded) anchor else month(anchor + months)
        val assembly = TradeWindow(begin, month(begin + 1.0))
        val saved = lastEnd - assembly.endMonth
        for (i in first until list.size) {
            val trade = list[i]
            val w = trade.window
            list[i] = if (trade.key in ASSEMBLED) trade.copy(window = assembly) else trade.copy(window = TradeWindow(month(w.startMonth - saved), month(w.endMonth - saved)))
        }
        if (baseChoice == PlanChoice.Excluded) {
            removed += RemovedTrade(name, name, REASON_NOT_PLANNED)
        } else {
            list.add(first, PlanTrade(null, name, TradeWindow(anchor, begin), baseChoice == PlanChoice.Optional))
        }
    }

    /** OB-35d: the plan over a project's live trades. */
    private fun merge(
        list: List<PlanTrade>,
        removed: List<RemovedTrade>,
        live: List<LiveTrade>,
        template: List<PlanTrade>,
    ): Pair<List<PlanTrade>, List<RemovedTrade>> {
        val used = mutableSetOf<String>()
        fun match(key: String, name: String): LiveTrade? =
            (live.firstOrNull { it.id == key && it.id !in used } ?: live.firstOrNull { it.id !in used && it.name.equals(name, ignoreCase = true) })
                ?.also { used += it.id }

        val result = list.map { trade ->
            val found = match(trade.key, trade.name) ?: return@map trade
            if (found.reason == null) {
                trade.copy(id = found.id)
            } else {
                trade.copy(id = found.id, window = found.window, optional = found.optional, kept = found.reason, locked = true)
            }
        }.toMutableList()
        val gone = mutableListOf<RemovedTrade>()
        val stays = mutableListOf<PlanTrade>()
        for (trade in removed) {
            val found = match(trade.id, trade.name)
            when {
                found == null -> gone += trade
                found.reason != null -> stays += PlanTrade(found.id, found.name, found.window, found.optional, key = trade.id, kept = found.reason)
                else -> gone += trade.copy(liveId = found.id)
            }
        }
        val standard = template.map { it.name.lowercase(Locale.GERMAN) }.toSet()
        val known = (NEW_TRADES + BASE_NAMES).map { it.lowercase(Locale.GERMAN) }.toSet()
        for (trade in live) {
            if (trade.id in used) continue
            val name = trade.name.lowercase(Locale.GERMAN)
            val own = name !in standard && name !in known && template.none { it.key == trade.id }
            when {
                trade.reason != null || own -> stays += PlanTrade(trade.id, trade.name, trade.window, trade.optional, kept = trade.reason, locked = true)
                // A new trade of an earlier plan (or a standard one) that the answers no longer have.
                else -> gone += RemovedTrade(trade.name, trade.name, REASON_NOT_PLANNED, liveId = trade.id)
            }
        }
        // Each staying trade comes right after the nearest live trade before it that is in the plan.
        val order = live.map { it.id }
        for (trade in stays.sortedBy { order.indexOf(it.id) }) {
            val before = order.subList(0, order.indexOf(trade.id).coerceAtLeast(0))
            val anchor = before.lastOrNull { id -> result.any { it.id == id } }
            val at = anchor?.let { id -> result.indexOfFirst { it.id == id } + 1 } ?: 0
            result.add(at, trade)
        }
        return result to gone
    }

    const val REASON_EARTHWORKS = "keine Erdarbeiten"
    const val REASON_FLAT_ROOF = "Flachdach"
    const val REASON_NOT_PLANNED = "nicht geplant"

    /** OB-35d: the hints, in the order in which the first that applies is chosen. */
    const val KEPT_DONE = "bleibt, weil es erledigt ist"
    const val KEPT_FIRM = "bleibt, weil eine Firma beauftragt ist"
    const val KEPT_OFFERS = "bleibt, weil bereits Angebote vorliegen"
    const val KEPT_PAYMENTS = "bleibt, weil Zahlungen erfasst sind"
    const val KEPT_INSPECTIONS = "bleibt, weil Prüfungen erfasst sind"
    const val KEPT_DOCUMENTS = "bleibt, weil Dokumente vorliegen"

    const val LAST_ENDS = "Letztes Gewerk endet voraussichtlich "
    const val NO_START = "Mit einem Baubeginn zeigen wir hier Monate statt Dauern."

    /** The last month a window touches (an end on a month boundary belongs to the month before). */
    internal fun lastMonth(end: Double): Int = (ceil(end - EPSILON).toInt() - 1).coerceAtLeast(0)

    internal fun monthName(index: Int, long: Boolean = false): String {
        val names = if (long) de.baupilot.screens.ScreenCopy.Projekte.MONTHS else RealProject.MONTH_NAMES
        return "${names[Math.floorMod(index, 12)]} ${Math.floorDiv(index, 12)}"
    }

    /** OB-38: „Mär – Apr 2027“, „Mär 2027“, „Dez 2026 – Jan 2027“; without a Baubeginn „1 Monat“, „2 Monate“. */
    fun range(window: TradeWindow, start: Int?): String {
        if (start == null) {
            val months = (window.endMonth - window.startMonth).roundToInt().coerceAtLeast(1)
            return if (months == 1) "1 Monat" else "$months Monate"
        }
        val from = start + floor(window.startMonth + EPSILON).toInt()
        val to = maxOf(from, start + lastMonth(window.endMonth))
        if (from == to) return monthName(from)
        return if (Math.floorDiv(from, 12) == Math.floorDiv(to, 12)) {
            "${RealProject.MONTH_NAMES[Math.floorMod(from, 12)]} – ${monthName(to)}"
        } else {
            "${monthName(from)} – ${monthName(to)}"
        }
    }

    private const val EPSILON = 1e-6

    /** HF-A6: months to two decimals, never before the Baubeginn. */
    private fun month(value: Double): Double = (value.coerceAtLeast(0.0) * 100).roundToLong() / 100.0
}

/**
 * docs/ux-review-4.md UX4-A: the firm „Hausanbieter“ of a Fertighaus ([firmId], its fields as stored) and the trades
 * it takes (its offers „über Hausanbieter“).
 */
data class Provider(
    val firmId: String,
    val name: String,
    val contact: String = "",
    val email: String = "",
    val phone: String = "",
    val trades: Set<String> = emptySet(),
    /** The record's row id (the firm's [firmId] for a firm created on a device). */
    val rowId: String = firmId,
) {
    companion object {
        /** The firm's name until the user enters the provider's own. */
        const val NAME = "Hausanbieter"
    }
}
