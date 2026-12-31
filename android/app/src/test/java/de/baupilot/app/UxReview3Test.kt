package de.baupilot.app

import android.os.Looper
import androidx.activity.ComponentActivity
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onAllNodesWithTag
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.test.swipeLeft
import androidx.compose.ui.test.swipeRight
import de.baupilot.BaupilotApplication
import de.baupilot.MainActivity
import de.baupilot.capture.StepStatus
import de.baupilot.designsystem.components.PhotoViewer
import de.baupilot.protocol.ProtocolDocument
import de.baupilot.protocol.ProtocolHash
import de.baupilot.protocol.ProtocolPdf
import de.baupilot.protocol.ResolvedEntry
import de.baupilot.protocol.ResolvedReport
import de.baupilot.protocol.ResolvedReportPdf
import de.baupilot.screens.inspectionstep.InspectionStepScreen
import de.baupilot.screens.inspectionstep.StepAction
import de.baupilot.screens.m10.ResolvedDefectsScreen
import de.baupilot.screens.m10.ResolvedRow
import de.baupilot.screens.m10.TradeMenu
import java.io.File
import java.nio.file.Files
import java.time.Instant
import java.time.LocalDate
import kotlinx.coroutines.runBlocking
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
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.shadows.ShadowAlertDialog
import org.robolectric.annotation.Config

/** docs/ux-review-3.md UX3-2 (Bericht), UX3-5 (Heizplan, Druckprobe), UX3-11 (Foto ansehen): the logic without a screen. */
class UxReview3Test {
    private fun entry(trade: String, title: String, day: Int, reported: LocalDate? = null, photo: File? = null) =
        ResolvedEntry(trade, title, "Bad · Sanitär Becker", reported, Instant.parse("2026-12-%02dT11:00:00Z".format(day)), photo != null, photo)

    private val now = Instant.parse("2026-12-30T09:05:00Z")

    @Test
    fun reportHasOnlyTheTradesDefectsNewestFixFirst() {
        val entries = listOf(entry("plumbing", "Fuge", 11), entry("windows", "Kratzer", 14), entry("plumbing", "Silikon", 15))
        val report = ResolvedReport.build(entries, "plumbing", "Sanitär & Heizung", "Musterweg 12", now)
        assertEquals(listOf("Silikon", "Fuge"), report.items.map { it.title })
        assertEquals("30.12.2026 10:05", report.createdLocal)
        assertEquals(listOf("15.12.2026", "11.12.2026"), report.items.map { it.resolved })
        assertEquals(listOf("plumbing", "windows"), ResolvedReport.trades(entries, listOf("shell", "plumbing", "windows", "screed")))
    }

    @Test
    fun reportedOnlyWithADateAndPhotoOnlyWithAFile() {
        val file = Files.createTempFile("fix", ".jpg").toFile().apply { writeBytes(byteArrayOf(1)) }
        val gone = File(file.parentFile, "missing-${System.nanoTime()}.jpg")
        val entries = listOf(
            entry("plumbing", "A", 15, reported = LocalDate.of(2026, 12, 2), photo = file),
            entry("plumbing", "B", 14, photo = gone),
        )
        val report = ResolvedReport.build(entries, "plumbing", "Sanitär & Heizung", "Musterweg 12", now)
        assertEquals("02.12.2026", report.items[0].reported)
        assertEquals(file, report.items[0].photo)
        assertNull(report.items[1].reported)
        assertNull(report.items[1].photo)
        val lines = report.lines()
        assertTrue(lines.contains("Gemeldet am 02.12.2026"))
        assertEquals(1, lines.count { it.startsWith("Gemeldet am") })
    }

    @Test
    fun pdfHasTheTextsAndNoSignatureOrChecksum() {
        val report = ResolvedReport.build(listOf(entry("plumbing", "Silikonfuge offen", 11)), "plumbing", "Sanitär & Heizung", "Musterweg 12", now)
        val text = String(ResolvedReportPdf.render(report) { null }, Charsets.ISO_8859_1)
        listOf("(Behobene Mängel)", "(Sanitär & Heizung · Musterweg 12)", "(Erstellt am 30.12.2026 10:05)", "(Silikonfuge offen)", "(Behoben am 11.12.2026)", "(Seite 1/1)")
            .forEach { assertTrue(it, text.contains(it)) }
        listOf("SHA-256", "Unterschrift", "Gemeldet am").forEach { assertFalse(it, text.contains(it)) }
    }

