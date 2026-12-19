package de.baupilot.app

import de.baupilot.capture.LiveStep
import de.baupilot.capture.StepKeys
import de.baupilot.capture.StepStatus
import de.baupilot.snapshot.TestAppData
import kotlinx.serialization.json.JsonPrimitive
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/eigene-pruefpunkte.md: key and values of an own point, its meta line and the sign-off counts. */
class OwnPointsTest {
    @Test
    fun keyAndValuesEncoding() {
        val route = AppRoute.OwnPoint("windows", "op_1")
        assertEquals("windows/own/op_1", StepKeys.of(route))
        assertTrue(OwnPoints.isKey("windows/own/op_1"))
        assertFalse(OwnPoints.isKey("windows/F8/3"))
        val values = OwnPoints.values("  Rollladen  ", "x".repeat(1200))
        assertEquals("Rollladen", (values["title"] as JsonPrimitive).content)
        assertEquals(OwnPoints.TEXT_MAX, (values["text"] as JsonPrimitive).content.length)
        assertEquals(OwnPoints.TITLE_MAX, (OwnPoints.values("t".repeat(200), "")["title"] as JsonPrimitive).content.length)

        val points = OwnPoints.of(
            listOf(
                LiveStep("windows/own/op_1", "windows", StepStatus.DEFECT, null, photos = 1, values = values),
                LiveStep("windows/F8/3", "windows", StepStatus.OK, null),
            ),
        )
        assertEquals(1, points.size)
        assertEquals(route, points.single().route)
        assertEquals("Mangel · 1 Foto", points.single().meta)
        assertEquals("In Ordnung · 2 Fotos", points.single().copy(status = StepStatus.OK, photos = 2).meta)
        assertEquals("In Ordnung", points.single().copy(status = StepStatus.OK, photos = 0).meta)
    }

    @Test
    fun routeSurvivesTheSaver() {
        val state = AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("windows"))
            .open(AppRoute.SignOff("windows")).open(AppRoute.OwnPoint("windows", "op_1")).open(AppRoute.PhotoSource)
        val saved = with(AppNavigationState.Saver) { androidx.compose.runtime.saveable.SaverScope { true }.save(state) }
        assertEquals(state, AppNavigationState.Saver.restore(saved!!))
    }

    @Test
    fun signOffCountsOwnPoints() {
        val data = TestAppData.load()
        val signOff = data.signOffs.getValue("windows")
        // The demo point (fixture `ownPoints`) adds one checked and one ok point: 13 / 12 / 1.
        assertEquals(listOf("13", "12", "1"), signOff.stats.map { it.value })
        assertEquals(listOf("Rollladen Wohnen läuft leise"), signOff.ownPoints.map { it.title })
        assertEquals("In Ordnung · 2 Fotos", signOff.ownPoints.single().meta)

        val base = signOff.copy(ownPoints = emptyList(), stats = signOff.stats.map { it.copy(value = "0") })
        val draft = OwnPoint("windows", "op_d", "Entwurf", "", null, 0)
        val defect = OwnPoint("windows", "op_x", "Kratzer", "", StepStatus.DEFECT, 0)
        val other = OwnPoint("heating", "op_y", "Heizung", "", StepStatus.OK, 0)
        assertEquals(listOf("1", "0", "0"), base.withOwnPoints(listOf(draft, defect, other)).stats.map { it.value })
    }

    @Test
    fun defectFormOverAnOwnPointCarriesTitleAndText() {
        val data = TestAppData.load()
        val form = data.defectFormFor(AppRoute.OwnPoint("windows", "op_demo_rollladen"))
        assertEquals("Rollladen Wohnen läuft leise", form.finding)
        assertTrue(form.description.startsWith("Rollladen ganz hoch"))
        assertEquals("windows", form.tradeId)
        assertEquals("Kratzer", data.defectFormFor(AppRoute.OwnPoint("windows", "op_new"), "Kratzer").finding)
    }

    @Test
    fun saveDefectOverAnOwnPointGoesBackPastIt() {
        val signOff = AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Inspection("windows"))
            .open(AppRoute.SignOff("windows"))
        val form = signOff.open(AppRoute.OwnPoint("windows", "op_1")).open(AppRoute.NewDefect)
        assertEquals(signOff, form.saveDefect("windows", hasSignOff = true))
    }
}
