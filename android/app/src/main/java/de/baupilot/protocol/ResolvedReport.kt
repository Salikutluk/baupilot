package de.baupilot.protocol

import java.io.File
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter

/**
 * docs/ux-review-3.md UX3-2: one fixed defect for the report „Behobene Mängel“: its trade, title, the line of screen 44
 * ([meta]), the day it was reported (null when the app does not know it), when it was fixed and the photo of the fix
 * (null when that file is not on this device).
 */
data class ResolvedEntry(
    val tradeId: String,
    val title: String,
    val meta: String,
    val reportedOn: LocalDate?,
    val resolvedAt: Instant?,
    val hasPhoto: Boolean = false,
    val photo: File? = null,
)

/**
 * The content of the report for one trade, made on the device from the current data. It is never stored as a document
 * and never touches a signed protocol. No legal statement, no signature, no checksum.
 */
data class ResolvedReport(val tradeName: String, val address: String, val createdLocal: String, val items: List<Item>) {
    data class Item(val title: String, val meta: String, val reported: String?, val resolved: String?, val photo: File?)

    /** The text lines in order (title, head, then per item its lines), as the PDF draws them. */
    fun lines(): List<String> = listOf(TITLE, "$tradeName · $address", "Erstellt am $createdLocal") +
        items.flatMap { item ->
            listOfNotNull(
                item.title,
                item.meta.takeIf { it.isNotBlank() },
                item.reported?.let { "Gemeldet am $it" },
                item.resolved?.let { "Behoben am $it" },
            )
        }

    companion object {
        const val TITLE = "Behobene Mängel"
        private val DAY: DateTimeFormatter = DateTimeFormatter.ofPattern("dd.MM.yyyy")
        private val MOMENT: DateTimeFormatter = DateTimeFormatter.ofPattern("dd.MM.yyyy HH:mm")

        /** The trades with at least one fixed defect, in [order] (phase order). */
        fun trades(entries: List<ResolvedEntry>, order: List<String>): List<String> {
            val with = entries.map { it.tradeId }.toSet()
            return order.filter { it in with }
        }

        /** Only [tradeId]'s defects, newest fix first (like screen 44); times in [zone]. */
        fun build(
            entries: List<ResolvedEntry>,
            tradeId: String,
            tradeName: String,
            address: String,
            now: Instant,
            zone: ZoneId = ZoneId.of("Europe/Berlin"),
        ): ResolvedReport = ResolvedReport(
            tradeName = tradeName,
            address = address,
            createdLocal = MOMENT.format(now.atZone(zone)),
            items = entries.filter { it.tradeId == tradeId }
                .sortedByDescending { it.resolvedAt }
                .map { entry ->
                    Item(
                        title = entry.title,
                        meta = entry.meta,
                        reported = entry.reportedOn?.let(DAY::format),
                        resolved = entry.resolvedAt?.let { DAY.format(it.atZone(zone)) },
                        photo = entry.photo?.takeIf { entry.hasPhoto && it.isFile },
                    )
                },
        )
    }
}

/** Lays a [ResolvedReport] out like the protocol (A4, same fonts, page numbers) and returns the PDF bytes. */
object ResolvedReportPdf {
    /** [thumbnail] makes the small JPEG of a photo, like the own points' photos in the protocol; null leaves it out. */
    fun render(report: ResolvedReport, thumbnail: (File) -> ByteArray?): ByteArray {
        val writer = PdfWriter(title = ResolvedReport.TITLE)
        val layout = ProtocolPdf.Layout()
        with(layout) {
            text(ResolvedReport.TITLE, 18.0, bold = true, gapAfter = 6.0)
            text("${report.tradeName} · ${report.address}", 11.0)
            text("Erstellt am ${report.createdLocal}", 11.0, gapAfter = 12.0)
            report.items.forEach { item ->
                text(item.title, 11.0, bold = true)
                if (item.meta.isNotBlank()) text(item.meta, 11.0)
                item.reported?.let { text("Gemeldet am $it", 11.0) }
                item.resolved?.let { text("Behoben am $it", 11.0) }
                val placed = item.photo?.let(thumbnail)?.let { writer.image(it) }
                if (placed != null) {
                    val (name, w, h) = placed
                    val boxH = ProtocolPdf.PHOTO_W * h / w
                    y -= 4.0
                    ensure(boxH)
                    val top = y
                    draw { image(name, ProtocolPdf.MARGIN, top - boxH, ProtocolPdf.PHOTO_W, boxH) }
                    y = top - boxH
                }
                y -= 8.0
            }
        }
        val total = layout.pages.size
        layout.pages.forEachIndexed { i, ops ->
            writer.page {
                text(ProtocolPdf.MARGIN, ProtocolPdf.PAGE_H - 40.0, 8.0, "${ResolvedReport.TITLE} · ${report.tradeName} · ${report.createdLocal}")
                ops.forEach { it() }
                text(ProtocolPdf.MARGIN, 32.0, 8.0, "Seite ${i + 1}/$total")
            }
        }
        return writer.bytes("${report.tradeName}/${report.createdLocal}")
    }
}
