package de.baupilot.app

import android.net.Uri
import android.os.Looper
import de.baupilot.BaupilotApplication
import de.baupilot.capture.ImportSource
import java.io.ByteArrayInputStream
import java.io.File
import java.io.InputStream
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf

/** M8, M7: a second tap while the first is running does nothing; the work outlives the composition's scope. */
@RunWith(RobolectricTestRunner::class)
class RootActionsGuardTest {
    private class Env : RootEnvironment {
        var launches = 0
        var documents = 0
        val toasts = mutableListOf<String>()

        override fun toast(text: String) {
            toasts += text
        }

        override fun uriFor(file: File): Uri = Uri.fromFile(file)
        override fun launchCamera(target: Uri) {
            launches++
        }

        override fun launchDocument(types: Array<String>) {
            documents++
        }

        override fun source(uri: Uri): ImportSource = object : ImportSource {
            override val displayName: String? = null
            override fun open(): InputStream = ByteArrayInputStream(ByteArray(0))
        }

        override fun confirm() = Unit

        val choices = mutableListOf<Pair<String, List<String>>>()
        var pick: Int? = null
        override fun choose(title: String, items: List<String>, onPick: (Int) -> Unit) {
            choices += title to items
            pick?.let(onPick)
        }
    }

    private val services get() = (RuntimeEnvironment.getApplication() as BaupilotApplication).services
    private val env = Env()
    private val session = CaptureSession()
    private val uiScope = CoroutineScope(SupervisorJob())
    private val route = AppRoute.InspectionStep("shell", "W1", 2)

    @After
    fun tearDown() {
        uiScope.cancel()
    }

    private fun idleUntil(condition: () -> Boolean) {
        val deadline = System.currentTimeMillis() + 5_000
        while (!condition() && System.currentTimeMillis() < deadline) {
            shadowOf(Looper.getMainLooper()).idle()
            Thread.sleep(10)
        }
    }

    /** docs/ux-review-3.md UX3-2: one trade opens directly, several ask „Bericht für welches Gewerk?“; the PDF is made on demand. */
    @Test
    fun theReportAsksForTheTradeAndIsMadeOnTheDevice() {
        runBlocking { services.repository.ensureSeeded() }
        val data = runBlocking { AppData.load(services.repository) }
        val actions = RootActions(services, { data }, session, uiScope, env)
        val opened = mutableListOf<AppRoute.Pdf>()
        // The demo's three resolved defects belong to Fenster & Türen, Sanitär & Heizung and Elektro.
        var trades: List<String>? = null
        actions.loadReportTrades { trades = it }
        idleUntil { trades != null }
        assertEquals(data.tradeOrder.filter { it in setOf("windows", "plumbing", "electrical") }, trades)
        env.pick = 1
        actions.openResolvedReport(null) { opened += it }
        idleUntil { opened.isNotEmpty() }
        assertEquals("Bericht für welches Gewerk?", env.choices.single().first)
        assertEquals(trades!!.map { data.tradeNames.getValue(it) }, env.choices.single().second)
        assertEquals(AppRoute.Pdf(de.baupilot.capture.PdfSource.Report, trades!![1]), opened.single())
        // A trade without fixed defects opens nothing.
        actions.openResolvedReport("screed") { opened += it }
        shadowOf(Looper.getMainLooper()).idle()
        Thread.sleep(200)
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(1, opened.size)
        var file: File? = null
        actions.loadPdf(AppRoute.Pdf(de.baupilot.capture.PdfSource.Report, "windows")) { file = it }
        idleUntil { file != null }
        val text = String(file!!.readBytes(), Charsets.ISO_8859_1)
        assertTrue(text.contains("(Kratzer am Fensterrahmen)"))
        assertTrue(text.contains("(Behoben am 14.12.2026)"))
        // Never a document, never in the outbox, never a protocol.
        assertTrue(runBlocking { services.database.outbox().all() }.isEmpty())
        assertTrue(runBlocking { services.repository.documents() }.items.none { it.title.startsWith("Behobene") })
    }

