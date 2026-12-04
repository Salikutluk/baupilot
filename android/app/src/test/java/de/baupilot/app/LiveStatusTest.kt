package de.baupilot.app

import de.baupilot.capture.LiveStep
import de.baupilot.capture.StepStatus
import de.baupilot.data.BackendRepository
import de.baupilot.data.MockRepository
import de.baupilot.snapshot.TestAppData
import java.io.File
import java.time.LocalDate
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Test

/** F2/F4: the read models laid over the captured steps, fixture plus synthetic steps. */
class LiveStatusTest {
    private val fixture = TestAppData.load()
    private val elements = fixture.inspectionElements.getValue("windows")
    private val step3 = fixture.inspectionSteps.getValue(AppRoute.InspectionStep("windows", "F8", 3))
    private val labels = step3.done.map { it.label } + step3.current.title + step3.next.map { it.label }
    private val today = LocalDate.of(2026, 12, 18)

    private fun step(key: String, status: StepStatus?, tradeId: String = key.substringBefore('/'), on: LocalDate = today, photos: Int = 0) =
        LiveStep(key, tradeId, status, on, photos)

    private fun f(element: String, n: Int, status: StepStatus = StepStatus.OK, photos: Int = 0) =
        step("windows/element/$element/step/$n", status, photos = photos)

    private fun live(vararg steps: LiveStep) = LiveStatus.elements(elements, steps.toList(), 6, "In Ordnung", "Offen")

    private fun rows(model: ElementsModel) = model.floors.flatMap { it.items }.associateBy { it.id }

    @Test
    fun withoutStepsEveryModelIsTheFixture() {
        assertSame(elements, live())
        assertSame(fixture.inspections, LiveStatus.inspections(fixture.inspections, emptyList(), elements, today, "Heute"))
        for (model in fixture.tradeOverviews.values) {
            assertSame(model, LiveStatus.overview(model, emptyList()) { error("no tone without steps") })
        }
        val electrical = fixture.electricalOverviews.getValue("electrical")
        assertSame(electrical, LiveStatus.electrical(electrical, emptyList()) { error("no tone without steps") })
        val screens = LiveStatus.stepScreens(step3, elements, emptyList(), labels, "In Ordnung", "Offen")
        assertEquals(step3.copy(nextOpen = AppRoute.InspectionStep("windows", "F8", 4)), screens.getValue(step3.route))
    }

    @Test
    fun restatingTheFixtureGivesTheFixture() {
        // F1 is in order already, F8 has passed steps 1 and 2: the counters recomputed from the steps are the fixture's.
        assertEquals(elements, live(f("F1", 1), f("F8", 1), f("F8", 2)))
    }

    @Test
    fun passingTheCurrentStepMovesTheElementOn() {
        val model = live(f("F8", 3))
        val f8 = rows(model).getValue("F8")
        assertEquals("Schritt 4/6", f8.label)
        assertEquals(ElementStatus.Now, f8.status)
        assertEquals(AppRoute.InspectionStep("windows", "F8", 4), f8.target)
        assertEquals(AppRoute.InspectionStep("windows", "F8", 4), model.nextTarget)
        assertEquals(elements.nextLabel, model.nextLabel)
        assertEquals(elements.counter, model.counter)
    }

    @Test
    fun passingTheLastStepCountsTheElementAsChecked() {
        val model = live(f("F8", 3), f("F8", 4), f("F8", 5), f("F8", 6))
        val f8 = rows(model).getValue("F8")
        assertEquals("In Ordnung" to ElementStatus.Ok, f8.label to f8.status)
        assertNull(f8.target)
        assertEquals(ElementStatus.Ok, model.progress[7])
        assertEquals("8 von 12 geprüft", model.counter)
        assertEquals(listOf("Alle 12", "Offen 4", "Mängel 1"), model.chips)
    }

    @Test
    fun aDefectMarksTheElementAndCounts() {
        val model = live(f("F9", 1, StepStatus.DEFECT), f("F9", 2, StepStatus.DEFECT))
        val f9 = rows(model).getValue("F9")
        assertEquals("2 Mängel" to ElementStatus.Defect, f9.label to f9.status)
        assertEquals(AppRoute.NewDefect, f9.target)
        assertEquals(ElementStatus.Defect, model.progress[8])
        assertEquals("8 von 12 geprüft", model.counter)
        assertEquals(listOf("Alle 12", "Offen 4", "Mängel 2"), model.chips)
    }

    @Test
    fun anotherElementInProgressBecomesNext() {
        val model = live(f("F8", 3, StepStatus.DEFECT), f("F9", 1))
        assertEquals(AppRoute.InspectionStep("windows", "F9", 2), model.nextTarget)
        assertEquals("Weiter: F9 · Bad", model.nextLabel)
    }

    @Test
    fun hiddenElementsCountInTheProgress() {
        // F11 is not listed on a floor; its segment still follows the steps.
        val model = live(*(1..6).map { f("F11", it) }.toTypedArray())
        assertEquals(ElementStatus.Ok, model.progress[10])
        assertEquals("8 von 12 geprüft", model.counter)
    }

