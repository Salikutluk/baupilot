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
import de.baupilot.app.AppData
import de.baupilot.app.RealProject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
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
        repo.checklistsJson = { java.io.File(System.getProperty("baupilot.repoRoot"), "fixtures/project-checklists.json").readText() }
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
        assertTrue(trades.all { it.scheduleState == "planned" && !it.askNow && it.statusLabel == "Angebote einholen" })
        assertTrue("the active project's records only", repo.defects().isEmpty())
        assertTrue(db.records().list(SyncTable.Trades.id, "pnew").all { it.id.startsWith("pnew.") })

        val queued = db.outbox().all().filter { it.kind == OutboxKind.UPSERT && it.projectId == "pnew" }.map { it.tableId }
        assertEquals(listOf("projects") + List(11) { "trades" } + "members", queued)
        assertEquals("1", db.state().get("known:pnew"))
    }

    /** „Eigener Prüfschritt“: listed, opened and counted in the sign-off like a step of the check list. */
    @Test
    fun anOwnStepIsInspectedLikeTheChecklistSteps() = runTest {
        repo.createProject("pnew", draft, "user", "bauherr", de.baupilot.backend.AccountInfo("Erika Beispiel", "erika@example.com"))
        assertEquals(null, de.baupilot.app.OwnSteps.values("  ", "egal"))
        assertEquals(1, de.baupilot.app.OwnSteps.next("earthworks", repo.steps()))
        val first = de.baupilot.app.OwnSteps.route("earthworks", 1)
        val key = de.baupilot.capture.StepKeys.of(first)!!
        val values = de.baupilot.app.OwnSteps.values(" Zufahrt ", "Schotter fest, keine Spurrillen")!!
        repo.recordStep(de.baupilot.capture.StepCapture(key, "earthworks", null, values))
        assertEquals(2, de.baupilot.app.OwnSteps.next("earthworks", repo.steps()))
        assertEquals(1, de.baupilot.app.OwnSteps.next("shell", repo.steps()))

        var data = AppData.load(repo)
        var row = data.projectInspections.getValue("earthworks").rows.last()
        assertEquals("Eigene Prüfschritte", row.name)
        assertEquals("1 Prüfschritt", row.sub)
        assertEquals(first, row.target)
        val screen = data.inspectionSteps.getValue(first)
        assertEquals("Zufahrt", screen.current.title)
        assertEquals("Schotter fest, keine Spurrillen", screen.current.text)
        assertTrue(first in data.defectForms)
        assertFalse("earthworks" in data.signOffs)

        repo.recordStep(de.baupilot.capture.StepCapture(key, "earthworks", de.baupilot.capture.StepStatus.OK))
        data = AppData.load(repo)
        assertEquals("Zufahrt", data.inspectionSteps.getValue(first).current.title)
        row = data.projectInspections.getValue("earthworks").rows.last()
        assertEquals(de.baupilot.app.ElementStatus.Ok, row.status)
        assertEquals("1", data.signOffs.getValue("earthworks").stats.first().value)
        assertTrue(data.signOffs.getValue("earthworks").reservation.endsWith("9 von 10 Prüfschritten wurden nicht geprüft."))
    }

    /** M10 A-P8: a created project shows its own data only; switching back shows the demo project unchanged. */
    @Test
    fun aNewProjectShowsNoDemoData() = runTest {
        val demo = AppData.load(repo)
        repo.createProject("pnew", draft, "user", "bauherr", de.baupilot.backend.AccountInfo("Erika Beispiel", "erika@example.com"))
        assertFalse(repo.isDemoProject())
        val data = AppData.load(repo)

        assertEquals("Garage Lindenweg 3 · Lindenweg 3, 12345 Musterstadt", data.home.projectLabel)
        assertEquals("1 / 11", data.home.phaseLabel)
        assertEquals("Erdarbeiten", data.home.phaseTitle)
        assertEquals("", data.home.moveInLabel)
        assertEquals(listOf("earthworks", "shell", "carpentry"), data.home.trades.map { it.tradeId })
        assertEquals("ab KW 17 · Noch keine Angebote", data.home.trades.first().`when`)
        assertEquals(listOf("0", "0", "0", "0"), data.home.docs.map { it.count })
        assertEquals("Start KW 17 · Noch keine Angebote", data.schedule.asks.first().sub)
        assertEquals("Zeitplan aller Gewerke", data.schedule.ariaLabel)
        assertEquals(11, data.schedule.layout.rows.size)
        // Baubeginn Mai 2027, today 18.12.2026: the axis starts in May, nothing has started, no today line.
        assertEquals(listOf("Mai 27", "Sep", "Jan", "Mai 28", "Sep"), data.schedule.layout.monthLabels.map { it.label })
        assertFalse(data.schedule.layout.showsToday)
        assertTrue(data.schedule.layout.rows.all { it.state == de.baupilot.schedule.ScheduleState.Planned && it.diamondCenterX == null })
        assertTrue(demo.schedule.layout.showsToday)
        assertEquals("Erika Beispiel", data.profile.name)
        assertEquals("EB", data.profile.initials)
        assertEquals("erika@example.com", data.profile.email)
        assertEquals("Bauherr", repo.project().owner.role)
        assertNull(data.documents.banner)
        assertTrue(data.documents.rows.isEmpty())
        assertEquals("0", data.documents.countBadge)
        assertEquals(listOf("Alle 0", "Angebote 0", "Verträge 0", "Rechnungen 0", "Pläne 0"), data.documents.filters.map { it.text })
        assertEquals(11, data.inspections.rows.size)
        assertEquals("9 Prüfschritte", data.inspections.rows.first().subtitle)
        assertTrue(data.projectInspections.values.none { it.canSign || it.signed })
        assertTrue(data.signOffs.isEmpty())
        assertTrue(data.defectsBoard.cards.isEmpty())
        assertTrue(data.comparisons.isEmpty())
        assertTrue(data.notifications.groups.isEmpty())
        assertTrue(data.tradeProtocols.isEmpty())
        assertEquals(null, RealProject.month("Frühjahr"))
        assertEquals(2026 * 12 + 2, RealProject.month("März 2026"))
        assertEquals(2026 * 12 + 2, RealProject.month("03/2026"))
        assertEquals(2026 * 12 + 2, RealProject.month("01.03.2026"))
        assertEquals(2027 * 12 + 4, RealProject.month("5.2027"))
        val bauvorhaben = data.profile.groups.first { it.title == "Bauvorhaben" }
        assertEquals(
            listOf("Garage Lindenweg 3 · Lindenweg 3, 12345 Musterstadt" to "Baubeginn Mai 2027", "Beteiligte" to ""),
            bauvorhaben.rows.map { it.label to it.sub },
        )

        repo.setActiveProject("musterweg-12")
        val back = AppData.load(repo)
        // StatusChipColors are plain objects, so the rows compare without them.
        assertEquals(demo.home.copy(trades = emptyList()), back.home.copy(trades = emptyList()))
        assertEquals(demo.home.trades.map { it.copy(colors = back.home.trades[0].colors) }, back.home.trades.map { it.copy(colors = back.home.trades[0].colors) })
        assertEquals(demo.schedule, back.schedule)
        assertEquals(demo.documents, back.documents)
        assertEquals(demo.inspections, back.inspections)
        assertEquals(demo.profile.groups, back.profile.groups)
        assertNotNull(back.documents.banner)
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
