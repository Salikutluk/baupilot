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

    /**
     * A real order confirmation's shape: letterhead only in the page image (read by text recognition, „|“ read as
     * „I“), item prices on the first pages, the gross total on the second-to-last page.
     */
    @Test
    fun letterheadByRecognitionAndTotalOnALaterPage() {
        val first = """
            Eheleute
            Anna & Ben Beispiel
            Auftrag : AB25010311 vom 14.01.2025
            Glas: Isolierglas, 3-fach, 4/18/4/18/4 Ug: 0,5
            ToHa Vertrieb & Montage
            ToHa Vertrieb & Montage I Am Rosenhag 6 I 68794 Oberhausen-Rheinhausen
            68794 Oberhausen-Rheinhausen  IBAN: DE04 6707 0010 0508 1385 00
        """.trimIndent()
        val items = "Position Bezeichnung Menge E-Preis G-Preis\n1 EG - Wohnen 1 Stk. 5.984,16 5.984,16"
        val totals = """
            Summe der Positionen 31.058,04
            Sonderrabatt -1.058,04
            Summe Netto 30.000,00
            Mehrwertsteuer 19,00 % 5.700,00
            Summe Brutto 35.700,00
        """.trimIndent()
        val text = listOf(first, items, totals, "Zahlungsbedingung: Zahlbar ohne Abzug")
            .joinToString(OfferTextReader.PAGE_BREAK.toString())
        val result = OfferTextReader.suggestion(text)
        assertEquals("ToHa Vertrieb & Montage", result.firm)
        assertEquals(0, BigDecimal("35700").compareTo(result.amount))
    }

    /** „Mehrwertsteuer 19,00 %“: a rate, not an amount. */
    @Test
    fun percentIsNoAmount() {
        assertEquals(listOf(570_000L), OfferTextReader.amounts("Mehrwertsteuer  19,00 %  5.700,00"))
    }

    /** Text recognition read the second „|“ of the sender line as „1“. */
    @Test
    fun senderLineWithTwoParts() {
        val result = OfferTextReader.suggestion("ToHa Vertrieb & Montage | Am Rosenhag 6 1 68794 Oberhausen-Rheinhausen")
        assertEquals("ToHa Vertrieb & Montage", result.firm)
    }

    /** Text recognition glued the „|“ to the street: „IAm Rosenhag“. */
    @Test
    fun separatorGluedToTheStreet() {
        val result = OfferTextReader.suggestion("Muster Bau & Montage IAm Weiher 6 I 12345 Musterstadt")
        assertEquals("Muster Bau & Montage", result.firm)
    }

    // Shapes of real offers (made-up names): docs/angebot-auslesen.md AA-4.

    @Test
    fun headingFirmIsCutAfterTheLegalForm() {
        val result = OfferTextReader.suggestion("Heizung Muster GmbH Sanitär-Heizung-Gas, Ahornring\n58, 76726 Musterheim\nZwischensumme (netto) 64.710,56\nUmsatzsteuer 19 % 12.295,01\nGesamtbetrag 77.005,57")
        assertEquals("Heizung Muster GmbH", result.firm)
        assertEquals(BigDecimal("77005.57"), result.amount)
    }

    @Test
    fun labelsAsTableHeader() {
        val result = OfferTextReader.suggestion("Beschlag Muster GmbH\nMarie-Curie-Straße 14 · 64653 Musterstadt\n34 Montage 14,000 STK 200,00 1 2.800,00\nSumme  Summe Summe  Nettobetrag  MwSt. RECHNUNGSBETRAG\nWarenwert  Versand Lf-Bezug  19,00 %  EUR\n9.202,48  69,95  15,00  9.287,43  1.764,61  11.052,04")
        assertEquals("Beschlag Muster GmbH", result.firm)
        assertEquals(BigDecimal("11052.04"), result.amount)
    }

    @Test
    fun letterSpacedScanWithoutSeparators() {
        val result = OfferTextReader.suggestion("Estrich Muster  Am Bach 36\nDB Estrich Muster.Robert-Koch-Str. 36.68535 Musterhausen\nAn\nAnna und Ben Beispiel\n2  KG  1x Zementheizestrich  31,50  65,88  2.075,22\nN e t t o  7.818,28\nM w s t 1 9 %  1.485,47\nG e s a m t b e t r a g  9.303,75")
        assertEquals("DB Estrich Muster", result.firm)
        assertEquals(BigDecimal("9303.75"), result.amount)
    }

    /** „Aufbau KG 150 mm“ is the basement floor, not a firm. */
    @Test
    fun floorIsNoLegalForm() {
        val text = "Muster Estrichbau•Am Bach 3• 12345 Musterort\nAufbau DG,OG und EG  150 mm mit Belag\nAufbau KG  150 mm mit Belag\nGesamtbetrag  9.303,75"
        assertEquals("Muster Estrichbau", OfferTextReader.suggestion(text).firm)
    }

    /** Text recognition misread the letterhead's „GmbH“; a sentence naming the firm must not win. */
    @Test
    fun sentenceAboutTheFirmIsNoName() {
        val text = "Beschlag Muster Gmbt\nQualitätsprodukte der Beschlag Muster GmbH und unsere Kompetenz in Sachen Bauelemente\nBeschlag Muster GmbH Marie-Curie-Straße 14- D-64653 Musterstadt"
        assertEquals("Beschlag Muster GmbH", OfferTextReader.suggestion(text).firm)
    }

    /** A configurator offer (AA-5): „€29 265,14“, and a „Gesamtsumme“ of discounts above the „Brutto“ line. */
    @Test
    fun explicitBruttoWinsAndSpacedThousands() {
        val result = OfferTextReader.suggestion("Fenster Muster GmbH\nKleine Ziegelstr. 8, D-72793 Musterstadt\n5 Stck. €1 339,00\nPositionssumme: €28 510,00\ndie Gesamtsumme der zusätzlichen €14 969,19\nAngebotsnettowert: €47 293,38\nAngebotspreis Netto €24 592,56\nMwSt.: 19,0% €4 672,59\nAngebotspreis Brutto: €29 265,14")
        assertEquals("Fenster Muster GmbH", result.firm)
        assertEquals(BigDecimal("29265.14"), result.amount)
        assertEquals(listOf(49800L), OfferTextReader.amounts("4 498,00"))
    }

    /** Text recognition put the logo word beside the firm on one row. */
    @Test
    fun logoCellBesideTheFirm() {
        assertEquals("MUSTA Fenster Support GmbH", OfferTextReader.suggestion("MUSTA  MUSTA Fenster Support GmbH\nKleine Str. 8, D-12345 Musterstadt").firm)
    }
}

