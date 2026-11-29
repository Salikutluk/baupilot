package de.baupilot.designsystem

import androidx.compose.ui.unit.IntRect
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The pure parts of [cssShadow]: when the bitmap fallback is used, the blur mapping and the bitmap bounds. */
class CssShadowTest {
    /** `Paint.setShadowLayer` is not hardware-accelerated before API 28 (P). */
    @Test
    fun needsBitmapBelow28() {
        assertTrue(cssShadowNeedsBitmap(26))
        assertTrue(cssShadowNeedsBitmap(27))
        assertFalse(cssShadowNeedsBitmap(28))
        assertFalse(cssShadowNeedsBitmap(36))
    }

    /** M1 §4: CSS blur B is a Gaussian with σ = B / 2; Skia's radius is (σ − 0.5) / 0.57735 for σ > 0.5. */
    @Test
    fun radiusMatchesM1Derivation() {
        // 8 dp at 3x = 24 px: σ 12 → 11.5 / 0.57735.
        assertEquals(19.918f, cssShadowRadiusPx(24f), 0.001f)
        // σ ≤ 0.5 is passed through unchanged.
        assertEquals(0.5f, cssShadowRadiusPx(1f), 0f)
        assertEquals(0.4f, cssShadowRadiusPx(0.8f), 0f)
    }

    /** FAB 137 x 56 dp at 3x = 411 x 168 px, blur 24 px, offset 9 px: pad = ceil(3 * 12) + 1 = 37. */
    @Test
    fun bitmapBoundsPadAndOffset() {
        assertEquals(IntRect(-37, -37, 411 + 37, 168 + 37 + 9), cssShadowBitmapBounds(411f, 168f, 24f, 9f))
        // A negative offset grows the top, a fractional size rounds up.
        assertEquals(IntRect(-37, -37 - 5, 412 + 37, 169 + 37), cssShadowBitmapBounds(411.2f, 168.5f, 24f, -4.5f))
    }

    @Test
    fun bitmapBoundsNullForEmptySize() {
        assertNull(cssShadowBitmapBounds(0f, 168f, 24f, 9f))
        assertNull(cssShadowBitmapBounds(411f, 0f, 24f, 9f))
    }
}
