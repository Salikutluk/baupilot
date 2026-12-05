package de.baupilot.sync

import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonPrimitive
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** S2: the request body and the answer of `merge-row` (backend/appwrite/functions/merge-row). */
class MergeRowCodecTest {
    @Test
    fun theStoredRowBecomesTheBodyAndTheMergedRowComesBack() {
        val spec = SyncSchema.tables.getValue(SyncTable.Defects)
        val row = RemoteRow("d1", "p1", 3, kotlinx.serialization.json.JsonObject(mapOf("title" to JsonPrimitive("Riss"))),
            mapOf("title" to FieldStamp(5, "devA")), false, null)
        val json = MergeRowCodec.toJson(RowCodec.toData(row, spec))
        assertEquals(JsonPrimitive("p1"), json["projectId"])
        assertEquals(JsonPrimitive(3L), json["sortKey"])
        assertEquals(JsonPrimitive("""{"title":{"at":5,"by":"devA"}}"""), json["stamps"])
        assertEquals(JsonNull, json["description"])

        val answer = """{"ok":true,"row":${json}}"""
        val back = MergeRowCodec.mergedRow(answer)!!
        assertEquals(row, RowCodec.fromData("d1", back, null, spec))
    }

    @Test
    fun aRefusalOrGarbageIsNull() {
        assertNull(MergeRowCodec.mergedRow("""{"ok":false,"error":"forbidden"}"""))
        assertNull(MergeRowCodec.mergedRow("""{"ok":true}"""))
        assertNull(MergeRowCodec.mergedRow("not json"))
        assertNull(MergeRowCodec.mergedRow("[]"))
    }
}
