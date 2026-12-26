package de.baupilot.data

import de.baupilot.screens.costs.paidBp
import de.baupilot.screens.costs.wholePercent
import java.io.File
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/kosten-endpreis.md: Bezahlt, Offen, Prognose, Fehlt and the sums of the demo project (AndKosten.dc.html). */
class CostModelTest {
    private val inputs: CostInputs = runBlocking {
        MockRepository(File(System.getProperty("baupilot.repoRoot"), "fixtures/baupilot.json").readText()).costInputs()
    }
    private val summary = CostModel.summary(inputs)
    private fun trade(id: String) = summary.trades.first { it.tradeId == id }

    @Test
    fun demoSumsMatchThePrototype() {
        // docs/eigenleistung.md: Maler is an Eigenleistung with 412,80 € material of 3.500 € estimated.
        // docs/abschlagszahlungen.md: 25.760 € of Fenster & Türen already paid in installments.
        assertEquals("202.520 €", CostModel.sum(summary.paidCents))
        assertEquals("32.640 €", CostModel.sum(summary.openCents))
        assertEquals("48.700 €", CostModel.sum(summary.cheapestCents))
        assertEquals("3.087 €", CostModel.sum(summary.selfOpenCents))
        assertEquals("286.948 €", CostModel.sum(summary.forecastCents))
        assertEquals("692.000 €", CostModel.sum(summary.funding().committedCents))
        assertEquals("405.052 €", CostModel.sum(summary.bufferCents!!))
        assertEquals("3.230 €", CostModel.sum(summary.extraCents))
        assertEquals(listOf("Fliesen", "Außenanlagen"), summary.missing)
    }

    @Test
    fun eachTradeTakesFinalElseAwardedElseCheapest() {
        assertEquals(CostKind.Paid to 1538000L, trade("earthworks").let { it.kind to it.cents })
        assertEquals(118000L, trade("earthworks").deltaCents)
        assertEquals(CostKind.Open to 3680000L, trade("windows").let { it.kind to it.cents })
        // Two offers for Sanitär: the cheaper one counts.
        assertEquals(CostKind.Forecast to 3890000L, trade("plumbing").let { it.kind to it.cents })
        assertEquals(2, trade("plumbing").pricedOffers)
        assertEquals(CostKind.Missing to null, trade("tiles").let { it.kind to it.cents })
    }

    @Test
    fun negativeBufferAndExpensesCountAsPaid() {
        val tight = CostModel.summary(inputs.copy(funding = emptyList(), budget = BudgetRecord(ownCents = 20000000)))
        assertEquals("−86.948 €", CostModel.sum(tight.bufferCents!!))
        val more = CostModel.summary(inputs.copy(expenses = inputs.expenses + ExpenseRecord("x", "Schrauben", null, 1000, "2026-12-16", null)))
        assertEquals(summary.paidCents + 1000, more.paidCents)
        assertEquals("x", more.expenses.first().id)
        assertNull(CostModel.summary(inputs.copy(funding = emptyList(), budget = null)).bufferCents)
    }

    /** docs/abschlagszahlungen.md: shares of the award, fixed amounts, and a final price that ends the plan. */
    @Test
    fun installmentsMovePaidMoneyOutOfOpen() {
        val windows = trade("windows")
        assertEquals(listOf(1104000L, 1472000L, 1104000L), windows.payments.map { it.cents(windows.awardCents) })
        assertEquals(2576000L, windows.paidInstallmentsCents)
        assertEquals(1104000L, windows.openRestCents)
        assertEquals(10_000L, windows.plannedBp)
        assertEquals("70 %", wholePercent(windows.paidBp()))
        // Rohbau has a final price: it counts as before, the installments only show what has flowed.
        val shell = trade("shell")
        assertEquals(CostKind.Paid, shell.kind)
        assertEquals(11_250_000L, shell.paidInstallmentsCents)
        assertEquals(0L, shell.openRestCents)

        // A fixed amount and overpaying: paid grows, open never goes below 0, the forecast grows with it.
        val extra = PaymentRecord("x", "windows", "Nachtrag", amountCents = 1_500_000, paidAt = "2026-12-18")
        val more = CostModel.summary(inputs.copy(payments = inputs.payments + extra))
        assertEquals(summary.paidCents + 1_500_000, more.paidCents)
        assertEquals(summary.openCents - 1_104_000, more.openCents)
        assertEquals(14_076L, more.trades.first { it.tradeId == "windows" }.plannedBp)
        // Unawarded and self-performed trades ignore installments.
        val stray = CostModel.summary(inputs.copy(payments = listOf(PaymentRecord("y", "plumbing", "A", 5000, paidAt = "2026-12-01"))))
        assertTrue(stray.trades.first { it.tradeId == "plumbing" }.payments.isEmpty())
    }

