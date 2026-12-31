package de.baupilot.data.local

import androidx.room.Room
import de.baupilot.capture.CaptureResult
import de.baupilot.capture.FileStore
import de.baupilot.data.BudgetRecord
import de.baupilot.data.CostKind
import de.baupilot.data.CostModel
import de.baupilot.data.ExpenseRecord
import de.baupilot.data.FundingRecord
import de.baupilot.data.InvoiceSave
import de.baupilot.data.InvoiceTarget
import de.baupilot.data.PaymentRecord
import de.baupilot.data.PaymentSplit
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
        assertTrue(id.startsWith("ex_") && id.length <= 36)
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
        assertTrue(id.startsWith("pm_") && id.length <= 36)
        assertEquals(listOf(PaymentRecord(id, "windows", "Anzahlung", 3000, null, "2026-10-02")), repo.costInputs().payments)

        repo.savePayment(PaymentRecord(id, "windows", "Anzahlung", amountCents = 500000), "user")
        assertEquals(PaymentRecord(id, "windows", "Anzahlung", null, 500000, null), repo.costInputs().payments.single())

        repo.deletePayment(id)
        assertTrue(repo.costInputs().payments.isEmpty())
        assertEquals(listOf(true), db.records().list(SyncTable.Payments.id, "pnew").map { it.deleted })
        assertTrue(repo.deletePayment("gibt-es-nicht") is CaptureResult.Refused)
    }

    /** docs/rechnungen.md: screens 71/72 assign an invoice, mark it paid with a split, move it and mark it open again. */
    @Test
    fun invoicesAreAssignedPaidAndMoved() = runTest {
        val doc = (repo.importDocument(pdf, de.baupilot.capture.ImportRequest("windows", "invoice")) as CaptureResult.Ok).id
        val open = (repo.savePayment(PaymentRecord("", "windows", "Nach Abnahme", amountCents = 1104000), "user") as CaptureResult.Ok).id
        val read = de.baupilot.data.DocumentSuggestion(invoiceNumber = "R-118", invoiceDate = "2026-12-08")
        repo.saveInvoice(InvoiceSave("windows", InvoiceTarget.Payment(open), doc, 1840000, read = read), "user")
        assertEquals(PaymentRecord(open, "windows", "Nach Abnahme", null, 1104000, null, doc, 1840000), repo.costInputs().payments.single())
        assertEquals(listOf("offen", "R-118", "2026-12-08", "18.400 €"), docFields(doc, "statusLabel", "invoiceNumber", "invoiceDate", "amount"))

        val splits = listOf(PaymentSplit("fund-own", 920000), PaymentSplit("fund-loan", 920000))
        repo.saveInvoice(InvoiceSave("windows", InvoiceTarget.Payment(open), doc, 1840000, paid = true, paidAt = "2026-12-26", splits = splits), "user")
        assertEquals(PaymentRecord(open, "windows", "Nach Abnahme", null, 1104000, "2026-12-26", doc, 1840000, splits), repo.costInputs().payments.single())
        assertEquals(listOf("bezahlt"), docFields(doc, "statusLabel"))

        // „Neuer Abschlag“: the old installment loses the invoice, a fixed one with the invoice amount takes it (open: „Nur sichern“).
        repo.saveInvoice(InvoiceSave("windows", InvoiceTarget.New, doc, 1840000, title = "2. Abschlagsrechnung"), "user")
        val (old, new) = repo.costInputs().payments.partition { it.id == open }
        assertEquals(null, old.single().documentId)
        // RE-A13: it was paid through this invoice, so it is open again and loses its split.
        assertNull(old.single().paidAt)
        assertNull(old.single().splits)
        assertNull(old.single().invoiceCents)
        assertEquals(PaymentRecord(new.single().id, "windows", "2. Abschlagsrechnung", null, 1840000, null, doc, 1840000), new.single())
        assertEquals(listOf("offen"), docFields(doc, "statusLabel"))

        // A paid final invoice: the Schlusszahlung with the rest, and the trade's final price; marked open again both go.
        repo.saveInvoice(InvoiceSave("windows", InvoiceTarget.Final, doc, 3795000, restCents = 1219000, paid = true, paidAt = "2026-12-26"), "user")
        val final = repo.costInputs().payments.single { it.documentId == doc }
        assertEquals(PaymentRecord(final.id, "windows", "Schlusszahlung", null, 1219000, "2026-12-26", doc, 1219000), final)
        assertEquals(3795000L, repo.costInputs().finalPrices["windows"])
        assertEquals(setOf(doc), repo.finalInvoices())
        repo.saveInvoice(InvoiceSave("windows", InvoiceTarget.Final, doc, 3795000, restCents = 1219000, paid = false), "user")
        assertNull(repo.costInputs().finalPrices["windows"])
        assertNull(repo.costInputs().payments.single { it.id == final.id }.paidAt)
    }

    /**
     * docs/ux-review-2-scannen.md SC-4/SC-5/SC-D1: the drafted receipt is filed with the expense (one invoice document,
     * its upload into `pdfs`, `documentId`); removing it later only unlinks, the document stays.
     */
    @Test
    fun aReceiptIsFiledWithTheExpenseAndOnlyUnlinked() = runTest {
        val before = db.outbox().all().size
        val id = (repo.saveExpense(ExpenseRecord("", "Fliesenkleber und Silikon", "Bauhaus", 8640, "2026-12-12", "tiles"), "user", pdf) as CaptureResult.Ok).id
        val expense = repo.costInputs().expenses.single()
        val doc = expense.receiptId!!
        assertEquals(listOf("invoice", "tiles", "Beleg · Fliesenkleber und Silikon"), docFields(doc, "kind", "tradeId", "title"))
        val ops = db.outbox().all().drop(before).map {
            if (it.kind == OutboxKind.UPLOAD_FILE) {
                "UPLOAD " + kotlinx.serialization.json.Json.parseToJsonElement(it.payload).let { p ->
                    (p as kotlinx.serialization.json.JsonObject).getValue("bucket").let { b -> (b as kotlinx.serialization.json.JsonPrimitive).content }
                } + "/" + it.rowId
            } else {
                "${it.kind} ${it.tableId}/${it.rowId}"
            }
        }
        assertEquals(listOf("UPLOAD pdfs/$doc", "UPSERT documents/$doc", "UPSERT expenses/$id"), ops)
        assertEquals(doc, repo.documentFile(doc)?.nameWithoutExtension)

        // Edited without touching the receipt: the link stays.
        repo.saveExpense(expense.copy(documentId = null, amountCents = 9000), "user")
        assertEquals(doc, repo.costInputs().expenses.single().receiptId)

        // „Beleg entfernen“ + „Sichern“: only the link goes.
        repo.saveExpense(expense.copy(documentId = ""), "user")
        assertNull(repo.costInputs().expenses.single().receiptId)
        assertEquals(false, db.records().get(SyncTable.Documents.id, doc)!!.deleted)
        repo.deleteExpense(id)
        assertEquals(false, db.records().get(SyncTable.Documents.id, doc)!!.deleted)
    }

    /** SC-5: a receipt that is no PDF refuses the whole save; nothing is written. */
    @Test
    fun aRefusedReceiptWritesNothing() = runTest {
        val text = object : de.baupilot.capture.ImportSource {
            override val displayName: String? = null
            override fun open(): java.io.InputStream = "hello".toByteArray().inputStream()
        }
        val result = repo.saveExpense(ExpenseRecord("", "Kabel", null, 4000, "2026-12-17", null), "user", text)
        assertEquals(CaptureResult.Refused(de.baupilot.capture.CaptureRefusal.NotPdf), result)
        assertTrue(repo.costInputs().expenses.isEmpty())
        assertTrue(db.records().list(SyncTable.Documents.id, "pnew").isEmpty())
    }

    /** SC-5: a scanned or photographed document is titled „Scan TT.MM.JJJJ“ / „Foto TT.MM.JJJJ“ (Europe/Berlin). */
    @Test
    fun scanAndPhotoImportsAreTitledWithTheDay() = runTest {
        val scan = (repo.importDocument(pdf, de.baupilot.capture.ImportRequest(null, "plan", "Scan")) as CaptureResult.Ok).id
        val photo = (repo.importDocument(pdf, de.baupilot.capture.ImportRequest(null, "plan", "Foto")) as CaptureResult.Ok).id
        assertEquals(listOf("Scan 18.12.2026"), docFields(scan, "title"))
        assertEquals(listOf("Foto 18.12.2026"), docFields(photo, "title"))
    }

    /** RE-A14: the Dokumente meta of an assigned invoice ends in its status. */
    @Test
    fun invoiceMetaShowsTheStatus() {
        assertEquals("Fenster & Türen · 08.12. · bezahlt", de.baupilot.app.invoiceMeta("Fenster & Türen · 08.12. · offen", paid = true))
        assertEquals("PDF · 18.12.2026 · offen", de.baupilot.app.invoiceMeta("PDF · 18.12.2026", paid = false))
        assertEquals("bezahlt", de.baupilot.app.invoiceMeta("", paid = true))
    }

    /** docs/rechnungen.md: an installment marked open on screen 62 loses its split. */
    @Test
    fun openPaymentHasNoSplit() = runTest {
        val id = (repo.savePayment(PaymentRecord("", "windows", "Anzahlung", amountCents = 1000, paidAt = "2026-10-02", splits = listOf(PaymentSplit("a", 1000))), "user") as CaptureResult.Ok).id
        assertEquals(listOf(PaymentSplit("a", 1000)), repo.costInputs().payments.single().splits)
        repo.savePayment(PaymentRecord(id, "windows", "Anzahlung", amountCents = 1000), "user")
        assertNull(repo.costInputs().payments.single().splits)
    }

    private val pdf = object : de.baupilot.capture.ImportSource {
        override val displayName: String? = "Rechnung.pdf"
        override fun open(): java.io.InputStream = "%PDF-1.7 hello".toByteArray().inputStream()
    }

    private suspend fun docFields(id: String, vararg keys: String): List<String?> {
        val fields = Converters.stringToFields(db.records().get(SyncTable.Documents.id, id)!!.fields)
        return keys.map { (fields[it] as? kotlinx.serialization.json.JsonPrimitive)?.content }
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
        assertTrue(id.startsWith("fu_") && id.length <= 36)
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
