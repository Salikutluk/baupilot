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
        assertEquals("176.348 €", CostModel.sum(summary.paidCents))
        assertEquals("58.400 €", CostModel.sum(summary.openCents))
        assertEquals("48.700 €", CostModel.sum(summary.cheapestCents))
        assertEquals("283.448 €", CostModel.sum(summary.forecastCents))
        assertEquals("692.000 €", CostModel.sum(summary.budget!!.totalCents))
        assertEquals("408.552 €", CostModel.sum(summary.bufferCents!!))
        assertEquals("3.230 €", CostModel.sum(summary.extraCents))
        assertEquals(listOf("Fliesen", "Maler", "Außenanlagen"), summary.missing)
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
        assertEquals("−83.448 €", CostModel.sum(tight.bufferCents!!))
        val more = CostModel.summary(inputs.copy(expenses = inputs.expenses + ExpenseRecord("x", "Schrauben", null, 1000, "2026-12-16", null)))
        assertEquals(summary.paidCents + 1000, more.paidCents)
        assertEquals("x", more.expenses.first().id)
        assertNull(CostModel.summary(inputs.copy(budget = null)).bufferCents)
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
