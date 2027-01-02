package de.baupilot

import androidx.room.Room
import de.baupilot.backend.BackendConfig
import de.baupilot.backend.DemoAuth
import de.baupilot.backend.NoPush
import de.baupilot.capture.FileStore
import de.baupilot.data.local.BaupilotDatabase
import de.baupilot.data.local.LocalRepository
import de.baupilot.protocol.ProtocolExporter
import de.baupilot.sync.FakeRemoteGateway
import de.baupilot.sync.StampClock
import de.baupilot.sync.SyncEngine
import de.baupilot.sync.SyncScheduler
import java.time.Clock
import java.time.Instant
import java.time.ZoneOffset
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob

/** Counts the calls and never touches WorkManager (R3). */
class RecordingSyncScheduler : SyncScheduler {
    var requests = 0
        private set
    var periodicScheduled = false
        private set
    var cancelled = 0
        private set

    override fun requestSync() {
        requests++
    }

    override fun schedulePeriodic() {
        periodicScheduled = true
    }

    override fun cancelAll() {
        cancelled++
    }
}

/**
 * Robolectric's application (`robolectric.properties`, D23): an in-memory database, `DemoAuth`, no push, a fixed
 * clock and an in-memory remote. No Firebase, no Appwrite, no WorkManager.
 */
open class TestBaupilotApplication : BaupilotApplication() {
    /** The role the signed-in user has in every project (`null`: unknown, the server decides). */
    protected open val role: String? = null

    /** docs/ux-review-rollen.md RO-24d: the members' service; without a backend every call is refused. */
    protected open val projects: de.baupilot.backend.ProjectService = de.baupilot.backend.NoProjectService

    /** docs/ux-review-feedback.md FB-17b: the device's network as the app sees it. */
    protected open val online: kotlinx.coroutines.flow.Flow<Boolean> = kotlinx.coroutines.flow.flowOf(true)

    override fun createServices(): AppServices {
        val clock = Clock.fixed(Instant.parse("2026-12-18T09:00:00Z"), ZoneOffset.UTC)
        val database = Room.inMemoryDatabaseBuilder(this, BaupilotDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        val files = FileStore(filesDir.apply { mkdirs() })
        val stamps = StampClock(clock, DEVICE_ID) { 0L }
        val scheduler = RecordingSyncScheduler()
        val repository = LocalRepository(
            db = database,
            fixtureJson = { assets.open("baupilot.json").bufferedReader(Charsets.UTF_8).use { it.readText() } },
            files = files,
            stamps = stamps,
            clock = clock,
            onOutboxChanged = scheduler::requestSync,
        )
        // M10 N1: the provisional content as in the app, so the UI tests reach the N1 checks.
        val n1 = de.baupilot.data.N1Content.readAsset(this)
        repository.n1Json = { n1 }
        repository.checklistsJson = { assets.open("project-checklists.json").bufferedReader(Charsets.UTF_8).use { it.readText() } }
        val auth = DemoAuth(role = role)
        val remote = FakeRemoteGateway()
        return AppServices(
            config = BackendConfig(projectId = "", fcm = null),
            clock = clock,
            deviceId = DEVICE_ID,
            database = database,
            repository = repository,
            auth = auth,
            remote = remote,
            sync = scheduler,
            engine = SyncEngine(database, repository, remote, auth, files, stamps),
            files = files,
            protocols = ProtocolExporter(files, clock, note = getString(de.baupilot.R.string.protocol_note)),
            push = NoPush,
            io = Dispatchers.IO,
            appScope = CoroutineScope(SupervisorJob() + Dispatchers.IO),
            online = online,
            projects = projects,
        )
    }

    private companion object {
        const val DEVICE_ID = "test-device"
    }
}

/** docs/haus-fragen.md (HF-A9): [TestBaupilotApplication] signed in as a Handwerker. */
class TestHandwerkerApplication : TestBaupilotApplication() {
    override val role: String? = "handwerker"
}

/** docs/ux-review-feedback.md FB-17b: [TestBaupilotApplication] without a network. */
class TestOfflineApplication : TestBaupilotApplication() {
    override val online: kotlinx.coroutines.flow.Flow<Boolean> = kotlinx.coroutines.flow.flowOf(false)
}

/** docs/ux-review-rollen.md RO-24d: a Handwerker in a team whose owner (creator) is someone else. */
class TestInvitedHandwerkerApplication : TestBaupilotApplication() {
    override val role: String? = "handwerker"
    override val projects = object : de.baupilot.backend.ProjectService by de.baupilot.backend.NoProjectService {
        override suspend fun members(projectId: String) = listOf(
            de.baupilot.backend.ProjectMember("Max Mustermann", "max@beispiel.de", de.baupilot.backend.ProjectRole.Bauherr, false, owner = true, userId = "owner"),
            de.baupilot.backend.ProjectMember("Anna Berger", "anna.berger@example.com", de.baupilot.backend.ProjectRole.Handwerker, false, userId = "demo"),
        )
    }
}

/** The signed-in user created the project; one invitation is still open (membership `m1`). Records withdrawals. */
class TestOpenInvitationApplication : TestBaupilotApplication() {
    val cancelled = java.util.Collections.synchronizedList(mutableListOf<String>())
    override val projects = object : de.baupilot.backend.ProjectService by de.baupilot.backend.NoProjectService {
        override suspend fun members(projectId: String) = listOf(
            de.baupilot.backend.ProjectMember("Max Mustermann", "max@beispiel.de", de.baupilot.backend.ProjectRole.Bauherr, false, owner = true, userId = "demo"),
            de.baupilot.backend.ProjectMember(
                "anna.berger@example.com", "anna.berger@example.com", de.baupilot.backend.ProjectRole.Architekt, true,
                userId = "anna", membershipId = "m1",
            ),
        ).filter { it.membershipId !in cancelled }

        override suspend fun cancelInvitation(projectId: String, membershipId: String) {
            cancelled += membershipId
        }
    }
}
