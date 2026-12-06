package de.baupilot.capture

import java.io.File
import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive

/**
 * M10 „Daten exportieren“ (M10A-D41): one ZIP with everything of a project on this device, captures not yet uploaded
 * included. `daten/<table>.json` holds the rows of each table, `maengel.csv` the defects, and `fotos/`, `dokumente/`,
 * `protokolle/` the files of the project directory.
 */
object ProjectExport {
    private val FOLDERS = mapOf("photos" to "fotos", "documents" to "dokumente", "protocols" to "protokolle")

    fun write(out: File, tables: Map<String, List<JsonObject>>, projectDir: File) {
        ZipOutputStream(out.outputStream().buffered()).use { zip ->
            fun entry(name: String, bytes: ByteArray) {
                zip.putNextEntry(ZipEntry(name))
                zip.write(bytes)
                zip.closeEntry()
            }
            tables.forEach { (table, rows) -> entry("daten/$table.json", JsonArray(rows).toString().toByteArray()) }
            tables["defects"]?.let { entry("maengel.csv", csv(it).toByteArray()) }
            projectDir.listFiles { f -> f.isDirectory }.orEmpty().sortedBy { it.name }.forEach { dir ->
                val folder = FOLDERS[dir.name] ?: dir.name
                dir.walkTopDown().filter { it.isFile }.sortedBy { it.path }.forEach { file ->
                    zip.putNextEntry(ZipEntry("$folder/${file.relativeTo(dir).invariantSeparatorsPath}"))
                    file.inputStream().use { it.copyTo(zip) }
                    zip.closeEntry()
                }
            }
        }
    }

    /** All keys of [rows] as columns (sorted, `id` first); text values as they are, anything else as JSON. */
    fun csv(rows: List<JsonObject>): String {
        val keys = rows.flatMap { it.keys }.toSortedSet().sortedBy { if (it == "id") "" else it }
        fun cell(value: Any?): String {
            val text = when (value) {
                null -> ""
                is JsonPrimitive -> if (value.isString) value.content else value.toString().let { if (it == "null") "" else it }
                else -> value.toString()
            }
            return if (text.any { it == ';' || it == '"' || it == '\n' || it == '\r' }) "\"${text.replace("\"", "\"\"")}\"" else text
        }
        // Semicolons: German spreadsheet apps read them as the column separator.
        return (listOf(keys.joinToString(";")) + rows.map { row -> keys.joinToString(";") { cell(row[it]) } })
            .joinToString("\r\n", postfix = "\r\n")
    }
}
