package de.baupilot.sync

import androidx.room.Room
import de.baupilot.backend.DemoAuth
import de.baupilot.capture.FileStore
import de.baupilot.data.local.BaupilotDatabase
import de.baupilot.data.local.LocalRepository
import java.io.File
import java.time.Clock
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

/** M10 S1: projects joined elsewhere (invitation, another device) arrive with the sync. */
@RunWith(RobolectricTestRunner::class)
class ProjectDiscoveryTest {
    @get:Rule
    val tmp = TemporaryFolder()

    private val fixture: String = File(System.getProperty("baupilot.repoRoot"), "fixtures/baupilot.json").readText()
    private val remote = FakeRemoteGateway()
    private val clock = Clock.systemUTC()
    private val stamps = StampClock(clock, "devA") { 0L }
    private lateinit var db: BaupilotDatabase
    private lateinit var repo: LocalRepository
    private lateinit var files: FileStore

    @Before
    fun setUp() = runTest {
        db = Room.inMemoryDatabaseBuilder(RuntimeEnvironment.getApplication(), BaupilotDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        files = FileStore(tmp.newFolder())
        repo = LocalRepository(db, { fixture }, files, stamps, clock) {}
        repo.ensureSeeded()
    }

    @After
    fun tearDown() = db.close()

    private fun engine() = SyncEngine(db, repo, remote, DemoAuth("user", "handwerker"), files, stamps)

    private fun row(id: String, projectId: String, vararg fields: Pair<String, String>) = RemoteRow(
        id = id, projectId = projectId, sortKey = 0,
        fields = JsonObject(fields.associate { it.first to JsonPrimitive(it.second) }),
        stamps = emptyMap(), deleted = false, updatedAt = null,
    )

    @Test
    fun aJoinedProjectIsStoredMarkedKnownAndPulled() = runTest {
        remote.put(SyncTable.Projects, row("p2", "p2", "id" to "p2", "address" to "Lindenweg 3", "name" to "Garage Lindenweg 3"))
        remote.put(SyncTable.Trades, row("p2.shell", "p2", "id" to "shell", "name" to "Rohbau"))

        engine().drain()

        assertTrue("p2" in db.records().projectIds())
        assertEquals("1", db.state().get("known:p2"))
        assertNotNull("the project's rows are pulled in the same drain", db.records().get(SyncTable.Trades.id, "p2.shell"))
        val summary = repo.projects("user").first { it.id == "p2" }
        assertEquals("Garage Lindenweg 3", summary.title)
        assertFalse("the first project stays active", summary.active)
    }

    @Test
    fun aProjectDeletedOnThisDeviceIsNotBroughtBack() = runTest {
        remote.put(SyncTable.Projects, row("p2", "p2", "id" to "p2"))
        engine().drain()
        repo.deleteProject("p2")
        remote.online = true
        remote.failure = { op, _, _ -> if (op == "deleteRow") RemoteException(RemoteErrorKind.Transient, null, "later") else null }

        engine().drain()

        assertFalse("p2" in db.records().projectIds())
    }

    @Test
    fun offlineTheDrainRetries() = runTest {
        remote.online = false
        assertTrue(engine().drain() is SyncOutcome.Retry)
    }
}