    @Test
    fun percentTextsRoundTrip() {
        assertEquals("40 %", CostModel.percent(4000))
        assertEquals("12,5 %", CostModel.percent(1250))
        assertEquals(1250L, CostModel.parsePercent("12,5 %"))
        assertEquals(4000L, CostModel.parsePercent("40"))
        assertNull(CostModel.parsePercent("0"))
        assertNull(CostModel.parsePercent("viel"))
        // 33,33 % of 100,01 € rounds half up to the cent.
        assertEquals(3333L, PaymentRecord("p", "t", "A", percentBp = 3333).cents(10_001))
    }

    @Test
    fun selfTradeCountsOnlyItsMaterial() {
        val painting = trade("painting")
        assertEquals(CostKind.Self, painting.kind)
        assertEquals(41280L, painting.materialCents)
        assertEquals(350000L, painting.estimateCents)
        assertEquals(350000L, painting.cents)
        assertEquals(308720L, painting.materialOpenCents)
        assertNull(painting.deltaCents)
        // An Eigenleistung ignores its offers, its final price and an award; material over the estimate leaves 0 open.
        val electrical = CostModel.summary(
            inputs.copy(
                selfTrades = mapOf("electrical" to 100000L),
                finalPrices = inputs.finalPrices + ("electrical" to 999L),
                expenses = inputs.expenses + ExpenseRecord("e", "Kabel", null, 150000, "2026-12-16", "electrical"),
            ),
        )
        val self = electrical.trades.first { it.tradeId == "electrical" }
        assertEquals(CostKind.Self to 150000L, self.kind to self.cents)
        assertEquals(0L, electrical.selfOpenCents)
        // Its awarded offer (21.600 €) no longer counts as open; Maler, no longer an Eigenleistung, has no offer.
        assertEquals(summary.openCents - 2160000, electrical.openCents)
        assertEquals(CostKind.Missing, electrical.trades.first { it.tradeId == "painting" }.kind)
        // Without an estimate nothing is open.
        val noEstimate = CostModel.summary(inputs.copy(selfTrades = mapOf("painting" to null)))
        assertEquals(0L, noEstimate.selfOpenCents)
        assertEquals(41280L, noEstimate.trades.first { it.tradeId == "painting" }.cents)
    }

    @Test
    fun parsesAndFormatsGermanAmounts() {
        assertEquals(980000L, CostModel.cents("9.800 €"))
        assertEquals(8640L, CostModel.parseInput("86,40"))
        assertEquals(8640L, CostModel.parseInput(" 86,40 € "))
        assertEquals(123450L, CostModel.parseInput("1.234,5"))
        assertNull(CostModel.parseInput("viel"))
        assertEquals("86,40 €", CostModel.exact(8640))
        assertEquals("37.450,00 €", CostModel.exact(3745000))
        assertEquals("+1.180 €", CostModel.delta(118000))
        assertEquals("−350 €", CostModel.delta(-35000))
        assertEquals("±0 €", CostModel.delta(0))
        assertEquals("12.12.2026", CostModel.date("2026-12-12"))
        assertEquals("2026-02-01", CostModel.isoDate("1.2.2026"))
        assertNull(CostModel.isoDate("31.02.2026"))
    }

    // ---- docs/finanzierung.md ----

    private val today = java.time.LocalDate.of(2026, 12, 23)
    private fun source(kind: String, cents: Long, committed: Boolean = true, drawn: Long? = null, freeUntil: String? = null, title: String = kind) =
        FundingRecord(title, kind, title, cents, committed, drawnCents = drawn, freeUntil = freeUntil)