    @Test
    fun theReportLeavesTheProtocolAlone() {
        // The report has its own writer; a protocol renders byte for byte as before (same hash input, same file).
        val doc = ProtocolDocument(
            protocolId = "p1", projectId = "pr1", address = "Musterweg 12", tradeId = "plumbing", tradeName = "Sanitär & Heizung",
            title = "Abnahmeprotokoll Sanitär", stats = emptyList(), defects = emptyList(), reservation = null, signatures = emptyList(),
            createdAt = "2026-12-27T09:30:00Z", createdLocal = "27.12.2026 10:30",
        )
        val before = ProtocolPdf.render(doc, ProtocolHash.contentSha256(doc))
        ResolvedReportPdf.render(ResolvedReport.build(listOf(entry("plumbing", "A", 11)), "plumbing", "Sanitär & Heizung", "Musterweg 12", now)) { null }
        assertTrue(before.contentEquals(ProtocolPdf.render(doc, ProtocolHash.contentSha256(doc))))
    }

    @Test
    fun measuredAtIsSetChangedAndCleared() {
        val at = Instant.parse("2026-12-30T09:02:31.400Z")
        val set = StoredMeasure.values("10.0", null, "bar", StoredMeasure.NONE, now = at)
        assertEquals(JsonPrimitive("2026-12-30T09:02:31Z"), set["measuredAt"])
        val stored = StoredMeasure.of(set)
        // Unchanged: no new time.
        assertFalse(StoredMeasure.values("10.0", null, "bar", stored, now = at.plusSeconds(60)).containsKey("measuredAt"))
        // Changed: the new time.
        val changed = StoredMeasure.values("10.2", null, "bar", stored, now = at.plusSeconds(60))
        assertEquals(JsonPrimitive("2026-12-30T09:03:31Z"), changed["measuredAt"])
        // Cleared: null.
        assertEquals(JsonNull, StoredMeasure.values(null, null, "bar", stored, now = at)["measuredAt"])
        // A step without `measure.time` never writes it.
        assertFalse(StoredMeasure.values("1.4", null, "%", StoredMeasure.NONE).containsKey("measuredAt"))
    }

    @Test
    fun pressureRowAndProtocolShowTheTime() {
        val model = MeasureSamples.pressure()
        assertEquals("10,0 bar · 10:02 Uhr", model.done[1].meta)
        val withPhoto = listOf(
            MeasureSamples.step("plumbing", "pressure", 2, StepStatus.OK, mapOf("measured" to "10.0", "measuredAt" to "2026-12-30T09:02:00Z"), photos = 1),
        )
        val screens = MeasureSamples.inspections(withPhoto)
        assertEquals("10,0 bar · 10:02 Uhr · 1 Foto", screens.stepScreens().getValue(AppRoute.InspectionStep("plumbing", "pressure", 3)).done[1].meta)
        assertEquals(
            listOf("Druckprobe Trinkwasser · Manometer zu Beginn" to "10,0 bar · 30.12.2026, 10:02 Uhr"),
            screens.signOffs().getValue("plumbing").measurements,
        )
        assertTrue(MeasureSamples.checklists.trades.getValue("plumbing").first { it.id == "pressure" }.steps[1].measure!!.time)
    }

