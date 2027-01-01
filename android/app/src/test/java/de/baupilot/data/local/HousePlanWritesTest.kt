package de.baupilot.data.local

import de.baupilot.sync.RemoteIds
import androidx.room.Room
import de.baupilot.app.HouseAnswers
import de.baupilot.app.HouseQuestions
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
        assertTrue(queued.containsAll(setOf("pnew.earthworks", "pnew.shell", RemoteIds.composite("pnew", pv.id), "pnew")))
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

    /** docs/ux-review-onboarding.md OB-35d: applying again keeps trades with data and does not duplicate new ones. */
    @Test
    fun applyingAgainKeepsProtectedTradesAndAddsNothingTwice() = runTest {
        assertTrue(repo.applyHousePlan(HouseAnswers.SAMPLE) is CaptureResult.Ok)
        val pv = repo.trades().first { it.name == "Photovoltaik" }.id
        insertOffer("o1", "carpentry", "12.000 €")
        assertEquals(HouseQuestions.KEPT_OFFERS, repo.liveTrades()!!.first { it.id == "carpentry" }.reason)

        // Flachdach would remove Zimmerer; with an offer it stays. PV „Ja“ keeps the same record.
        assertTrue(repo.applyHousePlan(HouseAnswers.SAMPLE.copy(roof = 1, pv = 0)) is CaptureResult.Ok)
        val trades = repo.trades()
        assertTrue(trades.any { it.id == "carpentry" })
        assertEquals(1, trades.count { it.name == "Photovoltaik" })
        assertEquals(pv, trades.first { it.name == "Photovoltaik" }.id)
        assertFalse(pv in repo.optionalTrades())
        assertEquals((1..trades.size).toList(), trades.map { it.phase })

        // PV „Nein“ removes it (no data), „Ja“ brings the same record back.
        repo.applyHousePlan(HouseAnswers.SAMPLE.copy(pv = 1))
        assertFalse(repo.trades().any { it.name == "Photovoltaik" })
        repo.applyHousePlan(HouseAnswers.SAMPLE.copy(pv = 0))
        assertEquals(pv, repo.trades().first { it.name == "Photovoltaik" }.id)
    }

    @Test
    fun theReasonsFollowTheSpecsOrder() = runTest {
        repo.markTradeDone("shell")
        insertOffer("o1", "shell", "1 €")
        insertOffer("o2", "roofing", "1 €")
        val reasons = repo.liveTrades()!!.associate { it.id to it.reason }
        assertEquals(HouseQuestions.KEPT_DONE, reasons["shell"])
        assertEquals(HouseQuestions.KEPT_OFFERS, reasons["roofing"])
        assertEquals(null, reasons["tiles"])
        repo.setActiveProject("musterweg-12")
        assertEquals(null, repo.liveTrades())
    }

    /** OB-36: question 6 marks the earlier trades done without moving dates; OB-41a gets the running one. */
    @Test
    fun questionSixMarksEarlierTradesDone() = runTest {
        val before = repo.trades().associate { it.id to it.window }
        val result = repo.applyHousePlan(HouseAnswers(basement = 0, roof = 0, pv = 1, progress = "windows"))
        assertEquals(CaptureResult.Ok("windows"), result)
        val trades = repo.trades()
        assertEquals(listOf("done", "done", "done", "done", "running"), trades.take(5).map { it.scheduleState })
        assertEquals("planned", trades[5].scheduleState)
        assertEquals(before, trades.associate { it.id to it.window })
        assertEquals("windows", repo.project().phase.tradeId)
        // Without question 6 the first fixed open trade.
        assertEquals(CaptureResult.Ok("windows"), repo.applyHousePlan(HouseAnswers(basement = 0, roof = 0, pv = 1)))
    }

    /** OB-35b: the Zeitplan card until the questions are applied or dismissed, per project, never in the demo. */
    @Test
    fun theCardFlagIsLocalPerProject() = runTest {
        assertTrue(repo.houseQuestionsOpen())
        repo.applyHousePlan(HouseAnswers.SAMPLE)
        assertFalse(repo.houseQuestionsOpen())
        db.outbox().all().forEach { assertFalse(it.rowId.startsWith("houseQuestions")) }

        repo.createProject("psecond", NewProject("Haus 2", "Weg 2", "", "Massiv"), "user", "bauherr")
        assertTrue(repo.houseQuestionsOpen())
        repo.dismissHouseQuestions()
        assertFalse(repo.houseQuestionsOpen())
        repo.setActiveProject("musterweg-12")
        assertFalse(repo.houseQuestionsOpen())
    }

    /** OB-40: the optional trades under the forecast, with the cheapest offer where there is one; none without. */
    @Test
    fun costsNameTheOptionalTradesOutsideTheForecast() = runTest {
        assertEquals(emptyList<Pair<String, Long?>>(), CostModel.summary(repo.costInputs()).optional)
        insertOffer("o1", "landscaping", "12.400 €")
        insertOffer("o2", "landscaping", "15.000 €")
        repo.setTradeOptional("landscaping", true)
        repo.setTradeOptional("carpentry", true)
        val summary = CostModel.summary(repo.costInputs())
        assertEquals(listOf("Zimmerer" to null, "Außenanlagen" to 1_240_000L), summary.optional)
        assertEquals(
            "Optional, nicht eingerechnet: Zimmerer, Außenanlagen ab 12.400 €",
            de.baupilot.screens.ScreenCopy.Costs.optionalLine(summary.optional.map { (n, c) -> n to c?.let(CostModel::sum) }),
        )
    }

    private suspend fun insertOffer(id: String, tradeId: String, price: String) {
        val offer = Offer(id, tradeId, "Firma $id", price, best = false, pending = false, meta = de.baupilot.data.PlatformText("Angebot", "Angebot"))
        val record = de.baupilot.data.FixtureJson.encodeToJsonElement(Offer.serializer(), offer).jsonObject
        db.records().upsert(
            Converters.toEntity(de.baupilot.sync.SyncRecord(SyncTable.Offers, "pnew.$id", "pnew", 0, record, emptyMap(), deleted = false)),
        )
    }
}