/** docs/rechnungen.md: number, date and „Schlussrechnung“ from invented invoice texts. */
class InvoiceTextReaderTest {
    @Test
    fun readsNumberDateAndAmount() {
        val result = OfferTextReader.suggestion(
            """
            Fensterbau Weber GmbH · Am Ring 4 · 50667 Köln
            Familie Muster, Musterweg 12, 12345 Musterstadt
            2. Abschlagsrechnung
            Rechnungsnummer: 2026-118
            Lieferdatum: 01.12.2026
            Rechnungsdatum 08.12.2026
            Rechnungsbetrag 18.400,00 €
            """.trimIndent(),
        )
        assertEquals("Fensterbau Weber GmbH", result.firm)
        assertEquals(BigDecimal("18400.00"), result.amount)
        assertEquals("2026-118", result.invoiceNumber)
        assertEquals("2026-12-08", result.invoiceDate)
        assertEquals(false, result.final)
    }

    @Test
    fun labelVariantsAndFinal() {
        assertEquals("R-4711", OfferTextReader.invoiceNumber(listOf("Rechnung Nr. R-4711 vom 3.1.27")))
        assertEquals("118/26", OfferTextReader.invoiceNumber(listOf("Rechnungs-Nr.: 118/26")))
        assertEquals("2026-119", OfferTextReader.invoiceNumber(listOf("Rechnungsnummer:", "2026-119")))
        assertEquals("2027-01-03", OfferTextReader.invoiceDate(listOf("Datum: 3.1.27")))
        assertEquals(null, OfferTextReader.invoiceDate(listOf("Lieferdatum 01.12.2026")))
        assertEquals(null, OfferTextReader.invoiceDate(listOf("Datum: 31.02.2026")))
        assertTrue(OfferTextReader.suggestion("S C H L U S S R E C H N U N G\nGesamtbetrag 37.950,00 €").final)
        assertEquals(null, OfferTextReader.invoiceNumber(listOf("Angebot Nr. 2026-114")))
    }
}