    @Test
    fun heatingPlanBlockFollowsTheLinkedDocument() {
        val open = MeasureSamples.heatingPlan()
        assertEquals(StepDocument("Heizplan", "plan"), open.document)
        val linked = MeasureSamples.heatingPlan(linked = true).document!!
        assertEquals("Heizplan", linked.title)
        assertEquals(AppRoute.DocumentDetails("doc-heating-plan"), linked.target)
        // A deleted document: the block offers „Heizplan hinzufügen“ again.
        val steps = listOf(MeasureSamples.step("screed", "heating", 1, null, mapOf(StepDocument.KEY to "doc-gone")))
        assertNull(MeasureSamples.inspections(steps).stepScreens().getValue(AppRoute.InspectionStep("screed", "heating", 1)).document!!.title)
        // After sign-off only viewing.
        val signed = MeasureSamples.inspections(emptyList(), signedTrades = setOf("screed")).stepScreens()
        assertTrue(signed.getValue(AppRoute.InspectionStep("screed", "heating", 1)).document!!.locked)
    }

    @Test
    fun photoRouteSurvivesEncoding() {
        val state = AppNavigationState().logIn().open(AppRoute.Photo(PhotoSet("Ortgang", "Foto vom Mangel · Dachdecker", listOf("a/b.jpg", null), 1)))
        val restored = AppNavigationState.Saver.run {
            @Suppress("UNCHECKED_CAST")
            restore(with(object : androidx.compose.runtime.saveable.SaverScope { override fun canBeSaved(value: Any) = true }) { save(state)!! })
        }
        assertEquals(state, restored)
    }
}

