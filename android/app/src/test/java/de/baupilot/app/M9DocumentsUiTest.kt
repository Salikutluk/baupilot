package de.baupilot.app

import android.content.Intent
import android.os.Looper
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import de.baupilot.BaupilotApplication
import de.baupilot.MainActivity
import de.baupilot.capture.CaptureResult
import de.baupilot.capture.ImportRequest
import de.baupilot.capture.ImportSource
import de.baupilot.data.local.Converters
import de.baupilot.sync.SyncRecord
import de.baupilot.sync.SyncTable
import java.io.ByteArrayInputStream
import java.io.InputStream
import kotlinx.coroutines.runBlocking
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowAlertDialog
import org.robolectric.shadows.ShadowToast

/** A one-page PDF 1.4 (no fonts), enough for `%PDF-` and the renderer. */
internal val TINY_PDF: ByteArray = (
    "%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj\n" +
        "3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 200]>>endobj\ntrailer<</Root 1 0 R>>\n%%EOF\n"
    ).toByteArray(Charsets.US_ASCII)

/** M9 W9–W11 through [MainActivity], the real [RootActions] and the local store. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class M9DocumentsUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private val services get() = (RuntimeEnvironment.getApplication() as BaupilotApplication).services

    private fun exists(tag: String): Boolean = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()

    private fun await(condition: () -> Boolean) = rule.waitUntil(5_000) {
        shadowOf(Looper.getMainLooper()).idle()
        condition()
    }

    private fun tap(tag: String) {
        await { exists(tag) }
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    private fun logIn() = tap("login.submit").also { await { exists("screen.home") } }

    private fun field(table: SyncTable, id: String, key: String): String? = runBlocking {
        services.database.records().get(table.id, id)?.let { (Converters.stringToFields(it.fields)[key] as? JsonPrimitive)?.contentOrNull }
    }

    private fun importPdf(): String {
        runBlocking { services.repository.ensureSeeded() }
        val source = object : ImportSource {
            override val displayName = "Bauzeitenplan.pdf"
            override fun open(): InputStream = ByteArrayInputStream(TINY_PDF)
        }
        val result = runBlocking { services.repository.importDocument(source, ImportRequest(null, "plan")) }
        return (result as CaptureResult.Ok).id
    }

    private fun openViewer(documentId: String) {
        logIn()
        tap("tab.documents")
        await { exists("documents.row.$documentId") }
        rule.onNodeWithTag("documents.row.$documentId").performScrollTo().performClick()
    }

    @Test
    fun w9AnImportedPdfOpensInTheViewerAndShares() {
        val id = importPdf()
        openViewer(id)
        await { exists("screen.pdf.document.$id") }
        await { exists("pdf.page.0") || exists("pdf.failed") }
        tap("pdf.share")
        var chooser: Intent? = null
        await {
            chooser = shadowOf(rule.activity).nextStartedActivity
            chooser != null
        }
        assertEquals(Intent.ACTION_CHOOSER, chooser!!.action)
        val send = chooser!!.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)!!
        assertEquals(Intent.ACTION_SEND to "application/pdf", send.action to send.type)
        assertNotNull(send.getParcelableExtra(Intent.EXTRA_STREAM))
    }

    @Test
    fun w9AFixtureDocumentWithoutFileOnlyHints() {
        openViewer("doc-offer-wagner")
        tap("ph.DokViewer.share")
        await { ShadowToast.getTextOfLatestToast() == RootToasts.NO_FILE }
    }

    @Test
    fun w10ErdWithoutASignedProtocolHints() {
        logIn()
        tap("tab.inspections")
        tap("inspections.trade.earthworks")
        tap("ph.Erd.pdf")
        await { ShadowToast.getTextOfLatestToast() == RootToasts.NO_PROTOCOL }
        assertTrue(exists("screen.inspection.earthworks"))
    }

    @Test
    fun w10ZimmererOpensTheSignedProtocol() {
        runBlocking {
            services.repository.ensureSeeded()
            val projectId = services.repository.project().id
            val file = services.files.protocolFile(projectId, "pr_1")
            file.parentFile?.mkdirs()
            file.writeBytes(TINY_PDF)
            val fields = JsonObject(
                mapOf(
                    "inspectionId" to JsonPrimitive("carpentry"),
                    "fileId" to JsonPrimitive("pr_1"),
                    "createdAt" to JsonPrimitive("2026-11-27T10:00:00Z"),
                ),
            )
            services.database.records().upsert(Converters.toEntity(SyncRecord(SyncTable.Protocols, "pr_1", projectId, 0, fields, emptyMap(), false)))
        }
        logIn()
        tap("tab.inspections")
        tap("inspections.trade.carpentry")
        tap("ph.Zimmerer.pdf")
        await { exists("screen.pdf.protocol.carpentry") }
    }

    @Test
    fun w11ChangeSetsTheKindThroughSystemChoices() {
        openViewer("doc-offer-wagner")
        tap("ph.DokViewer.change")
        shadowOf(ShadowAlertDialog.getLatestAlertDialog()).clickOnItem(1)
        shadowOf(Looper.getMainLooper()).idle()
        shadowOf(ShadowAlertDialog.getLatestAlertDialog()).clickOnItem(1)
        await { field(SyncTable.Documents, "doc-offer-wagner", "kind") == "contract" }
    }

    @Test
    fun w11ChangeSetsTheTrade() {
        openViewer("doc-offer-wagner")
        tap("ph.DokViewer.change")
        shadowOf(ShadowAlertDialog.getLatestAlertDialog()).clickOnItem(0)
        shadowOf(Looper.getMainLooper()).idle()
        val trades = runBlocking { services.repository.trades() }
        shadowOf(ShadowAlertDialog.getLatestAlertDialog()).clickOnItem(0)
        await { field(SyncTable.Documents, "doc-offer-wagner", "tradeId") == trades.first().id }
    }
}
