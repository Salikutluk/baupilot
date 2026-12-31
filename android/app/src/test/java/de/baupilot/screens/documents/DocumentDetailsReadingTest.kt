package de.baupilot.screens.documents

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertTextContains
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import de.baupilot.R
import de.baupilot.data.DocumentDetails
import de.baupilot.data.DocumentSuggestion
import de.baupilot.text
import java.math.BigDecimal
import kotlinx.coroutines.CompletableDeferred
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/** docs/angebot-auslesen.md AA-6: „PDF wird gelesen …“ until the read returns, then the filled form. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h891dp")
class DocumentDetailsReadingTest {
    @get:Rule
    val rule = createComposeRule()

    @Test
    fun showsReadingUntilTheReadReturnsThenTheFilledForm() {
        val result = CompletableDeferred<DocumentSuggestion?>()
        rule.setContent {
            DocumentDetailsScreen(
                details = DocumentDetails("offer", null),
                trades = emptyList(),
                read = { result.await() },
                onClose = {},
                onSave = {},
            )
        }
        rule.onNodeWithTag("document.details.reading").assertIsDisplayed().assertTextContains(text(R.string.doc_details_pdf_wird_gelesen))
        rule.onNodeWithTag("document.details.firm").assertDoesNotExist()

        result.complete(DocumentSuggestion("Muster GmbH", BigDecimal("9793.70")))
        rule.waitForIdle()

        rule.onNodeWithTag("document.details.reading").assertDoesNotExist()
        rule.onNodeWithTag("document.details.firm").assertTextContains("Muster GmbH")
        rule.onNodeWithTag("document.details.amount").assertTextContains("9.793,70 €")
        rule.onNodeWithTag("document.details.read").assertIsDisplayed()
    }

    @Test
    fun withoutReadTheFormShowsAtOnce() {
        rule.setContent {
            DocumentDetailsScreen(details = DocumentDetails("offer", null), trades = emptyList(), onClose = {}, onSave = {})
        }
        rule.onNodeWithTag("document.details.reading").assertDoesNotExist()
        rule.onNodeWithTag("document.details.firm").assertIsDisplayed()
    }
}
