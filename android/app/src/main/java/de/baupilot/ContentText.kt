package de.baupilot

import android.content.Context
import kotlinx.serialization.SerializationException
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull
import java.io.FileNotFoundException
import java.util.concurrent.ConcurrentHashMap

/**
 * docs/mehrsprachigkeit.md (step 2): German texts that don't come from the string resources, in the app's language when
 * they are shown. That is the copy of `fixtures/baupilot.json`, the check lists and inspection content, the names the
 * app stores (trades, construction types, roles) and texts the app still composes in code ("3 Tage überfällig").
 *
 * The data and the logic stay German: only [display] translates, and [de.baupilot.designsystem.BaupilotText] calls it.
 * The translations come from `fixtures/content-<lang>.json`, written by `scripts/i18n` from `i18n/<lang>.json`. Without
 * a file for the language (German, or a language the app doesn't have) every text stays as it is.
 */
object ContentText {
    private class Template(val regex: Regex, val numbers: List<Int>, val translation: String)

    @Volatile private var exact: Map<String, String> = emptyMap()
    @Volatile private var templates: List<Template> = emptyList()
    private val cache = ConcurrentHashMap<String, String>()

    /** Reads the content file of the language the app's resources resolve to. */
    fun init(context: Context) {
        val language = context.resources.configuration.locales[0].language
        val text = try {
            context.assets.open(assetPath(language)).bufferedReader(Charsets.UTF_8).use { it.readText() }
        } catch (e: FileNotFoundException) {
            null
        }
        load(text)
    }

    fun assetPath(language: String): String = "content-$language.json"

    /** [text] is a `content-<lang>.json`; `null` (or an unreadable file) turns the translation off. */
    fun load(text: String?) {
        val root = text?.let {
            try {
                Json.parseToJsonElement(it) as? JsonObject
            } catch (e: SerializationException) {
                null
            }
        }
        exact = (root?.get("exact") as? JsonObject)
            ?.mapValues { (_, v) -> (v as? JsonPrimitive)?.contentOrNull.orEmpty() }
            ?.filterValues { it.isNotEmpty() }
            ?: emptyMap()
        templates = (root?.get("templates") as? JsonArray)?.mapNotNull { pair ->
            val parts = (pair as? JsonArray)?.mapNotNull { (it as? JsonPrimitive)?.contentOrNull }
            if (parts == null || parts.size != 2) null else template(parts[0], parts[1])
        } ?: emptyList()
        cache.clear()
    }

    val isActive: Boolean get() = exact.isNotEmpty() || templates.isNotEmpty()

    /** [text] as the user sees it: translated when it is a known German text, else unchanged. */
    fun display(text: String): String {
        if (!isActive || text.isBlank()) return text
        cache[text]?.let { return it }
        val result = translate(text, depth = 0)
        if (cache.size < CACHE_LIMIT) cache[text] = result
        return result
    }

    private fun translate(text: String, depth: Int): String {
        exact[text]?.let { return it }
        // Surrounding spaces belong to the layout, not the text („Beleg · “).
        val trimmed = text.trim()
        if (trimmed.length != text.length && trimmed.isNotEmpty()) {
            exact[trimmed]?.let { return text.replace(trimmed, it) }
        }
        if (depth >= MAX_DEPTH) return text
        for (t in templates) {
            val match = t.regex.matchEntire(text) ?: continue
            return t.translation.replace(PLACEHOLDER) { m ->
                val index = t.numbers.indexOf(m.groupValues[1].toInt())
                val arg = match.groupValues.getOrNull(index + 1)
                if (index < 0 || arg == null) m.value else translate(arg, depth + 1)
            }
        }
        // Composed rows: „Bad OG · Dusche“, „Estrich · 10.12.“.
        for (separator in SEPARATORS) {
            if (separator !in text) continue
            val parts = text.split(separator)
            val translated = parts.map { translate(it, depth + 1) }
            if (translated != parts) return translated.joinToString(separator)
        }
        return text
    }

    private fun template(german: String, translation: String): Template? {
        val numbers = mutableListOf<Int>()
        val pattern = StringBuilder("^")
        var last = 0
        for (m in PLACEHOLDER.findAll(german)) {
            if (m.range.first > last) pattern.append(Regex.escape(german.substring(last, m.range.first)))
            pattern.append("(.+?)")
            numbers += m.groupValues[1].toInt()
            last = m.range.last + 1
        }
        if (last < german.length) pattern.append(Regex.escape(german.substring(last)))
        pattern.append("$")
        return try {
            Template(Regex(pattern.toString(), RegexOption.DOT_MATCHES_ALL), numbers, translation)
        } catch (e: IllegalArgumentException) {
            null
        }
    }

    private val PLACEHOLDER = Regex("\\{(\\d+)\\}")
    private val SEPARATORS = listOf(" · ", ", ", ": ")
    private const val MAX_DEPTH = 3
    private const val CACHE_LIMIT = 4096
}