    @Test
    fun demoFundingMatchesThePrototype() {
        val f = summary.funding(today)
        assertEquals(listOf("Eigenkapital", "Sparkasse Baudarlehen", "KfW 297", "Eltern"), summary.sources.map { it.title })
        assertEquals("692.000 €", CostModel.sum(f.committedCents))
        assertEquals("20.000 €", CostModel.sum(f.plannedCents))
        // docs/rechnungen.md (RE-D7): „Material geliefert“ was paid 7.360 € own money + 7.360 € Sparkasse.
        assertEquals("434.640 €", CostModel.sum(f.notDrawnCents))
        assertEquals("54.840 €", CostModel.sum(f.ownLeftCents))
        assertEquals("254 € im Jahr", de.baupilot.screens.ScreenCopy.Costs.perYear(CostModel.sum(f.savedInterestCents!!)))
        assertEquals("Zugesagt · 3,45 % · 7.360 € ausgezahlt", de.baupilot.screens.ScreenCopy.Costs.sourceSub(f.shown(summary.sources)[1]))
        assertEquals("405.052 €", CostModel.sum(f.bufferCents))
        assertEquals("425.052 €", CostModel.sum(f.withPlannedCents!!))
        assertEquals(listOf(InterestWarning("Sparkasse Baudarlehen", "2027-02-15", started = false)), f.warnings)
        assertEquals(false, f.reserveHint)
        assertEquals(false, f.loanNext)
        assertEquals("Eigenkapital 250.000 € · Darlehen 442.000 €", de.baupilot.screens.ScreenCopy.Costs.groups(f.ownCents, f.loanCents, f.otherCents))
        assertEquals("Zugesagt · 3,45 %", de.baupilot.screens.ScreenCopy.Costs.sourceSub(summary.sources[1]))
        assertEquals("Geplant", de.baupilot.screens.ScreenCopy.Costs.sourceSub(summary.sources[3]))
    }

    // ---- docs/rechnungen.md ----

    private val windows get() = trade("windows")
    private val doc = "doc-invoice-windows-2"

    @Test
    fun demoInvoiceChecksLikeThePrototype() {
        assertEquals(
            listOf(InvoiceTarget.Payment("pay-windows-3"), InvoiceTarget.Final, InvoiceTarget.New),
            InvoiceModel.targets(windows, doc),
        )
        val target = InvoiceModel.preselect(windows, doc, 1840000, final = false)
        assertEquals(InvoiceTarget.Payment("pay-windows-3"), target)
        assertEquals(
            listOf(
                InvoiceCheckRow(true, "Firma wie im Auftrag"),
                InvoiceCheckRow(false, "7.360 € mehr als vereinbart (30 % = 11.040 €)"),
                InvoiceCheckRow(false, "Abgerechnet mit dieser Rechnung: 44.160 € von 36.800 € Auftrag (120 %)"),
            ),
            InvoiceModel.checks(windows, doc, target, 1840000, "Fensterbau Weber"),
        )
        // Exactly as agreed (within 1 €), less, another firm, no firm read.
        assertEquals(
            listOf(InvoiceCheckRow(false, "Firma weicht ab: Holzbau Becker statt Fensterbau Weber"), InvoiceCheckRow(true, "Wie vereinbart: 30 % = 11.040 €"), InvoiceCheckRow(true, "Abgerechnet mit dieser Rechnung: 36.800 € von 36.800 € Auftrag (100 %)")),
            InvoiceModel.checks(windows, doc, target, 1104040, "Holzbau Becker"),
        )
        assertEquals("1.040 € weniger als vereinbart (30 % = 11.040 €)", InvoiceModel.checks(windows, doc, target, 1000000, null)[0].text)
        assertTrue(InvoiceModel.sameFirm("FENSTERBAU  weber GmbH", "Fensterbau Weber"))
    }

    @Test
    fun finalInvoiceShowsPriceAndRest() {
        assertEquals(InvoiceTarget.Final, InvoiceModel.preselect(windows, doc, 3795000, final = true))
        assertEquals(
            listOf(
                InvoiceCheckRow(false, "Endpreis 37.950 € · 1.150 € mehr als das Angebot (+3,1 %)"),
                InvoiceCheckRow(true, "Schon bezahlt (2 Abschläge) 25.760 € · Noch zu zahlen 12.190 €"),
            ),
            InvoiceModel.checks(windows, doc, InvoiceTarget.Final, 3795000, null),
        )
        assertEquals("Endpreis 35.000 € · 1.800 € weniger als das Angebot (−4,9 %)", InvoiceModel.checks(windows, doc, InvoiceTarget.Final, 3500000, null)[0].text)
        assertEquals("Endpreis 36.800 € wie im Angebot", InvoiceModel.checks(windows, doc, InvoiceTarget.Final, 3680000, null)[0].text)
        // Never below 0.
        assertEquals("Schon bezahlt (2 Abschläge) 25.760 € · Noch zu zahlen 0 €", InvoiceModel.checks(windows, doc, InvoiceTarget.Final, 100000, null)[1].text)
    }

