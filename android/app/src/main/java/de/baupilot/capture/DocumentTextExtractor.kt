package de.baupilot.capture

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import android.util.Log
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.Text
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import de.baupilot.data.OfferTextReader
import java.io.File
import java.io.IOException
import kotlin.coroutines.resume
import kotlinx.coroutines.suspendCancellableCoroutine

/**
 * The text of an imported PDF, on the device (docs/angebot-auslesen.md). Android has no API for a PDF's text layer
 * before API 35, so every page is rendered and read by ML Kit's bundled Latin text recognition, which also covers
 * scanned offers. Only the first page and the last three are read: the firm stands at the top, the total near the
 * end. Pages are separated by [OfferTextReader.PAGE_BREAK].
 * Rows are rebuilt from the lines' positions, so a label and its amount in two columns end up on one line.
 */
class DocumentTextExtractor(private val context: Context) {
    suspend fun text(source: ImportSource): String {
        val temp = File.createTempFile("offer", ".pdf", context.cacheDir)
        return try {
            source.open().use { input -> temp.outputStream().use { input.copyTo(it) } }
            ParcelFileDescriptor.open(temp, ParcelFileDescriptor.MODE_READ_ONLY).use { descriptor ->
                PdfRenderer(descriptor).use { renderer -> read(renderer) }
            }
        } catch (e: IOException) {
            Log.w(TAG, "Cannot read the PDF", e)
            ""
        } catch (e: SecurityException) {
            Log.w(TAG, "PDF is protected", e)
            ""
        } finally {
            temp.delete()
        }
    }

    private suspend fun read(renderer: PdfRenderer): String {
        val count = renderer.pageCount
        // The letterhead is on the first page, the totals on one of the last three (docs/angebot-auslesen.md).
        val indexes = (listOf(0) + (count - 3 until count)).filter { it in 0 until count }.distinct()
        val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        return try {
            indexes.map { index ->
                val bitmap = renderer.openPage(index).use { page ->
                    val scale = RENDER_SIZE / maxOf(page.width, page.height, 1).toFloat()
                    Bitmap.createBitmap((page.width * scale).toInt(), (page.height * scale).toInt(), Bitmap.Config.ARGB_8888)
                        .also {
                            it.eraseColor(Color.WHITE)
                            page.render(it, null, android.graphics.Matrix().apply { setScale(scale, scale) },
                                PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                        }
                }
                try {
                    rowsOf(recognise(recognizer, bitmap))
                } finally {
                    bitmap.recycle()
                }
            }.joinToString(OfferTextReader.PAGE_BREAK.toString())
        } finally {
            recognizer.close()
        }
    }

    private suspend fun recognise(recognizer: com.google.mlkit.vision.text.TextRecognizer, bitmap: Bitmap): Text? =
        suspendCancellableCoroutine { continuation ->
            recognizer.process(InputImage.fromBitmap(bitmap, 0))
                .addOnSuccessListener { continuation.resume(it) }
                .addOnFailureListener {
                    Log.w(TAG, "Text recognition failed", it)
                    continuation.resume(null)
                }
        }

    private fun rowsOf(text: Text?): String = TextRows.join(
        text?.textBlocks.orEmpty().flatMap { it.lines }.mapNotNull { line ->
            line.boundingBox?.let { TextRows.Line(line.text, it.top.toDouble(), it.bottom.toDouble(), it.left.toDouble()) }
        },
    )

    private companion object {
        const val TAG = "DocumentText"
        const val RENDER_SIZE = 2000f
    }
}

/** Recognised lines joined into printed rows; pure, so the JVM tests cover it. */
object TextRows {
    data class Line(val text: String, val top: Double, val bottom: Double, val left: Double)

    /** Lines whose vertical centres lie within half a line height of a row's first line join that row, left to right. */
    fun join(lines: List<Line>): String {
        val rows = mutableListOf<MutableList<Line>>()
        for (line in lines.sortedBy { it.top + it.bottom }) {
            val first = rows.lastOrNull()?.first()
            val centre = (line.top + line.bottom) / 2
            if (first != null &&
                kotlin.math.abs(centre - (first.top + first.bottom) / 2) <= maxOf(first.bottom - first.top, line.bottom - line.top) / 2
            ) {
                rows.last() += line
            } else {
                rows += mutableListOf(line)
            }
        }
        return rows.joinToString("\n") { row -> row.sortedBy { it.left }.joinToString("  ") { it.text } }
    }
}
