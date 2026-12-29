package de.baupilot.app

import android.net.Uri
import android.os.Looper
import de.baupilot.BaupilotApplication
import de.baupilot.TestHandwerkerApplication
import de.baupilot.capture.ImportSource
import java.awt.image.BufferedImage
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.InputStream
import javax.imageio.ImageIO
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/** Test double of the launchers: counts them, hands out [picked] as the picked file and [image] as the gallery photo. */
internal class SourceEnv : RootEnvironment {
    var documents = 0
    var galleries = 0
    var scans = 0
    var scannerWorks = true
    var picked: ByteArray = ByteArray(0)
    var image: ByteArray? = null
    val toasts = mutableListOf<String>()

    override fun toast(text: String) {
        toasts += text
    }

    override fun uriFor(file: File): Uri = Uri.fromFile(file)
    override fun launchCamera(target: Uri) = Unit
    override fun launchGallery() {
        galleries++
    }

    override fun launchDocument(types: Array<String>) {
        documents++
    }

    override val canScan: Boolean get() = true
    override fun launchScanner(onUnavailable: () -> Unit) {
        scans++
        if (!scannerWorks) onUnavailable()
    }

    override fun copyUprightImage(uri: Uri, target: File): Boolean {
        val bytes = image ?: return false
        target.parentFile?.mkdirs()
        target.writeBytes(bytes)
        return true
    }

    override fun source(uri: Uri): ImportSource = object : ImportSource {
        override val displayName: String? = "Lieferschein.pdf"
        override fun open(): InputStream = picked.inputStream()
    }

    override fun confirm() = Unit
}

/** A process death: [session] through its saver and back, as `rememberSaveable` does. */
internal fun restore(session: CaptureSession): CaptureSession {
    val scope = object : androidx.compose.runtime.saveable.SaverScope {
        override fun canBeSaved(value: Any) = true
    }
    val saved = with(CaptureSession.Saver) { scope.save(session) }!!
    return CaptureSession.Saver.restore(saved)!!
}

private fun idleUntil(condition: () -> Boolean) {
    val deadline = System.currentTimeMillis() + 5_000
    while (!condition() && System.currentTimeMillis() < deadline) {
        shadowOf(Looper.getMainLooper()).idle()
        Thread.sleep(10)
    }
}

/** docs/ux-review-2-scannen.md SC-1–SC-6 on [RootActions]: each row of screen 74, photo → PDF, the receipt draft. */
@RunWith(RobolectricTestRunner::class)
class DocumentSourceActionsTest {
    private val services get() = (RuntimeEnvironment.getApplication() as BaupilotApplication).services
    private val env = SourceEnv()
    private val session = CaptureSession()
    private val uiScope = CoroutineScope(SupervisorJob())
    private val uri = Uri.parse("content://test/picked")

    @After
    fun tearDown() {
        uiScope.cancel()
    }

    private fun actions() = RootActions(services, { null }, session, uiScope, env)

    private fun jpeg(): ByteArray = ByteArrayOutputStream().also {
        ImageIO.write(BufferedImage(300, 400, BufferedImage.TYPE_INT_RGB), "jpg", it)
    }.toByteArray()

    @Test
    fun eachRowOpensItsOwnPicker() {
        val actions = actions()
        actions.importFrom(DocumentSource.Scan, null, "plan")
        assertEquals(1, env.scans)
        assertEquals(PendingCapture.Import(null, "plan", DocumentSource.Scan), session.pending)
        // A cancelled scan stores nothing and says nothing.
        actions.onScanResult(null)
        assertNull(session.pending)

        actions.importFrom(DocumentSource.Photo, "windows", "offer")
        assertEquals(1, env.galleries)
        actions.onGalleryResult(null)
        assertNull(session.pending)

        actions.importFrom(DocumentSource.File, null, "plan")
        assertEquals(1, env.documents)
        actions.onDocumentResult(null)
        assertNull(session.pending)
        assertEquals(listOf(1, 1, 1), listOf(env.scans, env.galleries, env.documents))
        assertTrue(env.toasts.isEmpty())
    }

    @Test
    fun aScannerThatCannotStartSaysSoAndFreesThePicker() {
        env.scannerWorks = false
        val actions = actions()
        actions.importFrom(DocumentSource.Scan, null, "plan")
        assertEquals(listOf(RootToasts.SCANNER_UNAVAILABLE), env.toasts)
        assertNull(session.pending)
        actions.importFrom(DocumentSource.File, null, "plan")
        assertEquals(1, env.documents)
    }

