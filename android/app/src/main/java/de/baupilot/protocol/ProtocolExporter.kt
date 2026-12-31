package de.baupilot.protocol

import de.baupilot.app.OwnPoints
import de.baupilot.app.SignOffModel
import de.baupilot.capture.StepStatus
import de.baupilot.capture.FileStore
import de.baupilot.capture.SignOffCapture
import de.baupilot.data.Project
import java.io.File
import java.time.Clock
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.temporal.ChronoUnit

/** A protocol PDF on disk together with the document it was rendered from and both hashes (D17). */
data class ExportedProtocol(
    val doc: ProtocolDocument,
    val file: File,
    val contentSha256: String,
    val fileSha256: String,
    val contentJson: String,
)

/** Builds the [ProtocolDocument] of a sign-off and writes its PDF through [FileStore]. */
class ProtocolExporter(
    private val files: FileStore,
    private val clock: Clock,
    private val zone: ZoneId = ZoneId.of("Europe/Berlin"),
    /** docs/eigene-pruefpunkte.md: a small JPEG of a photo for the PDF; null leaves the photo out of the PDF. */
    val thumbnail: (File) -> ByteArray? = { null },
    /** docs/ux-review-4.md UX4-C: the line before the signatures (`protocol_note`); null leaves it out. */
    private val note: String? = null,
) {
    fun export(signOff: SignOffModel, project: Project, tradeName: String, owner: SignOffCapture): ExportedProtocol {
        val now = clock.instant().truncatedTo(ChronoUnit.SECONDS)
        val createdAt = now.toString()
        val createdLocal = LOCAL_FORMAT.format(now.atZone(zone))
        val protocolId = "pr_" + ProtocolHash.sha256Hex("${signOff.inspectionId}/$createdAt".toByteArray(Charsets.UTF_8)).take(32)
        val ownerBlock = SignatureBlock(
            role = "owner",
            name = owner.signerName,
            label = signOff.ownerLabel,
            strokes = strokesOf(owner),
            signedAt = createdLocal,
        )
        // D18: the craftsman is text only unless they signed here (MA-16a); no strokes are claimed otherwise.
        val craftsman = owner.craftsmanCapture()
        val craftsmanBlock = SignatureBlock(
            role = "craftsman",
            name = signOff.craftsmanName,
            label = signOff.craftsmanLabel,
            strokes = craftsman?.let { strokesOf(it) },
            signedAt = craftsman?.let { createdLocal },
        )
        val photos = signOff.ownPoints.flatMap { it.photoFiles }.associateWith { files.sha256(it) }
        val ownPoints = signOff.ownPoints.map { point ->
            OwnPointBlock(
                title = point.title,
                result = if (point.status == StepStatus.DEFECT) OwnPoints.DEFECT else OwnPoints.OK,
                text = point.text,
                photos = point.photoFiles.mapNotNull { photos[it] },
            )
        }
        val doc = ProtocolDocument(
            protocolId = protocolId,
            projectId = project.id,
            address = project.address,
            tradeId = signOff.inspectionId, // the sign-off route carries the trade id
            tradeName = tradeName,
            title = signOff.title,
            stats = signOff.stats.map { "${it.value} ${it.label}" },
            defects = signOff.defects.map { "${it.title} · ${it.meta} · ${it.due}" },
            reservation = signOff.reservation.takeIf { it.isNotBlank() },
            signatures = listOf(ownerBlock, craftsmanBlock),
            createdAt = createdAt,
            createdLocal = createdLocal,
            ownPoints = ownPoints,
            measurements = signOff.measurements.map { (step, value) -> MeasurementBlock(step, value) },
        )
        val contentJson = ProtocolHash.canonicalJson(doc)
        val contentSha256 = ProtocolHash.contentSha256(doc)
        val file = files.protocolFile(project.id, protocolId)
        val images = signOff.ownPoints.flatMap { it.photoFiles.take(4) }
            .mapNotNull { file -> thumbnail(file)?.let { photos.getValue(file) to it } }.toMap()
        file.writeBytes(ProtocolPdf.render(doc, contentSha256, images, note))
        return ExportedProtocol(doc, file, contentSha256, files.sha256(file), contentJson)
    }

    private fun strokesOf(owner: SignOffCapture): StrokesDto {
        val strokes = owner.strokes
        return StrokesDto(
            w = strokes.bounds.width.toShortDouble(),
            h = strokes.bounds.height.toShortDouble(),
            strokes = strokes.strokes.map { stroke -> stroke.flatMap { listOf(it.x.toShortDouble(), it.y.toShortDouble()) } },
        )
    }

    /** The decimal a float prints as, so `12.3f` becomes `12.3` and not `12.300000190734863`. */
    private fun Float.toShortDouble(): Double = toString().toDouble()

    private companion object {
        val LOCAL_FORMAT: DateTimeFormatter = DateTimeFormatter.ofPattern("dd.MM.yyyy HH:mm")
    }
}
