package de.baupilot.sync

import androidx.room.Room
import de.baupilot.data.local.BaupilotDatabase
import de.baupilot.data.local.Converters
import de.baupilot.data.local.OutboxState
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment

/** Rows whose id the server refuses (longer than 36 characters) are renamed, with their references. */
@RunWith(RobolectricTestRunner::class)
class RemoteIdsTest {
    private val pid = "p0123456789abcdef"
    private val hex = "0123456789abcdef0123456789abcdef"
    private val old = FieldStamp(10, "dev")
    private val repair = FieldStamp(99, "dev")
    private lateinit var db: BaupilotDatabase

    @Before
    fun setUp() {
        db = Room.inMemoryDatabaseBuilder(RuntimeEnvironment.getApplication(), BaupilotDatabase::class.java)
            .allowMainThreadQueries()
            .build()
    }

    @After
    fun tearDown() = db.close()

    private suspend fun put(table: SyncTable, id: String, fields: Map<String, kotlinx.serialization.json.JsonElement>) {
        db.records().upsert(
            Converters.toEntity(SyncRecord(table, id, pid, 1, JsonObject(fields), fields.keys.associateWith { old }, false)),
        )
    }

    private suspend fun fields(table: SyncTable, id: String) = db.records().get(table.id, id)?.let { Converters.stringToFields(it.fields) }

    @Test
    fun repairedIdsFitAndAreDeterministic() {
        assertEquals("fm_$hex", RemoteIds.repaired("firm_$hex", pid))
        assertEquals("ex_$hex", RemoteIds.repaired("expense_$hex", pid))
        assertEquals("pm_$hex", RemoteIds.repaired("payment_$hex", pid))
        assertEquals("fu_$hex", RemoteIds.repaired("funding_$hex", pid))
        assertNull(RemoteIds.repaired("of_$hex", pid))
        val trade = RemoteIds.composite(pid, "t_$hex")
        assertEquals(34, trade.length)
        assertEquals(trade, RemoteIds.repaired("$pid.t_$hex", pid))
        assertEquals("$pid.rohbau", RemoteIds.composite(pid, "rohbau"))
    }

    @Test
    fun renamesLongRowsRewritesReferencesAndRequeues() = runTest {
        val firm = "firm_$hex"
        val funding = "funding_$hex"
        val tradeRow = "$pid.t_$hex"
        put(SyncTable.Firms, firm, mapOf("id" to JsonPrimitive(firm), "name" to JsonPrimitive("Hausbau GmbH")))
        put(SyncTable.Offers, "of_1", mapOf("id" to JsonPrimitive("of_1"), "firmId" to JsonPrimitive(firm)))
        put(SyncTable.Funding, funding, mapOf("id" to JsonPrimitive(funding), "kind" to JsonPrimitive("own")))
        val split = JsonArray(listOf(JsonObject(mapOf("fundingId" to JsonPrimitive(funding), "cents" to JsonPrimitive(5)))))
        put(SyncTable.Payments, "pm_1", mapOf("id" to JsonPrimitive("pm_1"), "splits" to split))
        put(SyncTable.Trades, tradeRow, mapOf("id" to JsonPrimitive("t_$hex"), "name" to JsonPrimitive("PV")))
        for ((table, id) in listOf(SyncTable.Firms to firm, SyncTable.Funding to funding, SyncTable.Trades to tradeRow)) {
            db.outbox().enqueueUpsert(table.id, id, pid)
        }
        db.outbox().all().forEach { db.outbox().markFailed(it.seq, "merge-row answered 400") }
        assertTrue(RemoteIds.needed(db))

        assertEquals(3, RemoteIds.repair(db, repair))

        assertNull(db.records().get(SyncTable.Firms.id, firm))
        assertEquals(JsonPrimitive("fm_$hex"), fields(SyncTable.Firms, "fm_$hex")?.get("id"))
        assertEquals(JsonPrimitive("fm_$hex"), fields(SyncTable.Offers, "of_1")?.get("firmId"))
        val offerStamps = Converters.stringToStamps(db.records().get(SyncTable.Offers.id, "of_1")!!.stamps)
        assertEquals(repair, offerStamps["firmId"])
        val splitAfter = JsonArray(listOf(JsonObject(mapOf("fundingId" to JsonPrimitive("fu_$hex"), "cents" to JsonPrimitive(5)))))
        assertEquals(splitAfter, fields(SyncTable.Payments, "pm_1")?.get("splits"))
        assertEquals(JsonPrimitive("t_$hex"), fields(SyncTable.Trades, RemoteIds.composite(pid, "t_$hex"))?.get("id"))

        val ops = db.outbox().all()
        assertTrue(ops.all { it.state == OutboxState.PENDING && it.rowId.length <= 36 })
        assertEquals(setOf("fm_$hex", "fu_$hex", RemoteIds.composite(pid, "t_$hex"), "of_1", "pm_1"), ops.map { it.rowId }.toSet())
        assertFalse(RemoteIds.needed(db))
        assertEquals(0, RemoteIds.repair(db, repair))
    }
}
