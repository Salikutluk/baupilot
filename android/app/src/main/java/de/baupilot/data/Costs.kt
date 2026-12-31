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
    /** docs/ux-review-2-scannen.md SC-4: the receipt (`documents` id, `expenses.documentId`, PR 112); "" once removed. */
    val documentId: String? = null,
) {
    /** The linked receipt, if any. */
    val receiptId: String? get() = documentId?.takeIf { it.isNotEmpty() }
}

/** docs/kosten-endpreis.md: the project's money (`budget` table, one row per project), integer cents. */
@Serializable
data class BudgetRecord(val ownCents: Long = 0, val loanCents: Long = 0, val otherCents: Long = 0) {
    val totalCents: Long get() = ownCents + loanCents + otherCents
}

/**
 * docs/finanzierung.md: one Geldquelle (`funding` table). [kind] is one of [KINDS]; loan fields ([interestBp] 345 = 3,45 %,
 * [drawnCents], [freeUntil] ISO `yyyy-MM-dd`) only for [isLoan].
 */
@Serializable
data class FundingRecord(
    val id: String,
    val kind: String,
    val title: String,
    val amountCents: Long,
    val committed: Boolean = true,
    val interestBp: Long? = null,
    val drawnCents: Long? = null,
    val freeUntil: String? = null,
) {
    val isLoan: Boolean get() = kind == LOAN || kind == KFW

    /** What a committed loan has not paid out yet; 0 for anything else. */
    val notDrawnCents: Long get() = if (isLoan && committed) (amountCents - (drawnCents ?: 0)).coerceAtLeast(0) else 0

    companion object {
        const val OWN = "own"
        const val LOAN = "loan"
        const val KFW = "kfw"
        const val GRANT = "grant"
        const val PRIVATE = "private"
        const val OTHER = "other"
        val KINDS = listOf(OWN, LOAN, KFW, GRANT, PRIVATE, OTHER)
    }
}

/** „Ab/Seit {Datum} Bereitstellungszinsen für {title}“; [started] when [freeUntil] is before today. */
data class InterestWarning(val title: String, val freeUntil: String, val started: Boolean)

/** docs/finanzierung.md, Rechenregeln: what the Geldquellen mean against the forecast. */
data class FundingSummary(
    val committedCents: Long,
    val plannedCents: Long,
    /** Committed per group: Eigenkapital, Darlehen (loan + kfw), Weitere. */
    val ownCents: Long,
    val loanCents: Long,
    val otherCents: Long,
    val notDrawnCents: Long,
    val ownLeftCents: Long,
    /** Committed − forecast; negative is a Finanzierungslücke. */
    val bufferCents: Long,
    val warnings: List<InterestWarning>,
    val forecastCents: Long,
    /** docs/rechnungen.md: what each committed loan paid out, with the split payments (only loans with a split part). */
    val drawnCents: Map<String, Long> = emptyMap(),
    /** docs/rechnungen.md „Zinsen gespart (geschätzt)“ per year in cents; `null` without a split with a loan rate. */
    val savedInterestCents: Long? = null,
) {
    /** The sources as screen 56 lists them: a loan's „ausgezahlt“ counts the split payments too (RE-D3). */
    fun shown(sources: List<FundingRecord>): List<FundingRecord> = sources.map { s -> drawnCents[s.id]?.let { s.copy(drawnCents = it) } ?: s }

    val withPlannedCents: Long? get() = if (plannedCents > 0) bufferCents + plannedCents else null
    val gap: Boolean get() = bufferCents < 0
    val reserveHint: Boolean get() = bufferCents >= 0 && bufferCents * 10 < forecastCents
    val loanNext: Boolean get() = ownLeftCents == 0L && notDrawnCents > 0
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
    /** docs/rechnungen.md: the invoice (`documents` id) assigned to this installment and its gross amount. */
    val documentId: String? = null,
    val invoiceCents: Long? = null,
    /** docs/rechnungen.md „Bezahlt aus“: which Geldquellen paid it (JSON text on the server). */
    val splits: List<PaymentSplit>? = null,
    /** docs/ux-review-2-felder.md FE-4: due date, ISO `yyyy-MM-dd` (`payments.dueDate`, PR 112); optional. */
    val dueDate: String? = null,
) {
    val paid: Boolean get() = paidAt != null

    /** docs/rechnungen.md: what was (or will be) paid: the invoice amount if one is assigned, else the planned amount. */
    fun paidCents(awardCents: Long?): Long = invoiceCents ?: cents(awardCents)

    /** The amount in cents: the share of [awardCents] (rounded to the cent) or the fixed amount; 0 without either. */
    fun cents(awardCents: Long?): Long = amountCents
        ?: percentBp?.let { bp -> awardCents?.let { BigDecimal.valueOf(it * bp).divide(BigDecimal(10_000), 0, RoundingMode.HALF_UP).toLong() } }
        ?: 0

    /** The share in basis points: [percentBp], or the fixed amount converted against [awardCents]. */
    fun shareBp(awardCents: Long?): Long = percentBp
        ?: amountCents?.let { a -> awardCents?.takeIf { it > 0 }?.let { BigDecimal.valueOf(a * 10_000).divide(BigDecimal(it), 0, RoundingMode.HALF_UP).toLong() } }
        ?: 0
}

