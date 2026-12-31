package de.baupilot.designsystem

import android.app.AlertDialog
import android.os.Looper
import android.text.InputType
import android.widget.EditText
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.test.hasAnyAncestor
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import de.baupilot.screens.BaupilotDateField
import de.baupilot.screens.MonthYearDialog
import de.baupilot.designsystem.components.NUMBER_PROMPT_TAG
import de.baupilot.designsystem.components.StepperEntry
import de.baupilot.designsystem.components.StepperTags
import de.baupilot.designsystem.components.ValueStepper
import de.baupilot.designsystem.components.parseTenths
import de.baupilot.designsystem.components.parseWhole
import de.baupilot.inspection.FlatnessLabels
import de.baupilot.inspection.FlatnessViewModel
import de.baupilot.inspection.MeasureDimension
import de.baupilot.inspection.MeasureViewModel
import de.baupilot.inspection.SlopeLabels
import de.baupilot.inspection.SlopeViewModel
import de.baupilot.screens.ScreenCopy
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowAlertDialog

/** UX-5 date and month dialogs, UX-12 the stepper's number entry. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h891dp")
class PickerDialogsTest {
    @get:Rule
    val rule = createComposeRule()

    private fun dateField(initial: String, optional: Boolean): () -> String {
        var value by mutableStateOf(initial)
        rule.setContent { BaupilotDateField("Beginn", value, { value = it }, "field", optional = optional) }
        return { value }
    }

    /** A day cell of the shown month: its text is the whole date („Friday, January 22, 2027“), unique for „22“ in January 2027. */
    private fun day(number: String) = rule.onNode(hasText(number, substring = true) and hasClickAction() and hasAnyAncestor(hasTestTag("date.picker")))

    @Test
    fun aPickedDayIsWrittenAsTtMmJjjj() {
        val value = dateField("11.01.2027", optional = false)
        rule.onNodeWithTag("field").performClick()
        rule.onNodeWithTag("date.picker").assertExists()
        day("22").performClick()
        rule.onNodeWithTag("date.ok").performClick()
        assertEquals("22.01.2027", value())
        rule.onNodeWithTag("date.picker").assertDoesNotExist()
    }

    @Test
    fun cancelKeepsTheDateAndOnlyAnOptionalFieldCanBeEmptied() {
        val value = dateField("11.01.2027", optional = true)
        rule.onNodeWithTag("field").performClick()
        day("22").performClick()
        rule.onNodeWithTag("date.cancel").performClick()
        assertEquals("11.01.2027", value())
        rule.onNodeWithTag("field").performClick()
        rule.onNodeWithTag("date.clear").performClick()
        assertEquals("", value())
    }

    @Test
    fun aRequiredFieldHasNoClearButton() {
        dateField("", optional = false)
        rule.onNodeWithTag("field").performClick()
        rule.onNodeWithTag("date.clear").assertDoesNotExist()
    }

    @Test
    fun theMonthDialogGivesMonthAndYearAsTheProjectStoresIt() {
        var value: String? = null
        rule.setContent {
            MonthYearDialog(
                title = "Baubeginn", months = ScreenCopy.Projekte.MONTHS, initial = 2026 * 12 + 2, fallback = 0,
                optional = true, onValue = { value = it }, onClose = {},
            )
        }
        rule.onNodeWithTag("month.4").performClick()
        rule.onNodeWithTag("month.next").performClick()
        rule.onNodeWithTag("month.ok").performClick()
        assertEquals("Mai 2027", value)
        assertEquals(2027 * 12 + 4, de.baupilot.app.RealProject.month(value!!))
    }

    @Test
    fun aTypedStepperValueIsClampedToTheRange() {
        val labels = FlatnessLabels("ok", "nicht ok", "", "", "", "")
        var flatness by mutableStateOf(FlatnessViewModel(4, 2, emptyList(), 0, 10, 1, labels))
        rule.setContent {
            ValueStepper(
                label = "Spalt", value = flatness.gapText, onDecrement = null, onIncrement = null,
                tags = StepperTags("dec", "value", "inc"),
                entry = StepperEntry("${flatness.gap}", decimal = false) { text -> parseWhole(text)?.let { flatness = flatness.withGap(it) } },
            )
        }
        fun enter(text: String) {
            rule.onNodeWithTag("value").performClick()
            val dialog = ShadowAlertDialog.getLatestAlertDialog() as AlertDialog
            val field = dialog.window!!.decorView.findViewWithTag<EditText>(NUMBER_PROMPT_TAG)
            assertEquals("${flatness.gap}", field.text.toString())
            assertEquals(InputType.TYPE_CLASS_NUMBER, field.inputType and InputType.TYPE_MASK_CLASS)
            field.setText(text)
            dialog.getButton(AlertDialog.BUTTON_POSITIVE).performClick()
            shadowOf(Looper.getMainLooper()).idle()
            rule.waitForIdle()
        }
        enter("25")
        assertEquals(10, flatness.gap)
        enter("abc")
        assertEquals(10, flatness.gap)
        enter("3")
        assertEquals(3, flatness.gap)
    }

    @Test
    fun parsingAndClampingOfTheOtherSteppers() {
        assertEquals(15, parseTenths("1,5"))
        assertEquals(20, parseTenths("2"))
        assertEquals(13, parseTenths("1.25"))
        assertNull(parseTenths("x"))
        val slope = SlopeViewModel(20, 20, 15, 5, 100, 1, 0, 200, 1, SlopeLabels("", "", ""))
        assertEquals(100, slope.withLength(500).lenDm)
        assertEquals(0, slope.withDrop(-3).dropMm)
        val measure = MeasureViewModel(1000, 2000, 1000, 2000, 5, 3, "mm")
        assertEquals("0", measure.withValue(MeasureDimension.WIDTH, -4).valueText(MeasureDimension.WIDTH))
        assertEquals("5000", measure.withValue(MeasureDimension.HEIGHT, 5000).valueText(MeasureDimension.HEIGHT))
    }
}
