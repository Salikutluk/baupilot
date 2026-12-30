package de.baupilot.capture

import java.io.InputStream
import java.time.LocalDate
import kotlinx.serialization.json.JsonObject

enum class StepStatus { OK, DEFECT }

/**
 * A captured step as the read models see it (F2): [key] is the [StepKeys] key, [capturedOn] the Berlin date of the
 * capture, [photos] the number of photos the step owns.
 */
data class LiveStep(
    val key: String,
    val tradeId: String,
    val status: StepStatus?,
    val capturedOn: LocalDate?,
    val photos: Int = 0,
    /** M9: the values stored with the step (W3, W12–W15). */
    val values: JsonObject = JsonObject(emptyMap()),
    /** docs/eigene-pruefpunkte.md: the step's photo files that exist on this device, for the thumbnails. */
    val photoFiles: List<java.io.File> = emptyList(),
)

/** One captured Prüfschritt: [status] and [values] are written only when set. */
data class StepCapture(
    val stepKey: String,
    val tradeId: String,
    val status: StepStatus?,
    val values: JsonObject = JsonObject(emptyMap()),
)

sealed interface PhotoOwner {
    data class Step(val stepKey: String, val tradeId: String) : PhotoOwner
    data class DefectDraft(val draftId: String) : PhotoOwner
}

/** The "Mangel erfassen" form as saved; [id] becomes the defect record id and the owner of its draft photos. */
data class DefectDraft(
    val id: String,
    val tradeId: String,
    val stepKey: String?,
    val elementId: String?,
    val title: String,
    val description: String,
    val severity: String,
    val deadline: LocalDate,
    val notifyByEmail: Boolean,
    val responsible: String,
)

/** [label]: docs/ux-review-2-scannen.md SC-5, „Scan“ or „Foto“ titles the document „<label> TT.MM.JJJJ“; null keeps the file name. */
data class ImportRequest(val tradeId: String?, val kind: String, val label: String? = null, val title: String? = null)

/** A document the user picked; [open] is called once and the stream closed by the repository. */
interface ImportSource {
    val displayName: String?
    fun open(): InputStream
}

/** [Duplicate]: docs/gewerke-verwalten.md, a trade of that name exists in the project. */
enum class CaptureRefusal { EmptySignature, NotPdf, TooLarge, UnknownProject, StorageFailed, Duplicate }

sealed interface CaptureResult {
    data class Ok(val id: String) : CaptureResult
    data class Refused(val reason: CaptureRefusal) : CaptureResult
}

/** W2: the user-prefs keys of the Profil switches „Fristen & Termine“, „Neue Dokumente“, „Wochenrückblick“ (row order). */
object Preferences {
    val KEYS = listOf("notifyDeadlines", "notifyDocuments", "weeklyDigest")
}
