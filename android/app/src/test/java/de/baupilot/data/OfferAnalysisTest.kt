package de.baupilot.data

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class OfferAnalysisTest {
    private val stored = """{"offerIds":["of_a","of_b","of_c"],"rows":[{"label":"Dicke","values":["65 mm","50 mm","60 mm"]},
        {"label":"kaputt","values":["x"]}],"differences":["Hahn heizt auf."],"watch":[{"firm":"Wagner","text":"Bedarfsposition"}]}"""

    @Test
    fun picksTheColumnsOfTheShownOffers() {
        val (rows, note) = OfferAnalysis.comparison(stored, listOf("of_c", "of_a"))!!
        assertEquals(listOf(OfferAnalysis.Row("Dicke", listOf("60 mm", "65 mm"))), rows)
        assertEquals("\n\n• Hahn heizt auf.\n\nDarauf achten:\n• Wagner: Bedarfsposition\n\n" + OfferAnalysis.DISCLAIMER, note)
    }

    @Test
    fun nothingWithoutAUsableComparison() {
        assertNull(OfferAnalysis.comparison(null, listOf("of_a", "of_b")))
        assertNull(OfferAnalysis.comparison("kein json", listOf("of_a", "of_b")))
        assertNull(OfferAnalysis.comparison(stored, listOf("of_a", "of_x")))
        assertNull(OfferAnalysis.comparison("""{"offerIds":["of_a","of_b"],"error":"x"}""", listOf("of_a", "of_b")))
    }
}