/** UX3-2, UX3-5, UX3-11 on the screens. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h1600dp")
class UxReview3UiTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    private fun exists(tag: String) = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()

    private fun tap(tag: String) {
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    private fun label(tag: String) = rule.onNodeWithTag(tag).fetchSemanticsNode().config.getOrNull(SemanticsProperties.ContentDescription)?.single()

    @Test
    fun reportEntryOnlyWithFixedDefects() {
        var reports = 0
        var rows by mutableStateOf(listOf(ResolvedRow("Silikonfuge offen", "Bad OG · Sanitär Becker", "behoben 11.12.", false, null, "plumbing")))
        rule.setContent { ResolvedDefectsScreen(rows = rows, onReport = { reports++ }) }
        assertEquals("Bericht Behobene Mängel als PDF", label("resolved.report"))
        tap("resolved.report")
        assertEquals(1, reports)
        rows = emptyList()
        rule.waitForIdle()
        assertFalse(exists("resolved.report"))
    }

    @Test
    fun tradeMenuRowOnlyWithAFixedDefect() {
        var report by mutableStateOf(false)
        var opened = 0
        rule.setContent { TradeMenu(onDates = {}, onFirm = {}, onDismiss = {}, report = report, onReport = { opened++ }) }
        assertFalse(exists("trade.menu.report"))
        report = true
        rule.waitForIdle()
        tap("trade.menu.report")
        assertEquals(1, opened)
    }

    @Test
    fun stepDocumentAdds() {
        val actions = mutableListOf<StepAction>()
        rule.setContent { InspectionStepScreen(MeasureSamples.heatingPlan(), onClose = {}, onAction = { actions += it }) }
        tap("step.document.add")
        assertEquals(listOf<StepAction>(StepAction.AddDocument), actions)
        assertFalse(exists("step.document.open"))
    }

    @Test
    fun linkedDocumentOpens() {
        val actions = mutableListOf<StepAction>()
        rule.setContent { InspectionStepScreen(MeasureSamples.heatingPlan(linked = true), onClose = {}, onAction = { actions += it }) }
        assertFalse(exists("step.document.add"))
        assertEquals("Heizplan, Dokument öffnen", label("step.document.open"))
        tap("step.document.open")
        assertEquals(listOf<StepAction>(StepAction.OpenDocument(AppRoute.DocumentDetails("doc-heating-plan"))), actions)
    }

    @Test
    fun signedStepWithoutDocumentOffersNoAdd() {
        val model = MeasureSamples.heatingPlan().let { it.copy(document = it.document!!.copy(locked = true)) }
        rule.setContent { InspectionStepScreen(model, onClose = {}, onAction = {}) }
        assertFalse(exists("step.document.add"))
    }

    @Test
    fun viewerCountsPagesAndCloses() {
        var index by mutableIntStateOf(0)
        var closed = 0
        rule.setContent {
            PhotoViewer(listOf(null, null), index, "Ortgang links nicht verklebt", "Foto vom Mangel · Dachdecker", { index = it }, { closed++ })
        }
        assertTrue(rule.onAllNodes(hasText("Foto 1 von 2")).fetchSemanticsNodes().isNotEmpty())
        assertEquals("Foto 1 von 2: Ortgang links nicht verklebt", label("photo.viewer.image"))
        val node = rule.onNodeWithTag("photo.viewer.image").fetchSemanticsNode()
        assertEquals(listOf("Nächstes Foto"), node.config[SemanticsActions.CustomActions].map { it.label })
        rule.onNodeWithTag("photo.viewer.image").performTouchInput { swipeLeft() }
        rule.waitForIdle()
        assertEquals(1, index)
        assertEquals(listOf("Vorheriges Foto"), rule.onNodeWithTag("photo.viewer.image").fetchSemanticsNode().config[SemanticsActions.CustomActions].map { it.label })
        rule.onNodeWithTag("photo.viewer.image").performTouchInput { swipeRight() }
        rule.waitForIdle()
        assertEquals(0, index)
        tap("photo.viewer.close")
        assertEquals(1, closed)
    }

    @Test
    fun onePhotoHasNoActions() {
        rule.setContent { PhotoViewer(listOf(null), 0, "Riss", "Foto der Behebung · Rohbau", {}, {}) }
        assertTrue(rule.onAllNodes(hasText("Foto 1 von 1")).fetchSemanticsNodes().isNotEmpty())
        assertTrue(rule.onNodeWithTag("photo.viewer.image").fetchSemanticsNode().config.getOrNull(SemanticsActions.CustomActions).isNullOrEmpty())
    }

    @Test
    fun stepPhotoOpensTheViewerAtItsIndexAndBackCloses() {
        val model = MeasureSamples.heatingPlan().copy(photos = 2)
        var state by mutableStateOf(AppNavigationState().logIn().select(AppTab.Inspections).open(model.route))
        val data = de.baupilot.snapshot.TestAppData.load().let { it.copy(inspectionSteps = it.inspectionSteps + (model.route to model)) }
        rule.setContent { BaupilotAppContent(state, onStateChange = { state = it }, data = data) }
        rule.onAllNodes(androidx.compose.ui.test.hasContentDescription("Foto 2 von 2", substring = true))[0].performClick()
        rule.waitForIdle()
        val photo = state.path(AppTab.Inspections).last() as AppRoute.Photo
        assertEquals(1, photo.set.index)
        assertEquals("Foto zum Prüfschritt · Estrich", photo.set.sub)
        assertEquals("Foto 2 von 2: Plan vom Heizungsbauer erhalten", label("photo.viewer.image"))
        tap("photo.viewer.close")
        assertTrue(state.path(AppTab.Inspections).last() is AppRoute.InspectionStep)
    }

    @Test
    fun resolvedPhotoOpensTheViewer() {
        var state by mutableStateOf(AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.ResolvedDefects))
        val actions = object : AppActions by AppActions.None {
            override val live get() = true
            override fun loadResolved(onReady: (rows: List<ResolvedRow>, total: Int) -> Unit) =
                onReady(listOf(ResolvedRow("Riss in der Bodenplatte", "Rohbau Kraft", "behoben 18.12.", true, null, "shell")), 1)
        }
        rule.setContent { BaupilotAppContent(state, onStateChange = { state = it }, data = de.baupilot.snapshot.TestAppData.load(), actions = actions) }
        rule.waitForIdle()
        rule.onAllNodes(androidx.compose.ui.test.hasClickAction() and androidx.compose.ui.test.hasContentDescription("Foto", substring = true))[0].performClick()
        rule.waitForIdle()
        val photo = state.path(AppTab.Inspections).last() as AppRoute.Photo
        assertEquals("Riss in der Bodenplatte", photo.set.title)
        assertEquals("Foto der Behebung · Rohbau", photo.set.sub)
    }

    @Test
    fun heatingPlanFromStepIsStoredAsHeizplanAndLinked() {
        val model = MeasureSamples.heatingPlan()
        var state by mutableStateOf(AppNavigationState().logIn().select(AppTab.Inspections).open(model.route))
        val data = de.baupilot.snapshot.TestAppData.load().let { it.copy(inspectionSteps = it.inspectionSteps + (model.route to model)) }
        val imports = mutableListOf<List<String?>>()
        val recorded = mutableListOf<JsonObject>()
        val actions = object : AppActions by AppActions.None {
            override val live get() = true
            override fun importFrom(source: DocumentSource, tradeId: String?, kind: String?, title: String?, onStored: (String) -> Unit) {
                imports += listOf(source.name, tradeId, kind, title)
                onStored("doc-new")
            }
            override fun recordStep(route: AppRoute, part: String?, status: StepStatus?, values: JsonObject) {
                assertNull(status)
                recorded += values
            }
            // Delegation would send the default method to AppActions.None; keep the interface's own behaviour.
            override fun linkStepDocument(route: AppRoute.InspectionStep, documentId: String) =
                recordStep(route, null, null, JsonObject(mapOf(StepDocument.KEY to JsonPrimitive(documentId))))
        }
        rule.setContent { BaupilotAppContent(state, onStateChange = { state = it }, data = data, actions = actions) }
        tap("step.document.add")
        assertTrue(exists("documentSource"))
        tap("documentSource.file")
        assertEquals(listOf(listOf<String?>("File", "screed", "plan", "Heizplan")), imports)
        assertEquals(listOf(JsonObject(mapOf(StepDocument.KEY to JsonPrimitive("doc-new")))), recorded)
        assertEquals(model.route, state.path(AppTab.Inspections).last())
    }
}

/** UX3-12 through [MainActivity]: „Beispiel ansehen“ on the empty state while signed in. */
@RunWith(RobolectricTestRunner::class)
@Config(qualifiers = "+w411dp-h3000dp")
class EmptyStateExampleUiTest {
    @get:Rule
    val rule = createAndroidComposeRule<MainActivity>()

