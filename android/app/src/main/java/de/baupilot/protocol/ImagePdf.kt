package de.baupilot.protocol

/**
 * docs/ux-review-2-scannen.md SC-5: a picked photo as a one-page PDF. The page is 595 pt wide (A4 width) and as
 * high as the image's aspect ratio; the JPEG goes in unchanged except for its metadata segments (EXIF, XMP, comments).
 */
object ImagePdf {
    /** Null when [jpeg] is no JPEG the PDF writer can read. */
    fun of(jpeg: ByteArray, title: String, id: String): ByteArray? {
        val clean = withoutMetadata(jpeg) ?: return null
        val writer = PdfWriter(title = title)
        val (name, width, height) = writer.image(clean) ?: return null
        val pageHeight = WIDTH * height / width
        writer.page(pageHeight) { image(name, 0.0, 0.0, WIDTH, pageHeight) }
        return writer.bytes(id)
    }

    /**
     * [jpeg] without APP1–APP13, APP15 and COM segments (EXIF with GPS, XMP, IPTC, comments). APP0 (JFIF) and APP14
     * (Adobe colour transform) stay, they change how the image decodes. Null when the marker chain is broken.
     */
    fun withoutMetadata(jpeg: ByteArray): ByteArray? {
        fun u8(i: Int) = jpeg[i].toInt() and 0xFF
        if (jpeg.size < 4 || u8(0) != 0xFF || u8(1) != 0xD8) return null
        val out = java.io.ByteArrayOutputStream(jpeg.size)
        out.write(jpeg, 0, 2)
        var i = 2
        while (i + 3 < jpeg.size) {
            if (u8(i) != 0xFF) return null
            val marker = u8(i + 1)
            if (marker == 0xFF) { i++; continue }
            // Start of scan: the rest is image data.
            if (marker == 0xDA) {
                out.write(jpeg, i, jpeg.size - i)
                return out.toByteArray()
            }
            val end = i + 2 + ((u8(i + 2) shl 8) or u8(i + 3))
            if (end > jpeg.size) return null
            val metadata = marker in 0xE1..0xED || marker == 0xEF || marker == 0xFE
            if (!metadata) out.write(jpeg, i, end - i)
            i = end
        }
        return null
    }

    private const val WIDTH = 595.0
}
