package de.baupilot.snapshot

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import app.cash.paparazzi.Paparazzi
import de.baupilot.app.AppData
import de.baupilot.app.BaupilotAppContent
import de.baupilot.app.HouseAnswers
import de.baupilot.app.HouseQuestions
import de.baupilot.app.ExampleMode
import de.baupilot.app.FirstSteps
import de.baupilot.app.LocalExampleMode
import de.baupilot.app.LocalSyncStatus
import de.baupilot.app.SyncStatus
import androidx.compose.runtime.CompositionLocalProvider
import de.baupilot.screens.ResolveDefectDialog
import de.baupilot.screens.ScreenCopy
import de.baupilot.screens.costs.ExpenseDraft
import de.baupilot.screens.costs.ExpenseReceipt
import de.baupilot.screens.costs.ExpenseScreen
import de.baupilot.screens.ownpoint.DocumentSourceCopy
import de.baupilot.screens.ownpoint.DocumentSourceSheet
import de.baupilot.screens.m10.ResolvedDefectsScreen
import de.baupilot.screens.m10.ResolvedRow
import de.baupilot.screens.projects.HousePlanScreen
import de.baupilot.screens.projects.HouseQuestionsScreen
import java.io.File
import javax.imageio.ImageIO
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.junit.runners.Parameterized

/**
 * Gallery states of docs/ux-review-2-felder.md (screens 44, 65, 66, 73) and docs/ux-review-2-erster-start.md (screens 2,
 * 36): each is compared with its app golden `<Screen>_<Zustand>` under `android/app/src/test/goldens`;
 * [StateDesignCheckTest] keeps that within 1.5 % of the approved state picture
 * `docs/ux-review-2/<felder|erster-start>/zustaende/<Screen>_<Zustand>_android_<mode>.png` (M10-D5).
 */
object StateCatalog {
    private val sample = HouseAnswers().with(1, ScreenCopy.HouseQuestions.SAMPLE_PICK)

