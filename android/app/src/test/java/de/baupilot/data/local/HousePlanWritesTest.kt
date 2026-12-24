package de.baupilot.data.local

import androidx.room.Room
import de.baupilot.app.HouseAnswers
import de.baupilot.app.ProjectChecklists
import de.baupilot.capture.CaptureRefusal
import de.baupilot.capture.CaptureResult
import de.baupilot.capture.FileStore
import de.baupilot.data.CostModel
import de.baupilot.data.Offer
import de.baupilot.data.TradeWindow
import de.baupilot.sync.StampClock
import de.baupilot.sync.SyncTable
import java.io.File
import java.time.Clock
import java.time.Instant
import java.time.ZoneOffset
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.jsonObject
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

/** docs/haus-fragen.md: „Zeitplan übernehmen“ writes the plan; optional trades and `projects.basement`. */
@RunWith(RobolectricTestRunner::class)
class HousePlanWritesTest {
    @get:Rule
    val tmp = TemporaryFolder()

    private val root = File(System.getProperty("baupilot.repoRoot"))
    private val fixture: String = File(root, "fixtures/baupilot.json").readText()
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
        db.outbox().deleteForProject("pnew")
    }

    @After
    fun tearDown() = db.close()

    @Test
    fun applyingWritesTheSamplePlanInOneGo() = runTest {
        assertTrue(repo.applyHousePlan(HouseAnswers.SAMPLE) is CaptureResult.Ok)

        val trades = repo.trades()
        assertEquals(
            listOf(
                "Rohbau", "Zimmerer", "Dachdecker", "Photovoltaik", "Fenster & Türen", "Elektro", "Sanitär & Heizung", "Estrich",
                "Fliesen", "Maler", "Bodenleger", "Außenanlagen",
            ),
            trades.map { it.name },
        )
        assertEquals((1..12).toList(), trades.map { it.phase })
        assertEquals(TradeWindow(0.0, 6.5), trades.first { it.name == "Rohbau" }.window)
        val pv = trades.first { it.name == "Photovoltaik" }
        assertTrue(pv.id.startsWith("t_"))
        assertEquals(TradeWindow(8.0, 9.0), pv.window)
        assertEquals(setOf(pv.id, trades.first { it.name == "Bodenleger" }.id), repo.optionalTrades())
        assertEquals("no", repo.basement())
        // Erdarbeiten is a tombstone that „Gewerk hinzufügen“ offers first.
        assertEquals(listOf("earthworks" to "Erdarbeiten"), repo.deletedTrades())
        val queued = db.outbox().all().map { it.rowId }.toSet()
        assertTrue(queued.containsAll(setOf("pnew.earthworks", "pnew.shell", "pnew.${pv.id}", "pnew")))
        // Phase n von N counts the 10 fixed trades only.
        assertEquals(10, repo.project().phase.total)
        assertEquals("shell", repo.project().phase.tradeId)
    }

    @Test
    fun onlyChangedRowsAreWritten() = runTest {
        repo.applyHousePlan(HouseAnswers(basement = 0, roof = 0, pv = 1))

        // Only the project row (basement „yes“): every trade keeps phase, window and optional.
        assertEquals(listOf("pnew"), db.outbox().all().map { it.rowId })
        assertEquals("yes", repo.basement())
        assertEquals(11, repo.trades().size)
    }

    @Test
    fun skippingWritesNothing() = runTest {
        // „Überspringen“ calls no write; the created project is the standard plan without a basement answer.
        assertEquals(11, repo.trades().size)
        assertEquals("", repo.basement())
        assertEquals(emptySet<String>(), repo.optionalTrades())
        assertTrue(db.outbox().all().isEmpty())
    }

    @Test
    fun optionalTradesLeavePhaseProgressAndForecast() = runTest {
        val before = repo.project().phase
        assertEquals(1, before.current)
        assertEquals(11, before.total)
        insertOffer("o1", "earthworks", "9.000 €")
        insertOffer("o2", "shell", "100.000 €")
        assertEquals(10_900_000, CostModel.summary(repo.costInputs()).cheapestCents)

        assertTrue(repo.setTradeOptional("earthworks", true) is CaptureResult.Ok)

        val phase = repo.project().phase
        assertEquals(10, phase.total)
        assertEquals("shell", phase.tradeId)
        assertEquals(1, phase.current)
        val summary = CostModel.summary(repo.costInputs())
        assertEquals(10_000_000, summary.cheapestCents)
        assertFalse(summary.trades.any { it.tradeId == "earthworks" })
        // Offers stay with the trade.
        assertEquals(1, repo.offers("earthworks").size)

        repo.setTradeOptional("earthworks", false)
        assertEquals(11, repo.project().phase.total)
        assertEquals(emptySet<String>(), repo.optionalTrades())
    }

    @Test
    fun theDemoRefusesBothWrites() = runTest {
        repo.setActiveProject("musterweg-12")
        assertEquals(CaptureResult.Refused(CaptureRefusal.UnknownProject), repo.setTradeOptional("screed", true))
        assertEquals(CaptureResult.Refused(CaptureRefusal.UnknownProject), repo.applyHousePlan(HouseAnswers.SAMPLE))
        assertEquals(emptySet<String>(), repo.optionalTrades())
    }

    @Test
    fun noBasementDropsTheSealingCheck() {
        val lists = ProjectChecklists.parse(File(root, "fixtures/project-checklists.json").readText())
        assertTrue(lists.trades.getValue("shell").any { it.id == "basementSealing" })
        val without = lists.withoutBasement()
        assertFalse(without.trades.getValue("shell").any { it.id == "basementSealing" })
        assertEquals(lists.trades.getValue("shell").size - 1, without.trades.getValue("shell").size)
        assertEquals(lists.trades - "shell", without.trades - "shell")
    }

    private suspend fun insertOffer(id: String, tradeId: String, price: String) {
        val offer = Offer(id, tradeId, "Firma $id", price, best = false, pending = false, meta = de.baupilot.data.PlatformText("Angebot", "Angebot"))
        val record = de.baupilot.data.FixtureJson.encodeToJsonElement(Offer.serializer(), offer).jsonObject
        db.records().upsert(
            Converters.toEntity(de.baupilot.sync.SyncRecord(SyncTable.Offers, "pnew.$id", "pnew", 0, record, emptyMap(), deleted = false)),
        )
    }
}
