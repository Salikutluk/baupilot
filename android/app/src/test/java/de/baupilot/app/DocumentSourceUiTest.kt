package de.baupilot.app

import androidx.activity.ComponentActivity
import androidx.compose.runtime.mutableStateOf
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.click
import de.baupilot.R
import de.baupilot.data.ExpenseRecord
import de.baupilot.snapshot.TestAppData
import de.baupilot.text
import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/** Live actions that record what screen 74 and the receipt row ask for; everything else is [AppActions.None]. */
private class SourceActions(override val canScan: Boolean = true) : AppActions by AppActions.None {
    override val live: Boolean get() = true
    val imports = mutableListOf<Triple<DocumentSource, String?, String?>>()
    val drafts = mutableListOf<DocumentSource>()
    val discarded = mutableListOf<File>()
    val saves = mutableListOf<Pair<File?, Boolean>>()
    var deliver: File? = null

    override fun importFrom(source: DocumentSource, tradeId: String?, kind: String?, title: String?, onStored: (String) -> Unit) {
        imports += Triple(source, tradeId, kind)
    }

    private val draft = androidx.compose.runtime.mutableStateOf<File?>(null)
    override val receiptDraft: File? get() = draft.value

    override fun draftReceipt(source: DocumentSource) {
        drafts += source
        deliver?.let { draft.value = it }
    }

    override fun discardReceipt() {
        draft.value?.let { discarded += it }
        draft.value = null
    }

    override fun saveExpense(
        id: String?, title: String, vendor: String, amount: String, date: String, tradeId: String?,
        receipt: File?, unlinkReceipt: Boolean, onDone: () -> Unit,
    ) {
        saves += receipt to unlinkReceipt
    }
}

/** docs/ux-review-2-scannen.md SC-1 and SC-4: screen 74 from its entries and the receipt row on „Ausgabe“. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h1600dp")
class DocumentSourceUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    private val data by lazy { TestAppData.load() }

    private fun start(actions: AppActions, state: AppNavigationState, shown: AppData = data) {
        val current = mutableStateOf(state)
        rule.setContent {
            BaupilotAppContent(current.value, onStateChange = { current.value = it }, data = shown, actions = actions)
        }
        rule.waitForIdle()
    }

    private fun exists(tag: String) = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()
    private fun shows(text: String) = rule.onAllNodes(hasText(text)).fetchSemanticsNodes().isNotEmpty()
    private fun tap(tag: String) {
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    private val documents = AppNavigationState().logIn().select(AppTab.Documents)

    private fun importsFrom(row: String, source: DocumentSource) {
        val actions = SourceActions()
        start(actions, documents)
        tap("ph.Dokumente.add")
        assertTrue(exists("documentSource"))
        assertTrue(shows(text(R.string.document_source_title)))
        listOf("scan", "photo", "file").forEach { assertTrue(it, exists("documentSource.$it")) }
        tap("documentSource.$row")
        assertEquals(listOf(Triple(source, null, "plan")), actions.imports)
        assertFalse(exists("documentSource"))
    }

    @Test
    fun scanRowScans() = importsFrom("scan", DocumentSource.Scan)

    @Test
    fun galleryRowPicksAPhoto() = importsFrom("photo", DocumentSource.Photo)

    @Test
    fun fileRowPicksAFile() = importsFrom("file", DocumentSource.File)

    @Test
    fun gewerkAddOfferKeepsTradeAndKind() {
        val actions = SourceActions()
        start(actions, AppNavigationState().logIn().open(AppRoute.Trade("screed")))
        tap("ph.Gewerk.add")
        tap("documentSource.file")
        assertEquals(listOf(Triple(DocumentSource.File, data.trades.getValue("screed").tradeId, "offer")), actions.imports)
    }

    @Test
    fun homeFabOpensTheSheet() {
        val actions = SourceActions()
        start(actions, AppNavigationState().logIn())
        tap("ph.Home.dokument")
        assertTrue(exists("documentSource"))
        tap("documentSource.photo")
        assertEquals(listOf(Triple(DocumentSource.Photo, null, "plan")), actions.imports)
    }

    @Test
    fun withoutAScannerTheSheetHasTwoRows() {
        start(SourceActions(canScan = false), documents)
        tap("ph.Dokumente.add")
        assertFalse(exists("documentSource.scan"))
        assertTrue(exists("documentSource.photo"))
        assertTrue(exists("documentSource.file"))
    }

    @Test
    fun aTapOnTheScrimClosesTheSheetWithoutImporting() {
        val actions = SourceActions()
        start(actions, documents)
        tap("ph.Dokumente.add")
        rule.onNodeWithTag("documentSource").performTouchInput { click(center.copy(y = 40f)) }
        rule.waitForIdle()
        assertFalse(exists("documentSource"))
        assertTrue(actions.imports.isEmpty())
    }

    @Test
    fun withoutActionsNothingOpens() {
        start(AppActions.None, documents)
        tap("ph.Dokumente.add")
        assertFalse(exists("documentSource"))
    }

    @Test
    fun aDraftedReceiptIsShownAndDiscardedByRemove() {
        val file = File.createTempFile("beleg", ".pdf")
        val actions = SourceActions().apply { deliver = file }
        start(actions, AppNavigationState().logIn().select(AppTab.Costs).open(AppRoute.Expense()))
        tap("expense.receipt.add")
        assertTrue(shows(text(R.string.document_source_receipt_title)))
        tap("documentSource.photo")
        assertEquals(listOf(DocumentSource.Photo), actions.drafts)
        assertFalse(exists("documentSource"))
        assertFalse(exists("expense.receipt.add"))
        // Before „Sichern“ the draft has no viewer; the title follows „Was wurde gekauft?“ (empty here).
        assertTrue(rule.onAllNodes(hasContentDescription(text(R.string.costs_receipt_open, "Beleg"))).fetchSemanticsNodes().isNotEmpty())
        tap("expense.receipt.remove")
        assertEquals(listOf(file), actions.discarded)
        assertTrue(exists("expense.receipt.add"))
    }

    @Test
    fun removingASavedReceiptOnlyUnlinksOnSave() {
        val costs = data.costs!!
        val expense = ExpenseRecord("exp-1", "Fliesenkleber und Silikon", "Bauhaus", 8640, "2026-12-12", null, documentId = "doc-beleg")
        val shown = data.copy(
            costs = costs.copy(expenses = costs.expenses + expense),
            receipts = mapOf("doc-beleg" to Receipt("Beleg · Fliesenkleber und Silikon", "PDF · 12.12.2026", null, null)),
        )
        val actions = SourceActions()
        start(actions, AppNavigationState().logIn().select(AppTab.Costs).open(AppRoute.Expense("exp-1")), shown)
        assertTrue(rule.onAllNodes(hasContentDescription(text(R.string.costs_receipt_open, "Beleg · Fliesenkleber und Silikon"))).fetchSemanticsNodes().isNotEmpty())
        tap("expense.receipt.remove")
        assertTrue(exists("expense.receipt.add"))
        assertTrue(actions.discarded.isEmpty())
        tap("costs.expense.save")
        assertEquals(listOf(null to true), actions.saves)
    }
}
