package de.baupilot.designsystem.components

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.produceState
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.exifinterface.media.ExifInterface
import java.io.File
import java.io.IOException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** docs/eigene-pruefpunkte.md: a stored photo as a small bitmap for its tile; null while loading or when it cannot be read. */
@Composable
fun rememberPhotoThumbnail(file: File?, maxEdgePx: Int = THUMB_EDGE): ImageBitmap? {
    val bitmap by produceState<ImageBitmap?>(null, file) {
        value = file?.let { withContext(Dispatchers.IO) { PhotoDecoder.decode(it, maxEdgePx)?.asImageBitmap() } }
    }
    return bitmap
}

private const val THUMB_EDGE = 360

/** Downsampled decoding that honours the EXIF orientation (the camera stores portrait shots rotated). */
object PhotoDecoder {
    fun decode(file: File, maxEdgePx: Int): Bitmap? {
        if (!file.isFile) return null
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.path, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
        var sample = 1
        while (maxOf(bounds.outWidth, bounds.outHeight) / (sample * 2) >= maxEdgePx) sample *= 2
        val bitmap = BitmapFactory.decodeFile(file.path, BitmapFactory.Options().apply { inSampleSize = sample }) ?: return null
        val degrees = try {
            ExifInterface(file).rotationDegrees
        } catch (e: IOException) {
            0
        }
        if (degrees == 0) return bitmap
        val matrix = Matrix().apply { postRotate(degrees.toFloat()) }
        return Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
    }
}
