package de.baupilot.capture

import androidx.room.Room
import de.baupilot.app.TINY_PDF
import de.baupilot.data.local.BaupilotDatabase
import de.baupilot.data.local.Converters
import de.baupilot.protocol.ProtocolHash
import de.baupilot.sync.FakeRemoteGateway
import de.baupilot.sync.RemoteException
import de.baupilot.sync.SyncRecord
import de.baupilot.sync.SyncTable
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

/** W9/W10: local first, otherwise downloaded once from `pdfs` and checked. */
@RunWith(RobolectricTestRunner::class)
class PdfCacheTest {
    @get:Rule
    val tmp = TemporaryFolder()

    private lateinit var db: BaupilotDatabase
    private lateinit var files: FileStore
    private val remote = FakeRemoteGateway()

    @Before
    fun open() {
        db = Room.inMemoryDatabaseBuilder(RuntimeEnvironment.getApplication(), BaupilotDatabase::class.java).allowMainThreadQueries().build()
        files = FileStore(tmp.newFolder())
    }

    @After
    fun close() = db.close()

    private suspend fun document(id: String, fileId: String?, sha: String?) {
        val fields = buildMap<String, JsonPrimitive> {
            fileId?.let { put("fileId", JsonPrimitive(it)) }
            sha?.let { put("fileSha256", JsonPrimitive(it)) }
        }
        db.records().upsert(Converters.toEntity(SyncRecord(SyncTable.Documents, id, "p1", 0, JsonObject(fields), emptyMap(), false)))
    }

    @Test
    fun downloadsOnceChecksTheHashAndKeepsTheFileWhereTheSweepKnowsIt() = runTest {
        val sha = ProtocolHash.sha256Hex(TINY_PDF)
        document("dc_1", "dc_1", sha)
        remote.files["pdfs/dc_1"] = TINY_PDF
        val cache = PdfCache(db, files, remote)
        val file = cache.file(PdfSource.Document, "dc_1")!!
        assertEquals(files.documentFile("p1", "dc_1"), file)
        assertArrayEquals(TINY_PDF, file.readBytes())
        remote.files.clear()
        assertEquals(file, cache.file(PdfSource.Document, "dc_1"))
    }

    @Test
    fun refusesAWrongHashOrNoPdfAndReportsMissingFiles() = runTest {
        document("dc_bad", "dc_bad", "0".repeat(64))
        remote.files["pdfs/dc_bad"] = TINY_PDF
        document("dc_txt", "dc_txt", null)
        remote.files["pdfs/dc_txt"] = "hello".toByteArray()
        document("doc-plan", null, null)
        document("dc_gone", "dc_gone", null)
        val cache = PdfCache(db, files, remote)
        assertNull(cache.file(PdfSource.Document, "dc_bad"))
        assertFalse(files.documentFile("p1", "dc_bad").exists())
        assertNull(cache.file(PdfSource.Document, "dc_txt"))
        assertNull(cache.file(PdfSource.Document, "doc-plan"))
        assertFalse(cache.hasFile(PdfSource.Document, "doc-plan"))
        assertTrue(cache.hasFile(PdfSource.Document, "dc_gone"))
        assertTrue(runCatching { cache.file(PdfSource.Document, "dc_gone") }.exceptionOrNull() is RemoteException)
        assertNull(PdfCache(db, files, null).file(PdfSource.Document, "dc_gone"))
    }

    @Test
    fun aProtocolIsFoundByItsInspection() = runTest {
        db.records().upsert(Converters.toEntity(SyncRecord(SyncTable.Projects, "p1", "p1", 0, JsonObject(emptyMap()), emptyMap(), false)))
        val fields = JsonObject(mapOf("inspectionId" to JsonPrimitive("carpentry"), "fileId" to JsonPrimitive("pr_1")))
        db.records().upsert(Converters.toEntity(SyncRecord(SyncTable.Protocols, "pr_1", "p1", 0, fields, emptyMap(), false)))
        remote.files["pdfs/pr_1"] = TINY_PDF
        assertEquals(files.protocolFile("p1", "pr_1"), PdfCache(db, files, remote).file(PdfSource.Protocol, "carpentry"))
        assertNull(PdfCache(db, files, remote).file(PdfSource.Protocol, "earthworks"))
    }
}