    @Test
    fun doubleTapOnThePhotoControlLaunchesOneCamera() {
        runBlocking { services.repository.ensureSeeded() }
        val actions = RootActions(services, { null }, session, uiScope, env)
        actions.capturePhoto(route, null)
        actions.capturePhoto(route, null)
        idleUntil { env.launches >= 1 }
        actions.capturePhoto(route, null)
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(1, env.launches)
        val pending = session.pending
        assertNotNull(pending)

        actions.onPhotoResult(false)
        assertNull(session.pending)
        actions.capturePhoto(route, null)
        idleUntil { env.launches >= 2 }
        assertEquals(2, env.launches)
    }

    /** docs/ux-review-2-felder.md FE-6/FE-7: the photo of a fix is held, dropped by „Foto entfernen“, stored with „Behoben“. */
    @Test
    fun theResolutionPhotoIsHeldUntilTheDefectIsResolved() {
        runBlocking { services.repository.ensureSeeded() }
        val actions = RootActions(services, { null }, session, uiScope, env)
        val defect = "defect-window-f2"
        fun shoot(): File {
            actions.capturePhoto(AppRoute.ResolveDefect(defect), null)
            idleUntil { session.pending != null }
            val pending = session.pending as PendingCapture.Resolution
            val file = services.files.newPhotoFile(pending.projectId, pending.photoId).also { it.writeText("jpeg") }
            actions.onPhotoResult(true)
            return file
        }
        val first = shoot()
        assertEquals(first, actions.resolutionPhoto(defect))
        assertNull(runBlocking { services.repository.resolvedDefectRowsWithPhotos() }.firstOrNull())
        actions.discardResolutionPhoto(defect)
        assertNull(actions.resolutionPhoto(defect))
        assertEquals(false, first.exists())

        val second = shoot()
        actions.resolveDefect(defect, null)
        assertNull(actions.resolutionPhoto(defect))
        idleUntil { runBlocking { services.repository.resolvedDefectRowsWithPhotos() }.isNotEmpty() }
        assertEquals(true to second, runBlocking { services.repository.resolvedDefectRowsWithPhotos() }.single().second)
    }

    /** FE-7: a held photo of a fix outlives a process death and is still written by „Als behoben markieren“. */
    @Test
    fun aHeldResolutionPhotoSurvivesAProcessDeath() {
        runBlocking { services.repository.ensureSeeded() }
        val defect = "defect-window-f2"
        val actions = RootActions(services, { null }, session, uiScope, env)
        actions.capturePhoto(AppRoute.ResolveDefect(defect), null)
        idleUntil { session.pending != null }
        // The process dies while the camera is open: the pending shot comes back from the saved session.
        val restored = restore(session)
        val pending = restored.pending as PendingCapture.Resolution
        val file = services.files.newPhotoFile(pending.projectId, pending.photoId).also { it.writeText("jpeg") }
        val afterCamera = RootActions(services, { null }, restored, uiScope, env)
        afterCamera.onPhotoResult(true)
        assertEquals(file, afterCamera.resolutionPhoto(defect))
        // And once more while the dialog shows the held photo.
        val again = RootActions(services, { null }, restore(restored), uiScope, env)
        assertEquals(file, again.resolutionPhoto(defect))
        again.resolveDefect(defect, null)
        assertNull(again.resolutionPhoto(defect))
        idleUntil { runBlocking { services.repository.resolvedDefectRowsWithPhotos() }.isNotEmpty() }
        assertEquals(true to file, runBlocking { services.repository.resolvedDefectRowsWithPhotos() }.single().second)
    }

    @Test
    fun importWhileAPickerIsOpenIsIgnored() {
        val actions = RootActions(services, { null }, session, uiScope, env)
        actions.importDocument(null, "plan")
        actions.importDocument(null, "plan")
        assertEquals(1, env.documents)
        actions.onDocumentResult(null)
        actions.importDocument(null, "plan")
        assertEquals(2, env.documents)
    }

    @Test
    fun signOutStillClearsTheSessionWhenTheCompositionIsGone() {
        runBlocking { services.auth.logIn("", "") }
        val actions = RootActions(services, { null }, session, uiScope, env)
        var done = 0
        actions.signOut { done++ }
        uiScope.cancel()
        idleUntil { services.auth.cachedUserId == null }
        assertNull(services.auth.cachedUserId)
    }
}
