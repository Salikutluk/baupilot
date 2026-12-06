package de.baupilot.data

import android.content.Context
import de.baupilot.app.RouteParser
import java.io.FileNotFoundException
import kotlinx.serialization.SerializationException
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull

/**
 * M10 N1 (M10A-D49, Entscheidung des Nutzers vom 06.12.2026): the provisional inspection content of
 * `fixtures/n1-content.json`, laid over the fixture's `inspections`. Its checks join `byTrade.<trade>.checks` (a fixture
 * key is never replaced), and each guide's `fixtureRow` gets the guide's `route` where the fixture row says
 * `"route": null`. Texts and pixels of the fixture stay as they are; `patches` are proposals and are not applied.
 * Any shape error is a [RepositoryException.Decoding] naming the N1 path.
 */
object N1Content {
    const val ASSET_PATH = "n1-content.json"

    /** The bundled N1 file, or `null` when the build carries none (then the app shows the fixture alone). */
    fun readAsset(context: Context): String? = try {
        context.assets.open(ASSET_PATH).bufferedReader(Charsets.UTF_8).use { it.readText() }
    } catch (e: FileNotFoundException) {
        null
    }

    fun overlay(inspections: JsonElement, n1Text: String): JsonElement {
        val n1 = try {
            Json.parseToJsonElement(n1Text) as? JsonObject
        } catch (e: SerializationException) {
            null
        } ?: throw RepositoryException.Decoding("n1")
        var result = inspections as? JsonObject ?: throw RepositoryException.Decoding("inspections")

        val n1Trades = n1.obj("inspections", "n1.inspections").obj("byTrade", "n1.inspections.byTrade")
        for ((tradeId, trade) in n1Trades) {
            val checks = (trade as? JsonObject)?.obj("checks", "n1.inspections.byTrade.$tradeId.checks")
                ?: throw RepositoryException.Decoding("n1.inspections.byTrade.$tradeId")
            val path = listOf("byTrade", tradeId, "checks")
            val existing = result.at(path) as? JsonObject ?: throw RepositoryException.Decoding("inspections.${path.joinToString(".")}")
            result = result.replaced(path, JsonObject(existing + (checks - existing.keys)))
        }

        for ((key, guide) in n1.obj("inspectionGuides", "n1.inspectionGuides")) {
            val field = "n1.inspectionGuides.$key"
            val obj = guide as? JsonObject ?: throw RepositoryException.Decoding(field)
            val route = (obj["route"] as? JsonPrimitive)?.contentOrNull ?: continue
            val row = (obj["fixtureRow"] as? JsonPrimitive)?.contentOrNull ?: continue
            RouteParser.route(route, "$field.route")
            val path = row.split(".") + "route"
            if (result.at(path) != JsonNull) throw RepositoryException.Decoding("$field.fixtureRow")
            result = result.replaced(path, JsonPrimitive(route))
        }
        return result
    }

    private fun JsonObject.obj(key: String, field: String): JsonObject =
        this[key] as? JsonObject ?: throw RepositoryException.Decoding(field)

    private fun JsonElement.child(key: String): JsonElement? = when (this) {
        is JsonObject -> this[key]
        is JsonArray -> key.toIntOrNull()?.let { getOrNull(it) }
        else -> null
    }

    /** The element at [path] (object keys and array indices); `null` when a step is missing. */
    private fun JsonElement.at(path: List<String>): JsonElement? =
        path.fold(this as JsonElement?) { node, key -> node?.child(key) }

    /** A copy with [value] at [path]; every step but the last must exist. */
    private fun JsonElement.replaced(path: List<String>, value: JsonElement): JsonObject =
        replacedAny(path, value) as JsonObject

    private fun JsonElement.replacedAny(path: List<String>, value: JsonElement): JsonElement {
        if (path.isEmpty()) return value
        val key = path.first()
        return when (this) {
            is JsonObject -> {
                val child = if (path.size == 1) JsonNull else this[key] ?: throw RepositoryException.Decoding("n1.fixtureRow")
                JsonObject(this + (key to child.replacedAny(path.drop(1), value)))
            }
            is JsonArray -> {
                val index = key.toIntOrNull()?.takeIf { it in indices } ?: throw RepositoryException.Decoding("n1.fixtureRow")
                JsonArray(mapIndexed { i, element -> if (i == index) element.replacedAny(path.drop(1), value) else element })
            }
            else -> throw RepositoryException.Decoding("n1.fixtureRow")
        }
    }
}
