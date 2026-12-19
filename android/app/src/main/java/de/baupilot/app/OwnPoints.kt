package de.baupilot.app

import de.baupilot.capture.LiveStep
import de.baupilot.capture.StepStatus
import java.io.File
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.jsonPrimitive

/**
 * docs/eigene-pruefpunkte.md: an own Prüfpunkt is a `steps` row with the key `{tradeId}/own/{pointId}`, status ok or
 * defect and `values = {"title", "text"}`; its photos belong to that step like any inspection step's.
 * A point without a status is a draft whose photos were taken before „In Ordnung“ or „Mangel“.
 */
data class OwnPoint(
    val tradeId: String,
    val pointId: String,
    val title: String,
    val text: String,
    val status: StepStatus?,
    val photos: Int,
    /** The photo files on this device (none for the demo's sample photos). */
    val photoFiles: List<File> = emptyList(),
) {
    val route: AppRoute.OwnPoint get() = AppRoute.OwnPoint(tradeId, pointId)

    /** „In Ordnung · 2 Fotos“, „Mangel · 1 Foto“, or the result alone without photos. */
    val meta: String
        get() {
            val result = if (status == StepStatus.DEFECT) OwnPoints.DEFECT else OwnPoints.OK
            return when (photos) {
                0 -> result
                1 -> "$result · 1 Foto"
                else -> "$result · $photos Fotos"
            }
        }
}

/**
 * The trade's saved own points under „Eigene Prüfpunkte“ and in the counts: geprüft + n, in Ordnung + the ok ones. A
 * defect point counts as „Mangel“ through the defect created for it.
 */
fun SignOffModel.withOwnPoints(points: List<OwnPoint>): SignOffModel {
    val saved = points.filter { it.tradeId == inspectionId && it.status != null }
    if (saved.isEmpty()) return this
    val add = listOf(saved.size, saved.count { it.status == StepStatus.OK })
    return copy(
        ownPoints = saved,
        stats = stats.mapIndexed { index, stat ->
            val n = add.getOrNull(index) ?: return@mapIndexed stat
            stat.value.toIntOrNull()?.let { stat.copy(value = "${it + n}") } ?: stat
        },
    )
}

object OwnPoints {
    const val OK = "In Ordnung"
    const val DEFECT = "Mangel"
    const val TITLE_MAX = 120
    const val TEXT_MAX = 1000

    /** Seeded demo points only: the number of sample photos without a file (EP-A3). */
    const val SAMPLE_PHOTOS = "samplePhotos"

    private val KEY = Regex("^([A-Za-z0-9][A-Za-z0-9_-]*)/own/([A-Za-z0-9][A-Za-z0-9_-]*)$")

    fun key(tradeId: String, pointId: String): String = "$tradeId/own/$pointId"

    fun isKey(key: String): Boolean = KEY.matches(key)

    fun values(title: String, text: String): JsonObject = JsonObject(
        mapOf("title" to JsonPrimitive(title.trim().take(TITLE_MAX)), "text" to JsonPrimitive(text.trim().take(TEXT_MAX))),
    )

    /** Every own point of [steps], saved ones and drafts, in capture order. */
    fun of(steps: List<LiveStep>): List<OwnPoint> = steps.mapNotNull { step ->
        val match = KEY.matchEntire(step.key) ?: return@mapNotNull null
        OwnPoint(
            tradeId = match.groupValues[1],
            pointId = match.groupValues[2],
            title = step.values.string("title"),
            text = step.values.string("text"),
            status = step.status,
            photos = step.photos + ((step.values[SAMPLE_PHOTOS] as? JsonPrimitive)?.contentOrNull?.toIntOrNull() ?: 0),
            photoFiles = step.photoFiles,
        )
    }

    private fun JsonObject.string(key: String): String = (get(key) as? JsonPrimitive)?.jsonPrimitive?.contentOrNull.orEmpty()
}

/** A fresh id for a new own point: `op_` + 32 hex characters. */
object OwnPointIds {
    fun next(): String = "op_" + java.util.UUID.randomUUID().toString().replace("-", "")
}
