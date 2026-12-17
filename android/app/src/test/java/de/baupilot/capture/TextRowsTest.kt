package de.baupilot.capture

import org.junit.Assert.assertEquals
import org.junit.Test

class TextRowsTest {
    @Test
    fun joinsColumnsOfOneLine() {
        val lines = listOf(
            TextRows.Line("9.793,70 €", 100.0, 112.0, 400.0),
            TextRows.Line("Gesamtbetrag brutto", 101.0, 113.0, 50.0),
            TextRows.Line("Toha GmbH", 10.0, 22.0, 50.0),
        )
        assertEquals("Toha GmbH\nGesamtbetrag brutto  9.793,70 €", TextRows.join(lines))
    }
}
