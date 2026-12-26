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

/**
 * docs/abschlagszahlungen.md: one installment of a trade (`payments` table). Either a share of the awarded offer
 * ([percentBp], 4000 = 40 %) or a fixed [amountCents]; [paidAt] ISO `yyyy-MM-dd` once paid.
 */
@Serializable
data class PaymentRecord(
    val id: String,
    val tradeId: String,
    val title: String,
    val percentBp: Long? = null,
    val amountCents: Long? = null,
    val paidAt: String? = null,
) {
    val paid: Boolean get() = paidAt != null

    /** The amount in cents: the share of [awardCents] (rounded to the cent) or the fixed amount; 0 without either. */
    fun cents(awardCents: Long?): Long = amountCents
        ?: percentBp?.let { bp -> awardCents?.let { BigDecimal.valueOf(it * bp).divide(BigDecimal(10_000), 0, RoundingMode.HALF_UP).toLong() } }
        ?: 0

    /** The share in basis points: [percentBp], or the fixed amount converted against [awardCents]. */
    fun shareBp(awardCents: Long?): Long = percentBp
        ?: amountCents?.let { a -> awardCents?.takeIf { it > 0 }?.let { BigDecimal.valueOf(a * 10_000).divide(BigDecimal(it), 0, RoundingMode.HALF_UP).toLong() } }
        ?: 0
}

/** One final price of the demo project (fixture `costs.finalPrices`). */
@Serializable
data class FixtureFinalPrice(val tradeId: String, val cents: Long)

/** docs/eigenleistung.md: a trade of the demo project done by the owners (`trades.selfPerformed`, `materialEstimateCents`). */
@Serializable
data class FixtureSelfPerformed(val tradeId: String, val estimateCents: Long? = null)

/**
 * The demo project's sync-only cost fields (I7: they never reach the record DTOs): the awarded offers (`offers.state`),
 * the final prices (`trades.finalPriceCents`) and the Eigenleistung trades. The seeder writes them onto the fixture rows.
 */
@Serializable
data class FixtureCosts(
    val awardedOfferIds: List<String>,
    val finalPrices: List<FixtureFinalPrice>,
    val selfPerformed: List<FixtureSelfPerformed> = emptyList(),
    /** docs/abschlagszahlungen.md: the demo's installments (`payments` table). */
    val payments: List<PaymentRecord> = emptyList(),
)

/** What the cost overview is computed from. [budget] `null`: none entered yet. */
data class CostInputs(
    val trades: List<Trade>,
    val offers: List<Offer>,
    val awardedOfferIds: Set<String>,
    val finalPrices: Map<String, Long>,
    val expenses: List<ExpenseRecord>,
    val budget: BudgetRecord?,
    /** docs/eigenleistung.md: the Eigenleistung trades and their material estimate in cents (`null`: none). */
    val selfTrades: Map<String, Long?> = emptyMap(),
    /** docs/abschlagszahlungen.md: the installments of all trades. */
    val payments: List<PaymentRecord> = emptyList(),
    /** docs/haus-fragen.md: optional trades stay out of the overview and the forecast. */
    val optionalTrades: Set<String> = emptySet(),
)

/** How a trade counts in the overview (docs/kosten-endpreis.md, Rechenregeln). */
enum class CostKind { Paid, Open, Forecast, Missing, Self }

/**
 * One trade of the overview. [cents] is the final price, the awarded or the cheapest offer, or `null` ([CostKind.Missing]).
 * [offerCents]/[offerFirm] is the trade's offer of reference: the awarded one, else the cheapest with a price.
 * Eigenleistung ([CostKind.Self]): [cents] is the larger of [estimateCents] and [materialCents], offers do not count.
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
    /** Σ of the trade's own expenses (the material of an Eigenleistung). */
    val materialCents: Long = 0,
    val estimateCents: Long? = null,
    /** docs/abschlagszahlungen.md: the trade's installments (only awarded, non-self trades), in order. */
    val payments: List<PaymentRecord> = emptyList(),
) {
    /** The awarded offer, the base of the installments' shares. */
    val awardCents: Long? get() = offerCents?.takeIf { offerAwarded }

    /** Σ of the paid installments. */
    val paidInstallmentsCents: Long get() = payments.filter { it.paid }.sumOf { it.cents(awardCents) }

    /** „N % verplant“: Σ shares in basis points. */
    val plannedBp: Long get() = payments.sumOf { it.shareBp(awardCents) }

    /** What still counts as „Beauftragt, noch offen“: an open trade's award minus its paid installments, never below 0. */
    val openRestCents: Long get() = if (kind == CostKind.Open) ((cents ?: 0) - paidInstallmentsCents).coerceAtLeast(0) else 0

    /** Eigenleistung: estimate still to buy, never below 0. */
    val materialOpenCents: Long get() = if (kind == CostKind.Self) ((estimateCents ?: 0) - materialCents).coerceAtLeast(0) else 0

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
    /** docs/eigenleistung.md „Eigenleistung, Material offen“: Σ max(0, estimate − material). */
    val selfOpenCents: Long = 0,
    /** docs/ux-review-onboarding.md OB-40: the optional trades (name, cheapest priced offer), in phase order. */
    val optional: List<Pair<String, Long?>> = emptyList(),
) {
    val forecastCents: Long get() = paidCents + openCents + cheapestCents + selfOpenCents
    val hasSelf: Boolean get() = trades.any { it.kind == CostKind.Self }
    val bufferCents: Long? get() = budget?.let { it.totalCents - forecastCents }

    companion object {
        val EMPTY = CostSummary(emptyList(), emptyList(), 0, 0, 0, null, 0)
    }

    /** docs/ux-review-feedback.md FB-19e: no budget, no priced offer or price, no installment and no expense. */
    val isEmpty: Boolean
        get() = (budget?.totalCents ?: 0L) == 0L && expenses.isEmpty() &&
            trades.all { it.kind == CostKind.Missing && it.payments.isEmpty() }

    /** Names of the trades without any priced offer and without a final price, in phase order. */
    val missing: List<String> get() = trades.filter { it.kind == CostKind.Missing }.map { it.name }
}