    val states: List<Pair<String, @Composable (AppData) -> Unit>> = listOf(
        "HausFragen_Frage6" to { _ -> HouseQuestionsScreen(step = HouseQuestions.START_STEP, answers = sample, month = HouseAnswers.SAMPLE_START) },
        "HausFragen_Frage7" to { _ -> HouseQuestionsScreen(step = HouseQuestions.MOVE_IN_STEP, answers = sample, month = HouseAnswers.SAMPLE_MOVE_IN) },
        "ZeitplanVorschau_Einzug" to { data -> HousePlanScreen(plan = data.housePlan.plan(HouseAnswers.SHOWN_SAMPLE.copy(moveIn = HouseAnswers.SAMPLE_MOVE_IN))) },
        "BehobeneMaengel_Foto" to { _ -> ResolvedDefectsScreen(rows = ResolvedRow.sample(photoRow = 0)) },
        "BehobenMarkieren_Foto" to { data ->
            Box(Modifier.fillMaxSize()) {
                BaupilotAppContent(state = ScreenCatalog.state("AbnMaengel"), onStateChange = {}, data = data)
                ResolveDefectDialog(today = data.today, onConfirm = null, onClose = {}, photo = true)
            }
        },
        // ES-1: day 1 of a new project (house questions applied), with the demo data around it as in the prototype.
        "Home_Schritte" to { data ->
            BaupilotAppContent(state = ScreenCatalog.state("Home"), onStateChange = {}, data = data.copy(firstSteps = FirstSteps.SAMPLE))
        },
        // ES-6: the example mode's strip.
        "Home_Beispiel" to { data ->
            CompositionLocalProvider(LocalExampleMode provides ExampleMode()) {
                BaupilotAppContent(state = ScreenCatalog.state("Home"), onStateChange = {}, data = data)
            }
        },
        // ES-9: two changes failed for good.
        "Home_SyncFehler" to { data ->
            val sync = SyncStatus(offline = false, pending = 0, lastSyncAt = null, clock = java.time.Clock.systemUTC(), failed = 2)
            CompositionLocalProvider(LocalSyncStatus provides sync) {
                BaupilotAppContent(state = ScreenCatalog.state("Home"), onStateChange = {}, data = data)
            }
        },
        // docs/willkommen-und-bestaetigung.md WB-3: the address is not confirmed yet.
        "Home_Bestaetigen" to { data ->
            CompositionLocalProvider(de.baupilot.app.LocalEmailReminder provides de.baupilot.app.EmailReminder()) {
                BaupilotAppContent(state = ScreenCatalog.state("Home"), onStateChange = {}, data = data)
            }
        },
        // ES-7: the sheet in the example mode over the Übersicht with its strip.
        "ProjektWechseln_Beispiel" to { data ->
            CompositionLocalProvider(LocalExampleMode provides ExampleMode()) {
                BaupilotAppContent(state = ScreenCatalog.state("ProjektWechseln"), onStateChange = {}, data = data)
            }
        },
        // docs/ux-review-2-scannen.md SC-4: „Ausgabe“ with the prototype's receipt, and screen 74 titled „Beleg hinzufügen“ over it.
        "Ausgabe_Beleg" to { data ->
            ExpenseScreen(
                ExpenseDraft.SAMPLE, data.tradeOrder.map { it to (data.tradeNames[it] ?: it) }, receipt = ExpenseReceipt.SAMPLE,
            )
        },
        "DokQuelle_Beleg" to { data ->
            Box(Modifier.fillMaxSize()) {
                BaupilotAppContent(state = ScreenCatalog.state("Ausgabe"), onStateChange = {}, data = data)
                DocumentSourceSheet(onScan = {}, onPhoto = {}, onFile = {}, onDismiss = {}, title = DocumentSourceCopy.RECEIPT_TITLE)
            }
        },
        // docs/ux-review-2-messschritte.md MS-5 and MS-4: the format error and the daily readings of screen 75.
        "Messschritt_Fehler" to { data -> MessschrittState(data, de.baupilot.app.MeasureSamples.slope("1.45")) },
        "Messschritt_Tage" to { data -> MessschrittState(data, de.baupilot.app.MeasureSamples.heating()) },
        // docs/ux-review-3.md UX3-5: the Heizplan block (without and with the document) and the time of the Druckprobe.
        "Messschritt_Heizplan" to { data -> MessschrittState(data, de.baupilot.app.MeasureSamples.heatingPlan()) },
        "Messschritt_HeizplanDok" to { data -> MessschrittState(data, de.baupilot.app.MeasureSamples.heatingPlan(linked = true)) },
        "Messschritt_Druck" to { data -> MessschrittState(data, de.baupilot.app.MeasureSamples.pressure()) },
        // UX3-2: „Behobene Mängel als PDF“ in the Gewerk-Menü (Estrich, gallery state report = true).
        "GewerkMenue_Bericht" to { data -> BaupilotAppContent(state = ScreenCatalog.state("GewerkMenue"), onStateChange = {}, data = data.copy(reportTrades = setOf("screed"))) },
        // docs/ux-review-4.md UX4-A: the Fertighaus question (Technikfertig), its plan and the Hausanbieter over Estrich.
        "HausFragen_Ausbaustufe" to { _ ->
            HouseQuestionsScreen(step = HouseQuestions.PREFAB_STEP, answers = sample.copy(prefab = 1), prefab = true)
        },
        // UX4-B: question 5 with the prototype's rows (Ja, Vielleicht, Nein, Nein, Ja, then the four new ones Nein).
        "HausFragen_Frage5" to { _ ->
            HouseQuestionsScreen(step = HouseQuestions.EXTRAS_STEP, answers = sample.copy(extras = listOf(0, 1, 2, 2, 0, 2, 2, 2, 2)))
        },
        "ZeitplanVorschau_Fertighaus" to { data ->
            HousePlanScreen(plan = data.housePlan.copy(prefab = true).plan(HouseAnswers.SHOWN_SAMPLE.copy(prefab = 1)))
        },
        "GewerkMenue_Hausanbieter" to { data -> BaupilotAppContent(state = ScreenCatalog.state("GewerkMenue"), onStateChange = {}, data = data.copy(provider = PROVIDER)) },
        "FirmaHinzufuegen_Hausanbieter" to { data -> BaupilotAppContent(state = ScreenCatalog.state("FirmaHinzufuegen"), onStateChange = {}, data = data.copy(provider = PROVIDER)) },
    )

