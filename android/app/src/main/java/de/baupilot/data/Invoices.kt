package de.baupilot.data

import java.math.BigDecimal
import java.math.RoundingMode

/** docs/rechnungen.md, screen 70 „Gehört zu“: an open (or the already linked) installment, the final invoice or a new installment. */
sealed interface InvoiceTarget {
    data class Payment(val id: String) : InvoiceTarget
    data object Final : InvoiceTarget
    data object New : InvoiceTarget
}

/** One line of the card „Prüfung“: a green tick ([ok]) or a yellow warning. */
data class InvoiceCheckRow(val ok: Boolean, val text: String)

/** One Geldquelle row of screen 71 with what is left of it before this payment. */
data class SplitSource(val source: FundingRecord, val leftCents: Long)

/** „{own} aus Eigenkapital statt Darlehen: spart ca. {cents} …“ for the loan [loan]. */
data class SplitSaving(val ownCents: Long, val cents: Long, val loan: FundingRecord)

/** docs/rechnungen.md, Rechenregeln: invoice checks and the „Bezahlt aus“ split (pure; texts come from [InvoiceTexts]). */
object InvoiceModel {
    /** |invoice − expected| up to 1 € counts as „wie vereinbart“ (rounding). */
    const val TOLERANCE_CENTS = 100L

    /** The chips: the open installments (and the one this invoice is already linked to), then Schlussrechnung and Neuer Abschlag. */
    fun targets(trade: TradeCost?, documentId: String): List<InvoiceTarget> {
        if (trade?.awardCents == null) return listOf(InvoiceTarget.New)
        val payments = trade.payments.filter { !it.paid || it.documentId == documentId }.map { InvoiceTarget.Payment(it.id) }
        return payments + InvoiceTarget.Final + InvoiceTarget.New
    }

    /** Schlussrechnung when the PDF or the stored document says so; else the linked, else the nearest open installment; else new. */
    fun preselect(trade: TradeCost?, documentId: String, invoiceCents: Long?, final: Boolean): InvoiceTarget {
        val targets = targets(trade, documentId)
        if (final && InvoiceTarget.Final in targets) return InvoiceTarget.Final
        val award = trade?.awardCents ?: return InvoiceTarget.New
        trade.payments.firstOrNull { it.documentId == documentId }?.let { return InvoiceTarget.Payment(it.id) }
        val open = trade.payments.filter { !it.paid }
        val nearest = open.minByOrNull { Math.abs(it.cents(award) - (invoiceCents ?: 0)) } ?: return InvoiceTarget.New
        return InvoiceTarget.Payment(nearest.id)
    }

    /** The paid installments of [trade] that are not this invoice's and not [target]: what was billed before it. */
    fun paidBefore(trade: TradeCost, documentId: String, target: InvoiceTarget): List<PaymentRecord> = trade.payments.filter {
        it.paid && it.documentId != documentId && (target as? InvoiceTarget.Payment)?.id != it.id
    }

    /** Firm read from the PDF vs. the awarded offer's firm, ignoring case and spaces; either may contain the other. */
    fun sameFirm(read: String, awarded: String): Boolean {
        val a = read.lowercase().filterNot { it.isWhitespace() }
        val b = awarded.lowercase().filterNot { it.isWhitespace() }
        return a.isNotEmpty() && b.isNotEmpty() && (a.contains(b) || b.contains(a))
    }

    fun checks(trade: TradeCost?, documentId: String, target: InvoiceTarget, invoiceCents: Long?, readFirm: String?): List<InvoiceCheckRow> {
        val award = trade?.awardCents ?: return listOf(InvoiceCheckRow(false, InvoiceTexts.NO_AWARD))
        val rows = mutableListOf<InvoiceCheckRow>()
        if (readFirm != null && trade.offerFirm != null) {
            rows += if (sameFirm(readFirm, trade.offerFirm)) InvoiceCheckRow(true, InvoiceTexts.FIRM_OK)
            else InvoiceCheckRow(false, InvoiceTexts.firmDiffers(readFirm, trade.offerFirm))
        }
        val invoice = invoiceCents ?: return rows
        val before = paidBefore(trade, documentId, target)
        val paidBefore = before.sumOf { it.paidCents(award) }
        if (target == InvoiceTarget.Final) {
            val delta = invoice - award
            rows += if (Math.abs(delta) <= TOLERANCE_CENTS) InvoiceCheckRow(true, InvoiceTexts.finalSame(CostModel.sum(invoice)))
            else InvoiceCheckRow(delta < 0, InvoiceTexts.finalDelta(CostModel.sum(invoice), CostModel.sum(Math.abs(delta)), delta > 0, deltaPercent(delta, award)))
            rows += InvoiceCheckRow(true, InvoiceTexts.finalRest(before.size, CostModel.sum(paidBefore), CostModel.sum((invoice - paidBefore).coerceAtLeast(0))))
            return rows
        }
        (target as? InvoiceTarget.Payment)?.let { t -> trade.payments.firstOrNull { it.id == t.id } }?.let { payment ->
            val expected = payment.cents(award)
            val agreed = payment.percentBp?.let { "${CostModel.percent(it)} = ${CostModel.sum(expected)}" } ?: CostModel.sum(expected)
            val delta = invoice - expected
            rows += if (Math.abs(delta) <= TOLERANCE_CENTS) InvoiceCheckRow(true, InvoiceTexts.agreed(agreed))
            else InvoiceCheckRow(false, InvoiceTexts.deviates(CostModel.sum(Math.abs(delta)), delta > 0, agreed))
        }
        val billed = paidBefore + invoice
        val percent = BigDecimal.valueOf(billed * 100).divide(BigDecimal.valueOf(award.coerceAtLeast(1)), 0, RoundingMode.HALF_UP).toLong()
        rows += InvoiceCheckRow(billed <= award + TOLERANCE_CENTS, InvoiceTexts.billed(CostModel.sum(billed), CostModel.sum(award), percent))
        return rows
    }

