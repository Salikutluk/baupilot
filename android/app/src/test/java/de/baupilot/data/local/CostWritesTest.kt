package de.baupilot.data.local

import androidx.room.Room
import de.baupilot.capture.CaptureResult
import de.baupilot.capture.FileStore
import de.baupilot.data.BudgetRecord
import de.baupilot.data.CostKind
import de.baupilot.data.CostModel
import de.baupilot.data.ExpenseRecord
import de.baupilot.data.FundingRecord
import de.baupilot.data.PaymentRecord
import de.baupilot.sync.StampClock
import de.baupilot.sync.SyncTable
import java.io.File
import java.time.Clock
import java.time.Instant
import java.time.ZoneOffset
import kotlinx.coroutines.test.runTest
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

/** docs/kosten-endpreis.md: Endpreis, Ausgaben and Budget of a real project, written locally and queued. */
@RunWith(RobolectricTestRunner::class)
class CostWritesTest {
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

    @Test
    fun newProjectStartsWithoutCosts() = runTest {
        val summary = CostModel.summary(repo.costInputs())
        assertEquals(0L, summary.paidCents)
        assertTrue(summary.sources.isEmpty())
        assertTrue(summary.trades.all { it.kind == CostKind.Missing })
    }

    /** docs/eigenleistung.md: the switch and the estimate go onto the trade row; switching back clears the estimate. */
    @Test
    fun selfPerformedIsStoredAndCanBeUndone() = runTest {
        assertTrue(repo.setSelfPerformed("electrical", true, 250000) is CaptureResult.Ok)
        assertEquals(mapOf("electrical" to 250000L), repo.costInputs().selfTrades)
        assertTrue(repo.saveExpense(ExpenseRecord("", "Kabel", "OBI", 4000, "2026-12-17", "electrical"), "user") is CaptureResult.Ok)
        val summary = CostModel.summary(repo.costInputs())
        val trade = summary.trades.first { it.tradeId == "electrical" }
        assertEquals(CostKind.Self, trade.kind)
        assertEquals(4000L, trade.materialCents)
        assertEquals(246000L, summary.selfOpenCents)

        assertTrue(repo.setSelfPerformed("electrical", true, null) is CaptureResult.Ok)
        assertEquals(mapOf<String, Long?>("electrical" to null), repo.costInputs().selfTrades)
        assertTrue(repo.setSelfPerformed("electrical", false, 1) is CaptureResult.Ok)
        assertTrue(repo.costInputs().selfTrades.isEmpty())
        assertTrue(repo.setSelfPerformed("gibt-es-nicht", true, null) is CaptureResult.Refused)
    }

    @Test
    fun finalPriceIsStoredAndCanBeCleared() = runTest {
        assertTrue(repo.setFinalPrice("windows", 3745000) is CaptureResult.Ok)
        assertEquals(3745000L, repo.costInputs().finalPrices["windows"])
        val trade = CostModel.summary(repo.costInputs()).trades.first { it.tradeId == "windows" }
        assertEquals(CostKind.Paid, trade.kind)

        repo.setFinalPrice("windows", null)
        assertNull(repo.costInputs().finalPrices["windows"])
        assertTrue(repo.setFinalPrice("gibt-es-nicht", 1) is CaptureResult.Refused)
    }

    @Test
    fun expensesAreAddedEditedAndDeleted() = runTest {
        val added = repo.saveExpense(ExpenseRecord("", "Fliesenkleber", "Bauhaus", 8640, "2026-12-12", "tiles"), "user")
        val id = (added as CaptureResult.Ok).id
        assertTrue(id.startsWith("expense_"))
        assertEquals(8640L, CostModel.summary(repo.costInputs()).paidCents)

        repo.saveExpense(ExpenseRecord(id, "Fliesenkleber und Silikon", null, 9000, "2026-12-12", null), "user")
        val edited = repo.costInputs().expenses.single()
        assertEquals("Fliesenkleber und Silikon", edited.title)
        assertNull(edited.vendor)
        assertNull(edited.tradeId)

        repo.deleteExpense(id)
        assertTrue(repo.costInputs().expenses.isEmpty())
        assertEquals(listOf(true), db.records().list(SyncTable.Expenses.id, "pnew").map { it.deleted })
    }

    /** docs/abschlagszahlungen.md: installments are added, edited (percent ↔ fixed, paid ↔ open) and deleted. */
    @Test
    fun paymentsAreAddedEditedAndDeleted() = runTest {
        val added = repo.savePayment(PaymentRecord("", "windows", "Anzahlung", percentBp = 3000, paidAt = "2026-10-02"), "user")
        val id = (added as CaptureResult.Ok).id
        assertTrue(id.startsWith("payment_"))
        assertEquals(listOf(PaymentRecord(id, "windows", "Anzahlung", 3000, null, "2026-10-02")), repo.costInputs().payments)

        repo.savePayment(PaymentRecord(id, "windows", "Anzahlung", amountCents = 500000), "user")
        assertEquals(PaymentRecord(id, "windows", "Anzahlung", null, 500000, null), repo.costInputs().payments.single())

        repo.deletePayment(id)
        assertTrue(repo.costInputs().payments.isEmpty())
        assertEquals(listOf(true), db.records().list(SyncTable.Payments.id, "pnew").map { it.deleted })
        assertTrue(repo.deletePayment("gibt-es-nicht") is CaptureResult.Refused)
    }

