package de.baupilot.capture

import de.baupilot.protocol.ExportedProtocol
import java.io.File

/**
 * Write side of the local store. Every successful write is one transaction: records with stamps, outbox
 * entries and a `dataVersion` increment (I3). A refusal changes nothing (I4).
 */
interface CaptureRepository {
    suspend fun recordStep(capture: StepCapture): CaptureResult
    suspend fun addPhoto(owner: PhotoOwner, photoId: String, file: File): CaptureResult
    suspend fun discardDraft(draftId: String)
    suspend fun saveDefect(draft: DefectDraft): CaptureResult
    suspend fun saveSignOff(capture: SignOffCapture, protocol: ExportedProtocol): CaptureResult
    suspend fun importDocument(source: ImportSource, request: ImportRequest): CaptureResult
    suspend fun ensureMember(userId: String, role: String)
    suspend fun deleteProject(projectId: String): CaptureResult

    // ---- M9 actions ----

    /**
     * W4: the defect becomes `resolved`; it leaves the open list. docs/ux-review-2-felder.md FE-7: with [photoId] and
     * [photo] (a shot in the project's photo directory) also a `photos` row owned by the defect and `resolvedPhotoId`.
     */
    suspend fun resolveDefect(
        defectId: String,
        userId: String?,
        on: java.time.LocalDate? = null,
        photoId: String? = null,
        photo: java.io.File? = null,
    ): CaptureResult

    /** W5/W7: an `outgoing` row for `firm-mail` (kind `defect-reminder`, `offer-reminder` or `award`). */
    suspend fun queueMail(kind: String, refId: String, firmId: String, userId: String?): CaptureResult

    /** W6: marks the notifications read (`readAt`, and `unread = false` for old clients). */
    suspend fun markNotificationsRead(ids: Collection<String>): CaptureResult

    /**
     * W7: the offer is `awarded`, the trade's other offers `declined`, the trade's status `Beauftragt`, and an `award`
     * mail is queued when the offer names a firm. One transaction.
     */
    suspend fun awardOffer(offerId: String, userId: String?): CaptureResult

    /** W11: a new trade and/or kind for a document; null keeps the field. */
    suspend fun updateDocument(documentId: String, tradeId: String?, kind: String?): CaptureResult

    /**
     * Files a document: kind, trade and amount. With [withOffer] an offer of a trade also gets its `offers` row (or
     * updates it), and a document that is no offer any more leaves the trade's offers.
     */
    suspend fun saveDocumentDetails(documentId: String, details: de.baupilot.data.DocumentDetails, withOffer: Boolean): CaptureResult
}