    /** UX4-A: the gallery's Hausanbieter (prototype `haus = true`): the firm as created, over the demo's Estrich. */
    private val PROVIDER = de.baupilot.app.Provider("firm_house", de.baupilot.app.Provider.NAME, trades = setOf("screed"))

    @Composable
    private fun MessschrittState(data: AppData, model: de.baupilot.app.StepModel) {
        val state = de.baupilot.app.AppNavigationState().logIn().select(de.baupilot.app.AppTab.Inspections).open(model.route)
        BaupilotAppContent(state = state, onStateChange = {}, data = data.copy(inspectionSteps = data.inspectionSteps + (model.route to model)))
    }

    /** docs/ux-review-3.md: the states of UX-Review 3 lie under `docs/ux-review-3/zustaende`. */
    private val review3 = setOf("Messschritt_Heizplan", "Messschritt_HeizplanDok", "Messschritt_Druck", "GewerkMenue_Bericht")

    /** docs/ux-review-4.md: the states of UX-Review 4 lie under `docs/ux-review-4/zustaende`. */
    private val review4 = setOf(
        "HausFragen_Ausbaustufe", "HausFragen_Frage5", "ZeitplanVorschau_Fertighaus", "GewerkMenue_Hausanbieter", "FirmaHinzufuegen_Hausanbieter",
    )

    /** The approved picture of [name] in [mode] (relative to the repository root). */
    fun picture(name: String, mode: SnapshotMode): String =
        if (name in review4) {
            "docs/ux-review-4/zustaende/${name}_android_${mode.fileSuffix}.png"
        } else if (name in review3) {
            "docs/ux-review-3/zustaende/${name}_android_${mode.fileSuffix}.png"
        } else {
            "docs/ux-review-2/${folder(name)}/zustaende/${name}_android_${mode.fileSuffix}.png"
        }

    /** Where the approved picture of [name] lies. */
    fun folder(name: String): String = when {
        name.startsWith("Home_") || name.startsWith("ProjektWechseln_") -> "erster-start"
        name.startsWith("Ausgabe_") || name.startsWith("DokQuelle_") -> "scannen"
        name.startsWith("Messschritt_") -> "messschritte"
        else -> "felder"
    }
}

private fun Paparazzi.snapshotState(name: String) {
    val data = TestAppData.load()
    val content = StateCatalog.states.first { it.first == name }.second
    snapshot(name = name) { content(data) }
}

@RunWith(Parameterized::class)
class StateLightSnapshotTest(private val name: String) {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.LIGHT), SnapshotMode.LIGHT)

    @Test
    fun state() = paparazzi.snapshotState(name)

    companion object {
        @JvmStatic
        @Parameterized.Parameters(name = "{0}")
        fun states(): List<Array<Any>> = StateCatalog.states.map { arrayOf<Any>(it.first) }
    }
}

@RunWith(Parameterized::class)
class StateDarkSnapshotTest(private val name: String) {
    @get:Rule
    val paparazzi = baupilotPaparazzi(GoldenSnapshotHandler(SnapshotMode.DARK), SnapshotMode.DARK)

    @Test
    fun state() = paparazzi.snapshotState(name)

    companion object {
        @JvmStatic
        @Parameterized.Parameters(name = "{0}")
        fun states(): List<Array<Any>> = StateCatalog.states.map { arrayOf<Any>(it.first) }
    }
}

/** M10-D5 for the states: each golden within 1.5 % of its approved picture. */
class StateDesignCheckTest {
    private val root = File(requireNotNull(System.getProperty("baupilot.repoRoot")))

    @Test
    fun everyStateGoldenIsWithinOnePointFivePercentOfItsDesign() {
        for (name in StateCatalog.states.map { it.first }) {
            for (mode in SnapshotMode.entries) {
                val golden = ImageIO.read(File(root, "android/app/src/test/goldens/${name}_${mode.fileSuffix}.png"))
                val design = ImageIO.read(File(root, StateCatalog.picture(name, mode)))
                val percent = M10DesignCheckTest.meanDeltaPercent(golden, design)
                val limit = M10DesignCheckTest.limitOf(name)
                assertTrue("$name ${mode.fileSuffix}: $percent % > $limit %", percent <= limit)
            }
        }
    }
}
