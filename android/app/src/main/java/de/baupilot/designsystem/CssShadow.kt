package de.baupilot.designsystem

import android.graphics.Bitmap
import android.os.Build
import androidx.compose.ui.Modifier
import androidx.compose.ui.composed
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.drawWithCache
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.asAndroidPath
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntRect
import androidx.compose.ui.unit.LayoutDirection
import kotlin.math.ceil
import kotlin.math.max

/**
 * CSS `box-shadow: 0 <offsetY> <blur> <color>` behind the content, drawn with
 * `android.graphics.Paint.setShadowLayer`.
 *
 * CSS blur B is a Gaussian with σ = B / 2; Skia's blur radius is `(σ − 0.5) / 0.57735` for
 * σ > 0.5 (otherwise σ itself is passed through unchanged). The mapping is measured against the
 * prototype references by `scripts/test/android-shadow.test.mjs` (FAB halo 0 differing pixels in a
 * 24 px ring, DocumentPreview alpha profile within 0.005).
 *
 * The [color] token is resolved through [composed], i.e. inside a composable scope, so
 * [ColorToken.color] reads the current light/dark theme.
 *
 * Hardware layers draw no shadow layer on shapes before API 28. Below 28 ([sdkInt], by default the
 * device's) the identical paint is drawn once into an offscreen software bitmap, which is then
 * drawn like any bitmap; the bitmap is rebuilt when the size, density, layout direction, shape or
 * resolved colour changes. From API 28 the shadow layer is drawn directly, as before.
 */
fun Modifier.cssShadow(
    offsetY: Dp,
    blur: Dp,
    color: ColorToken,
    shape: Shape,
    sdkInt: Int = Build.VERSION.SDK_INT,
): Modifier = composed {
    val resolved = color.color().toArgb()
    val density = LocalDensity.current
    if (cssShadowNeedsBitmap(sdkInt)) {
        drawWithCache {
            val blurPx = blur.toPx()
            val offsetPx = offsetY.toPx()
            val bounds = cssShadowBitmapBounds(size.width, size.height, blurPx, offsetPx)
            val bitmap = bounds?.let {
                Bitmap.createBitmap(it.width, it.height, Bitmap.Config.ARGB_8888).also { target ->
                    val canvas = android.graphics.Canvas(target)
                    canvas.translate(-it.left.toFloat(), -it.top.toFloat())
                    canvas.drawPath(
                        shadowPath(shape, size, layoutDirection, density),
                        shadowPaint(cssShadowRadiusPx(blurPx), offsetPx, resolved),
                    )
                }
            }
            onDrawBehind {
                if (bitmap != null && bounds != null) {
                    drawIntoCanvas { it.nativeCanvas.drawBitmap(bitmap, bounds.left.toFloat(), bounds.top.toFloat(), null) }
                }
            }
        }
    } else {
        drawBehind {
            val radius = cssShadowRadiusPx(blur.toPx())
            val path = shadowPath(shape, size, layoutDirection, density)
            drawIntoCanvas { canvas ->
                canvas.nativeCanvas.drawPath(path, shadowPaint(radius, offsetY.toPx(), resolved))
            }
        }
    }
}

/** `Paint.setShadowLayer` is not hardware-accelerated before API 28 (P). */
internal fun cssShadowNeedsBitmap(sdkInt: Int): Boolean = sdkInt < Build.VERSION_CODES.P

/** Skia blur radius of a CSS blur of [blurPx]: σ = blur / 2, then `(σ − 0.5) / 0.57735` for σ > 0.5. */
internal fun cssShadowRadiusPx(blurPx: Float): Float {
    val sigma = blurPx / 2f
    return if (sigma > 0.5f) (sigma - 0.5f) / 0.57735f else sigma
}

/**
 * Bounds of the fallback bitmap relative to the shape's top-left corner: the box padded by `ceil(3σ) + 1` on every
 * side, grown further by the vertical offset on the side it moves the shadow to. `null` for an empty box, where
 * nothing is drawn (`Bitmap.createBitmap` rejects a zero size).
 */
internal fun cssShadowBitmapBounds(widthPx: Float, heightPx: Float, blurPx: Float, offsetYPx: Float): IntRect? {
    if (widthPx <= 0f || heightPx <= 0f) return null
    val sigma = blurPx / 2f
    val pad = ceil(3f * sigma).toInt() + 1
    val up = max(0, ceil(-offsetYPx).toInt())
    val down = max(0, ceil(offsetYPx).toInt())
    return IntRect(
        left = -pad,
        top = -pad - up,
        right = ceil(widthPx).toInt() + pad,
        bottom = ceil(heightPx).toInt() + pad + down,
    )
}

private fun shadowPaint(radius: Float, offsetYPx: Float, color: Int) =
    android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
        this.color = android.graphics.Color.TRANSPARENT
        setShadowLayer(radius, 0f, offsetYPx, color)
    }

private fun shadowPath(
    shape: Shape,
    size: androidx.compose.ui.geometry.Size,
    layoutDirection: LayoutDirection,
    density: Density,
): android.graphics.Path {
    val path = when (val outline = shape.createOutline(size, layoutDirection, density)) {
        is Outline.Rectangle -> Path().apply { addRect(outline.rect) }
        is Outline.Rounded -> Path().apply { addRoundRect(outline.roundRect) }
        is Outline.Generic -> outline.path
    }
    return path.asAndroidPath()
}
