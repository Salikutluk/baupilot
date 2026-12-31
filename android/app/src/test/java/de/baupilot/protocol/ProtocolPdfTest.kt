package de.baupilot.protocol

import java.security.MessageDigest
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ProtocolPdfTest {
    private val owner = SignatureBlock(
        role = "owner", name = "Familie Berger", label = "Bauherr", signedAt = "26.11.2026 10:15",
        strokes = StrokesDto(100.0, 40.0, listOf(listOf(0.0, 0.0, 50.0, 20.0, 100.0, 40.0), listOf(10.0, 10.0))),
    )
    private val craftsman = SignatureBlock("craftsman", "Max Mustermann", "Handwerker", null, null)

    private fun doc(defectCount: Int = 2, title: String = "Abnahmeprotokoll Elektro") = ProtocolDocument(
        protocolId = "p1", projectId = "pr1", address = "Hauptstr. 1 (Haus)", tradeId = "t1", tradeName = "Elektro",
        title = title, stats = listOf("12 Punkte geprüft", "≥ 3 Mängel · Δ 2"),
        defects = (1..defectCount).map { "Mangel $it: Steckdose im Flur sitzt schief und ist nicht bündig" },
        reservation = "Vorbehalt: 500 € bis zur Nachbesserung", signatures = listOf(owner, craftsman),
        createdAt = "2026-11-26T09:30:00Z", createdLocal = "26.11.2026 10:30",
    )

    private fun render(d: ProtocolDocument = doc()): ByteArray = ProtocolPdf.render(d, ProtocolHash.contentSha256(d))
    private fun latin1(b: ByteArray) = String(b, Charsets.ISO_8859_1)

    @Test
    fun canonicalJsonSortsKeysAndEscapes() {
        val element = JsonObject(
            mapOf(
                "b" to JsonPrimitive("a\"b\\c\nd\u0001é"),
                "a" to JsonArray(listOf(JsonPrimitive(1), JsonNull, JsonPrimitive(true), JsonPrimitive(1.5))),
                "c" to JsonObject(mapOf("z" to JsonPrimitive(0), "y" to JsonPrimitive("x"))),
            ),
        )
        assertEquals(
            "{\"a\":[1,null,true,1.5],\"b\":\"a\\\"b\\\\c\\nd\\u0001é\",\"c\":{\"y\":\"x\",\"z\":0}}",
            CanonicalJson.encode(element),
        )
    }

    @Test
    fun contentHashMatchesIndependentDigest() {
        val d = doc()
        val json = ProtocolHash.canonicalJson(d)
        assertTrue(json.startsWith("{\"address\":"))
        assertFalse(json.contains(" \"") || json.contains("\n"))
        val expected = MessageDigest.getInstance("SHA-256").digest(json.toByteArray(Charsets.UTF_8))
            .joinToString("") { "%02x".format(it) }
        assertEquals(expected, ProtocolHash.contentSha256(d))
        assertEquals(64, expected.length)
    }

    @Test
    fun winAnsiMapsGermanAndFallbacks() {
        val expected = mapOf('ä' to 0xE4, 'ö' to 0xF6, 'ü' to 0xFC, 'ß' to 0xDF, '€' to 0x80, '–' to 0x96, '·' to 0xB7, '„' to 0x84, '“' to 0x93)
        for ((c, b) in expected) assertArrayEquals("$c", byteArrayOf(b.toByte()), WinAnsi.encode(c.toString()))
        assertEquals(">=", String(WinAnsi.encode("≥"), Charsets.ISO_8859_1))
        assertEquals("<=", String(WinAnsi.encode("≤"), Charsets.ISO_8859_1))
        assertEquals("Delta", String(WinAnsi.encode("Δ"), Charsets.ISO_8859_1))
        assertEquals("->", String(WinAnsi.encode("→"), Charsets.ISO_8859_1))
        assertEquals("?", String(WinAnsi.encode("字"), Charsets.ISO_8859_1))
        assertEquals("?", String(WinAnsi.encode("😀"), Charsets.ISO_8859_1))
    }

    @Test
    fun pdfHasValidXrefAndTrailer() {
        val bytes = render()
        val text = latin1(bytes)
        assertTrue(text.startsWith("%PDF-1.4"))
        assertTrue(text.endsWith("%%EOF\n"))
        val startxref = Regex("startxref\n(\\d+)\n%%EOF\n$").find(text)!!.groupValues[1].toInt()
        assertTrue(text.substring(startxref).startsWith("xref\n"))
        val lines = text.substring(startxref).split('\n')
        val count = lines[1].split(' ')[1].toInt()
        assertEquals("0000000000 65535 f ", lines[2])
        for (n in 1 until count) {
            val entry = lines[2 + n]
            assertEquals(19, entry.length)
            assertTrue(entry.endsWith(" 00000 n "))
            val offset = entry.substring(0, 10).toInt()
            assertTrue("object $n", text.substring(offset).startsWith("$n 0 obj\n"))
        }
        assertTrue(text.contains("/Size $count"))
        assertTrue(text.contains("/CreationDate (D:20261126093000Z)"))
    }

    @Test
    fun pdfContainsTitleTimestampAndHashOnEveryPage() {
        val d = doc(defectCount = 60)
        val hash = ProtocolHash.contentSha256(d)
        val text = latin1(ProtocolPdf.render(d, hash))
        val pageCount = Regex("/Type /Page /").findAll(text).count()
        assertTrue(pageCount >= 2)
        assertTrue(text.contains("/Count $pageCount"))
        val streams = Regex("stream\n(.*?)endstream", RegexOption.DOT_MATCHES_ALL).findAll(text).map { it.groupValues[1] }.toList()
        assertEquals(pageCount, streams.size)
        streams.forEachIndexed { i, s ->
            assertTrue(s.contains("(Abnahmeprotokoll Elektro · 26.11.2026 10:30)"))
            assertTrue(s.contains("(Seite ${i + 1}/$pageCount · SHA-256 Inhalt: $hash)"))
        }
    }

    /** docs/ux-review-4.md UX4-C: the one string `protocol_note`, 11 pt, directly before the signatures; not in the hash. */
    @Test
    fun theNoteStandsDirectlyBeforeTheSignatures() {
        val strings = java.io.File(System.getProperty("baupilot.repoRoot"), "android/app/src/main/res/values/strings.xml").readText()
        val note = Regex("<string name=\"protocol_note\">([^<]*)</string>").find(strings)!!.groupValues[1]
        assertEquals("Dieses Protokoll dokumentiert die gemeinsame Prüfung. Es ist keine Abnahmeerklärung.", note)
        val d = doc()
        val pdf = latin1(ProtocolPdf.render(d, ProtocolHash.contentSha256(d), note = note))
        val lines = Regex("/F(\\d) (\\d+(?:\\.\\d+)?) Tf [^(]*\\(((?:\\\\.|[^\\\\)])*)\\) Tj").findAll(pdf)
            .map { Triple(it.groupValues[1], it.groupValues[2], it.groupValues[3]) }.toList()
        val texts = lines.map { it.third }
        val first = texts.indexOfFirst { note.startsWith(it) && it.isNotEmpty() }
        assertTrue(first > 0)
        val wrapped = texts.drop(first).takeWhile { it != "Bauherr" }
        assertEquals(String(note.toByteArray(Charsets.ISO_8859_1), Charsets.ISO_8859_1), wrapped.joinToString(" "))
        assertTrue(lines.drop(first).take(wrapped.size).all { it.second == "11" })
        // The next text is the owner's signature block; without a note the PDF has no such line.
        assertEquals("Bauherr", texts[first + wrapped.size])
        assertFalse(latin1(render()).contains("Abnahmeerkl"))
        assertEquals(ProtocolHash.contentSha256(d), ProtocolHash.contentSha256(doc()))
    }

    @Test
    fun ownerSignatureDrawnAsPaths() {
        val text = latin1(render())
        assertTrue(Regex("\\d+(\\.\\d+)? \\d+(\\.\\d+)? m\n").containsMatchIn(text))
        assertTrue(Regex("\\d+(\\.\\d+)? \\d+(\\.\\d+)? l\n").containsMatchIn(text))
        assertTrue(text.contains("240 80 re S"))
        assertTrue(text.contains("(Unterschrieben: 26.11.2026 10:15)"))
    }

    @Test
    fun craftsmanTextOnly() {
        val d = doc().copy(signatures = listOf(craftsman))
        val text = latin1(render(d))
        assertTrue(text.contains("(Handwerker)"))
        assertTrue(text.contains("(Max Mustermann)"))
        assertTrue(text.contains("(\\(keine Unterschrift auf diesem Gerät erfasst\\))"))
        assertFalse(Regex(" m\n").containsMatchIn(text))
        assertFalse(Regex(" l\n").containsMatchIn(text))
        assertFalse(text.contains(" re S"))
    }

    @Test
    fun bytesAreDeterministic() {
        assertArrayEquals(render(), render())
        assertFalse(latin1(render()).contains("2026-11-26T"))
        assertFalse(render().contentEquals(render(doc(title = "Anderer Titel"))))
    }

    @Test
    fun numbersUseRootLocaleAndTwoDecimals() {
        assertEquals("12.35", PdfWriter.num(12.3456))
        assertEquals("0", PdfWriter.num(-0.001))
        assertEquals("5", PdfWriter.num(5.0))
        assertEquals("0.5", PdfWriter.num(0.5))
    }

    @Test
    fun wrapBreaksGreedilyWithinWidth() {
        val lines = PdfWriter.wrap("Dies ist ein längerer Satz der umbrochen werden muss", 11.0, false, 100.0)
        assertTrue(lines.size > 1)
        lines.forEach { assertTrue(PdfWriter.textWidth(it, 11.0, false) <= 100.0) }
        assertEquals("Dies ist ein längerer Satz der umbrochen werden muss", lines.joinToString(" "))
    }

    /** A 2 x 1 px baseline JPEG header up to its SOF0 (enough for the writer, which copies the bytes as they are). */
    private val jpeg = intArrayOf(
        0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x04, 0x00, 0x00, 0xFF, 0xC0, 0x00, 0x0B, 0x08, 0x00, 0x01, 0x00, 0x02, 0x03,
        0x01, 0x11, 0x00, 0xFF, 0xD9,
    ).map { it.toByte() }.toByteArray()

    @Test
    fun ownPointsSectionWithPhotos() {
        val d = doc().copy(
            ownPoints = listOf(OwnPointBlock("Rollladen läuft leise", "In Ordnung", "Gurt ohne Abrieb", listOf("sha1", "sha2"))),
        )
        val text = latin1(ProtocolPdf.render(d, ProtocolHash.contentSha256(d), mapOf("sha1" to jpeg)))
        assertTrue(text.contains("(Eigene Prüfpunkte)"))
        assertTrue(text.contains("(Rollladen läuft leise · In Ordnung)"))
        assertTrue(text.contains("/Subtype /Image /Width 2 /Height 1 /ColorSpace /DeviceRGB"))
        assertTrue(text.contains("/Filter /DCTDecode"))
        assertTrue(text.contains("/XObject << /Im1 "))
        assertTrue(text.contains("/Im1 Do"))
        assertFalse(text.contains("/Im2"))
    }

    @Test
    fun hashWithoutOwnPointsIsUnchanged() {
        val json = ProtocolHash.canonicalJson(doc())
        assertFalse(json.contains("ownPoints"))
        assertFalse(latin1(render()).contains("/XObject"))
        val with = doc().copy(ownPoints = listOf(OwnPointBlock("T", "Mangel", "", emptyList())))
        assertTrue(ProtocolHash.canonicalJson(with).contains("\"ownPoints\":[{\"photos\":[],\"result\":\"Mangel\""))
    }

    @Test
    fun parseJpegRejectsOtherBytes() {
        assertEquals(null, PdfWriter.parseJpeg(byteArrayOf(0x89.toByte(), 'P'.code.toByte(), 'N'.code.toByte(), 'G'.code.toByte())))
        assertEquals(2, PdfWriter.parseJpeg(jpeg)?.width)
    }
}