/** docs/rechnungen.md: the part [cents] of a payment that came from the Geldquelle [fundingId]. */
@Serializable
data class PaymentSplit(val fundingId: String, val cents: Long)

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
    /** docs/finanzierung.md: the demo's Geldquellen (`funding` table). */
    val funding: List<FundingRecord> = emptyList(),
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
    /** docs/finanzierung.md: the project's Geldquellen (live rows); empty: [budget] stands in (legacy). */
    val funding: List<FundingRecord> = emptyList(),
    /** For the ids of legacy sources (`<projectId>.funding-own` …). */
    val projectId: String = "",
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
    val paidInstallmentsCents: Long get() = payments.filter { it.paid }.sumOf { it.paidCents(awardCents) }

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
    /** docs/finanzierung.md: the Geldquellen, or those of the legacy budget row ([legacy]); empty: none entered. */
    val sources: List<FundingRecord>,
    /** Σ (final − offer) over the trades with both. */
    val extraCents: Long,
    /** docs/eigenleistung.md „Eigenleistung, Material offen“: Σ max(0, estimate − material). */
    val selfOpenCents: Long = 0,
    val legacy: Boolean = false,
    /** docs/ux-review-onboarding.md OB-40: the optional trades (name, cheapest priced offer), in phase order. */
    val optional: List<Pair<String, Long?>> = emptyList(),
) {
    val forecastCents: Long get() = paidCents + openCents + cheapestCents + selfOpenCents
    val hasSelf: Boolean get() = trades.any { it.kind == CostKind.Self }
    val bufferCents: Long? get() = if (sources.isEmpty()) null else funding().bufferCents

    /** docs/finanzierung.md: the funding figures; [today] decides the Bereitstellungszinsen warnings. */
    fun funding(today: LocalDate = LocalDate.now()): FundingSummary = CostModel.funding(sources, paidCents, forecastCents, today, paidPayments)

    /** docs/rechnungen.md: the paid installments with their paid amount (the base of splits, drawn loans and savings). */
    val paidPayments: List<PaidPayment>
        get() = trades.flatMap { t -> t.payments.filter { it.paid }.map { PaidPayment(it, it.paidCents(t.awardCents)) } }

    companion object {
        val EMPTY = CostSummary(emptyList(), emptyList(), 0, 0, 0, emptyList(), 0)
    }

    /** docs/ux-review-feedback.md FB-19e: no budget, no priced offer or price, no installment and no expense. */
    val isEmpty: Boolean
        get() = sources.sumOf { it.amountCents } == 0L && expenses.isEmpty() &&
            trades.all { it.kind == CostKind.Missing && it.payments.isEmpty() }

    /** Names of the trades without any priced offer and without a final price, in phase order. */
    val missing: List<String> get() = trades.filter { it.kind == CostKind.Missing }.map { it.name }
}

