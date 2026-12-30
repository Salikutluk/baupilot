package de.baupilot.capture

import de.baupilot.data.local.BaupilotDatabase
import de.baupilot.data.local.Converters
import de.baupilot.data.local.RecordEntity
import de.baupilot.protocol.ProtocolHash
import de.baupilot.sync.RemoteGateway
import de.baupilot.sync.SyncBucket
import de.baupilot.sync.SyncTable
import java.io.File
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull

/**
 * What a PDF screen shows (W9, W10): an imported or synced document, or the signed protocol of an inspection;
 * docs/ux-review-3.md UX3-2: [Report] is the report „Behobene Mängel“ of a trade, made on the device (never cached here).
 */
enum class PdfSource { Document, Protocol, Report }

/**
 * W9/W10: the local file of a document or protocol PDF. A file that is already on the device and matches the record's
 * SHA-256 is used as it is; otherwise it is downloaded from the `pdfs` bucket, checked (`%PDF-`, SHA-256) and kept at
 * the place the sweep knows (`projects/<id>/documents|protocols/<fileId>.pdf`). `null` when the record names no file.
 */
class PdfCache(private val db: BaupilotDatabase, private val files: FileStore, private val remote: RemoteGateway?) {
    /** [id] is the document id, or for [PdfSource.Protocol] the inspection id (the trade). Throws a RemoteException offline. */
    suspend fun file(source: PdfSource, id: String): File? {
        val row = record(source, id) ?: return null
        val fields = Converters.stringToFields(row.fields)
        fun text(key: String) = (fields[key] as? JsonPrimitive)?.takeIf { it.isString }?.contentOrNull
        val fileId = text("fileId") ?: return null
        val sha = text("fileSha256")
        val target = when (source) {
            PdfSource.Document -> files.documentFile(row.projectId, fileId)
            PdfSource.Protocol -> files.protocolFile(row.projectId, fileId)
            PdfSource.Report -> return null
        }
        if (target.isFile && (sha == null || files.sha256(target) == sha)) return target
        // Without a backend (debug, unconfigured) only files already on the device can be shown.
        val bytes = remote?.downloadFile(SyncBucket.Pdfs, fileId) ?: return null
        if (bytes.size < PDF_MAGIC.size || !bytes.copyOf(PDF_MAGIC.size).contentEquals(PDF_MAGIC)) return null
        if (sha != null && ProtocolHash.sha256Hex(bytes) != sha) return null
        target.parentFile?.mkdirs()
        val temp = File(target.parentFile, "${target.name}.part")
        temp.writeBytes(bytes)
        if (!temp.renameTo(target)) {
            temp.delete()
            return null
        }
        return target
    }

    /** Whether there is a record that names a file (no download). */
    suspend fun hasFile(source: PdfSource, id: String): Boolean =
        record(source, id)?.let { Converters.stringToFields(it.fields)["fileId"] is JsonPrimitive } == true

    private suspend fun record(source: PdfSource, id: String): RecordEntity? = when (source) {
        PdfSource.Report -> null
        PdfSource.Document -> db.records().get(SyncTable.Documents.id, id)?.takeIf { !it.deleted }
        // The newest protocol of the inspection; a second sign-off is refused, so there is normally one.
        PdfSource.Protocol -> db.records().projectIds()
            // The trade ids repeat in every project, so only the active one counts.
            .let { ids -> ids.filter { it == (db.state().get(ACTIVE_PROJECT_KEY)?.takeIf { active -> active in ids } ?: ids.first()) } }
            .flatMap { db.records().list(SyncTable.Protocols.id, it) }
            .filter { !it.deleted && (Converters.stringToFields(it.fields)["inspectionId"] as? JsonPrimitive)?.contentOrNull == id }
            .maxByOrNull { (Converters.stringToFields(it.fields)["createdAt"] as? JsonPrimitive)?.contentOrNull.orEmpty() }
    }

    private companion object {
        /** `LocalRepository`'s key of the active project. */
        const val ACTIVE_PROJECT_KEY = "activeProject"
        val PDF_MAGIC = "%PDF-".toByteArray(Charsets.US_ASCII)
    }
}
