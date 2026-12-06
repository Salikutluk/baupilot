package de.baupilot.app

import de.baupilot.capture.LiveStep
import de.baupilot.capture.StepKeys
import de.baupilot.capture.StepStatus
import de.baupilot.data.BackendRepository
import de.baupilot.data.MockRepository
import de.baupilot.data.N1Content
import de.baupilot.data.RepositoryException
import java.io.File
import java.time.LocalDate
import kotlinx.coroutines.test.runTest
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.jsonObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

/** M10 N1 (M10A-D49 ff.): the provisional `fixtures/n1-content.json` laid over the fixture. */
class N1ContentTest {
    private val root = File(System.getProperty("baupilot.repoRoot"))
    private val fixture = File(root, "fixtures/baupilot.json").readText()
    private val n1Text = File(root, "fixtures/n1-content.json").readText()
    private val n1 = Json.parseToJsonElement(n1Text).jsonObject
    private val mock = MockRepository(fixture)

    private fun withN1(steps: List<LiveStep> = emptyList(), text: String = n1Text): BackendRepository =
        object : BackendRepository by mock {
            override suspend fun inspections() = N1Content.overlay(mock.inspections(), text)
            override suspend fun steps() = steps
        }

    /** Guide key → (route, fixtureRow) of every guide with a route. */
    private val guides: Map<String, Pair<String, String?>> = n1["inspectionGuides"]!!.jsonObject.mapNotNull { (key, guide) ->
        val obj = guide.jsonObject
        val route = (obj["route"] as? JsonPrimitive)?.contentOrNull ?: return@mapNotNull null
        key to (route to (obj["fixtureRow"] as? JsonPrimitive)?.contentOrNull)
    }.toMap()

    private fun AppData.opens(route: AppRoute): Boolean =
        route in inspectionSteps || route in roomChecks || route in objectChecks || route in tileChecks ||
            route in paintChecks || route in readinessChecks

    @Test
    fun fileIsMarkedProvisional() {
        val review = n1["review"]!!.jsonObject
        assertEquals("Entwurf – fachliche Prüfung ausstehend", (review["status"] as JsonPrimitive).content)
        assertEquals(JsonNull, review["checkedOn"])
    }

    @Test
    fun everyGuideRouteParsesAndOpensItsScreen() = runTest {
        val data = AppData.load(withN1())
        for ((key, guide) in guides) {
            val route = RouteParser.route(guide.first, key)
            assertNotNull(key, route)
            assertTrue("$key: ${guide.first}", data.opens(route!!))
        }
        // 33 fixture rows gain a target; the bath objects (chips, not rows) and the CM proposal do not.
        assertEquals(33, guides.values.count { it.second != null })
        assertTrue(guides.keys.none { it.startsWith("plumbing/bathUpper") })
    }

    @Test
    fun rowsWithoutRouteOpenTheirChecks() = runTest {
        val data = AppData.load(withN1())
        val shell = data.tradeProtocols.getValue("shell").groups.flatMap { it.rows }
        assertEquals(
            NavigationTarget.Push(AppRoute.InspectionStep("shell", "earthElectrode", 1)),
            shell.first().target,
        )
        val electrical = data.electricalOverviews.getValue("electrical").groups
        assertEquals(AppRoute.InspectionRoom("electrical", "living"), electrical[1].rows[1].target)
        assertEquals(AppRoute.InspectionStep("electrical", "protocol", 1), electrical[2].rows[0].target)
        val painting = data.tradeOverviews.getValue("painting").groups
        assertEquals(AppRoute.InspectionRoom("painting", "kitchen"), painting[0].rows[1].target)
        val floors = data.inspectionElements.getValue("windows").floors
        assertEquals(AppRoute.InspectionStep("windows", "F1", 1), floors[0].items[0].target)
        assertEquals(AppRoute.InspectionStep("windows", "F4", 1), floors[0].more.first { it.id == "F4" }.target)
        // Dachdecker stays without a target.
        assertNull(data.inspections.rows.first { it.tradeId == "roofing" }.target)
    }

    @Test
    fun fixtureStepAndRowsAreUnchanged() = runTest {
        val plain = AppData.load(mock)
        val data = AppData.load(withN1())
        val f8 = AppRoute.InspectionStep("windows", "F8", 3)
        assertEquals(plain.inspectionSteps.getValue(f8), data.inspectionSteps.getValue(f8))
        assertEquals(plain.roomChecks, data.roomChecks.filterKeys { it in plain.roomChecks })
        // Without N1 the rows keep no target (placeholders, as before).
        assertNull(plain.inspectionElements.getValue("windows").floors[0].items[0].target)
        assertNull(plain.tradeProtocols.getValue("shell").groups[0].rows[0].target)
    }

    @Test
    fun checkStepsFollowTheirRecords() = runTest {
        val step1 = AppRoute.InspectionStep("shell", "masonry", 1)
        val key = StepKeys.of(step1)!!
        assertEquals("shell/element/masonry/step/1", key)
        val recorded = LiveStep(key, "shell", StepStatus.OK, LocalDate.of(2026, 12, 18), photos = 1)
        val data = AppData.load(withN1(listOf(recorded)))
        val first = data.inspectionSteps.getValue(step1)
        assertEquals("Mauerwerk", first.title)
        assertEquals("1 / 5", first.counter)
        assertEquals(AppRoute.InspectionStep("shell", "masonry", 2), first.nextOpen)
        val second = data.inspectionSteps.getValue(AppRoute.InspectionStep("shell", "masonry", 2))
        assertEquals("2 / 5", second.counter)
        assertEquals("In Ordnung · 1 Foto", second.done.single().meta)
        // The Rohbau protocol has no live badges; the Sanitär overview counts every step of a check.
        val insulation = AppRoute.InspectionStep("plumbing", "insulation", 2)
        val defect = LiveStep(StepKeys.of(insulation)!!, "plumbing", StepStatus.DEFECT, LocalDate.of(2026, 12, 18), photos = 0)
        val row = AppData.load(withN1(listOf(defect))).tradeOverviews.getValue("plumbing").groups[0].rows[2]
        assertEquals("1 Mangel", row.statusLabel)
    }

    @Test
    fun aRowThatAlreadyHasARouteIsAnError() {
        val bad = n1Text.replace("\"fixtureRow\": \"byTrade.shell.groups.0.rows.0\"", "\"fixtureRow\": \"byTrade.shell.groups.0.rows.2\"")
        assertThrows(RepositoryException.Decoding::class.java) { N1Content.overlay(Json.parseToJsonElement(fixture).jsonObject["inspections"]!!, bad) }
    }

    @Test
    fun fixtureChecksWin() {
        val inspections = Json.parseToJsonElement(fixture).jsonObject["inspections"]!!
        val merged = N1Content.overlay(inspections, n1Text) as JsonObject
        val windows = merged["byTrade"]!!.jsonObject["windows"]!!.jsonObject["checks"]!!.jsonObject
        assertEquals(inspections.jsonObject["byTrade"]!!.jsonObject["windows"]!!.jsonObject["checks"]!!.jsonObject["stepF8"], windows["stepF8"])
        assertTrue("stepF1" in windows)
    }
}
