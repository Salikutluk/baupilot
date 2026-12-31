package de.baupilot

import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Test
import java.io.File

/** docs/mehrsprachigkeit.md (step 2): display translation of German texts outside the string resources. */
class ContentTextTest {
    @After
    fun off() = ContentText.load(null)

    @Test
    fun withoutAFileEveryTextStaysAsItIs() {
        ContentText.load(null)
        assertFalse(ContentText.isActive)
        assertEquals("Bad OG", ContentText.display("Bad OG"))
    }

    @Test
    fun exactTextsTemplatesAndComposedRows() {
        ContentText.load(
            """
            {"exact": {"Bad OG": "Bathroom upstairs", "Dusche": "Shower", "Tage": "days", "Beleg · ": "Receipt · "},
             "templates": [["{1} von {2} geprüft", "{1} of {2} checked"], ["{1} {2} überfällig", "{1} {2} overdue"],
                           ["Frist {1}", "Deadline {1}"]]}
            """.trimIndent(),
        )
        assertEquals("Bathroom upstairs", ContentText.display("Bad OG"))
        assertEquals("3 of 6 checked", ContentText.display("3 von 6 geprüft"))
        assertEquals("2 days overdue", ContentText.display("2 Tage überfällig"))
        assertEquals("Bathroom upstairs · Shower", ContentText.display("Bad OG · Dusche"))
        assertEquals("Shower · Deadline 15.01.", ContentText.display("Dusche · Frist 15.01."))
        assertEquals("Max Mustermann", ContentText.display("Max Mustermann"))
        assertEquals("  Bathroom upstairs", ContentText.display("  Bad OG"))
    }

    @Test
    fun theGeneratedEnglishFileTranslatesFixtureAndComposedTexts() {
        val root = File(requireNotNull(System.getProperty("baupilot.repoRoot")))
        ContentText.load(File(root, "fixtures/content-en.json").readText())
        assertEquals("Bathroom upstairs · Shower", ContentText.display("Bad OG · Dusche"))
        assertEquals("3 of 6 checked", ContentText.display("3 von 6 geprüft"))
        assertEquals("3 days overdue", ContentText.display("3 Tage überfällig"))
        assertEquals("Screed", ContentText.display("Estrich"))
        assertEquals("2 defects", ContentText.display("2 Mängel"))
    }
}
