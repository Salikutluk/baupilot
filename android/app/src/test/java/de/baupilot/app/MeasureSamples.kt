package de.baupilot.app

import de.baupilot.capture.LiveStep
import de.baupilot.capture.StepKeys
import de.baupilot.capture.StepStatus
import de.baupilot.data.MockRepository
import java.io.File
import kotlinx.coroutines.runBlocking
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive

/**
 * docs/ux-review-2-messschritte.md: [ProjectInspections] over the real check lists and the fixture's trades and project,
 * with the given recorded steps; the prototype's states of screen 75 are built from it.
 */
object MeasureSamples {
    private val root = File(requireNotNull(System.getProperty("baupilot.repoRoot")))
    val checklists: ProjectChecklists = ProjectChecklists.parse(File(root, "fixtures/project-checklists.json").readText())

    fun step(tradeId: String, check: String, n: Int, status: StepStatus?, values: Map<String, Any> = emptyMap(), photos: Int = 0) = LiveStep(
        key = StepKeys.of(AppRoute.InspectionStep(tradeId, check, n))!!,
        tradeId = tradeId,
        status = status,
        capturedOn = null,
        photos = photos,
        values = JsonObject(
            values.mapValues { (_, v) ->
                when (v) {
                    is Map<*, *> -> JsonObject(v.entries.associate { (k, c) -> k.toString() to JsonPrimitive(c as Int) })
                    is Int -> JsonPrimitive(v)
                    else -> JsonPrimitive(v.toString())
                }
            },
        ),
    )

    internal fun inspections(
        steps: List<LiveStep>,
        signedTrades: Set<String> = emptySet(),
        documents: Map<String, Pair<String, AppRoute?>> = emptyMap(),
    ): ProjectInspections {
        val fixture = File(root, "fixtures/baupilot.json").readText()
        val repository = MockRepository(fixture)
        val trades = runBlocking { repository.trades() }
        val labels = mapOf("ok" to "In Ordnung", "open" to "Offen", "defect" to "Mangel", "planned" to "Geplant")
        return ProjectInspections(
            checklists = checklists,
            project = runBlocking { repository.project() },
            trades = trades,
            firms = emptyMap(),
            defects = emptyList(),
            steps = steps,
            signed = signedTrades.map { InspectionTradeRow(it, it, "", InspectionStatus.Accepted, "Abgenommen", null) },
            statusLabel = { labels.getValue(it) },
            today = "27.12.2026",
            documents = documents,
        )
    }

    /** Screen 75 as in AndMessschritt.dc.html: „Gefälle Abwasser“, step 1 of 2, „1,4“ (or „1,45“ for the error state) not saved yet. */
    fun slope(measured: String = "1.4"): StepModel {
        val route = AppRoute.InspectionStep("plumbing", "slope", 1)
        val model = inspections(emptyList()).stepScreens().getValue(route)
        return model.copy(measure = model.measure!!.copy(stored = StoredMeasure(measured, null, null, emptyMap())))
    }

    /** MS-4 as in the prototype: „Aufheizprotokoll“ step 2 of 3, step 1 done, three days with 25 °C. */
    fun heating(): StepModel {
        val steps = listOf(
            step("screed", "heating", 1, StepStatus.OK),
            step("screed", "heating", 2, null, mapOf("days" to mapOf("1" to 25, "2" to 25, "3" to 25))),
        )
        return inspections(steps).stepScreens().getValue(AppRoute.InspectionStep("screed", "heating", 2))
    }

    /** docs/ux-review-3.md UX3-5: „Aufheizprotokoll“ step 1 without (or with, [linked]) the Heizplan. */
    fun heatingPlan(linked: Boolean = false): StepModel {
        val steps = if (linked) listOf(step("screed", "heating", 1, null, mapOf(StepDocument.KEY to "doc-heating-plan"))) else emptyList()
        val documents = mapOf("doc-heating-plan" to ("Heizplan" to AppRoute.DocumentDetails("doc-heating-plan")))
        return inspections(steps, documents = documents).stepScreens().getValue(AppRoute.InspectionStep("screed", "heating", 1))
    }

    /** UX3-5: „Druckprobe Trinkwasser“ step 3 of 4; step 2 measured 10,0 bar at 10:02 (Berlin). */
    fun pressure(): StepModel {
        val steps = listOf(
            step("plumbing", "pressure", 1, StepStatus.OK),
            step("plumbing", "pressure", 2, StepStatus.OK, mapOf("measured" to "10.0", "measuredAt" to "2026-12-30T09:02:00Z")),
        )
        return inspections(steps).stepScreens().getValue(AppRoute.InspectionStep("plumbing", "pressure", 3))
    }
}
