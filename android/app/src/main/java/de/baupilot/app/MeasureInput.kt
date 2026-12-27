package de.baupilot.app

import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.intOrNull

/** docs/ux-review-2-messschritte.md MS-5: the format check of a measured value (no judgement of the value itself). */
object MeasureInput {
    const val NOT_A_NUMBER = "Bitte eine Zahl eingeben."
    const val WHOLE_NUMBER = "Bitte eine ganze Zahl eingeben."
    fun tooManyDecimals(decimals: Int) = if (decimals == 1) "Höchstens 1 Nachkommastelle." else "Höchstens $decimals Nachkommastellen."

    sealed interface Result {
        data object Empty : Result

        /** [stored] with a point as decimal separator and the digits as typed („1.4“, „1005“). */
        data class Value(val stored: String) : Result

        data class Error(val message: String) : Result
    }

    private val NUMBER = Regex("^(\\d{1,6})(?:[.,](\\d*))?$")

    fun parse(text: String, decimals: Int): Result {
        val trimmed = text.trim()
        if (trimmed.isEmpty()) return Result.Empty
        val match = NUMBER.matchEntire(trimmed) ?: return Result.Error(NOT_A_NUMBER)
        val whole = match.groupValues[1]
        val fraction = match.groups[2]?.value
        if (fraction != null && fraction.length > decimals) {
            return Result.Error(if (decimals == 0) WHOLE_NUMBER else tooManyDecimals(decimals))
        }
        return Result.Value(if (fraction.isNullOrEmpty()) whole else "$whole.$fraction")
    }

    /** A stored value as shown, with a comma („1.4“ → „1,4“). */
    fun display(stored: String): String = stored.replace('.', ',')

    /** „1,4 %“, „1005 mm“. */
    fun withUnit(stored: String, unit: String): String = "${display(stored)} $unit"
}

/** The stored measurement of one step (`steps.values`, MS-6). */
data class StoredMeasure(val measured: String?, val target: String?, val unit: String?, val days: Map<Int, Int>) {
    /** The done row's text: „1,4 %“, „3 Tage“; null without a value. */
    fun summary(fallbackUnit: String): String? {
        val unit = unit ?: fallbackUnit
        return when {
            measured != null -> MeasureInput.withUnit(measured, unit)
            days.isNotEmpty() -> if (days.size == 1) "1 Tag" else "${days.size} Tage"
            else -> null
        }
    }

    /** MS-D1: the protocol's text, „1,4 % · Soll 1,0 %“ or „Tag 1: 25 °C · Tag 2: 25 °C“; null without a value. */
    fun protocolText(fallbackUnit: String): String? {
        val unit = unit ?: fallbackUnit
        val parts = buildList {
            measured?.let { add(MeasureInput.withUnit(it, unit)) }
            target?.let { add("Soll " + MeasureInput.withUnit(it, unit)) }
            days.toSortedMap().forEach { (day, celsius) -> add("Tag $day: $celsius $unit") }
        }
        return parts.takeIf { it.isNotEmpty() }?.joinToString(" · ")
    }

    companion object {
        val NONE = StoredMeasure(null, null, null, emptyMap())

        fun of(values: JsonObject): StoredMeasure {
            fun text(key: String) = (values[key] as? JsonPrimitive)?.takeUnless { it is JsonNull }?.contentOrNull
            val days = (values["days"] as? JsonObject)?.mapNotNull { (day, celsius) ->
                val n = day.toIntOrNull() ?: return@mapNotNull null
                val c = (celsius as? JsonPrimitive)?.intOrNull ?: return@mapNotNull null
                n to c
            }?.toMap().orEmpty()
            return StoredMeasure(text("measured"), text("target"), text("unit"), days)
        }

        /**
         * MS-6: the values written with the status. A set value is a string, a cleared one that was stored is `null`,
         * one never stored is left out; `unit` only while a value is set.
         */
        fun values(measured: String?, target: String?, unit: String, before: StoredMeasure): JsonObject {
            val out = LinkedHashMap<String, kotlinx.serialization.json.JsonElement>()
            fun put(key: String, value: String?, old: String?) {
                when {
                    value != null -> out[key] = JsonPrimitive(value)
                    old != null -> out[key] = JsonNull
                }
            }
            put("measured", measured, before.measured)
            put("target", target, before.target)
            put("unit", if (measured != null || target != null) unit else null, before.unit)
            return JsonObject(out)
        }
    }
}