    private val services get() = (RuntimeEnvironment.getApplication() as BaupilotApplication).services

    private fun exists(tag: String) = rule.onAllNodesWithTag(tag).fetchSemanticsNodes().isNotEmpty()

    private fun await(condition: () -> Boolean) = rule.waitUntil(10_000) {
        shadowOf(Looper.getMainLooper()).idle()
        condition()
    }

    private fun tap(tag: String) {
        await { exists(tag) }
        rule.onNodeWithTag(tag).performClick()
        rule.waitForIdle()
    }

    private fun toEmptyState(): Pair<Any, Int> {
        tap("login.submit")
        await { exists("screen.home") }
        runBlocking { services.repository.deleteProject(services.repository.project().id) }
        await { exists("screen.empty") }
        return runBlocking { services.database.records().projectIds() to services.database.outbox().all().size }
    }

    private fun stored() = runBlocking { services.database.records().projectIds() to services.database.outbox().all().size }

    @Test
    fun exampleThenOwnProjectOpensTheFormAndCancelReturns() {
        val before = toEmptyState()
        tap("empty.example")
        await { exists("example.banner") && exists("screen.home") }
        tap("example.create")
        await { exists("screen.project.new") }
        assertFalse(services.example.value)
        assertFalse(exists("screen.register"))
        tap("nav.close")
        await { exists("screen.empty") }
        assertEquals(before, stored())
    }

    @Test
    fun signingOutInTheExampleSignsOut() {
        val before = toEmptyState()
        tap("empty.example")
        await { exists("example.banner") }
        assertEquals(before, stored())
        tap("nav.avatar")
        tap("ph.Profil.row.7")
        // The deleted project left an unsent change: the usual question before signing out.
        await { ShadowAlertDialog.getLatestAlertDialog()?.isShowing == true }
        (ShadowAlertDialog.getLatestAlertDialog() as android.app.AlertDialog).getButton(android.app.AlertDialog.BUTTON_POSITIVE).performClick()
        await { exists("screen.login") }
        assertFalse(services.example.value)
    }
}
