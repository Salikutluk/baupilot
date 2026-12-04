package de.baupilot.app

import de.baupilot.snapshot.TestAppData
import java.time.Instant
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import org.junit.Assert.assertEquals
import org.junit.Assert.assertSame
import org.junit.Test

/** M9 W3, W12–W15, W17: the check models laid over stored step values. Without values they are the fixture. */
class LiveValuesTest {
    private val data = TestAppData.load()
    private val tiles = data.tileChecks.values.single()
    private val paint = data.paintChecks.values.single()
    private val readiness = data.readinessChecks.values.single()
    private val pressure = data.pressureChecks.values.single()
    private val smoke = data.smokeChecks.values.single()

    private fun values(vararg pairs: Pair<String, Any>) = JsonObject(
        pairs.associate { (k, v) ->
            k to when (v) {
                is String -> JsonPrimitive(v)
                is Boolean -> JsonPrimitive(v)
                is List<*> -> JsonArray(v.map { JsonPrimitive(it as String) })
                is Map<*, *> -> JsonObject(v.entries.associate { (d, c) -> d.toString() to JsonPrimitive(c as Int) })
                else -> error("unsupported $v")
            }
        },
    )

    @Test
    fun withoutValuesEveryModelIsTheFixture() {
        assertSame(tiles, LiveValues.tiles(tiles, null))
        assertSame(paint, LiveValues.paint(paint, null))
        assertSame(readiness, LiveValues.readiness(readiness, null, 5))
        assertSame(smoke, LiveValues.smoke(smoke, null))
        // The fixture's own hollow tiles stored again change nothing.
        val fixtureHollow = tiles.tiles.filter { it.hollow }.map { it.id }
        assertSame(tiles, LiveValues.tiles(tiles, values("hollow" to fixtureHollow)))
        assertEquals(6, readiness.nextDay)
    }

    @Test
    fun tilesFollowTheStoredHollowSet() {
        val one = LiveValues.tiles(tiles, values("hollow" to listOf("tile-1")))
        assertEquals(listOf("tile-1"), one.tiles.filter { it.hollow }.map { it.id })
        assertEquals("hohl", one.tiles.first().label)
        assertEquals("Fliese 1: hohl", one.tiles.first().accessibilityLabel)
        assertEquals("Fliese 3", one.tiles[2].accessibilityLabel)
        assertEquals("1 Fliese klingt hohl", one.result)
        assertEquals("0 Fliesen klingen hohl", LiveValues.tiles(tiles, values("hollow" to emptyList<String>())).result)
    }

    @Test
    fun theStoredWallIsTheCurrentOne() {
        val west = LiveValues.paint(paint, values("wall" to "West"))
        assertEquals(listOf(WallState.Done, WallState.Done, WallState.Open, WallState.Now, WallState.Open), west.walls.map { it.state })
        assertSame(paint, LiveValues.paint(paint, values("wall" to "Keller")))
    }

    @Test
    fun storedDaysAreDrawnAndTheActionMovesOn() {
        val model = LiveValues.readiness(readiness, values("days" to mapOf(6 to 34)), 5)
        assertEquals(HeatingBar(54, HeatingBarKind.Recorded), model.chart.bars[5])
        assertEquals("Tag 7 eintragen", model.chart.action)
        assertEquals(8, LiveValues.nextDay(5, mapOf(6 to 34, 7 to 35)))
    }

    @Test
    fun theTimerCountsFromTheStoredStart() {
        val start = Instant.parse("2026-12-18T09:02:00Z")
        val timer = LiveValues.pressureTimer(pressure.timer, start, start.plusSeconds(17 * 60 + 20))
        assertEquals("12:40", timer.remaining)
        assertEquals("Noch 12:40 Min. Prüfzeit", timer.remainingLabel)
        assertEquals("Prüfzeit zu 57 Prozent abgelaufen", timer.accessibilityLabel)
        assertEquals("Start (10:02)", timer.startLabel)
        assertEquals("00:00", LiveValues.pressureTimer(pressure.timer, start, start.plusSeconds(3600)).remaining)
    }

    @Test
    fun theReminderSwitchFollowsTheStoredValue() {
        assertEquals(false, LiveValues.smoke(smoke, values("reminder" to false)).reminderInitiallyOn)
    }

    @Test
    fun alleSixAddsTheUnlistedElementsOfTheFloor() {
        val elements = data.inspectionElements.getValue("windows")
        assertEquals(listOf("F4", "F5", "F6"), elements.floors[0].more.map { it.id })
        assertEquals(listOf("F10", "F11", "F12"), elements.floors[1].more.map { it.id })
        assertEquals(listOf("In Ordnung", "In Ordnung", "In Ordnung"), elements.floors[0].more.map { it.label })
        assertEquals(ElementStatus.Open, elements.floors[1].more.first().status)
    }
}
