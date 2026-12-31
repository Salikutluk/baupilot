package de.baupilot.data.local

import androidx.room.Room
import de.baupilot.app.HouseAnswers
import de.baupilot.app.HouseQuestions
import de.baupilot.app.Provider
import de.baupilot.capture.CaptureResult
import de.baupilot.capture.FileStore
import de.baupilot.data.CostKind
import de.baupilot.data.CostModel
import de.baupilot.data.Offer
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
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

/** docs/ux-review-4.md UX4-A: „Zeitplan übernehmen“ of a Fertighaus writes the Hausanbieter and its awards. */
@RunWith(RobolectricTestRunner::class)
class HausanbieterWritesTest {
    @get:Rule
    val tmp = TemporaryFolder()

    private val root = File(System.getProperty("baupilot.repoRoot"))
    private val fixture: String = File(root, "fixtures/baupilot.json").readText()
    private val clock: Clock = Clock.fixed(Instant.parse("2026-12-30T09:00:00Z"), ZoneOffset.UTC)
    private lateinit var db: BaupilotDatabase
    private lateinit var repo: LocalRepository

    /** Technikfertig, the sample answers otherwise. */
    private val technik = HouseAnswers.SAMPLE.copy(prefab = 1)

    @Before
    fun setUp() = runTest {
        db = Room.inMemoryDatabaseBuilder(RuntimeEnvironment.getApplication(), BaupilotDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        repo = LocalRepository(db, { fixture }, FileStore(tmp.newFolder()), StampClock(clock, "device") { 0L }, clock) {}
        repo.ensureSeeded()
        repo.createProject("pnew", NewProject("Haus", "Weg 1", "März 2027", "Fertighaus"), "user", "bauherr")
        db.outbox().deleteForProject("pnew")
    }

    @After
    fun tearDown() = db.close()

    private suspend fun houseOffers() = repo.offers(null).filter { it.meta.value == HouseQuestions.PROVIDER }

    @Test
    fun applyingAwardsEveryTradeOfTheStageToOneHausanbieter() = runTest {
        assertEquals(HouseQuestions.PREFAB_CONSTRUCTION, repo.construction())
        assertTrue(repo.applyHousePlan(technik) is CaptureResult.Ok)

        val trades = repo.trades()
        assertEquals("Bodenplatte", trades.first().name)
        val firms = repo.firms()
        assertEquals(listOf(Provider.NAME), firms.map { it.name })
        val provider = repo.provider()!!
        assertEquals(firms.single().id, provider.firmId)
        val names = trades.associate { it.id to it.name }
        assertEquals(
            setOf("Rohbau", "Zimmerer", "Dachdecker", "Fenster & Türen", "Elektro", "Sanitär & Heizung"),
            provider.trades.map { names.getValue(it) }.toSet(),
        )
        val offers = houseOffers()
        assertEquals(6, offers.size)
        assertTrue(offers.all { it.price.isEmpty() && it.firm == Provider.NAME && it.firmId == provider.firmId })
        // Awarded: „Beauftragt“, the firm listed, no mail queued.
        assertEquals(provider.trades.associateWith { Provider.NAME }, repo.awardedFirms())
        assertTrue(provider.trades.all { id -> trades.first { it.id == id }.statusLabel == "Beauftragt" })
        assertEquals("Angebote einholen", trades.first { it.name == "Estrich" }.statusLabel)
        assertTrue(db.records().list(SyncTable.Outgoing.id, "pnew").isEmpty())
        // The firm's trade is the first one over the Hausanbieter (Rohbau).
        val firmRow = db.records().list(SyncTable.Firms.id, "pnew").single()
        assertEquals(
            trades.first { it.name == "Rohbau" }.id,
            de.baupilot.data.local.Converters.stringToFields(firmRow.fields)["tradeId"]?.toString()?.trim('"'),
        )
    }

    @Test
    fun applyingAgainAddsNoSecondHausanbieterAndKeepsProtectedTrades() = runTest {
        insertOffer("o1", "electrical", "8.000 €")
        repo.applyHousePlan(technik)
        // Elektro already had an offer (OB-35d): it stays without the Hausanbieter.
        val offers = houseOffers()
        assertEquals(5, offers.size)
        assertTrue(offers.none { it.tradeId == "electrical" })

        repo.saveProvider("Musterhaus GmbH", "Frau Muster", "", "")
        repo.applyHousePlan(technik.copy(prefab = 3))
        assertEquals(1, repo.firms().size)
        val again = houseOffers()
        // Schlüsselfertig adds Estrich, Fliesen, Maler, Bodenleger (optional, in the plan); the five stay once each.
        assertEquals(again.size, again.map { it.tradeId }.toSet().size)
        assertEquals(9, again.size)
        assertTrue(again.all { it.firm == "Musterhaus GmbH" })
    }

    @Test
    fun savingTheHausanbieterRenamesItsOffers() = runTest {
        repo.applyHousePlan(technik)
        assertTrue(repo.saveProvider("Musterhaus GmbH", "Frau Muster", "info@musterhaus.example", "+49 1") is CaptureResult.Ok)
        val provider = repo.provider()!!
        assertEquals(Provider(provider.firmId, "Musterhaus GmbH", "Frau Muster", "info@musterhaus.example", "+49 1", provider.trades, provider.rowId), provider)
        assertTrue(houseOffers().all { it.firm == "Musterhaus GmbH" })
        assertEquals("Musterhaus GmbH", repo.awardedFirms().values.toSet().single())
    }

    @Test
    fun costsCountTheHausanbieterAsAwardedWithoutAFigure() = runTest {
        repo.applyHousePlan(technik)
        val summary = CostModel.summary(repo.costInputs())
        val shell = summary.trades.first { it.name == "Rohbau" }
        assertEquals(CostKind.Open, shell.kind)
        assertNull(shell.cents)
        assertEquals(0L, summary.forecastCents)
        assertTrue("Rohbau" !in summary.missing)
        assertTrue("Estrich" in summary.missing)
    }

    @Test
    fun massivAndTheDemoGetNoHausanbieter() = runTest {
        repo.createProject("pmassiv", NewProject("Haus 2", "Weg 2", "März 2027", "Massiv"), "user", "bauherr")
        repo.applyHousePlan(technik)
        assertNull(repo.provider())
        assertTrue(repo.firms().isEmpty())
        assertTrue(repo.trades().none { it.name.startsWith("Bodenplatte") })
        repo.setActiveProject("musterweg-12")
        assertNull(repo.provider())
        assertEquals("", repo.construction())
    }

    private suspend fun insertOffer(id: String, tradeId: String, price: String) {
        val offer = Offer(id, tradeId, "Firma $id", price, best = false, pending = false, meta = de.baupilot.data.PlatformText("Angebot", "Angebot"))
        val record = de.baupilot.data.FixtureJson.encodeToJsonElement(Offer.serializer(), offer).jsonObject
        db.records().upsert(
            Converters.toEntity(de.baupilot.sync.SyncRecord(SyncTable.Offers, "pnew.$id", "pnew", 0, record, emptyMap(), deleted = false)),
        )
    }
}