    @Test
    fun stepScreensFollowTheStepsOfTheElement() {
        val screens = LiveStatus.stepScreens(step3, elements, listOf(f("F8", 3, photos = 1)), labels, "In Ordnung", "Offen")
        assertEquals((1..6).map { AppRoute.InspectionStep("windows", "F8", it) }, screens.keys.toList())
        assertEquals(step3.done, screens.getValue(step3.route).done)
        assertEquals(AppRoute.InspectionStep("windows", "F8", 4), screens.getValue(step3.route).nextOpen)

        val step4 = screens.getValue(AppRoute.InspectionStep("windows", "F8", 4))
        assertEquals("4 / 6", step4.counter)
        assertEquals(StepCurrent(4, "Schließen & Verriegeln", "", step3.current.photoCaption, step3.current.addPhotoLabel), step4.current)
        assertEquals(
            listOf(
                StepDoneRow("Drehstellung: Flügel bleibt stehen", "In Ordnung · 1 Foto"),
                StepDoneRow("Kippstellung: Flügel hält Position", "In Ordnung · 1 Foto"),
                StepDoneRow("Sitzt das Fenster im Wasser?", "In Ordnung · 1 Foto"),
            ),
            step4.done,
        )
        assertEquals(listOf(StepNextRow("5", "Glas, Rahmen & Beschläge"), StepNextRow("6", "Anschlussfugen & Fensterbank")), step4.next)
        assertEquals(AppRoute.InspectionStep("windows", "F8", 5), step4.nextOpen)
        assertNull(screens.getValue(AppRoute.InspectionStep("windows", "F8", 6)).nextOpen)
    }

    @Test
    fun nextOpenSkipsCapturedSteps() {
        val screens = LiveStatus.stepScreens(step3, elements, listOf(f("F8", 4), f("F8", 6, StepStatus.DEFECT)), labels, "In Ordnung", "Offen")
        assertEquals(AppRoute.InspectionStep("windows", "F8", 5), screens.getValue(step3.route).nextOpen)
        assertNull(screens.getValue(AppRoute.InspectionStep("windows", "F8", 5)).nextOpen)
        assertEquals(
            listOf("In Ordnung · 1 Foto", "In Ordnung · 1 Foto", "Offen", "In Ordnung"),
            screens.getValue(AppRoute.InspectionStep("windows", "F8", 5)).done.map { it.meta },
        )
    }

    @Test
    fun inspectionsListFollowsTheSteps() {
        val steps = listOf(f("F8", 3), f("F8", 4), f("F8", 5), f("F8", 6), step("electrical/room/kitchen", StepStatus.OK))
        val model = LiveStatus.inspections(fixture.inspections, steps, live(*steps.toTypedArray()), today, "Heute")
        val rows = model.rows.associateBy { it.tradeId }
        assertEquals("6 Schritte je Element · 8 / 12", rows.getValue("windows").subtitle)
        assertEquals(InspectionStatus.Today to "Heute", rows.getValue("electrical").let { it.status to it.statusLabel })
        assertEquals(InspectionStatus.Planned, rows.getValue("plumbing").status)

        val yesterday = listOf(step("electrical/room/kitchen", StepStatus.OK, on = today.minusDays(1)))
        val earlier = LiveStatus.inspections(fixture.inspections, yesterday, elements, today, "Heute")
        assertEquals(fixture.inspections.rows, earlier.rows)
    }

    @Test
    fun overviewBadgesFollowTheSteps() {
        val plumbing = fixture.tradeOverviews.getValue("plumbing")
        val steps = listOf(
            step("plumbing/check/pressure", null),
            step("plumbing/room/bathUpper/object/1", StepStatus.DEFECT),
            step("plumbing/room/bathUpper/object/2", StepStatus.DEFECT),
        )
        val rows = LiveStatus.overview(plumbing, steps) { de.baupilot.screens.ScreenCopy.TradeOverview.tone(it) }
            .groups.flatMap { it.rows }.associateBy { it.name }
        assertEquals("Läuft" to OverviewTone.Running, rows.getValue("Druckprobe Trinkwasser").let { it.statusLabel to it.tone })
        assertEquals("2 Mängel" to OverviewTone.Defect, rows.getValue("Bad OG").let { it.statusLabel to it.tone })
        assertEquals("1 Mangel", rows.getValue("Gefälle Abwasser").statusLabel)

        val electrical = LiveStatus.electrical(
            fixture.electricalOverviews.getValue("electrical"),
            listOf(step("electrical/room/kitchen", StepStatus.DEFECT)),
        ) { de.baupilot.screens.ScreenCopy.ElUebersicht.tone(it) }
        val kitchen = electrical.groups.flatMap { it.rows }.first { it.name == "Küche" }
        assertEquals("1 Mangel" to ElectricalTone.Missing, kitchen.statusLabel to kitchen.tone)
    }

    @Test
    fun appDataLaysTheStepsOver() = runBlocking {
        val mock = MockRepository(File(System.getProperty("baupilot.repoRoot"), "fixtures/baupilot.json").readText())
        val repository = object : BackendRepository by mock {
            override suspend fun steps() = listOf(f("F8", 3))
        }
        val data = AppData.load(repository)
        assertEquals("Schritt 4/6", rows(data.inspectionElements.getValue("windows")).getValue("F8").label)
        assertEquals(6, data.inspectionSteps.size)
        assertEquals(fixture.documents, data.documents)
    }
}
