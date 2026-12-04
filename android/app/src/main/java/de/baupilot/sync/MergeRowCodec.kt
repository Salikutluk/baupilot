package de.baupilot.sync

import kotlinx.serialization.SerializationException
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.booleanOrNull
import kotlinx.serialization.json.doubleOrNull
import kotlinx.serialization.json.longOrNull

/**
 * S2: the stored row form ([RowCodec.toData]) as the JSON body of `merge-row`, and the merged row of its answer back
 * as that form. Untrusted: an answer that is not `{ ok: true, row: { … } }` is null (the sync then falls back).
 */
object MergeRowCodec {
    fun toJson(data: Map<String, Any?>): JsonObject = JsonObject(
        data.mapValues { (_, value) ->
            when (value) {
                null -> JsonNull
                is String -> JsonPrimitive(value)
                is Boolean -> JsonPrimitive(value)
                is Number -> JsonPrimitive(value)
                else -> JsonPrimitive(value.toString())
            }
        },
    )

    fun mergedRow(body: String): Map<String, Any?>? {
        val root = try {
            Json.parseToJsonElement(body) as? JsonObject
        } catch (e: SerializationException) {
            null
        } ?: return null
        if ((root["ok"] as? JsonPrimitive)?.booleanOrNull != true) return null
        val row = root["row"] as? JsonObject ?: return null
        return row.mapValues { (_, value) -> plain(value) }
    }

    private fun plain(value: JsonElement): Any? = when {
        value is JsonNull -> null
        value !is JsonPrimitive -> value.toString()
        value.isString -> value.content
        value.booleanOrNull != null -> value.booleanOrNull
        value.longOrNull != null -> value.longOrNull
        else -> value.doubleOrNull
    }
}
