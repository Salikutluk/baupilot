package de.baupilot.app

import androidx.activity.ComponentActivity
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.test.assert
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextClearance
import androidx.compose.ui.test.performTextInput
import de.baupilot.capture.StepStatus
import de.baupilot.protocol.MeasurementBlock
import de.baupilot.protocol.ProtocolDocument
import de.baupilot.protocol.ProtocolHash
import de.baupilot.protocol.ProtocolPdf
import de.baupilot.screens.inspectionstep.InspectionStepScreen
import de.baupilot.screens.inspectionstep.StepAction
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/** docs/ux-review-2-messschritte.md MS-1…MS-7, MS-D1/D2: check, save, done row, protocol and lock of a measured value. */
class MeasureStepTest {
    private fun value(text: String, decimals: Int = 1) = (MeasureInput.parse(text, decimals) as? MeasureInput.Result.Value)?.stored
    private fun error(text: String, decimals: Int = 1) = (MeasureInput.parse(text, decimals) as? MeasureInput.Result.Error)?.message

    @Test
    fun checklistsHaveTheSevenMeasuringSteps() {
        val measured = MeasureSamples.checklists.trades.values.flatten().flatMap { check -> check.steps.mapNotNull { it.measure } }
        assertEquals(7, measured.size)
        assertEquals(1, measured.count { it.days })
    }

    @Test
    fun parseAcceptsCommaPointAndBlanks() {
        assertEquals("1.4", value("1,4"))
        assertEquals("1.4", value("1.4"))
        assertEquals("12", value(" 12 "))
        assertEquals("0", value("0"))
        assertEquals("1005", value("1005", decimals = 0))
        assertEquals(MeasureInput.Result.Empty, MeasureInput.parse("  ", 1))
    }

    @Test
    fun parseRefusesWrongFormats() {
        assertEquals("Höchstens 1 Nachkommastelle.", error("1,45"))
        assertEquals("Bitte eine ganze Zahl eingeben.", error("1,5", decimals = 0))
        assertEquals(MeasureInput.NOT_A_NUMBER, error("-1"))
        assertEquals(MeasureInput.NOT_A_NUMBER, error("1,2,3"))
        assertEquals(MeasureInput.NOT_A_NUMBER, error("abc"))
        assertEquals(MeasureInput.NOT_A_NUMBER, error("1234567"))
    }

    @Test
    fun valuesWriteSetClearedAndUnit() {
        val set = StoredMeasure.values("1.4", null, "%", StoredMeasure.NONE)
        assertEquals(JsonObject(mapOf("measured" to JsonPrimitive("1.4"), "unit" to JsonPrimitive("%"))), set)
        // Nothing stored and nothing typed: nothing written.
        assertEquals(JsonObject(emptyMap()), StoredMeasure.values(null, null, "%", StoredMeasure.NONE))
        // Clearing a stored value writes null.
        val cleared = StoredMeasure.values(null, null, "%", StoredMeasure.of(set))
        assertEquals(JsonObject(mapOf("measured" to JsonNull, "unit" to JsonNull)), cleared)
        assertNull(StoredMeasure.of(cleared).measured)
    }

    @Test
    fun doneRowShowsTheValue() {
        val steps = listOf(MeasureSamples.step("plumbing", "slope", 1, StepStatus.OK, mapOf("measured" to "1.4", "unit" to "%"), photos = 1))
        val model = MeasureSamples.inspections(steps).stepScreens().getValue(AppRoute.InspectionStep("plumbing", "slope", 2))
        assertEquals("1,4 % · 1 Foto", model.done.single().meta)
        val days = listOf(MeasureSamples.step("screed", "heating", 2, StepStatus.OK, mapOf("days" to mapOf("1" to 25, "2" to 26, "3" to 25))))
        val heating = MeasureSamples.inspections(days).stepScreens().getValue(AppRoute.InspectionStep("screed", "heating", 3))
        assertEquals("3 Tage", heating.done[1].meta)
    }

    @Test
    fun lockedOnceTheTradeIsSigned() {
        val route = AppRoute.InspectionStep("plumbing", "slope", 1)
        assertFalse(MeasureSamples.inspections(emptyList()).stepScreens().getValue(route).measure!!.locked)
        assertTrue(MeasureSamples.inspections(emptyList(), signedTrades = setOf("plumbing")).stepScreens().getValue(route).measure!!.locked)
    }

