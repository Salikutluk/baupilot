package de.baupilot.snapshot

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import de.baupilot.designsystem.Tokens
import de.baupilot.designsystem.cssShadow
import java.awt.image.BufferedImage
import java.io.File
import javax.imageio.ImageIO
import kotlin.math.abs
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test

/**
 * M1 §4 (D12, R10): the API 26–27 fallback of `cssShadow` (an offscreen software bitmap) must draw the same pixels as
 * `Paint.setShadowLayer` does on API ≥ 28. Paparazzi always reports SDK 36, so the fallback is selected with the
 * `sdkInt` parameter; layoutlib's canvas is a software canvas in both cases. Frames go to
 * `build/snapshots/android-shadow/{fallback,layer,none}.png`; nothing is compared with a golden.
 */
class CssShadowFallbackRenderTest {
    private val directory = File(requireNotNull(System.getProperty("baupilot.repoRoot")), "build/snapshots/android-shadow")
    private val handler = ArtifactSnapshotHandler(File(directory, "frame.png"))

    @get:Rule
    val paparazzi = baupilotPaparazzi(handler, SnapshotMode.LIGHT)

    private fun render(name: String, shadow: ((Modifier) -> Modifier)?): BufferedImage {
        paparazzi.snapshot {
            // The extended FAB of the gallery: 137 x 56 dp (411 x 168 px at 3x), radius 16, shadow 0 3 8.
            val shape = RoundedCornerShape(16.dp)
            // The theme's window background is dark grey, where an 18 % black shadow is hardly visible.
            Box(Modifier.fillMaxSize().background(Tokens.bg.color()).padding(40.dp)) {
                Box(
                    (shadow?.invoke(Modifier) ?: Modifier)
                        .size(137.dp, 56.dp)
                        .background(Tokens.docPaper.color(), shape),
                )
            }
        }
        val frame = requireNotNull(handler.written) { "$name: no frame written" }
        ImageIO.write(frame, "png", File(directory, "$name.png").apply { parentFile?.mkdirs() })
        return frame
    }

    private fun shadow(sdkInt: Int?): (Modifier) -> Modifier = { base ->
        val shape = RoundedCornerShape(16.dp)
        if (sdkInt == null) base.cssShadow(3.dp, 8.dp, Tokens.fabShadow, shape)
        else base.cssShadow(3.dp, 8.dp, Tokens.fabShadow, shape, sdkInt = sdkInt)
    }

    private fun maxChannelDifference(a: BufferedImage, b: BufferedImage): Int {
        var worst = 0
        for (y in 0 until a.height) {
            for (x in 0 until a.width) {
                val p = a.getRGB(x, y)
                val q = b.getRGB(x, y)
                for (shift in intArrayOf(0, 8, 16, 24)) {
                    worst = maxOf(worst, abs(((p shr shift) and 0xFF) - ((q shr shift) and 0xFF)))
                }
            }
        }
        return worst
    }

    @Test
    fun fallbackMatchesShadowLayer() {
        val fallback = render("fallback", shadow(26))
        val layer = render("layer", shadow(null))
        val none = render("none", null)
        assertNotNull(fallback)
        assertEquals("width", layer.width, fallback.width)
        assertEquals("height", layer.height, fallback.height)
        val difference = maxChannelDifference(fallback, layer)
        println("cssShadow fallback vs setShadowLayer: max per-channel difference $difference")
        assertTrue("fallback differs from the shadow layer by $difference per channel", difference <= 1)
        // The fallback really draws: it is not the unshadowed frame.
        assertTrue("the fallback frame equals the unshadowed one", maxChannelDifference(fallback, none) > 8)
    }
}
