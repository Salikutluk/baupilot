package de.baupilot.protocol

/** Lays a [ProtocolDocument] out on A4 pages and returns the PDF bytes. */
object ProtocolPdf {
    internal const val PAGE_H = 842.0
    internal const val MARGIN = 56.0
    private const val CONTENT_W = 595.0 - 2 * MARGIN
    private const val BOTTOM = 64.0
    private const val SIGNATURE_W = 240.0
    private const val SIGNATURE_H = 80.0
    private const val NO_SIGNATURE_NOTE = "(keine Unterschrift auf diesem Gerät erfasst)"

    /** The page flow of the protocol, shared with the report „Behobene Mängel“ (docs/ux-review-3.md UX3-2). */
    internal class Layout {
        val pages = mutableListOf(mutableListOf<PageScope.() -> Unit>())
        var y = PAGE_H - 84.0

        fun ensure(height: Double) {
            if (y - height < BOTTOM) {
                pages += mutableListOf<PageScope.() -> Unit>()
                y = PAGE_H - 84.0
            }
        }

        fun draw(op: PageScope.() -> Unit) {
            pages.last() += op
        }

        fun text(text: String, size: Double, bold: Boolean = false, x: Double = MARGIN, gapAfter: Double = 0.0) {
            for (line in PdfWriter.wrap(text, size, bold, CONTENT_W - (x - MARGIN))) {
                ensure(size * 1.35)
                y -= size * 1.35
                val at = y
                draw { text(x, at, size, line, bold) }
            }
            y -= gapAfter
        }
    }

    /** docs/eigene-pruefpunkte.md: thumbnails 114 pt wide, 4 to a row, 9 apart; at most 4 per point. */
    internal const val PHOTO_W = 114.0
    private const val PHOTO_GAP = 9.0
    private const val PHOTOS_PER_POINT = 4

    /** [images] are the JPEG thumbnails of the own points' photos by SHA-256 (a photo without one is left out). */
    /**
     * docs/ux-review-4.md UX4-C: [note] („Dieses Protokoll dokumentiert die gemeinsame Prüfung. …“, string
     * `protocol_note`) stands directly before the signatures, 11 pt; it is not part of the content hash.
     */
    fun render(
        doc: ProtocolDocument,
        contentSha256: String,
        images: Map<String, ByteArray> = emptyMap(),
        note: String? = null,
    ): ByteArray {
        val writer = PdfWriter(title = doc.title, createdAt = doc.createdAt)
        val layout = Layout()
        with(layout) {
            text(doc.title, 18.0, bold = true, gapAfter = 6.0)
            text("Projekt: ${doc.address}", 11.0)
            text("Gewerk: ${doc.tradeName}", 11.0)
            text("Erstellt: ${doc.createdLocal}", 11.0, gapAfter = 12.0)

            if (doc.stats.isNotEmpty()) {
                doc.stats.forEach { text(it, 11.0) }
                y -= 12.0
            }
            if (doc.defects.isNotEmpty()) {
                text("Mängel", 13.0, bold = true, gapAfter = 2.0)
                doc.defects.forEach { text("– $it", 11.0, x = MARGIN + 8.0) }
                y -= 12.0
            }
            if (!doc.reservation.isNullOrBlank()) {
                text("Vorbehalt", 13.0, bold = true, gapAfter = 2.0)
                text(doc.reservation, 11.0, gapAfter = 12.0)
            }
            // docs/ux-review-2-messschritte.md MS-D1: each measured value with its step.
            if (doc.measurements.isNotEmpty()) {
                text("Messwerte", 13.0, bold = true, gapAfter = 2.0)
                doc.measurements.forEach { text("– ${it.step}: ${it.value}", 11.0, x = MARGIN + 8.0) }
                y -= 12.0
            }
            if (doc.ownPoints.isNotEmpty()) {
                text("Eigene Prüfpunkte", 13.0, bold = true, gapAfter = 2.0)
                doc.ownPoints.forEach { ownPoint(it, writer, images) }
                y -= 12.0
            }
            if (note != null) text(note, 11.0, gapAfter = 12.0)
            doc.signatures.forEach { signature(it) }
        }

        val total = layout.pages.size
        layout.pages.forEachIndexed { i, ops ->
            writer.page {
                text(MARGIN, PAGE_H - 40.0, 8.0, "${doc.title} · ${doc.createdLocal}")
                ops.forEach { it() }
                text(MARGIN, 32.0, 8.0, "Seite ${i + 1}/$total · SHA-256 Inhalt: $contentSha256")
            }
        }
        return writer.bytes(contentSha256)
    }

    private fun Layout.ownPoint(point: OwnPointBlock, writer: PdfWriter, images: Map<String, ByteArray>) {
        text("${point.title} · ${point.result}", 11.0, bold = true)
        if (point.text.isNotBlank()) text(point.text, 11.0)
        val placed = point.photos.take(PHOTOS_PER_POINT).mapNotNull { sha -> images[sha]?.let { writer.image(it) } }
        if (placed.isNotEmpty()) {
            val height = placed.maxOf { (_, w, h) -> PHOTO_W * h / w }
            y -= 4.0
            ensure(height)
            val top = y
            placed.forEachIndexed { i, (name, w, h) ->
                val boxH = PHOTO_W * h / w
                val x = MARGIN + i * (PHOTO_W + PHOTO_GAP)
                draw { image(name, x, top - boxH, PHOTO_W, boxH) }
            }
            y = top - height
        }
        y -= 8.0
    }

    private fun Layout.signature(block: SignatureBlock) {
        val strokes = block.strokes
        ensure(if (strokes != null) SIGNATURE_H + 70.0 else 70.0)
        text(block.label, 11.0, bold = true)
        text(block.name, 11.0)
        block.signedAt?.let { text("Unterschrieben: $it", 11.0) }
        if (strokes == null) {
            text(NO_SIGNATURE_NOTE, 9.0, gapAfter = 12.0)
            return
        }
        y -= 6.0
        val top = y
        val bottom = top - SIGNATURE_H
        draw { rect(MARGIN, bottom, SIGNATURE_W, SIGNATURE_H, 0.5) }
        if (strokes.w > 0 && strokes.h > 0) {
            val scale = minOf(SIGNATURE_W / strokes.w, SIGNATURE_H / strokes.h)
            val offX = MARGIN + (SIGNATURE_W - strokes.w * scale) / 2
            val offY = top - (SIGNATURE_H - strokes.h * scale) / 2
            for (stroke in strokes.strokes) {
                val points = stroke.chunked(2).filter { it.size == 2 }.map { (x, y) -> (offX + x * scale) to (offY - y * scale) }
                draw { polyline(points, 1.0) }
            }
        }
        y = bottom - 18.0
    }
}
