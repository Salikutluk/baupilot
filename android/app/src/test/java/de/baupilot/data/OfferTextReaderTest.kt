package de.baupilot.data

import java.math.BigDecimal
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/angebot-auslesen.md: firm and gross price from an offer's text. */
class OfferTextReaderTest {
    private val windows = """
        Toha Fenster & Türen GmbH · Industriestr. 4 · 50667 Köln
        Familie Muster
        Musterweg 12
        12345 Musterstadt
        Angebot Nr. 2026-114
        Datum: 12.12.2026
        Pos. Menge Beschreibung Einzelpreis Gesamt
        1 8 Stk Kunststofffenster 3-fach 850,00 € 6.800,00 €
        2 1 Stk Haustür 1.430,00 € 1.430,00 €
        Nettobetrag 8.230,00 €
        zzgl. 19 % MwSt. 1.563,70 €
        Gesamtbetrag brutto 9.793,70 €
        Toha Fenster & Türen GmbH · Geschäftsführer: A. Toha · Amtsgericht Köln HRB 12345
        IBAN DE12 3456 7890 1234 5678 90
    """.trimIndent()

    @Test
    fun readsFirmAndGrossTotal() {
        val result = OfferTextReader.suggestion(windows)
        assertEquals("Toha Fenster & Türen GmbH", result.firm)
        assertEquals(BigDecimal("9793.70"), result.amount)
    }

    @Test
    fun ownerLineNamesTheFirmAboveIt() {
        val result = OfferTextReader.suggestion(
            "Malerbetrieb Schulz\nInh. Peter Schulz\nLindenallee 3, 10115 Berlin\nSumme netto 4.200,00\n19% USt 798,00\nSumme 4.998,00",
        )
        assertEquals("Malerbetrieb Schulz", result.firm)
        assertEquals(0, BigDecimal("4998").compareTo(result.amount))
    }

    @Test
    fun amountOnTheLineAfterItsLabel() {
        val result = OfferTextReader.suggestion("Elektro Meier e.K. | Bahnhofstr. 1 | 80331 München\nAngebotssumme\n12.450,50 EUR")
        assertEquals("Elektro Meier e.K.", result.firm)
        assertEquals(BigDecimal("12450.50"), result.amount)
    }

    @Test
    fun senderLineWithoutLegalForm() {
        val result = OfferTextReader.suggestion("Dachdeckerei Krause · Am Hang 2 · 34117 Kassel\nPreis 7.900,- €")
        assertEquals("Dachdeckerei Krause", result.firm)
        assertEquals(0, BigDecimal("7900").compareTo(result.amount))
    }

    @Test
    fun nothingFoundStaysEmpty() {
        assertTrue(OfferTextReader.suggestion("Grundriss EG\nMaßstab 1:100").isEmpty)
    }

    @Test
    fun fillsOnlyEmptyFields() {
        val suggestion = DocumentSuggestion("Toha GmbH", BigDecimal("9793.70"))
        val filled = suggestion.filling(DocumentDetails("offer", null))
        assertEquals("Toha GmbH", filled.firm)
        assertEquals("9.793,70 €", filled.amount)
        assertNotNull(Money.parse(filled.amount))
        val kept = suggestion.filling(DocumentDetails("offer", null, "Eigene", "1.000"))
        assertEquals("Eigene", kept.firm)
        assertEquals("1.000", kept.amount)
    }
}
