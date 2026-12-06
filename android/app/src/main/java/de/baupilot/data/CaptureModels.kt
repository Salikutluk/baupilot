package de.baupilot.data

import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonObject

/** One captured inspection step (`steps` table). `status` is `ok`, `defect` or null; a status-only capture has no `values`. */
@Serializable
data class StepRecord(
    val stepKey: String,
    val tradeId: String,
    val status: String? = null,
    val values: JsonObject = JsonObject(emptyMap()),
    val capturedAt: String,
)

/** One signature of an inspection (`signatures` table). `strokes` is `{w,h,strokes:[[x,y,…]]}` in dp. */
@Serializable
data class SignatureRecord(
    val inspectionId: String,
    val role: String,
    val name: String,
    val strokes: JsonObject,
    val signedAt: String,
)

/** One photo file reference (`photos` table). `ownerTable` is `steps` or `defects`. */
@Serializable
data class PhotoRecord(
    val ownerTable: String,
    val ownerId: String,
    val fileId: String,
    val sha256: String,
    val takenAt: String,
    val bytes: Long,
)

/** One generated protocol PDF (`protocols` table). */
@Serializable
data class ProtocolRecord(
    val inspectionId: String,
    val fileId: String,
    val fileSha256: String,
    val contentSha256: String,
    val contentJson: String,
    val createdAt: String,
)

/** One project member and their team role (`members` table). */
@Serializable
data class MemberRecord(
    val userId: String,
    val role: String,
)

/** One mail request for `firm-mail` (M9 `outgoing` table); `sentAt` and `error` are written by the function only. */
@Serializable
data class OutgoingRecord(
    val kind: String,
    val refId: String,
    val firmId: String,
    val createdBy: String,
    val sentAt: String? = null,
    val error: String? = null,
)

/** M10: a defect text template of a project (`templates` table); [tradeId] is optional. */
@Serializable
data class TemplateRecord(val id: String, val title: String, val text: String, val tradeId: String? = null)
