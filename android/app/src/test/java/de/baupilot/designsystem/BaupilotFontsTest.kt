package de.baupilot.designsystem

import androidx.compose.ui.text.font.FontListFontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.font.ResourceFont
import java.io.File
import java.nio.ByteBuffer
import java.security.MessageDigest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class BaupilotFontsTest {
    private val trueTypeMagic = byteArrayOf(0x00, 0x01, 0x00, 0x00)

    @Test
    fun robotoFilesExistAndAreTrueType() {
        for (name in listOf("regular", "medium", "bold")) {
            val file = File("src/main/res/font/roboto_$name.ttf")
            assertTrue("${file.path} missing", file.isFile)
            val head = file.inputStream().use { it.readNBytes(4) }
            assertTrue("${file.path} is not TrueType", head.contentEquals(trueTypeMagic))
        }
    }

    private val referenceBuild = mapOf(
        "regular" to "79e851404657dac2106b3d22ad256d47824a9a5765458edb72c9102a45816d95",
        "medium" to "f205cc511821ea56078a105557fcea6253129404d411c997e1866fbd006abb68",
        "bold" to "7d0b991ee3e0be7af01ad7ea8cd2beea6c00a25e679a0226b6737f079aafff86",
    )

    @Test
    fun robotoFilesAreTheReferenceBuild() {
        for ((name, expected) in referenceBuild) {
            val file = File("src/main/res/font/roboto_$name.ttf")
            val actual = MessageDigest.getInstance("SHA-256").digest(file.readBytes())
                .joinToString("") { "%02x".format(it) }
            assertEquals("${file.path}: sha256 $actual != $expected (Roboto v2.137, google/fonts@724bf98)", expected, actual)
        }
    }

    @Test
    fun robotoNameTableSaysVersion2_137() {
        for (name in referenceBuild.keys) {
            val file = File("src/main/res/font/roboto_$name.ttf")
            val version = nameId5(file.readBytes())
            assertTrue("${file.path}: name id 5 = '$version'", version.startsWith("Version 2.137"))
        }
    }

    private fun nameId5(bytes: ByteArray): String {
        val buf = ByteBuffer.wrap(bytes)
        val tables = buf.getShort(4).toInt() and 0xFFFF
        var nameOffset = -1
        for (i in 0 until tables) {
            val rec = 12 + i * 16
            if (String(bytes, rec, 4, Charsets.US_ASCII) == "name") nameOffset = buf.getInt(rec + 8)
        }
        if (nameOffset < 0) return "<no name table>"
        val count = buf.getShort(nameOffset + 2).toInt() and 0xFFFF
        val strings = nameOffset + (buf.getShort(nameOffset + 4).toInt() and 0xFFFF)
        for (i in 0 until count) {
            val rec = nameOffset + 6 + i * 12
            val platform = buf.getShort(rec).toInt() and 0xFFFF
            val id = buf.getShort(rec + 6).toInt() and 0xFFFF
            if (id != 5 || (platform != 3 && platform != 1)) continue
            val len = buf.getShort(rec + 8).toInt() and 0xFFFF
            val off = strings + (buf.getShort(rec + 10).toInt() and 0xFFFF)
            return String(bytes, off, len, if (platform == 3) Charsets.UTF_16BE else Charsets.ISO_8859_1)
        }
        return "<no name id 5>"
    }

    @Test
    fun robotoFamilyHoldsThreeResourceFonts() {
        val family = Roboto as FontListFontFamily
        assertEquals(3, family.fonts.size)
        assertTrue(family.fonts.all { it is ResourceFont })
        assertEquals(
            listOf(FontWeight.Normal, FontWeight.Medium, FontWeight.Bold).map { it.weight },
            family.fonts.map { it.weight.weight },
        )
        assertEquals(listOf(400, 500, 700), family.fonts.map { it.weight.weight })
    }
}
