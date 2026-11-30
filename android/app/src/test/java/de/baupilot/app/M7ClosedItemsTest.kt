package de.baupilot.app

import androidx.activity.ComponentActivity
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.AndroidComposeTestRule
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.sp
import androidx.test.ext.junit.rules.ActivityScenarioRule
import de.baupilot.designsystem.components.PAGE_TEXT_TAG
import de.baupilot.screens.latertrades.EsBelegreifeScreen
import de.baupilot.snapshot.ScreenCatalog
import de.baupilot.snapshot.TestAppData
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * Pins the closed items of `docs/m7-android-offene-punkte.md` that no other non-snapshot test holds: the EsBelegreife
 * title size (Step 9b), the Dokumente allowlist tag and the DokViewer page at font scale 1. The FlBad tile columns are
 * pinned by `ComponentMetricsLaterTradesTest.tileGridColumnsSitOnWholeDpEdgesAndTheGridIs156Tall`.
 */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(qualifiers = "w411dp-h3000dp")
class M7ClosedItemsTest {
    @get:Rule
    val rule: AndroidComposeTestRule<ActivityScenarioRule<ComponentActivity>, ComponentActivity> =
        createAndroidComposeRule<ComponentActivity>()

    private fun SemanticsNode.layoutResult(): TextLayoutResult? {
        val action = config.getOrNull(SemanticsActions.GetTextLayoutResult)?.action ?: return null
        val results = mutableListOf<TextLayoutResult>()
        return if (action(results)) results.firstOrNull() else null
    }

    private fun SemanticsNode.tag(): String? = config.getOrNull(SemanticsProperties.TestTag)

    private fun SemanticsNode.text(): String = config.getOrNull(SemanticsProperties.Text)?.joinToString(" ") { it.text } ?: ""

    private fun SemanticsNode.descendants(): List<SemanticsNode> = children.flatMap { listOf(it) + it.descendants() }

    /** Step 9b: the EsBelegreife title is 20 sp (`TitleStyle.Detail`, AndEsBelegreife.dc.html:22), not the default 22 sp. */
    @Test
    fun esBelegreifeTitleIs20sp() {
        val model = TestAppData.load().readinessChecks.values.single()
        rule.setContent { EsBelegreifeScreen(model = model, onBack = {}, modifier = Modifier) }
        rule.waitForIdle()

        val title = rule.onAllNodes(hasText(model.screenTitle), useUnmergedTree = true).fetchSemanticsNodes()
            .mapNotNull { it.layoutResult() }
            .single()
        assertEquals(20.sp, title.layoutInput.style.fontSize)
    }

    /** Dokumente allowlist entry: every document row title carries `documents.row.title` (the tag the allowlist matches). */
    @Test
    fun documentsRowTitlesCarryTheLargeFontAllowlistTag() {
        val data = TestAppData.load()
        rule.setContent { BaupilotAppContent(ScreenCatalog.state("Dokumente"), onStateChange = {}, data = data) }
        rule.waitForIdle()

        val titles = data.documents.rows.associate { it.id to it.title }
        val rowMatcher = SemanticsMatcher("document row") {
            val tag = it.config.getOrNull(SemanticsProperties.TestTag)
            tag != null && tag.startsWith("documents.row.") && tag != "documents.row.title"
        }
        val rows = rule.onAllNodes(rowMatcher, useUnmergedTree = true).fetchSemanticsNodes()
        assertTrue("the Dokumente screen shows document rows", rows.isNotEmpty())
        for (row in rows) {
            val id = row.tag()!!.removePrefix("documents.row.")
            val tagged = row.descendants().filter { it.tag() == "documents.row.title" }
            assertEquals("row $id has exactly one title node", 1, tagged.size)
            assertEquals("row $id title text", titles.getValue(id), tagged.single().text())
        }
        assertEquals(rows.size, rule.onAllNodesWithTag("documents.row.title", useUnmergedTree = true).fetchSemanticsNodes().size)
    }

    /** DokViewer gap: the paper preview is laid out at font scale 1 even when the system scale is 1.3 (`DocumentPreview`). */
    @Test
    @Config(fontScale = 1.3f)
    fun documentPreviewIsLaidOutAtFontScale1AtAnySystemScale() {
        val data = TestAppData.load()
        var systemFontScale = 0f
        rule.setContent {
            systemFontScale = LocalDensity.current.fontScale
            BaupilotAppContent(ScreenCatalog.state("DokViewer"), onStateChange = {}, data = data)
        }
        rule.waitForIdle()
        assertEquals("the system font scale must be 1.3", 1.3f, systemFontScale, 0.001f)

        val pageTexts = rule.onAllNodesWithTag(PAGE_TEXT_TAG, useUnmergedTree = true).fetchSemanticsNodes()
        assertTrue("the preview page has texts", pageTexts.isNotEmpty())
        for (node in pageTexts) {
            val result = node.layoutResult() ?: error("page text \"${node.text()}\" has no layout result")
            assertEquals("page text \"${node.text()}\"", 1f, result.layoutInput.density.fontScale, 0f)
        }
    }
}
