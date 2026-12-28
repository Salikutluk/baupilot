package de.baupilot.protocol

import java.awt.image.BufferedImage
import java.io.ByteArrayOutputStream
import javax.imageio.ImageIO
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/ux-review-2-scannen.md SC-3/SC-5: a picked photo becomes a one-page PDF without its EXIF/GPS metadata. */
class ImagePdfTest {
    private fun jpeg(width: Int, height: Int): ByteArray {
        val out = ByteArrayOutputStream()
        ImageIO.write(BufferedImage(width, height, BufferedImage.TYPE_INT_RGB), "jpg", out)
        return out.toByteArray()
    }

    private fun segment(marker: Int, body: ByteArray): ByteArray {
        val length = body.size + 2
        return byteArrayOf(0xFF.toByte(), marker.toByte(), (length shr 8).toByte(), length.toByte()) + body
    }

    /** [plain] with an EXIF segment carrying a GPS tag name and a comment inserted right after SOI. */
    private fun withMetadata(plain: ByteArray): ByteArray =
        plain.copyOf(2) + segment(0xE1, "Exif\u0000\u0000GPSLatitude 52.52".toByteArray()) +
            segment(0xFE, "SECRET COMMENT".toByteArray()) + plain.copyOfRange(2, plain.size)

    private fun ByteArray.has(text: String) = String(this, Charsets.ISO_8859_1).contains(text)

    @Test
    fun metadataSegmentsAreRemovedAndTheImageStillDecodes() {
        val tagged = withMetadata(jpeg(40, 30))
        assertTrue(tagged.has("GPSLatitude"))
        val clean = ImagePdf.withoutMetadata(tagged)!!
        assertFalse(clean.has("Exif"))
        assertFalse(clean.has("GPSLatitude"))
        assertFalse(clean.has("SECRET"))
        val image = ImageIO.read(clean.inputStream())
        assertEquals(40, image.width)
        assertEquals(30, image.height)
    }

    @Test
    fun thePdfHasOnePageAtA4WidthInTheImagesAspectRatio() {
        val pdf = ImagePdf.of(withMetadata(jpeg(400, 600)), "Foto", "id")!!
        assertTrue(pdf.copyOf(5).contentEquals("%PDF-".toByteArray()))
        assertTrue(pdf.has("/Count 1"))
        assertTrue(pdf.has("/MediaBox [0 0 595 892.5]"))
        assertTrue(pdf.has("/Filter /DCTDecode"))
        assertFalse(pdf.has("GPSLatitude"))
        assertFalse(pdf.has("SECRET"))
    }

    @Test
    fun anythingButAJpegGivesNoPdf() {
        assertNull(ImagePdf.of("not an image".toByteArray(), "Foto", "id"))
        assertNull(ImagePdf.withoutMetadata(ByteArray(0)))
        assertNotNull(ImagePdf.withoutMetadata(jpeg(2, 2)))
    }
}