    /** „+3,1 %“ / „−2,5 %“: the delta against the offer with one decimal. */
    fun deltaPercent(delta: Long, award: Long): String {
        val value = BigDecimal.valueOf(Math.abs(delta) * 100).divide(BigDecimal.valueOf(award.coerceAtLeast(1)), 1, RoundingMode.HALF_UP)
        return (if (delta < 0) "−" else "+") + value.toPlainString().replace('.', ',') + " %"
    }

    /**
     * The committed sources with what is left before this payment ([funding] computed without it, [unsplitPaidCents] the
     * paid money without a split). Non-loans share the unsplit estimate in list order (own first), loans what they can still pay out.
     */
    fun splitSources(sources: List<FundingRecord>, funding: FundingSummary, paid: List<PaidPayment>, unsplitPaidCents: Long): List<SplitSource> {
        val committed = sources.filter { it.committed }
        val parts = paid.flatMap { it.splits }
        var unsplit = unsplitPaidCents.coerceAtLeast(0)
        val left = committed.filterNot { it.isLoan }.sortedBy { if (it.kind == FundingRecord.OWN) 0 else 1 }.associate { s ->
            val avail = (s.amountCents - parts.filter { it.fundingId == s.id }.sumOf { it.cents }).coerceAtLeast(0)
            val used = minOf(avail, unsplit)
            unsplit -= used
            s.id to avail - used
        }
        return committed.map { s ->
            SplitSource(s, if (s.isLoan) (s.amountCents - (funding.drawnCents[s.id] ?: s.drawnCents ?: 0)).coerceAtLeast(0) else left.getValue(s.id))
        }
    }

    /** RE-D4/RE-D11: own money first (own, then the other non-loans), capped by what is left; the rest onto the loan with the largest rest. */
    fun prefill(rows: List<SplitSource>, amountCents: Long): Map<String, Long> {
        val values = rows.associate { it.source.id to 0L }.toMutableMap()
        var rest = amountCents
        for (row in rows.filterNot { it.source.isLoan }.sortedBy { if (it.source.kind == FundingRecord.OWN) 0 else 1 }) {
            val take = minOf(rest, row.leftCents)
            values[row.source.id] = take
            rest -= take
        }
        if (rest > 0) {
            val loan = rows.filter { it.source.isLoan }.maxByOrNull { it.leftCents }
            if (loan != null) values[loan.source.id] = rest
            else rows.firstOrNull { !it.source.isLoan }?.let { values[it.source.id] = values.getValue(it.source.id) + rest }
        }
        return values
    }

    /** The green card of screen 71: own money next to a loan part with a rate (the highest rate of the loan parts). */
    fun saving(rows: List<SplitSource>, values: Map<String, Long>): SplitSaving? {
        val own = rows.filterNot { it.source.isLoan }.sumOf { values[it.source.id] ?: 0 }
        val loan = rows.filter { it.source.isLoan && (values[it.source.id] ?: 0) > 0 && it.source.interestBp != null }
            .maxByOrNull { it.source.interestBp!! }?.source ?: return null
        if (own <= 0) return null
        return SplitSaving(own, CostModel.interest(own * loan.interestBp!!), loan)
    }
}

/** docs/rechnungen.md: the texts of screen 70 (word for word from AndRechnungPruefen.dc.html and the spec). */
object InvoiceTexts {
    const val NO_AWARD = "Für dieses Gewerk ist noch kein Angebot beauftragt."
    const val FIRM_OK = "Firma wie im Auftrag"
    fun firmDiffers(read: String, awarded: String) = "Firma weicht ab: $read statt $awarded"
    fun agreed(agreed: String) = "Wie vereinbart: $agreed"
    fun deviates(amount: String, more: Boolean, agreed: String) = "$amount ${if (more) "mehr" else "weniger"} als vereinbart ($agreed)"
    fun billed(billed: String, award: String, percent: Long) = "Abgerechnet mit dieser Rechnung: $billed von $award Auftrag ($percent %)"
    fun finalSame(price: String) = "Endpreis $price wie im Angebot"
    fun finalDelta(price: String, amount: String, more: Boolean, percent: String) =
        "Endpreis $price · $amount ${if (more) "mehr" else "weniger"} als das Angebot ($percent)"
    fun finalRest(count: Int, paid: String, rest: String) =
        "Schon bezahlt ($count ${if (count == 1) "Abschlag" else "Abschläge"}) $paid · Noch zu zahlen $rest"
}

/**
 * What screens 70/71 save (LocalRepository.saveInvoice). [paid] `null` keeps the paid state („Nur sichern“), `true`
 * marks it paid on [paidAt] with [splits], `false` marks it open again (clears date and splits). [invoiceCents] `null`
 * keeps the assigned amount (screen 71 from „Abschlag“). [restCents]: the Schlusszahlung of a final invoice.
 */
data class InvoiceSave(
    val tradeId: String,
    val target: InvoiceTarget,
    val documentId: String? = null,
    val invoiceCents: Long? = null,
    val title: String = "",
    val restCents: Long? = null,
    val paid: Boolean? = null,
    val paidAt: String? = null,
    val splits: List<PaymentSplit>? = null,
    val read: DocumentSuggestion? = null,
)
