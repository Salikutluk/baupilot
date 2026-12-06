package de.baupilot.data.local

import androidx.room.Room
import de.baupilot.capture.FileStore
import de.baupilot.data.local.OutboxKind
import de.baupilot.sync.StampClock
import de.baupilot.sync.SyncTable
import java.io.File
import java.time.Clock
import java.time.Instant
import java.time.ZoneOffset
import kotlinx.coroutines.test.runTest
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

/** M10 N3/S1: creating, listing and switching projects on the device. */
@RunWith(RobolectricTestRunner::class)
class ProjectsTest {
    @get:Rule
    val tmp = TemporaryFolder()

    private val fixture: String = File(System.getProperty("baupilot.repoRoot"), "fixtures/baupilot.json").readText()
    private val clock: Clock = Clock.fixed(Instant.parse("2026-12-18T09:00:00Z"), ZoneOffset.UTC)
    private lateinit var db: BaupilotDatabase
    private lateinit var repo: LocalRepository

    @Before
    fun setUp() = runTest {
        db = Room.inMemoryDatabaseBuilder(RuntimeEnvironment.getApplication(), BaupilotDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        repo = LocalRepository(db, { fixture }, FileStore(tmp.newFolder()), StampClock(clock, "device") { 0L }, clock) {}
        repo.ensureSeeded()
    }

    @After
    fun tearDown() = db.close()

    private val draft = NewProject("Garage Lindenweg 3", "Lindenweg 3, 12345 Musterstadt", "Mai 2027", "Holz")

    @Test
    fun theFixtureProjectIsListedActiveWithItsTitle() = runTest {
        val list = repo.projects("user")
        assertEquals(1, list.size)
        assertEquals("Einfamilienhaus Musterweg 12", list[0].title)
        assertEquals("März 2026", list[0].constructionStart)
        assertTrue(list[0].active)
    }

    @Test
    fun aNewProjectStartsWithTheStandardTradesPlannedAndBecomesActive() = runTest {
        repo.createProject("pnew", draft, "user", "bauherr")

        val list = repo.projects("user")
        assertEquals(listOf("musterweg-12", "pnew"), list.map { it.id }.sorted())
        val created = list.first { it.id == "pnew" }
        assertTrue(created.active)
        assertEquals("Garage Lindenweg 3", created.title)
        assertEquals("bauherr", created.role)
        assertEquals("Mai 2027", created.constructionStart)

        val project = repo.project()
        assertEquals("pnew", project.id)
        assertEquals("earthworks", project.phase.tradeId)
        assertEquals(1, project.phase.current)
        val trades = repo.trades()
        assertEquals(11, trades.size)
        assertTrue(trades.all { it.scheduleState == "planned" && !it.askNow && it.statusLabel == null && it.detail == null })
        assertTrue("the active project's records only", repo.defects().isEmpty())
        assertTrue(db.records().list(SyncTable.Trades.id, "pnew").all { it.id.startsWith("pnew.") })

        val queued = db.outbox().all().filter { it.kind == OutboxKind.UPSERT && it.projectId == "pnew" }.map { it.tableId }
        assertEquals(listOf("projects") + List(11) { "trades" } + "members", queued)
        assertEquals("1", db.state().get("known:pnew"))
    }

    @Test
    fun switchingChangesTheActiveProjectAndIgnoresUnknownIds() = runTest {
        repo.createProject("pnew", draft, "user", "bauherr")
        repo.setActiveProject("musterweg-12")
        assertEquals("musterweg-12", repo.project().id)
        repo.setActiveProject("nope")
        assertEquals("musterweg-12", repo.project().id)
    }

    @Test
    fun aPreselectedProjectBecomesActiveOnceItArrives() = runTest {
        repo.preselectProject("pnew")
        assertEquals("musterweg-12", repo.project().id)
        repo.createProject("pnew", draft, null, null)
        repo.setActiveProject("musterweg-12")
        repo.preselectProject("pnew")
        assertEquals("pnew", repo.project().id)
    }
}
