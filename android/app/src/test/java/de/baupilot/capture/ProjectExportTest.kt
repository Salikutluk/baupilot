package de.baupilot.capture

import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import org.junit.Assert.assertEquals
import org.junit.Test

class ProjectExportTest {
    @Test
    fun csvPutsIdFirstAndQuotesSeparatorsAndQuotes() {
        val rows = listOf(
            JsonObject(mapOf("title" to JsonPrimitive("Riss; groß"), "id" to JsonPrimitive("d1"), "count" to JsonPrimitive(2))),
            JsonObject(mapOf("id" to JsonPrimitive("d2"), "title" to JsonPrimitive("Fuge \"offen\""))),
        )
        assertEquals(
            "id;count;title\r\nd1;2;\"Riss; groß\"\r\nd2;;\"Fuge \"\"offen\"\"\"\r\n",
            ProjectExport.csv(rows),
        )
    }
}
