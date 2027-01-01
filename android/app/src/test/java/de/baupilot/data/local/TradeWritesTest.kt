package de.baupilot.data.local

import de.baupilot.sync.RemoteIds
import androidx.room.Room
import de.baupilot.capture.CaptureRefusal
import de.baupilot.capture.CaptureResult
import de.baupilot.capture.FileStore
import de.baupilot.data.CostModel
import de.baupilot.data.FixtureJson
import de.baupilot.data.TradeWindow
import de.baupilot.sync.StampClock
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
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

/** docs/gewerke-verwalten.md: „Gewerk hinzufügen“, deleting any trade of a real project, and bringing one back. */
@RunWith(RobolectricTestRunner::class)
class TradeWritesTest {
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
        repo.createProject("pnew", NewProject("Haus", "Weg 1", "März 2026", "Massiv"), "user", "bauherr")
    }

    @After
    fun tearDown() = db.close()

    private suspend fun fields(tradeId: String): JsonObject =
        db.records().list(SyncTable.Trades.id, "pnew").map { Converters.stringToFields(it.fields) }
            .first { (it["id"] as JsonPrimitive).content == tradeId }

    private suspend fun names() = repo.trades().map { it.name }

    @Test
    fun addingPlacesTheTradeAfterTheChosenOneAndMovesTheFollowersOn() = runTest {
        val result = repo.addTrade(" Photovoltaik ", "roofing", null, null)

        val id = (result as CaptureResult.Ok).id
        assertTrue(id.startsWith("t_"))
        val trades = repo.trades()
        assertEquals((1..12).toList(), trades.map { it.phase })
        assertEquals(listOf("Zimmerer", "Dachdecker", "Photovoltaik", "Fenster & Türen"), names().subList(2, 6))
        val added = trades.first { it.id == id }
        assertEquals(5, added.phase)
        assertEquals("planned", added.scheduleState)
        // GV-A4: no dates: one month after the predecessor (Dachdecker ends at 9.5).
        assertEquals(TradeWindow(9.5, 10.5), added.window)
        assertEquals(12, repo.project().phase.total)
        val outbox = db.outbox().all().map { it.rowId }
        assertTrue(outbox.contains(RemoteIds.composite("pnew", id)))
        assertTrue("follower renumbered and queued", outbox.contains("pnew.windows"))
    }

    @Test
    fun datesSetTheWindowAndAreStored() = runTest {
        val id = (repo.addTrade("Küche", "landscaping", "2027-06-01", "2027-06-30") as CaptureResult.Ok).id

        val f = fields(id)
        assertEquals("2027-06-01", (f["startDate"] as JsonPrimitive).content)
        assertEquals("2027-06-30", (f["endDate"] as JsonPrimitive).content)
        val window = FixtureJson.decodeFromJsonElement(TradeWindow.serializer(), f["window"]!!)
        assertEquals(15.0, window.startMonth, 0.0)
        assertEquals(15.0 + 29.0 / 30, window.endMonth, 1e-9)
        assertEquals("Küche", names().last())
    }

    @Test
    fun aNameTheProjectHasIsRefused() = runTest {
        val result = repo.addTrade("estrich", null, null, null)

        assertEquals(CaptureResult.Refused(CaptureRefusal.Duplicate), result)
        assertEquals(11, repo.trades().size)
    }

    @Test
    fun theDemoProjectStaysAsItIs() = runTest {
        repo.setActiveProject("musterweg-12")

        assertTrue(repo.addTrade("Photovoltaik", null, null, null) is CaptureResult.Refused)
    }

    @Test
    fun theTradeOfTheCurrentPhaseCanGoAndThePhaseMovesOn() = runTest {
        assertEquals("earthworks", repo.project().phase.tradeId)

        assertEquals(CaptureResult.Ok("earthworks"), repo.deleteTrade("earthworks"))

        val project = repo.project()
        assertEquals("shell", project.phase.tradeId)
        assertEquals(10, project.phase.total)
        assertEquals((1..10).toList(), repo.trades().map { it.phase })
        assertFalse(repo.trades().any { it.id == "earthworks" })
        assertEquals(listOf("earthworks" to "Erdarbeiten"), repo.deletedTrades())
    }

    @Test
    fun choosingADeletedTradeBringsItBackWithItsData() = runTest {
        repo.saveTradeDates("screed", TradeDates("2027-02-01", null, null, showInSchedule = true, remind = true))
        repo.deleteTrade("screed")
        assertEquals("Estrich", repo.tradeSuggestions().first())

        val result = repo.addTrade("Estrich", "plumbing", null, null)

        assertEquals(CaptureResult.Ok("screed"), result)
        val screed = repo.trades().first { it.id == "screed" }
        assertEquals(8, screed.phase)
        assertEquals("2027-02-01", (fields("screed")["startDate"] as JsonPrimitive).content)
        assertTrue(repo.deletedTrades().isEmpty())
        assertEquals(1, db.records().list(SyncTable.Trades.id, "pnew").count { (Converters.stringToFields(it.fields)["id"] as JsonPrimitive).content == "screed" })
    }

    @Test
    fun suggestionsAreDeletedThenMissingStandardThenTheExtraTrades() = runTest {
        repo.deleteTrade("tiles")
        repo.addTrade("Photovoltaik", null, null, null)

        assertEquals(listOf("Fliesen", "Trockenbau", "Bodenleger", "Gerüstbau", "Küche", "Treppe"), repo.tradeSuggestions())
    }

    @Test
    fun aDeletedTradeDropsOutOfTheCostsAndItsOffersStay() = runTest {
        repo.setFinalPrice("tiles", 1_200_000)
        assertEquals(1_200_000, CostModel.summary(repo.costInputs()).paidCents)

        repo.deleteTrade("tiles")

        val summary = CostModel.summary(repo.costInputs())
        assertFalse(summary.trades.any { it.tradeId == "tiles" })
        assertEquals(0, summary.paidCents)
    }
}
