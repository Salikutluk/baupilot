package de.baupilot.sync

import androidx.room.withTransaction
import de.baupilot.data.local.BaupilotDatabase
import de.baupilot.data.local.Converters
import java.security.MessageDigest
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive

/**
 * Row ids the server accepts: Appwrite ids and the `merge-row` function both allow at most 36 characters. Firms,
 * expenses, payments and Geldquellen used to get a long prefix plus 32 hex digits (37–40 characters), and an added
 * trade (and the inspection of a created project) the row id `<projectId>.t_<32 hex>` (52 characters); every push of
 * such a row was refused for good ("Änderungen konnten nicht gesendet werden"). New ids fit, and [repair] renames the
 * rows already made, which never reached the server. Same rules as iOS `RemoteIds`.
 */
object RemoteIds {
    const val MAX_LENGTH = 36
    const val FIRM = "fm_"
    const val EXPENSE = "ex_"
    const val PAYMENT = "pm_"
    const val FUNDING = "fu_"

    /** The long prefix of the old ids and its short replacement; the 32 hex digits stay, so a rename is deterministic. */
    private val shortened = listOf("firm_" to FIRM, "expense_" to EXPENSE, "payment_" to PAYMENT, "funding_" to FUNDING)

    /** The row id of a project's trade (and of a created project's inspection): `<projectId>.<suffix>` when that fits. */
    fun composite(projectId: String, suffix: String): String {
        val id = "$projectId.$suffix"
        return if (id.length <= MAX_LENGTH) id else hashed(id)
    }

    private fun hashed(id: String): String =
        "r_" + MessageDigest.getInstance("SHA-256").digest(id.toByteArray()).joinToString("") { "%02x".format(it) }.take(32)

    /** The repaired id of a row, or `null` when it is short enough or of no kind this repair knows. */
    fun repaired(id: String, projectId: String): String? {
        if (id.length <= MAX_LENGTH) return null
        for ((long, short) in shortened) {
            if (id.startsWith(long)) return (short + id.removePrefix(long)).takeIf { it.length <= MAX_LENGTH }
        }
        if (projectId.isNotEmpty() && id.startsWith("$projectId.")) return hashed(id)
        return null
    }

    /** [value] with every string equal to an old id replaced by its new id, at any depth. */
    fun renamed(value: JsonElement, renames: Map<String, String>): JsonElement = when (value) {
        is JsonObject -> JsonObject(value.mapValues { renamed(it.value, renames) })
        is JsonArray -> JsonArray(value.map { renamed(it, renames) })
        is JsonPrimitive -> if (value.isString) renames[value.content]?.let(::JsonPrimitive) ?: value else value
        else -> value
    }

    /** Whether an outbox entry still names a refused row id; every row made on this device has one until it is sent. */
    suspend fun needed(db: BaupilotDatabase): Boolean = db.outbox().all().any { it.rowId.length > MAX_LENGTH }

    /**
     * Renames every row with a refused id, rewrites the references to it (offers.firmId, outgoing.firmId, the Geldquellen
     * of payments.splits, …) with [stamp], and queues a fresh upsert for each changed row; the old outbox entries of a
     * renamed row are dropped. One transaction. Returns the number of renamed rows.
     */
    suspend fun repair(db: BaupilotDatabase, stamp: FieldStamp): Int = db.withTransaction {
        val all = db.records().all()
        val renames = all.mapNotNull { row -> repaired(row.id, row.projectId)?.let { row.id to it } }.toMap()
        if (renames.isEmpty()) return@withTransaction 0
        val taken = all.map { it.tableId to it.id }.toSet()
        val ops = db.outbox().all()
        for (row in all) {
            val newId = renames[row.id]
            // A row with the new id already exists (never expected): keep both rather than overwrite.
            if (newId != null && (row.tableId to newId) in taken) continue
            val fields = runCatching { Converters.stringToFields(row.fields) }.getOrNull() ?: continue
            val stamps = runCatching { Converters.stringToStamps(row.stamps) }.getOrNull()?.toMutableMap() ?: continue
            val updated = fields.toMutableMap()
            var changed = newId != null
            for ((name, value) in fields) {
                val next = renamed(value, renames)
                if (next != value) {
                    updated[name] = next
                    stamps[name] = stamp
                    changed = true
                }
            }
            if (!changed) continue
            val id = newId ?: row.id
            if (newId != null) {
                db.records().delete(row.tableId, row.id)
                ops.filter { it.tableId == row.tableId && it.rowId == row.id }.forEach { db.outbox().deleteBySeq(it.seq) }
            }
            db.records().upsert(
                row.copy(id = id, fields = Converters.fieldsToString(JsonObject(updated)), stamps = Converters.stampsToString(stamps)),
            )
            db.outbox().enqueueUpsert(row.tableId, id, row.projectId)
        }
        renames.size
    }
}
