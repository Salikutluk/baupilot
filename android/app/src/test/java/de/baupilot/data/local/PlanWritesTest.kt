package de.baupilot.data.local

import androidx.room.Room
import de.baupilot.capture.CaptureResult
import de.baupilot.capture.FileStore
import de.baupilot.data.FixtureJson
import de.baupilot.data.TradeWindow
import de.baupilot.schedule.PlanShift
import de.baupilot.sync.StampClock
import de.baupilot.sync.SyncTable
import java.io.File
import java.time.Clock
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneOffset
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

/** docs/gewerk-erledigt.md: „Als erledigt markieren“, „Wieder öffnen“, „Termine bearbeiten“ and „Plan anpassen“. */
@RunWith(RobolectricTestRunner::class)
class PlanWritesTest {
    @get:Rule
    val tmp = TemporaryFolder()

    private val fixture: String = File(System.getProperty("baupilot.repoRoot"), "fixtures/baupilot.json").readText()
    private val clock: Clock = Clock.fixed(Instant.parse("2026-12-18T09:00:00Z"), ZoneOffset.UTC)
    private val today = LocalDate.of(2026, 12, 18)
    private val start = 2026 * 12 + 2
    private lateinit var db: BaupilotDatabase
    private lateinit var repo: LocalRepository

    @Before
    fun setUp() = runTest {
        db = Room.inMemoryDatabaseBuilder(RuntimeEnvironment.getApplication(), BaupilotDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        repo = LocalRepository(db, { fixture }, FileStore(tmp.newFolder()), StampClock(clock, "device") { 0L }, clock) {}
        repo.ensureSeeded()
        // The fixture's windows count from März 2026, like this project's Baubeginn.
        repo.createProject("pnew", NewProject("Haus", "Weg 1", "März 2026", "Massiv"), "user", "bauherr")
    }

    @After
    fun tearDown() = db.close()

    private suspend fun fields(tradeId: String): JsonObject =
        db.records().list(SyncTable.Trades.id, "pnew").map { Converters.stringToFields(it.fields) }
            .first { (it["id"] as JsonPrimitive).content == tradeId }

    private suspend fun window(tradeId: String): TradeWindow =
        FixtureJson.decodeFromJsonElement(TradeWindow.serializer(), fields(tradeId)["window"]!!)

    private fun JsonObject.text(key: String) = (this[key] as? JsonPrimitive)?.takeIf { it.isString }?.content

    @Test
    fun markingDoneEarlyEndsTodayAndAsksToPullTheFollowersForward() = runTest {
        val plan = repo.markTradeDone("screed")

        // Estrich ended on 01.04.2027 (window 13.0): 104 days earlier; Fliesen, Maler, Außenanlagen follow.
        assertTrue(plan.result is CaptureResult.Ok)
        assertEquals(-104, plan.days)
        assertEquals("2026-12-18", plan.end)
        val f = fields("screed")
        assertEquals("done", f.text("scheduleState"))
        assertEquals("2026-12-18", f.text("endDate"))
        assertNull(f.text("startDate"))
        val w = window("screed")
        assertEquals(today, PlanShift.date(start, w.endMonth))
        assertEquals(w.endMonth, w.startMonth, 0.0)
        val screed = repo.trades().first { it.id == "screed" }
        assertEquals("Erledigt", screed.statusLabel)
        assertEquals(9, repo.project().phase.progressPercent)
        assertEquals("earthworks", repo.project().phase.tradeId)
        assertTrue("queued", db.outbox().all().any { it.rowId == "pnew.screed" })
    }

    @Test
    fun movingTheFollowersShiftsWindowsAndDatesOfOpenLaterTradesOnly() = runTest {
        repo.saveTradeDates("tiles", TradeDates("2027-01-20", null, "2027-05-03", true, true))
        repo.markTradeDone("screed")
        val before = listOf("tiles", "painting", "landscaping", "plumbing").associateWith { window(it) }

        assertTrue(repo.shiftFollowingTrades("screed", -104) is CaptureResult.Ok)

        for (id in listOf("tiles", "painting", "landscaping")) {
            assertEquals(id, PlanShift.date(start, before.getValue(id).endMonth).minusDays(104), PlanShift.date(start, window(id).endMonth))
        }
        assertEquals("2026-10-08", fields("tiles").text("startDate"))
        assertEquals("2027-01-19", fields("tiles").text("acceptanceDate"))
        assertEquals(before.getValue("plumbing"), window("plumbing"))
    }

    @Test
    fun aLaterEndInTermineAsksToMoveTheFollowers() = runTest {
        val plan = repo.saveTradeDates("electrical", TradeDates(null, "2027-03-15", null, true, true))

        // Elektro ended on 01.03.2027 (window 12.0); now 14 days later.
        assertEquals(14, plan.days)
        assertEquals("2027-03-15", plan.end)
        assertEquals(LocalDate.of(2027, 3, 15), PlanShift.date(start, window("electrical").endMonth))
        assertEquals(10.1, window("electrical").startMonth, 0.0)
        // The same end again moves nothing.
        assertEquals(0, repo.saveTradeDates("electrical", TradeDates(null, "2027-03-15", null, true, true)).days)
    }

    @Test
    fun reopeningKeepsTheDates() = runTest {
        repo.markTradeDone("screed")
        assertTrue(repo.reopenTrade("screed") is CaptureResult.Ok)
        assertEquals("running", fields("screed").text("scheduleState"))
        assertEquals("2026-12-18", fields("screed").text("endDate"))
        repo.markTradeDone("landscaping")
        repo.reopenTrade("landscaping")
        assertEquals("running", fields("landscaping").text("scheduleState"))
    }

    @Test
    fun theLastTradeAsksNothingAndTheDemoProjectIsNotChanged() = runTest {
        assertEquals(0, repo.markTradeDone("landscaping").days)
        repo.setActiveProject("musterweg-12")
        assertTrue(repo.markTradeDone("screed").result is CaptureResult.Refused)
    }
}
