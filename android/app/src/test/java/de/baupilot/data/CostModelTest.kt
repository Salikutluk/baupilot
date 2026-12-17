package de.baupilot.data

import java.io.File
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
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
        assertEquals("176.760 €", CostModel.sum(summary.paidCents))
        assertEquals("58.400 €", CostModel.sum(summary.openCents))
        assertEquals("48.700 €", CostModel.sum(summary.cheapestCents))
        assertEquals("3.087 €", CostModel.sum(summary.selfOpenCents))
        assertEquals("286.948 €", CostModel.sum(summary.forecastCents))
        assertEquals("692.000 €", CostModel.sum(summary.budget!!.totalCents))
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
        val tight = CostModel.summary(inputs.copy(budget = BudgetRecord(ownCents = 20000000)))
        assertEquals("−86.948 €", CostModel.sum(tight.bufferCents!!))
        val more = CostModel.summary(inputs.copy(expenses = inputs.expenses + ExpenseRecord("x", "Schrauben", null, 1000, "2026-12-16", null)))
        assertEquals(summary.paidCents + 1000, more.paidCents)
        assertEquals("x", more.expenses.first().id)
        assertNull(CostModel.summary(inputs.copy(budget = null)).bufferCents)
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
}