    @Test
    fun fixedAmountNewAndUnawardedInvoices() {
        val fixed = windows.copy(payments = windows.payments.map { if (it.id == "pay-windows-3") it.copy(percentBp = null, amountCents = 1104000) else it })
        assertEquals("Wie vereinbart: 11.040 €", InvoiceModel.checks(fixed, doc, InvoiceTarget.Payment("pay-windows-3"), 1104000, null)[0].text)
        assertEquals("7.360 € mehr als vereinbart (11.040 €)", InvoiceModel.checks(fixed, doc, InvoiceTarget.Payment("pay-windows-3"), 1840000, null)[0].text)
        assertEquals(listOf("Abgerechnet mit dieser Rechnung: 44.160 € von 36.800 € Auftrag (120 %)"), InvoiceModel.checks(windows, doc, InvoiceTarget.New, 1840000, null).map { it.text })
        // Linked to a paid installment: it is a chip and preselected, and does not count twice.
        val linked = windows.copy(payments = windows.payments.map { if (it.id == "pay-windows-2") it.copy(documentId = doc, invoiceCents = 1840000) else it })
        assertEquals(InvoiceTarget.Payment("pay-windows-2"), InvoiceModel.preselect(linked, doc, 1840000, final = false))
        assertTrue(InvoiceTarget.Payment("pay-windows-2") in InvoiceModel.targets(linked, doc))
        assertEquals("Abgerechnet mit dieser Rechnung: 29.440 € von 36.800 € Auftrag (80 %)", InvoiceModel.checks(linked, doc, InvoiceTarget.Payment("pay-windows-2"), 1840000, null)[1].text)
        // The invoice counts as paid: Bisher bezahlt uses it instead of 40 %.
        assertEquals(1104000L + 1840000L, linked.paidInstallmentsCents)

        val screed = trade("screed")
        assertEquals(listOf(InvoiceTarget.New), InvoiceModel.targets(screed, doc))
        assertEquals(InvoiceTarget.New, InvoiceModel.preselect(screed, doc, 100, final = true))
        assertEquals(listOf(InvoiceCheckRow(false, "Für dieses Gewerk ist noch kein Angebot beauftragt.")), InvoiceModel.checks(screed, doc, InvoiceTarget.New, 100, "X"))
    }

    @Test
    fun splitPrefillOwnFirstThenTheLargestLoan() {
        val f = summary.funding(today)
        val paid = summary.paidPayments
        val unsplit = summary.paidCents - paid.filter { it.splits.isNotEmpty() }.sumOf { it.cents }
        val rows = InvoiceModel.splitSources(summary.sources, f, paid, unsplit)
        // AndBezahltAus: „noch 54.840 € übrig“ (54.839,65 € with the expenses' cents), „noch 372.640 € abrufbar“.
        assertEquals(listOf("Eigenkapital" to "54.840 €", "Sparkasse Baudarlehen" to "372.640 €", "KfW 297" to "62.000 €"), rows.map { it.source.title to CostModel.sum(it.leftCents) })
        assertEquals(mapOf("fund-own" to 1840000L, "fund-sparkasse" to 0L, "fund-kfw" to 0L), InvoiceModel.prefill(rows, 1840000))
        assertEquals(mapOf("fund-own" to 5483965L, "fund-sparkasse" to 1000035L, "fund-kfw" to 0L), InvoiceModel.prefill(rows, 6484000))
        // The prototype's 50/50: 9.200 € own money instead of the Sparkasse saves 317 € a year.
        val saving = InvoiceModel.saving(rows, mapOf("fund-own" to 920000L, "fund-sparkasse" to 920000L))!!
        assertEquals(Triple(920000L, "317 €", "Sparkasse Baudarlehen"), Triple(saving.ownCents, CostModel.sum(saving.cents), saving.loan.title))
        assertNull(InvoiceModel.saving(rows, mapOf("fund-own" to 1840000L)))
        assertNull(InvoiceModel.saving(rows, mapOf("fund-sparkasse" to 1840000L)))
    }

    @Test
    fun splitsMoveLoanAndOwnMoney() {
        val sources = listOf(source("own", 100_000), source("loan", 500_000, drawn = 1_000).copy(interestBp = 400), source("kfw", 50_000).copy(interestBp = 100))
        val payment = PaymentRecord("p", "t", "x", amountCents = 30_000, paidAt = "2026-01-01", splits = listOf(PaymentSplit("own", 10_000), PaymentSplit("loan", 15_000), PaymentSplit("kfw", 5_000)))
        val unsplit = PaymentRecord("q", "t", "y", amountCents = 20_000, paidAt = "2026-01-01")
        val f = CostModel.funding(sources, 50_000, 0, today, listOf(PaidPayment(payment, 30_000), PaidPayment(unsplit, 20_000)))
        assertEquals(mapOf("loan" to 16_000L, "kfw" to 5_000L), f.drawnCents)
        assertEquals(500_000L - 16_000 + 50_000 - 5_000, f.notDrawnCents)
        assertEquals(100_000L - 10_000 - 20_000, f.ownLeftCents)
        // The highest rate of the loans in the split: 10.000 × 4 %.
        assertEquals(400L, f.savedInterestCents)
        assertNull(CostModel.funding(sources, 20_000, 0, today, listOf(PaidPayment(unsplit, 20_000))).savedInterestCents)
    }