    @Test
    fun aGalleryPhotoIsStoredAsAOnePagePdf() {
        runBlocking { services.repository.ensureSeeded() }
        env.image = jpeg()
        val actions = actions()
        var stored: String? = null
        actions.importFrom(DocumentSource.Photo, null, "plan") { stored = it }
        actions.onGalleryResult(uri)
        idleUntil { stored != null }
        val id = stored!!
        val item = runBlocking { services.repository.documents() }.items.single { it.id == id }
        assertEquals("Foto 18.12.2026", item.title)
        val file = runBlocking { services.repository.documentFile(id) }!!
        val bytes = file.readBytes()
        assertTrue(bytes.copyOf(5).contentEquals("%PDF-".toByteArray()))
        assertTrue(String(bytes, Charsets.ISO_8859_1).contains("/Count 1"))
        // „Zuordnen“ can read it again from the same source.
        assertTrue(actions.canReadDocument(id))
    }

    @Test
    fun anUnreadablePhotoStoresNothing() {
        env.image = "kein Bild".toByteArray()
        val actions = actions()
        var stored: String? = null
        actions.importFrom(DocumentSource.Photo, null, "plan") { stored = it }
        actions.onGalleryResult(uri)
        idleUntil { env.toasts.isNotEmpty() }
        assertEquals(listOf(RootToasts.PHOTO_PDF_UNREADABLE), env.toasts)
        assertNull(stored)
    }

    @Test
    fun aReceiptIsOnlyDraftedUntilSaved() {
        runBlocking { services.repository.ensureSeeded() }
        val before = runBlocking { services.repository.documents() }.items.size
        env.picked = "%PDF-1.7 Kassenbon".toByteArray()
        val actions = actions()
        actions.draftReceipt(DocumentSource.File)
        assertEquals(1, env.documents)
        actions.onDocumentResult(uri)
        idleUntil { actions.receiptDraft != null }
        val draft = actions.receiptDraft!!
        assertEquals("%PDF-1.7 Kassenbon", draft.readText())
        assertEquals(before, runBlocking { services.repository.documents() }.items.size)
        actions.discardReceipt()
        assertNull(actions.receiptDraft)
        idleUntil { !draft.exists() }
        assertTrue(!draft.exists())
    }

    /** SC-5: the process dies while the picker is open; the restored session still takes the receipt as the draft. */
    @Test
    fun aReceiptPickedAcrossAProcessDeathIsStillDrafted() {
        env.picked = "%PDF-1.7 Kassenbon".toByteArray()
        actions().draftReceipt(DocumentSource.File)
        val restored = restore(session)
        val after = RootActions(services, { null }, restored, uiScope, env)
        after.onDocumentResult(uri)
        idleUntil { after.receiptDraft != null }
        assertEquals("%PDF-1.7 Kassenbon", after.receiptDraft!!.readText())
        // And the draft itself survives the next process death, until it is discarded.
        val again = RootActions(services, { null }, restore(restored), uiScope, env)
        assertEquals(after.receiptDraft, again.receiptDraft)
        again.discardReceipt()
        assertNull(again.receiptDraft)
    }

    /** SC-5: leaving „Ausgabe“ without „Sichern“ drops the draft; a tab switch keeps it. */
    @Test
    fun leavingTheExpenseDropsTheReceiptDraft() {
        env.picked = "%PDF-1.7 Kassenbon".toByteArray()
        val actions = actions()
        actions.draftReceipt(DocumentSource.File)
        actions.onDocumentResult(uri)
        idleUntil { actions.receiptDraft != null }
        val draft = actions.receiptDraft!!
        val open = AppNavigationState().logIn().select(AppTab.Costs).open(AppRoute.Expense())
        val otherTab = open.select(AppTab.Home)
        actions.onNavigation(open, otherTab)
        assertEquals(draft, actions.receiptDraft)
        actions.onNavigation(otherTab, otherTab.select(AppTab.Costs).pop())
        assertNull(actions.receiptDraft)
        idleUntil { !draft.exists() }
    }

    @Test
    fun aReceiptThatIsNoPdfIsRefusedAtOnce() {
        env.picked = "hallo".toByteArray()
        val actions = actions()
        actions.draftReceipt(DocumentSource.File)
        actions.onDocumentResult(uri)
        idleUntil { env.toasts.isNotEmpty() }
        assertEquals(listOf(RootToasts.NOT_PDF), env.toasts)
        assertNull(actions.receiptDraft)
    }
}

/** SC-5 „Rechte“: like „Ausgabe hinzufügen“, a Handwerker cannot draft a receipt; nothing opens. */
@RunWith(RobolectricTestRunner::class)
@Config(application = TestHandwerkerApplication::class)
class DocumentSourceRoleTest {
    @Test
    fun aHandwerkerCannotAddAReceipt() {
        val services = (RuntimeEnvironment.getApplication() as BaupilotApplication).services
        val env = SourceEnv()
        val scope = CoroutineScope(SupervisorJob())
        try {
            val actions = RootActions(services, { null }, CaptureSession(), scope, env)
            actions.draftReceipt(DocumentSource.Photo)
            assertEquals(0, env.galleries)
            assertEquals(listOf(RootToasts.COSTS_FORBIDDEN), env.toasts)
        } finally {
            scope.cancel()
        }
    }
}