    @Test
    fun protocolPdfListsTheValueWithItsStep() {
        val steps = listOf(
            MeasureSamples.step("plumbing", "slope", 1, StepStatus.OK, mapOf("measured" to "1.4", "target" to "1", "unit" to "%")),
            MeasureSamples.step("plumbing", "pressure", 2, StepStatus.OK, mapOf("measured" to "10.2", "unit" to "bar")),
        )
        val signOff = MeasureSamples.inspections(steps).signOffs().getValue("plumbing")
        assertEquals(
            listOf("Gefälle Abwasser · Gefälle jeder Leitung messen" to "1,4 % · Soll 1 %", "Druckprobe Trinkwasser · Manometer zu Beginn" to "10,2 bar"),
            signOff.measurements,
        )
        val doc = ProtocolDocument(
            protocolId = "p1", projectId = "pr1", address = "Hauptstr. 1", tradeId = "plumbing", tradeName = "Sanitär & Heizung",
            title = "Abnahmeprotokoll Sanitär", stats = emptyList(), defects = emptyList(), reservation = null, signatures = emptyList(),
            createdAt = "2026-12-27T09:30:00Z", createdLocal = "27.12.2026 10:30",
            measurements = signOff.measurements.map { (step, value) -> MeasurementBlock(step, value) },
        )
        val text = String(ProtocolPdf.render(doc, ProtocolHash.contentSha256(doc)), Charsets.ISO_8859_1)
        assertTrue(text.contains("(Messwerte)"))
        assertTrue(text.contains(" Gefälle Abwasser · Gefälle jeder Leitung messen: 1,4 % · Soll 1 %)"))
        // Without measured values the content JSON keeps its old shape (and hash).
        assertFalse(ProtocolHash.canonicalJson(doc.copy(measurements = emptyList())).contains("measurements"))
    }
}

/** MS-5/MS-6 on the screen: a wrong value blocks both buttons, a right one goes out with the status. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h1600dp")
class MeasureStepUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    private val actions = mutableListOf<StepAction>()

    private fun show(model: StepModel) = rule.setContent { InspectionStepScreen(model, onClose = {}, onAction = { actions += it }) }

    @Test
    fun wrongValueBlocksAndShowsTheError() {
        show(MeasureSamples.slope("1.45"))
        rule.onNodeWithTag("ph.AbnPruefung.ok").performClick()
        rule.onNodeWithTag("step.defect").performClick()
        assertTrue(actions.isEmpty())
        rule.onNodeWithTag("step.measure.value").assert(SemanticsMatcher.expectValue(SemanticsProperties.Error, "Höchstens 1 Nachkommastelle."))
    }

    @Test
    fun okSavesValueAndTarget() {
        show(MeasureSamples.slope(""))
        rule.onNodeWithTag("step.measure.value").performTextInput("1,4")
        rule.onNodeWithTag("step.measure.target").performTextInput("1.0")
        rule.onNodeWithTag("ph.AbnPruefung.ok").performClick()
        val saved = actions.single() as StepAction.Measured
        assertTrue(saved.ok)
        assertEquals(
            JsonObject(mapOf("measured" to JsonPrimitive("1.4"), "target" to JsonPrimitive("1.0"), "unit" to JsonPrimitive("%"))),
            saved.values,
        )
    }

    @Test
    fun clearingAStoredValueSavesNull() {
        show(MeasureSamples.slope("1.4").let { it.copy(measure = it.measure!!.copy(stored = StoredMeasure("1.4", null, "%", emptyMap()))) })
        rule.onNodeWithTag("step.measure.value").performTextClearance()
        rule.onNodeWithTag("step.defect").performClick()
        val saved = actions.single() as StepAction.Measured
        assertFalse(saved.ok)
        assertEquals(JsonObject(mapOf("measured" to JsonNull, "unit" to JsonNull)), saved.values)
    }

    @Test
    fun signedStepIsReadOnly() {
        val model = MeasureSamples.slope("1.4").let { it.copy(measure = it.measure!!.copy(locked = true)) }
        show(model)
        rule.onNodeWithTag("step.measure.value").assert(SemanticsMatcher.keyNotDefined(SemanticsActions.SetText))
        rule.onNode(hasText("1,4")).assertExists()
        rule.onNodeWithTag("ph.AbnPruefung.ok").performClick()
        assertEquals(JsonObject(emptyMap()), (actions.single() as StepAction.Measured).values)
    }

    @Test
    fun signedDaysHaveNoDialog() {
        val model = MeasureSamples.heating().let { it.copy(measure = it.measure!!.copy(locked = true)) }
        show(model)
        rule.onNodeWithTag("step.measure.addDay").assertDoesNotExist()
        rule.onNodeWithTag("step.measure.day.1").performClick()
        assertTrue(actions.isEmpty())
    }

    @Test
    fun dayRowAndAddButtonOpenTheDialog() {
        show(MeasureSamples.heating())
        rule.onNodeWithTag("step.measure.addDay").performClick()
        rule.onNodeWithTag("step.measure.day.2").performClick()
        assertEquals(listOf(StepAction.EnterDay(4), StepAction.EnterDay(2)), actions)
    }
}
