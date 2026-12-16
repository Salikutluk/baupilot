package de.baupilot.data

import java.math.BigDecimal
import java.math.RoundingMode
import java.text.DecimalFormat
import java.text.DecimalFormatSymbols
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.util.Locale
import kotlinx.serialization.Serializable

/** docs/kosten-endpreis.md: one own expense (`expenses` table); amounts are integer cents, [date] ISO `yyyy-MM-dd`. */
@Serializable
data class ExpenseRecord(
    val id: String,
    val title: String,
    val vendor: String? = null,
    val amountCents: Long,
    val date: String,
    val tradeId: String? = null,
)

/** docs/kosten-endpreis.md: the project's money (`budget` table, one row per project), integer cents. */
@Serializable
data class BudgetRecord(val ownCents: Long = 0, val loanCents: Long = 0, val otherCents: Long = 0) {
    val totalCents: Long get() = ownCents + loanCents + otherCents
}

/** One final price of the demo project (fixture `costs.finalPrices`). */
@Serializable
data class FixtureFinalPrice(val tradeId: String, val cents: Long)

/**
 * The demo project's sync-only cost fields (I7: they never reach the record DTOs): the awarded offers (`offers.state`)
 * and the final prices (`trades.finalPriceCents`). The seeder writes them onto the fixture rows.
 */
@Serializable
data class FixtureCosts(val awardedOfferIds: List<String>, val finalPrices: List<FixtureFinalPrice>)

/** What the cost overview is computed from. [budget] `null`: none entered yet. */
data class CostInputs(
    val trades: List<Trade>,
    val offers: List<Offer>,
    val awardedOfferIds: Set<String>,
    val finalPrices: Map<String, Long>,
    val expenses: List<ExpenseRecord>,
    val budget: BudgetRecord?,
)

/** How a trade counts in the overview (docs/kosten-endpreis.md, Rechenregeln). */
enum class CostKind { Paid, Open, Forecast, Missing }

/**
 * One trade of the overview. [cents] is the final price, the awarded or the cheapest offer, or `null` ([CostKind.Missing]).
 * [offerCents]/[offerFirm] is the trade's offer of reference: the awarded one, else the cheapest with a price.
 */
data class TradeCost(
    val tradeId: String,
    val name: String,
    val kind: CostKind,
    val cents: Long?,
    val offerCents: Long?,
    val offerFirm: String?,
    val offerAwarded: Boolean,
    val pricedOffers: Int,
) {
    /** Final price minus the offer, when both exist. */
    val deltaCents: Long? get() = if (kind == CostKind.Paid && cents != null && offerCents != null) cents - offerCents else null
}

data class CostSummary(
    val trades: List<TradeCost>,
    val expenses: List<ExpenseRecord>,
    val paidCents: Long,
    val openCents: Long,
    val cheapestCents: Long,
    val budget: BudgetRecord?,
    /** Σ (final − offer) over the trades with both. */
    val extraCents: Long,
) {
    val forecastCents: Long get() = paidCents + openCents + cheapestCents
    val bufferCents: Long? get() = budget?.let { it.totalCents - forecastCents }

    companion object {
        val EMPTY = CostSummary(emptyList(), emptyList(), 0, 0, 0, null, 0)
    }

    /** Names of the trades without any priced offer and without a final price, in phase order. */
    val missing: List<String> get() = trades.filter { it.kind == CostKind.Missing }.map { it.name }
}

/** docs/kosten-endpreis.md: the pure cost rules. */
object CostModel {
    fun summary(inputs: CostInputs): CostSummary {
        val trades = inputs.trades.sortedBy { it.phase }.map { trade(it, inputs) }
        val final = trades.filter { it.kind == CostKind.Paid }
        return CostSummary(
            trades = trades,
            expenses = inputs.expenses.sortedWith(compareByDescending<ExpenseRecord> { it.date }.thenBy { it.id }),
            paidCents = final.sumOf { it.cents ?: 0 } + inputs.expenses.sumOf { it.amountCents },
            openCents = trades.filter { it.kind == CostKind.Open }.sumOf { it.cents ?: 0 },
            cheapestCents = trades.filter { it.kind == CostKind.Forecast }.sumOf { it.cents ?: 0 },
            budget = inputs.budget,
            extraCents = final.sumOf { it.deltaCents ?: 0 },
        )
    }

    fun trade(trade: Trade, inputs: CostInputs): TradeCost {
        val priced = inputs.offers.filter { it.tradeId == trade.id }
            .mapNotNull { offer -> cents(offer.price)?.let { offer to it } }
            .sortedWith(compareBy({ it.second }, { it.first.id }))
        val awarded = priced.firstOrNull { it.first.id in inputs.awardedOfferIds }
        val reference = awarded ?: priced.firstOrNull()
        val final = inputs.finalPrices[trade.id]
        val (kind, cents) = when {
            final != null -> CostKind.Paid to final
            awarded != null -> CostKind.Open to awarded.second
            reference != null -> CostKind.Forecast to reference.second
            else -> CostKind.Missing to null
        }
        return TradeCost(
            trade.id, trade.name, kind, cents, reference?.second, reference?.first?.firm, awarded != null, priced.size,
        )
    }

    /** An offer price („9.800 €“, „9.800,50 €“, „9800“) in cents; anything else `null`. */
    fun cents(text: String): Long? = Money.parse(text)?.let(::toCents)

    /** An amount typed by the user, German decimals („86,40“, „86,40 €“, „1.234,5“), in cents; `null` if unreadable or not positive. */
    fun parseInput(text: String): Long? = cents(text.trim())

    private fun toCents(value: BigDecimal): Long = value.movePointRight(2).setScale(0, RoundingMode.HALF_UP).longValueExact()

    /** Whole euros for sums: „176.348 €“ (rounded), negative with „−“. */
    fun sum(cents: Long): String = sign(cents) + euros(Math.abs(cents), "#,##0") + " €"

    /** With cents, for single amounts and fields: „86,40 €“. */
    fun exact(cents: Long): String = sign(cents) + euros(Math.abs(cents), "#,##0.00") + " €"

    /** The delta badge: „+1.180 €“, „−350 €“, „±0 €“. */
    fun delta(cents: Long): String = when {
        cents > 0 -> "+" + sum(cents)
        cents < 0 -> sum(cents)
        else -> "±0 €"
    }

    private fun sign(cents: Long) = if (cents < 0) "−" else ""

    private fun euros(cents: Long, pattern: String): String {
        val format = DecimalFormat(pattern, DecimalFormatSymbols(Locale.GERMANY))
        format.roundingMode = RoundingMode.HALF_UP
        return format.format(BigDecimal.valueOf(cents, 2))
    }

    private val GERMAN_DATE: DateTimeFormatter = DateTimeFormatter.ofPattern("dd.MM.yyyy")

    /** ISO `yyyy-MM-dd` → „12.12.2026“; anything else unchanged. */
    fun date(iso: String): String = try {
        LocalDate.parse(iso).format(GERMAN_DATE)
    } catch (e: java.time.DateTimeException) {
        iso
    }

    /** „12.12.2026“ (also „1.2.2026“) → ISO; `null` when it is no date. */
    fun isoDate(text: String): String? = try {
        LocalDate.parse(text.trim(), DateTimeFormatter.ofPattern("d.M.uuuu").withResolverStyle(java.time.format.ResolverStyle.STRICT)).toString()
    } catch (e: java.time.DateTimeException) {
        null
    }
}
