package de.baupilot.app

import de.baupilot.screens.ScreenCopy
import java.time.Duration
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.booleanOrNull
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.intOrNull

/**
 * M9 W3, W12–W15: the check screens laid over the `values` stored at their step. Pure; without stored values every
 * function returns its input, so the fixture (and every snapshot) is unchanged.
 */
object LiveValues {
    private val BERLIN: ZoneId = ZoneId.of("Europe/Berlin")
    private val CLOCK = DateTimeFormatter.ofPattern("HH:mm", Locale.GERMANY)
    private val FIXTURE_TIME = Regex("[0-9]{1,2}:[0-9]{2}")

    private fun JsonElement?.text(): String? = (this as? JsonPrimitive)?.takeIf { it.isString }?.contentOrNull

    // ---- W13 Raumprüfung Bad: hollow tiles ----

    /** The stored hollow tile ids, or null when nothing is stored. */
    fun hollowIds(values: JsonObject?): Set<String>? =
        (values?.get("hollow") as? JsonArray)?.mapNotNull { it.text() }?.toSet()

    /**
     * Tiles marked as stored; the result line counts them ("3 Fliesen klingen hohl", "1 Fliese klingt hohl"). The
     * fixture's location note "(vor der Dusche)" belongs to the fixture's two tiles and is dropped once they change.
     */
    fun tiles(model: TileCheckModel, values: JsonObject?): TileCheckModel {
        val hollow = hollowIds(values) ?: return model
        if (hollow == model.tiles.filter { it.hollow }.map { it.id }.toSet()) return model
        val count = hollow.size
        val base = model.result.substringBefore(" (").let { LiveStatus.withNumbers(it, count) }
        val result = if (count == 1) base.replace("Fliesen klingen", "Fliese klingt") else base.replace("Fliese klingt", "Fliesen klingen")
        return model.copy(
            tiles = model.tiles.mapIndexed { index, tile ->
                val isHollow = tile.id in hollow
                val plain = tile.accessibilityLabel.substringBefore(":")
                tile.copy(
                    hollow = isHollow,
                    label = if (isHollow) model.markHint.substringAfterLast(' ') else null,
                    accessibilityLabel = if (isHollow) "$plain: ${model.markHint.substringAfterLast(' ')}" else plain.ifEmpty { "Fliese ${index + 1}" },
                )
            },
            result = result,
        )
    }

    // ---- W14 Raumprüfung Wohnen: the selected wall ----

    /** The wall named in `values.wall` is the current one; a done wall stays done. */
    fun paint(model: PaintCheckModel, values: JsonObject?): PaintCheckModel {
        val wall = values?.get("wall").text() ?: return model
        if (model.walls.none { it.name == wall }) return model
        return model.copy(
            walls = model.walls.map { tab ->
                when {
                    tab.name == wall -> tab.copy(state = WallState.Now)
                    tab.state == WallState.Now -> tab.copy(state = WallState.Open)
                    else -> tab
                }
            },
        )
    }

    // ---- W15 Belegreife: recorded days ----

    /** Stored readings: day number → °C. */
    fun days(values: JsonObject?): Map<Int, Int> =
        (values?.get("days") as? JsonObject)?.mapNotNull { (day, value) ->
            val n = day.toIntOrNull() ?: return@mapNotNull null
            val celsius = (value as? JsonPrimitive)?.intOrNull ?: return@mapNotNull null
            n to celsius
        }?.toMap().orEmpty()

    /** The next day to record after the fixture's recorded days and the stored ones. */
    fun nextDay(fixtureRecorded: Int, stored: Map<Int, Int>): Int = maxOf(fixtureRecorded, stored.keys.maxOrNull() ?: 0) + 1

    /**
     * Stored days are drawn as recorded bars with their own height (`round(value / 45 * 72)`, as the plan bars); the
     * action names the next day. [fixtureRecorded] is the fixture's count of recorded days.
     */
    fun readiness(model: ReadinessCheckModel, values: JsonObject?, fixtureRecorded: Int): ReadinessCheckModel {
        val stored = days(values)
        if (stored.isEmpty()) return model
        val max = ScreenCopy.EsBelegreife.BAR_SCALE_MAX
        val height = ScreenCopy.EsBelegreife.BAR_SCALE_HEIGHT
        val bars = model.chart.bars.mapIndexed { index, bar ->
            val celsius = stored[index + 1] ?: return@mapIndexed bar
            HeatingBar((2 * celsius.coerceIn(0, max) * height + max) / (2 * max), HeatingBarKind.Recorded)
        }
        val next = nextDay(fixtureRecorded, stored).coerceAtMost(bars.size)
        return model.copy(chart = model.chart.copy(bars = bars, action = LiveStatus.withNumbers(model.chart.action, next)))
    }

    // ---- W12 Druckprobe: start time, end reading, timer ----

    fun startedAt(values: JsonObject?): Instant? = values?.get("startedAt").text()?.let {
        try {
            Instant.parse(it)
        } catch (e: java.time.format.DateTimeParseException) {
            null
        }
    }

    fun endReading(values: JsonObject?): String? = values?.get("endBar").text()

    /**
     * The timer at [now] for a test started at [start] that runs [ScreenCopy.SanDruck.TEST_MINUTES]: the ring's elapsed
     * fraction, "mm:ss" left, and the fixture texts with their numbers and times replaced.
     */
    fun pressureTimer(timer: PressureTimer, start: Instant, now: Instant): PressureTimer {
        val total = Duration.ofMinutes(ScreenCopy.SanDruck.TEST_MINUTES)
        val elapsed = Duration.between(start, now).coerceIn(Duration.ZERO, total)
        val left = total.minus(elapsed)
        val remaining = String.format(Locale.ROOT, "%02d:%02d", left.toMinutes(), left.seconds % 60)
        val fraction = elapsed.toMillis().toFloat() / total.toMillis()
        return timer.copy(
            fraction = fraction,
            remaining = remaining,
            remainingLabel = timer.remainingLabel.replace(timer.remaining, remaining),
            accessibilityLabel = LiveStatus.withNumbers(timer.accessibilityLabel, (fraction * 100).toInt()),
            startLabel = FIXTURE_TIME.replace(timer.startLabel, CLOCK.format(start.atZone(BERLIN))),
        )
    }

    // ---- W3 Rauchwarnmelder: the reminder switch ----

    fun reminder(values: JsonObject?): Boolean? = (values?.get("reminder") as? JsonPrimitive)?.booleanOrNull

    fun smoke(model: SmokeCheckModel, values: JsonObject?): SmokeCheckModel =
        reminder(values)?.let { model.copy(reminderInitiallyOn = it) } ?: model
}
