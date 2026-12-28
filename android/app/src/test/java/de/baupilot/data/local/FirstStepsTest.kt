package de.baupilot.data.local

import androidx.room.Room
import de.baupilot.app.HouseAnswers
import de.baupilot.capture.FileStore
import de.baupilot.sync.StampClock
import de.baupilot.sync.SyncRecord
import de.baupilot.sync.SyncTable
import java.io.File
import java.time.Clock
import java.time.Instant
import java.time.ZoneOffset
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import org.junit.After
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

/** docs/ux-review-2-erster-start.md ES-2–ES-4: the steps from existing data, the local state and the Zeitplan card. */
@RunWith(RobolectricTestRunner::class)
class FirstStepsTest {
    @get:Rule
    val tmp = TemporaryFolder()

    private val fixture: String = File(System.getProperty("baupilot.repoRoot"), "fixtures/baupilot.json").readText()
    private val clock: Clock = Clock.fixed(Instant.parse("2026-12-24T09:00:00Z"), ZoneOffset.UTC)
    private lateinit var db: BaupilotDatabase
    private lateinit var repo: LocalRepository

    @Before
    fun setUp() = runTest {
        db = Room.inMemoryDatabaseBuilder(RuntimeEnvironment.getApplication(), BaupilotDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        repo = LocalRepository(db, { fixture }, FileStore(tmp.newFolder()), StampClock(clock, "device") { 0L }, clock) {}
        repo.ensureSeeded()
        repo.createProject("pnew", NewProject("Haus", "Weg 1", "März 2026", "Massiv"), "user", "bauherr")
    }

    @After
    fun tearDown() = db.close()

    private suspend fun insert(table: SyncTable, id: String, fields: Map<String, String> = emptyMap(), deleted: Boolean = false) {
        val record = JsonObject(fields.mapValues { JsonPrimitive(it.value) } + ("id" to JsonPrimitive(id)))
        db.records().upsert(Converters.toEntity(SyncRecord(table, id, "pnew", 0, record, emptyMap(), deleted = deleted)))
    }

    @Test
    fun withoutOpenStateThereIsNoCard() = runTest {
        // An older project, a joined one or a second device: no local „open“.
        assertNull(repo.firstSteps())
        assertTrue(repo.houseQuestionsOpen())
    }

    @Test
    fun theDemoNeverShowsTheCard() = runTest {
        val demo = de.baupilot.data.FixtureJson.decodeFromString(de.baupilot.data.Fixture.serializer(), fixture).project.id
        repo.openFirstSteps(demo)
        repo.setActiveProject(demo)
        assertNull(repo.firstSteps())
    }

    @Test
    fun eachStepIsDoneByItsDataAndAllFourEndTheCardForGood() = runTest {
        repo.openFirstSteps("pnew")
        var steps = repo.firstSteps()!!
        assertEquals(listOf(false, false, false, false), steps.done)
        // Step 2's target: the first trade by phase without firm, not done and not self-performed.
        assertEquals("earthworks", steps.firmTarget)
        // ES-4: the Zeitplan card stays away while the card shows.
        assertFalse(repo.houseQuestionsOpen())

        repo.applyHousePlan(HouseAnswers()) // question 1 skipped: „open“ (ES-2)
        assertEquals("open", repo.basement())
        assertEquals(listOf(true, false, false, false), repo.firstSteps()!!.done)

        repo.addFirm("Erdbau Nord", "", "", tradeId = "earthworks")
        steps = repo.firstSteps()!!
        assertEquals(listOf(true, true, false, false), steps.done)
        assertEquals("shell", steps.firmTarget)

        repo.markInvited()
        assertEquals(listOf(true, true, true, false), repo.firstSteps()!!.done)

        insert(SyncTable.Documents, "doc_1", mapOf("title" to "Plan"))
        assertNull(repo.firstSteps())
        assertEquals("done", db.state().get("firstSteps:pnew"))
        // Done stays done, even without the document.
        insert(SyncTable.Documents, "doc_1", deleted = true)
        assertNull(repo.firstSteps())
    }

    @Test
    fun aSecondMemberCountsAsInvited() = runTest {
        repo.openFirstSteps("pnew")
        assertFalse(repo.firstSteps()!!.done[2])
        insert(SyncTable.Members, "m_other", mapOf("userId" to "other", "role" to "architekt"))
        assertTrue(repo.firstSteps()!!.done[2])
    }

    @Test
    fun hidingEndsTheCardAndBringsBackTheZeitplanCard() = runTest {
        repo.openFirstSteps("pnew")
        repo.hideFirstSteps()
        assertNull(repo.firstSteps())
        assertEquals("hidden", db.state().get("firstSteps:pnew"))
        assertTrue(repo.houseQuestionsOpen())
        // „Nicht mehr anzeigen“ hides only the Zeitplan card.
        repo.dismissHouseQuestions()
        assertFalse(repo.houseQuestionsOpen())
    }

    @Test
    fun anAppliedPlanEndsTheZeitplanCardOnEveryDevice() = runTest {
        // `projects.basement` is synced: set elsewhere, the card is gone here too (no local flag).
        repo.applyHousePlan(HouseAnswers(basement = 1))
        db.state().delete("houseQuestions:pnew")
        assertFalse(repo.houseQuestionsOpen())
    }
}
