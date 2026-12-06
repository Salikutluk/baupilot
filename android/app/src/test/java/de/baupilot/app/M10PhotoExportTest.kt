package de.baupilot.app

import android.net.Uri
import android.os.Looper
import de.baupilot.BaupilotApplication
import de.baupilot.capture.ImportSource
import java.io.ByteArrayInputStream
import java.io.File
import java.io.InputStream
import java.util.zip.ZipFile
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf

/** M10 „Foto ändern“ (M10A-D40) and „ZIP erstellen und teilen“ (M10A-D41) through the real [RootActions]. */
@RunWith(RobolectricTestRunner::class)
class M10PhotoExportTest {
    private class Env : RootEnvironment {
        var types: List<String> = emptyList()
        var bytes = ByteArray(0)
        val toasts = mutableListOf<String>()
        var shared: Pair<File, String>? = null

        override fun toast(text: String) {
            toasts += text
        }

        override fun uriFor(file: File): Uri = Uri.fromFile(file)
        override fun launchCamera(target: Uri) = Unit
        override fun launchDocument(types: Array<String>) {
            this.types = types.toList()
        }

        override fun source(uri: Uri): ImportSource = object : ImportSource {
            override val displayName: String? = null
            override fun open(): InputStream = ByteArrayInputStream(bytes)
        }

        override fun confirm() = Unit
        override fun share(file: File, title: String, mime: String): Boolean {
            shared = file to mime
            return true
        }
    }

    private val services get() = (RuntimeEnvironment.getApplication() as BaupilotApplication).services
    private val env = Env()
    private val uiScope = CoroutineScope(SupervisorJob())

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

    private fun actions(): RootActions {
        runBlocking { services.repository.ensureSeeded() }
        return RootActions(services, { null }, CaptureSession(), uiScope, env)
    }

    @Test
    fun aJpegBecomesTheProfilePhotoAndTheFailedUploadIsReported() {
        val actions = actions()
        actions.changePhoto()
        assertEquals(listOf("image/jpeg", "image/png"), env.types)
        env.bytes = byteArrayOf(0xFF.toByte(), 0xD8.toByte(), 0xFF.toByte(), 0xE0.toByte(), 1, 2, 3)
        actions.onDocumentResult(Uri.parse("content://picked/1"))
        // No backend in tests: kept on the device, the upload is reported as pending.
        idleUntil { env.toasts.isNotEmpty() }
        assertEquals(listOf(RootToasts.PHOTO_UPLOAD_FAILED), env.toasts)
        assertArrayEquals(env.bytes, runBlocking { services.repository.avatar() }!!.readBytes())
    }

    @Test
    fun anythingButJpegOrPngIsRefused() {
        val actions = actions()
        actions.changePhoto()
        env.bytes = "%PDF-1.4".toByteArray()
        actions.onDocumentResult(Uri.parse("content://picked/2"))
        idleUntil { env.toasts.isNotEmpty() }
        assertEquals(listOf(RootToasts.PHOTO_INVALID), env.toasts)
        assertEquals(null, runBlocking { services.repository.avatar() })
    }

    @Test
    fun theExportSharesAZipWithTheRowsTheDefectsAndTheFiles() {
        val actions = actions()
        val projectId = runBlocking { services.repository.project().id }
        services.files.newPhotoFile(projectId, "ph_test").writeText("jpeg")
        actions.exportProject()
        idleUntil { env.shared != null }
        val (file, mime) = assertNotNull(env.shared).let { env.shared!! }
        assertEquals("application/zip", mime)
        ZipFile(file).use { zip ->
            val names = zip.entries().toList().map { it.name }
            assertTrue(names.toString(), "daten/defects.json" in names && "daten/trades.json" in names)
            assertTrue("fotos/ph_test.jpg" in names)
            val csv = zip.getInputStream(zip.getEntry("maengel.csv")).bufferedReader().readText()
            assertTrue(csv.startsWith("id;"))
            assertTrue(csv.lines().size > 2)
        }
        assertFalse(env.toasts.contains(RootToasts.EXPORT_FAILED))
    }
}