    @Test
    fun budgetKeepsOneRow() = runTest {
        repo.saveBudget(BudgetRecord(25000000, 44200000))
        repo.saveBudget(BudgetRecord(26000000, 44200000, 1000000))
        assertEquals(listOf("pnew.budget"), db.records().list(SyncTable.Budget.id, "pnew").map { it.id })
        assertEquals(71200000L, repo.costInputs().budget!!.totalCents)
    }

    /** docs/finanzierung.md: Geldquellen are added, edited and deleted; every write queues all of them again (FI-D6). */
    @Test
    fun fundingIsAddedEditedAndDeleted() = runTest {
        val added = repo.saveFunding(FundingRecord("", "loan", "Sparkasse Baudarlehen", 38000000, true, 345, 0, "2027-02-15"), userId = "user")
        val id = (added as CaptureResult.Ok).id
        assertTrue(id.startsWith("funding_"))
        assertEquals(listOf(FundingRecord(id, "loan", "Sparkasse Baudarlehen", 38000000, true, 345, 0, "2027-02-15")), repo.costInputs().funding)
        val second = (repo.saveFunding(FundingRecord("", "private", "Eltern", 2000000, false), userId = "user") as CaptureResult.Ok).id

        // A kind without loan fields clears them.
        repo.saveFunding(FundingRecord(id, "other", "Sparkasse", 100), userId = "user")
        assertEquals(FundingRecord(id, "other", "Sparkasse", 100), repo.costInputs().funding.first())
        val queued = db.outbox().all().filter { it.tableId == SyncTable.Funding.id }.map { it.rowId }.toSet()
        assertEquals(setOf(id, second), queued)

        repo.saveFunding(null, delete = id, userId = "user")
        assertEquals(listOf(second), repo.costInputs().funding.map { it.id })
    }

    /** FI-D3: the first write turns the old budget row into Geldquellen; the row itself stays (old app versions still read it). */
    @Test
    fun firstWriteMaterializesTheLegacyBudget() = runTest {
        repo.saveBudget(BudgetRecord(25000000, 44200000))
        val legacy = CostModel.summary(repo.costInputs())
        assertEquals(listOf("pnew.funding-own", "pnew.funding-loan"), legacy.sources.map { it.id })
        assertTrue(legacy.legacy)

        repo.saveFunding(FundingRecord("", "loan", "Nachfinanzierung", 5000000), userId = "user")
        val after = CostModel.summary(repo.costInputs())
        assertEquals(listOf("Eigenkapital", "Bankdarlehen", "Nachfinanzierung"), after.sources.map { it.title })
        assertEquals(false, after.legacy)
        assertEquals(74200000L, after.funding().committedCents)
        assertEquals(null, repo.costInputs().budget)
        val budgetRow = db.records().list(SyncTable.Budget.id, "pnew").single()
        assertTrue(budgetRow.fields.contains("25000000"))
    }

    @Test
    fun deletingEverySourceDoesNotBringTheBudgetBack() = runTest {
        repo.saveBudget(BudgetRecord(25000000, 44200000))
        repo.saveFunding(null, delete = "pnew.funding-own", userId = "user")
        repo.saveFunding(null, delete = "pnew.funding-loan", userId = "user")
        val summary = CostModel.summary(repo.costInputs())
        assertEquals(emptyList<String>(), summary.sources.map { it.id })
        assertEquals(false, summary.legacy)
    }

    @Test
    fun deletingALegacySourceKeepsTheOthers() = runTest {
        repo.saveBudget(BudgetRecord(25000000, 44200000, 100))
        repo.saveFunding(null, delete = "pnew.funding-other", userId = "user")
        assertEquals(listOf("pnew.funding-own", "pnew.funding-loan"), repo.costInputs().funding.map { it.id })
        // Once there are Geldquellen the budget row no longer counts.
        repo.saveBudget(BudgetRecord(1, 0))
        assertEquals(2, repo.costInputs().funding.size)
    }

    @Test
    fun editingALegacySourceKeepsItsId() = runTest {
        repo.saveBudget(BudgetRecord(25000000, 44200000))
        repo.saveFunding(FundingRecord("pnew.funding-loan", "loan", "Sparkasse", 40000000), userId = "user")
        assertEquals(listOf("pnew.funding-own" to 25000000L, "pnew.funding-loan" to 40000000L), repo.costInputs().funding.map { it.id to it.amountCents })
    }
}