/** docs/kosten-endpreis.md: the pure cost rules. */
object CostModel {
    fun summary(inputs: CostInputs): CostSummary {
        val trades = inputs.trades.filter { it.id !in inputs.optionalTrades }.sortedBy { it.phase }.map { trade(it, inputs) }
        val final = trades.filter { it.kind == CostKind.Paid }
        return CostSummary(
            trades = trades,
            expenses = inputs.expenses.sortedWith(compareByDescending<ExpenseRecord> { it.date }.thenBy { it.id }),
            // docs/abschlagszahlungen.md: paid installments of open trades count as paid; with a final price only the final price.
            paidCents = final.sumOf { it.cents ?: 0 } + inputs.expenses.sumOf { it.amountCents } +
                trades.filter { it.kind == CostKind.Open }.sumOf { it.paidInstallmentsCents },
            openCents = trades.sumOf { it.openRestCents },
            cheapestCents = trades.filter { it.kind == CostKind.Forecast }.sumOf { it.cents ?: 0 },
            budget = inputs.budget,
            extraCents = final.sumOf { it.deltaCents ?: 0 },
            selfOpenCents = trades.sumOf { it.materialOpenCents },
            optional = inputs.trades.filter { it.id in inputs.optionalTrades }.sortedBy { it.phase }.map { trade ->
                trade.name to inputs.offers.filter { it.tradeId == trade.id }.mapNotNull { cents(it.price) }.minOrNull()
            },
        )
    }

    fun trade(trade: Trade, inputs: CostInputs): TradeCost {
        val priced = inputs.offers.filter { it.tradeId == trade.id }
            .mapNotNull { offer -> cents(offer.price)?.let { offer to it } }
            .sortedWith(compareBy({ it.second }, { it.first.id }))
        val awarded = priced.firstOrNull { it.first.id in inputs.awardedOfferIds }
        val reference = awarded ?: priced.firstOrNull()
        if (trade.id in inputs.selfTrades) {
            val material = inputs.expenses.filter { it.tradeId == trade.id }.sumOf { it.amountCents }
            val estimate = inputs.selfTrades[trade.id]
            return TradeCost(
                trade.id, trade.name, CostKind.Self, maxOf(estimate ?: 0, material), null, null, false, priced.size,
                materialCents = material, estimateCents = estimate,
            )
        }
        val final = inputs.finalPrices[trade.id]
        val (kind, cents) = when {
            final != null -> CostKind.Paid to final
            awarded != null -> CostKind.Open to awarded.second
            reference != null -> CostKind.Forecast to reference.second
            else -> CostKind.Missing to null
        }
        return TradeCost(
            trade.id, trade.name, kind, cents, reference?.second, reference?.first?.firm, awarded != null, priced.size,
            payments = if (awarded == null) emptyList() else inputs.payments.filter { it.tradeId == trade.id },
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

    /** Basis points as German percent: 4000 → „40 %“, 1250 → „12,5 %“. */
    fun percent(bp: Long): String =
        DecimalFormat("#,##0.##", DecimalFormatSymbols(Locale.GERMANY)).format(BigDecimal.valueOf(bp, 2)) + " %"

    /** A share typed by the user („40“, „40 %“, „12,5“) in basis points; `null` if unreadable or not positive. */
    fun parsePercent(text: String): Long? = text.trim().removeSuffix("%").trim().replace(',', '.')
        .toBigDecimalOrNull()?.takeIf { it.signum() > 0 }?.movePointRight(2)?.setScale(0, RoundingMode.HALF_UP)?.toLong()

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