    @Test
    fun plannedMoneyNeverCountsAndAGapIsNegative() {
        val f = CostModel.funding(listOf(source("own", 100), source("private", 900, committed = false)), paidCents = 0, forecastCents = 500, today = today)
        assertEquals(100L, f.committedCents)
        assertEquals(-400L, f.bufferCents)
        assertTrue(f.gap)
        assertEquals(500L, f.withPlannedCents)
        assertEquals(false, f.reserveHint)
        assertNull(CostModel.funding(listOf(source("own", 100)), 0, 50, today).withPlannedCents)
    }

    @Test
    fun reserveHintBelowTenPercentOfTheForecast() {
        assertTrue(CostModel.funding(listOf(source("own", 1090)), 0, 1000, today).reserveHint)
        assertEquals(false, CostModel.funding(listOf(source("own", 1100)), 0, 1000, today).reserveHint)
        assertTrue(CostModel.funding(listOf(source("own", 1000)), 0, 1000, today).reserveHint)
    }

    @Test
    fun notDrawnOwnLeftAndLoanNext() {
        val sources = listOf(
            source("own", 1000), source("grant", 200), source("loan", 5000, drawn = 1500), source("kfw", 800),
            source("loan", 9000, committed = false),
        )
        val f = CostModel.funding(sources, paidCents = 700, forecastCents = 0, today = today)
        assertEquals(3500L + 800L, f.notDrawnCents)
        assertEquals(500L, f.ownLeftCents)
        assertEquals(false, f.loanNext)
        val spent = CostModel.funding(sources, paidCents = 2000, forecastCents = 0, today = today)
        assertEquals(0L, spent.ownLeftCents)
        assertTrue(spent.loanNext)
        assertEquals(1000L to 5800L, f.ownCents to f.loanCents)
        assertEquals(200L, f.otherCents)
    }

    @Test
    fun interestWarningsWithinSixtyDaysOrPast() {
        val f = CostModel.funding(
            listOf(
                source("loan", 100, freeUntil = "2027-02-21", title = "A"), // 60 days ahead: warn
                source("loan", 100, freeUntil = "2027-02-22", title = "B"), // 61 days: not yet
                source("kfw", 100, freeUntil = "2026-12-01", title = "C"), // past: „Seit“
                source("loan", 100, drawn = 100, freeUntil = "2026-12-01", title = "D"), // fully drawn
                source("loan", 100, committed = false, freeUntil = "2026-12-01", title = "E"), // only planned
                source("own", 100, freeUntil = "2026-12-01", title = "F"), // no loan
            ),
            0, 0, today,
        )
        assertEquals(listOf(InterestWarning("A", "2027-02-21", false), InterestWarning("C", "2026-12-01", true)), f.warnings)
        assertEquals("Seit 01.12.2026 Bereitstellungszinsen für C", de.baupilot.screens.ScreenCopy.Costs.interest("01.12.2026", "C", true))
    }

    @Test
    fun legacyBudgetStandsInUntilTheFirstSource() {
        val legacy = CostModel.summary(inputs.copy(funding = emptyList(), budget = BudgetRecord(25000000, 44200000, 500000), projectId = "p1"))
        assertEquals(listOf("p1.funding-own", "p1.funding-loan", "p1.funding-other"), legacy.sources.map { it.id })
        assertEquals(listOf("Eigenkapital", "Bankdarlehen", "Weitere Mittel"), legacy.sources.map { it.title })
        assertTrue(legacy.legacy && legacy.sources.all { it.committed })
        assertEquals(69700000L, legacy.funding(today).committedCents)
        assertEquals(listOf("own"), CostModel.legacyFunding(BudgetRecord(ownCents = 1), "p").map { it.kind })
        assertTrue(CostModel.summary(inputs.copy(funding = emptyList(), budget = null)).sources.isEmpty())
        assertEquals(false, summary.legacy)
    }

    @Test
    fun nonNegativeAmounts() {
        assertEquals(0L, CostModel.parseNonNegative("0 €"))
        assertEquals(0L, CostModel.parseNonNegative("0,00"))
        assertEquals(12000000L, CostModel.parseNonNegative("120.000 €"))
        assertNull(CostModel.parseNonNegative("abc"))
        assertNull(CostModel.parseNonNegative(""))
    }
}
