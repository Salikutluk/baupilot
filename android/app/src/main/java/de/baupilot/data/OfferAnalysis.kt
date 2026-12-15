package de.baupilot.data

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull

/** The AI comparison of a trade's offers (`trades.offerComparison`, written by the backend function `offer-analysis`). */
object OfferAnalysis {
    data class Row(val label: String, val a: String, val b: String)

    const val DISCLAIMER = "Von der KI aus den Angebots-PDFs gelesen. Wichtiges bitte im Angebot nachprüfen."

    /** The rows for the offers [a] and [b] and the text after the price sentence; `null` without a usable comparison. */
    fun comparison(text: String?, a: String, b: String): Pair<List<Row>, String>? {
        val root = text?.let { runCatching { Json.parseToJsonElement(it) as? JsonObject }.getOrNull() } ?: return null
        if ("error" in root) return null
        fun strings(element: Any?) = (element as? JsonArray)?.mapNotNull { (it as? JsonPrimitive)?.contentOrNull }.orEmpty()
        fun JsonObject.text(key: String) = (this[key] as? JsonPrimitive)?.contentOrNull
        val ids = strings(root["offerIds"])
        val ia = ids.indexOf(a).takeIf { it >= 0 } ?: return null
        val ib = ids.indexOf(b).takeIf { it >= 0 } ?: return null
        val rows = (root["rows"] as? JsonArray).orEmpty().mapNotNull { row ->
            val obj = row as? JsonObject ?: return@mapNotNull null
            val values = strings(obj["values"]).takeIf { it.size == ids.size } ?: return@mapNotNull null
            Row(obj.text("label") ?: return@mapNotNull null, values[ia], values[ib])
        }
        var note = ""
        val differences = strings(root["differences"])
        if (differences.isNotEmpty()) note += "\n\n" + differences.joinToString("\n") { "• $it" }
        val watch = (root["watch"] as? JsonArray).orEmpty().mapNotNull { item ->
            val obj = item as? JsonObject ?: return@mapNotNull null
            "• ${obj.text("firm") ?: return@mapNotNull null}: ${obj.text("text") ?: return@mapNotNull null}"
        }
        if (watch.isNotEmpty()) note += "\n\nDarauf achten:\n" + watch.joinToString("\n")
        return rows to note + "\n\n" + DISCLAIMER
    }
}