/** A paid installment and what was paid ([PaymentRecord.paidCents]). */
data class PaidPayment(val payment: PaymentRecord, val cents: Long) {
    val splits: List<PaymentSplit> get() = payment.splits.orEmpty().filter { it.cents > 0 }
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
            sources = inputs.funding.ifEmpty { legacyFunding(inputs.budget, inputs.projectId) },
            extraCents = final.sumOf { it.deltaCents ?: 0 },
            selfOpenCents = trades.sumOf { it.materialOpenCents },
            optional = inputs.trades.filter { it.id in inputs.optionalTrades }.sortedBy { it.phase }.map { trade ->
                trade.name to inputs.offers.filter { it.tradeId == trade.id }.mapNotNull { cents(it.price) }.minOrNull()
            },
            legacy = inputs.funding.isEmpty() && legacyFunding(inputs.budget, inputs.projectId).isNotEmpty(),
        )
    }

    /** docs/finanzierung.md „Alte Daten“: the budget row's non-zero values as committed sources. */
    fun legacyFunding(budget: BudgetRecord?, projectId: String): List<FundingRecord> = budget?.let {
        listOf(
            Triple(FundingRecord.OWN, "Eigenkapital", it.ownCents),
            Triple(FundingRecord.LOAN, "Bankdarlehen", it.loanCents),
            Triple(FundingRecord.OTHER, "Weitere Mittel", it.otherCents),
        ).filter { (_, _, cents) -> cents > 0 }.map { (kind, title, cents) -> FundingRecord("$projectId.funding-$kind", kind, title, cents) }
    }.orEmpty()

    /** How many days before [FundingRecord.freeUntil] the Bereitstellungszinsen warning starts. */
    const val INTEREST_WARN_DAYS = 60L

    /** docs/finanzierung.md and docs/rechnungen.md, Rechenregeln. [paid]: the paid installments (their splits count). */
    fun funding(
        sources: List<FundingRecord>,
        paidCents: Long,
        forecastCents: Long,
        today: LocalDate,
        paid: List<PaidPayment> = emptyList(),
    ): FundingSummary {
        val committed = sources.filter { it.committed }
        val loanIds = committed.filter { it.isLoan }.map { it.id }.toSet()
        val nonLoanIds = committed.filterNot { it.isLoan }.map { it.id }.toSet()
        val split = paid.filter { it.splits.isNotEmpty() }
        val parts = split.flatMap { it.splits }
        // RE-D3: a loan paid out by hand („vor der App“) plus its parts of split payments.
        val drawn = committed.filter { it.isLoan }.mapNotNull { loan ->
            val extra = parts.filter { it.fundingId == loan.id }.sumOf { it.cents }
            if (extra > 0) loan.id to (loan.drawnCents ?: 0) + extra else null
        }.toMap()
        val loans = committed.filter { it.isLoan }.map { l -> drawn[l.id]?.let { l.copy(drawnCents = it) } ?: l }
        val nonLoan = committed.filterNot { it.isLoan }.sumOf { it.amountCents }
        val committedCents = committed.sumOf { it.amountCents }
        // The old estimate stays for money paid without a split; split parts count where they came from.
        val unsplitPaid = paidCents - split.sumOf { it.cents }
        val saved = split.mapNotNull { p ->
            val rate = p.splits.filter { it.fundingId in loanIds }.mapNotNull { s -> committed.first { it.id == s.fundingId }.interestBp }.maxOrNull()
                ?: return@mapNotNull null
            p.splits.filter { it.fundingId in nonLoanIds }.sumOf { it.cents } * rate
        }
        return FundingSummary(
            committedCents = committedCents,
            plannedCents = sources.filterNot { it.committed }.sumOf { it.amountCents },
            ownCents = committed.filter { it.kind == FundingRecord.OWN }.sumOf { it.amountCents },
            loanCents = loans.sumOf { it.amountCents },
            otherCents = committed.filter { !it.isLoan && it.kind != FundingRecord.OWN }.sumOf { it.amountCents },
            notDrawnCents = loans.sumOf { it.notDrawnCents },
            ownLeftCents = (nonLoan - parts.filter { it.fundingId in nonLoanIds }.sumOf { it.cents } - unsplitPaid).coerceAtLeast(0),
            bufferCents = committedCents - forecastCents,
            warnings = loans.filter { it.notDrawnCents > 0 }.mapNotNull { loan ->
                val until = loan.freeUntil?.let { runCatching { LocalDate.parse(it) }.getOrNull() } ?: return@mapNotNull null
                if (until.isAfter(today.plusDays(INTEREST_WARN_DAYS))) null else InterestWarning(loan.title, loan.freeUntil, until.isBefore(today))
            },
            forecastCents = forecastCents,
            drawnCents = drawn,
            savedInterestCents = if (saved.isEmpty()) null else interest(saved.sum()),
        )
    }

    /** Σ cents × basis points → cents per year (÷ 10.000, rounded). */
    fun interest(centsTimesBp: Long): Long = BigDecimal.valueOf(centsTimesBp).divide(BigDecimal(10_000), 0, RoundingMode.HALF_UP).toLong()

    fun trade(trade: Trade, inputs: CostInputs): TradeCost {
        val priced = inputs.offers.filter { it.tradeId == trade.id }
            .mapNotNull { offer -> cents(offer.price)?.let { offer to it } }
            .sortedWith(compareBy({ it.second }, { it.first.id }))
        val awarded = priced.firstOrNull { it.first.id in inputs.awardedOfferIds }
        // docs/ux-review-4.md UX4-A: an awarded offer without a price (the Hausanbieter) makes the trade awarded without an
        // amount: no forecast, no figure; final price and installments work as for any awarded trade.
        val unpriced = if (awarded != null) null else inputs.offers.firstOrNull { it.tradeId == trade.id && it.id in inputs.awardedOfferIds && cents(it.price) == null }
        val reference = awarded ?: priced.firstOrNull().takeIf { unpriced == null }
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
            unpriced != null -> CostKind.Open to null
            reference != null -> CostKind.Forecast to reference.second
            else -> CostKind.Missing to null
        }
        return TradeCost(
            trade.id, trade.name, kind, cents, reference?.second, reference?.first?.firm ?: unpriced?.firm, awarded != null || unpriced != null,
            priced.size,
            payments = if (awarded == null && unpriced == null) emptyList() else inputs.payments.filter { it.tradeId == trade.id },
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

    /** A field value: whole euros („9.200 €“) unless there are cents („9.200,50 €“). */
    fun amount(cents: Long): String = if (cents % 100 == 0L) sum(cents) else exact(cents)

    /** The delta badge: „+1.180 €“, „−350 €“, „±0 €“. */
    fun delta(cents: Long): String = when {
        cents > 0 -> "+" + sum(cents)
        cents < 0 -> sum(cents)
        else -> "±0 €"
    }

    /** Basis points as German percent: 4000 → „40 %“, 1250 → „12,5 %“. */
    fun percent(bp: Long): String =
        DecimalFormat("#,##0.##", DecimalFormatSymbols(Locale.GERMANY)).format(BigDecimal.valueOf(bp, 2)) + " %"

    /** Like [parseInput], but „0“ / „0 €“ is 0 („Bereits ausgezahlt“, docs/finanzierung.md). */
    fun parseNonNegative(text: String): Long? = parseInput(text)
        ?: text.trim().removeSuffix("€").trim().takeIf { it.isNotEmpty() && it.all { c -> c == '0' || c == ',' || c == '.' } }?.let { 0L }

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
