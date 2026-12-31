package de.baupilot.app

import android.os.Looper
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.hasAnyDescendant
import androidx.compose.ui.test.hasTestTag
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextReplacement
import androidx.compose.ui.test.performTouchInput
import de.baupilot.BaupilotApplication
import de.baupilot.MainActivity
import de.baupilot.capture.CaptureResult
import de.baupilot.capture.ImportRequest
import de.baupilot.capture.ImportSource
import de.baupilot.capture.PdfSource
import de.baupilot.data.DocumentDetails
import de.baupilot.data.Money
import de.baupilot.data.local.NewProject
import java.io.ByteArrayInputStream
import java.io.InputStream
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowAlertDialog

/** A created project offers the flows of the demo project with its own data, through the real [RootActions]. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class OwnProjectUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private val repository get() = (RuntimeEnvironment.getApplication() as BaupilotApplication).services.repository

    private fun exists(tag: String): Boolean = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()

    /** UX-Review 2 NV-4: the project name is part of the switcher label „…, aktuell <Projekt>“. */
    private fun headerShows(project: String) =
        rule.onAllNodes(hasContentDescription(project, substring = true)).fetchSemanticsNodes().isNotEmpty()
    private fun shows(text: String): Boolean =
        rule.onAllNodes(hasText(text, substring = true)).fetchSemanticsNodes().isNotEmpty()

    private fun await(condition: () -> Boolean) = rule.waitUntil(10_000) {
        shadowOf(Looper.getMainLooper()).idle()
        condition()
    }

    private fun tap(tag: String) {
        await { exists(tag) }
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    private fun openOwnProject() {
        runBlocking {
            repository.ensureSeeded()
            repository.createProject("pnew", NewProject("Haus", "Lindenweg 3", "01.03.2026", "Massiv"), null, null)
        }
        tap("login.submit")
        await { headerShows("Haus · Lindenweg 3") }
    }

    private fun importPdf(name: String): String {
        val source = object : ImportSource {
            override val displayName = name
            override fun open(): InputStream = ByteArrayInputStream(TINY_PDF)
        }
        return (runBlocking { repository.importDocument(source, ImportRequest(null, "plan")) } as CaptureResult.Ok).id
    }

    /** Steps → defect → signature → protocol PDF; the phase follows the signed trade. */
    @Test
    fun aTradeIsInspectedAndSignedOff() {
        openOwnProject()
        tap("tab.inspections")
        tap("inspections.trade.earthworks")
        tap("project.inspection.pit")
        await { exists("screen.inspection.earthworks.pit.step.1") }
        tap("ph.AbnPruefung.ok")
        await { exists("screen.inspection.earthworks.pit.step.2") }
        tap("step.defect")
        await { exists("screen.defect.new") }
        assertTrue(shows("Erdarbeiten · Baugrube"))
        tap("defect.save")
        await { exists("project.inspection.pit") && shows("1 Mangel") }
        tap("project.inspection.sign")
        await { exists("sign.owner") }
        // MA-16a: a real project shows the craftsman's own (empty) drawing surface instead of the demo's sample.
        assertTrue(exists("sign.craftsman"))
        rule.onNodeWithTag("sign.owner").performTouchInput {
            down(Offset(width * 0.2f, height * 0.5f))
            moveTo(Offset(width * 0.5f, height * 0.6f))
            moveTo(Offset(width * 0.8f, height * 0.5f))
            up()
        }
        tap("sign.finish")
        // MA-16b: „Protokoll prüfen“ comes first: the owner signed, the craftsman not.
        await { exists("review.owner") }
        assertTrue(rule.onAllNodes(hasTestTag("review.owner") and hasAnyDescendant(hasText("vorhanden"))).fetchSemanticsNodes().isNotEmpty())
        assertTrue(rule.onAllNodes(hasTestTag("review.craftsman") and hasAnyDescendant(hasText("fehlt"))).fetchSemanticsNodes().isNotEmpty())
        tap("review.finish")
        // docs/kosten-endpreis.md (KO-A6): the final price sheet follows; „Später eintragen“ closes it onto the inspection.
        await { exists("costs.finalPrice") }
        tap("costs.finalPrice.later")
        await { exists("project.inspection.protocol") }
        tap("project.inspection.protocol")
        await { exists("screen.pdf.${PdfSource.Protocol.name.lowercase()}.earthworks") }

        val data = runBlocking { AppData.load(repository) }
        assertEquals(InspectionStatus.Reserved, data.inspections.rows.first { it.tradeId == "earthworks" }.status)
        assertEquals("Rohbau", data.home.phaseTitle)
        assertEquals("2 / 11", data.home.phaseLabel)
    }

    /** Two PDFs get a trade, a firm and a price; the trade compares them and places the order. */
    @Test
    fun twoOffersAreFiledComparedAndAwarded() {
        openOwnProject()
        tap("tab.documents")
        for ((firm, amount) in listOf("Wagner" to "9.800", "Hahn" to "11.250,50")) {
            val id = importPdf("$firm.pdf")
            tap("documents.row.$id")
            tap("pdf.filing")
            await { exists("screen.document.details") }
            rule.onNode(hasText("Angebot")).performClick()
            tap("document.details.trade")
            tap("document.details.trade.screed")
            rule.onNodeWithTag("document.details.firm").performTextReplacement(firm)
            rule.onNodeWithTag("document.details.amount").performTextReplacement("abc")
            tap("document.details.save")
            assertTrue(shows("Bitte einen Betrag"))
            rule.onNodeWithTag("document.details.amount").performTextReplacement(amount)
            tap("document.details.save")
            await { shows("Angebot · Estrich") }
            rule.activity.runOnUiThread { rule.activity.onBackPressedDispatcher.onBackPressed() }
            await { exists("screen.documents") }
        }
        tap("ph.Dokumente.bytrade")
        await { shows("2 Dokumente in 11 Gewerken") }
        rule.onNode(hasText("Estrich")).performClick()
        tap("trade.compare")
        await { exists("screen.compare.screed") }
        rule.onNode(hasText("Wagner ist 1.450,50 € günstiger als Hahn.")).assertIsDisplayed()
        // Nothing is preselected; the owner picks the dearer offer.
        rule.onNode(hasText("Angebot auswählen")).assertIsDisplayed()
        tap("compare.select.Hahn")
        rule.onNode(hasText("Hahn beauftragen")).assertIsDisplayed()
        tap("ph.Vergleich.award")
        rule.runOnUiThread { ShadowAlertDialog.getLatestAlertDialog().getButton(android.app.AlertDialog.BUTTON_POSITIVE).performClick() }
        await { shows("Beauftragt") }
        assertTrue(shows("Offen"))
        assertEquals("Beauftragt", runBlocking { repository.trades() }.first { it.id == "screed" }.statusLabel)
        assertEquals(mapOf("screed" to "Hahn"), runBlocking { repository.awardedFirms() })
        // The award shows on the Übersicht, the Gewerk screen and the Zeitplan.
        val data = runBlocking { AppData.load(repository) }
        val home = data.home.trades.first { it.tradeId == "screed" }
        assertEquals("Beauftragt", home.statusLabel)
        assertTrue(home.`when`.endsWith("Hahn"))
        assertEquals("Hahn", data.trades.getValue("screed").awardedFirm)
        assertEquals(listOf("Estrich"), data.schedule.awarded.map { it.name })
        assertTrue(data.schedule.awarded.single().sub.startsWith("✓ Hahn"))
    }

    /** A trade with a single offer awards it from the Gewerk screen; a comparison needs two. */
    @Test
    fun aSingleOfferIsAwardedFromTheTrade() {
        openOwnProject()
        tap("tab.documents")
        val id = importPdf("Wagner.pdf")
        tap("documents.row.$id")
        tap("pdf.filing")
        await { exists("screen.document.details") }
        rule.onNode(hasText("Angebot")).performClick()
        tap("document.details.trade")
        tap("document.details.trade.screed")
        rule.onNodeWithTag("document.details.firm").performTextReplacement("Wagner")
        rule.onNodeWithTag("document.details.amount").performTextReplacement("9.800")
        tap("document.details.save")
        await { shows("Angebot · Estrich") }
        rule.activity.runOnUiThread { rule.activity.onBackPressedDispatcher.onBackPressed() }
        await { exists("screen.documents") }
        tap("ph.Dokumente.bytrade")
        await { shows("1 Dokumente in 11 Gewerken") || shows("1 Dokument in 11 Gewerken") }
        rule.onNode(hasText("Estrich")).performClick()
        await { exists("screen.trade.screed") }
        rule.onNode(hasText("Angebot beauftragen")).assertIsDisplayed()
        tap("trade.compare")
        assertTrue(ShadowAlertDialog.getLatestAlertDialog().isShowing)
        rule.runOnUiThread { ShadowAlertDialog.getLatestAlertDialog().getButton(android.app.AlertDialog.BUTTON_POSITIVE).performClick() }
        await { shows("Beauftragt: Wagner") }
        assertEquals(mapOf("screed" to "Wagner"), runBlocking { repository.awardedFirms() })
        val trade = runBlocking { AppData.load(repository) }.trades.getValue("screed")
        assertNull(trade.awardOfferId)
        assertNull(trade.compareTarget)
    }

    /** A document that is no offer any more leaves the trade's offers. */
    @Test
    fun refilingRemovesTheOffer(): Unit = runBlocking {
        repository.ensureSeeded()
        repository.createProject("pnew", NewProject("Haus", "Lindenweg 3", "", "Massiv"), null, null)
        val id = importPdf("a.pdf")
        repository.saveDocumentDetails(id, DocumentDetails("offer", "screed"), withOffer = true)
        assertEquals(listOf(DocumentDetails.MISSING_PRICE), repository.offers("screed").map { it.price })
        repository.saveDocumentDetails(id, DocumentDetails("plan", "screed"), withOffer = true)
        assertTrue(repository.offers("screed").isEmpty())
    }

    @Test
    fun moneyReadsGermanAmounts() {
        assertEquals("9.800 €", Money.format(Money.parse("9.800 €")!!))
        assertEquals("9.800,50 €", Money.format(Money.parse("9800,5")!!))
        assertEquals("9.800,50 €", Money.format(Money.parse("9800.50")!!))
        listOf("", "abc", "0", "-5", "9.80.0", "1,234").forEach { assertNull(it, Money.parse(it)) }
    }
}
