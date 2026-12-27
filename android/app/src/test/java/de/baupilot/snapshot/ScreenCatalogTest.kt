package de.baupilot.snapshot

import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class ScreenCatalogTest {
    private val repoRoot = File(requireNotNull(System.getProperty("baupilot.repoRoot")) { "System property baupilot.repoRoot fehlt" })

    /** Screen names in `design/screens.md` table order, taken from the reference column; [m10] picks rows 35 ff. */
    private fun screensMdOrder(m10: Boolean = false): List<String> =
        File(repoRoot, "design/screens.md").readLines()
            // docs/ux-review-onboarding.md, docs/ux-review-zeitplan.md: the UX review rows (UX-*) follow the M10 rule too.
            .filter { (it.trimEnd().endsWith("| M10 |") || Regex("""\| UX-\w+ \|$""").containsMatchIn(it.trimEnd())) == m10 }
            .mapNotNull { line ->
                Regex("reference/\\{ios,android}/(\\w+)_\\{light,dark}\\.png").find(line)?.groupValues?.get(1)
            }

    @Test
    fun has34NamesMatchingReferences() {
        val stems = File(repoRoot, "design/reference/android").listFiles().orEmpty()
            .map { it.name }
            .filter { it.endsWith("_light.png") }
            .map { it.removeSuffix("_light.png") }
            .toSet()
        val expected = screensMdOrder()
        assertEquals(34, expected.size)
        // M10 rows (35 ff.) have references but no catalog entry yet (CLAUDE.md, M10-D5).
        assertEquals(stems, (expected + screensMdOrder(m10 = true)).toSet())
        assertEquals(expected, ScreenCatalog.all.map { it.first })
    }

    /** Every M10 catalog screen is a row 35 ff. of `design/screens.md`, in table order (16 from M10, „Konto erstellen“ row 51, „Plan anpassen“ row 52, Kosten rows 53–56, Eigenleistung rows 57–58, eigene Prüfpunkte rows 59–60, Abschläge rows 61–62, Gewerk hinzufügen row 63, Geldquelle row 64, Haus-Fragen rows 65–66, Ihr Plan steht row 67, Zeitplan · Balken row 68, Protokoll prüfen row 69, E-Mail-Vorschau row 70, Rechnungen rows 71–72, Als behoben markieren row 73). */
    @Test
    fun m10NamesAreScreensMdRows() {
        // Rows 74 (DokQuelle, P6) and 75 (Messschritt, P7) are designed but not built on Android yet.
        val rows = screensMdOrder(m10 = true) - setOf("DokQuelle", "Messschritt")
        assertEquals(39, rows.size)
        assertEquals(rows, ScreenCatalog.m10.map { it.first })
    }

    @Test
    fun unknownNameThrows() {
        val error = assertThrows(IllegalArgumentException::class.java) { ScreenCatalog.state("GibtEsNicht") }
        assertEquals("unknown screen GibtEsNicht", error.message)
    }
}
