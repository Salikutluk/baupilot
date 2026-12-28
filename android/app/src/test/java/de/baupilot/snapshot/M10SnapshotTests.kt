package de.baupilot.snapshot

import app.cash.paparazzi.Paparazzi
import de.baupilot.app.BaupilotAppContent
import java.io.File
import javax.imageio.ImageIO
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.junit.runners.Parameterized

/**
 * M10 screens (CLAUDE.md, M10-D5): each frame is compared with its app golden under `android/app/src/test/goldens`
 * (same tolerance as every snapshot); [M10DesignCheckTest] keeps every golden within 1.5 % of the approved design PNG.
 */
private fun Paparazzi.snapshotScreen(name: String) {
    val data = ScreenCatalog.data(name, TestAppData.load())
    val state = ScreenCatalog.state(name)
    snapshot(name = name) { BaupilotAppContent(state = state, onStateChange = {}, data = data) }
}

@RunWith(Parameterized::class)
class M10LightSnapshotTest(private val name: String) {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun screen() = paparazzi.snapshotScreen(name)

    companion object {
        @JvmStatic
        @Parameterized.Parameters(name = "{0}")
        fun screens(): List<Array<Any>> = ScreenCatalog.m10.map { (name, _) -> arrayOf<Any>(name) }
    }
}

@RunWith(Parameterized::class)
class M10DarkSnapshotTest(private val name: String) {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun screen() = paparazzi.snapshotScreen(name)

    companion object {
        @JvmStatic
        @Parameterized.Parameters(name = "{0}")
        fun screens(): List<Array<Any>> = ScreenCatalog.m10.map { (name, _) -> arrayOf<Any>(name) }
    }
}

/** The documented check of M10-D5: a golden differs from the approved design PNG by at most 1.5 % (mean channel delta). */
class M10DesignCheckTest {
    private val root = File(requireNotNull(System.getProperty("baupilot.repoRoot")))

    @Test
    fun everyGoldenIsWithinOnePointFivePercentOfItsDesign() {
        for (name in ScreenCatalog.m10.map { it.first } + ScreenCatalog.goldenLegacy + ScreenCatalog.changed) {
            for (mode in SnapshotMode.entries) {
                val golden = ImageIO.read(File(root, "android/app/src/test/goldens/${name}_${mode.fileSuffix}.png"))
                val design = ImageIO.read(File(root, "design/reference/android/${name}_${mode.fileSuffix}.png"))
                val percent = meanDeltaPercent(golden, design)
                assertTrue("$name ${mode.fileSuffix}: $percent % > $DESIGN_TOLERANCE %", percent <= DESIGN_TOLERANCE)
            }
        }
    }

    companion object {
        const val DESIGN_TOLERANCE = 1.5

        fun meanDeltaPercent(a: java.awt.image.BufferedImage, b: java.awt.image.BufferedImage): Double {
            require(a.width == b.width && a.height == b.height) { "size ${a.width}x${a.height} vs ${b.width}x${b.height}" }
            var sum = 0L
            for (y in 0 until a.height) for (x in 0 until a.width) {
                val p = a.getRGB(x, y)
                val q = b.getRGB(x, y)
                sum += Math.abs((p shr 16 and 255) - (q shr 16 and 255)) +
                    Math.abs((p shr 8 and 255) - (q shr 8 and 255)) + Math.abs((p and 255) - (q and 255))
            }
            return 100.0 * sum / (a.width.toLong() * a.height * 3 * 255)
        }
    }
}
