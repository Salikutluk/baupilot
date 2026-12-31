package de.baupilot.app

import de.baupilot.data.FixtureJson
import de.baupilot.data.Fixture
import de.baupilot.data.TradeWindow
import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/haus-fragen.md: the rules of the six questions over the 11 standard trades. */
class HouseQuestionsTest {
    private val standard: List<PlanTrade> = FixtureJson.decodeFromString(
        Fixture.serializer(), File(System.getProperty("baupilot.repoRoot"), "fixtures/baupilot.json").readText(),
    ).trades.sortedBy { it.phase }.map { PlanTrade(it.id, it.name, it.window) }

    private fun plan(answers: HouseAnswers) = HouseQuestions.plan(standard, answers)
    private fun HousePlan.names() = trades.map { it.name }
    private fun HousePlan.window(name: String) = trades.first { it.name == name }.window
    private fun HousePlan.isOptional(name: String) = trades.first { it.name == name }.optional

    @Test
    fun defaultsKeepTheElevenStandardTrades() {
        val result = plan(HouseAnswers())
        assertEquals(standard, result.trades)
        assertEquals(emptyList<RemovedTrade>(), result.removed)
        assertEquals("open", result.basement) // ES-2: a skipped question 1
    }

    @Test
    fun basementYesKeepsEarthworksFixedAndSkipsQuestionTwo() {
        val answers = HouseAnswers(basement = 0, earthworks = 1)
        assertEquals(3, HouseQuestions.next(1, answers))
        assertEquals(1, HouseQuestions.previous(3, answers))
        val result = plan(answers)
        assertEquals("yes", result.basement)
        assertTrue("Erdarbeiten" in result.names())
        assertEquals(false, result.isOptional("Erdarbeiten"))
    }

    /** UX-31: „Frage n von N“ counts only the asked questions. */
    @Test
    fun theCounterCountsOnlyAskedQuestions() {
        // FE-1/FE-2: 7 with a basement (question 2 falls away), else 8.
        val basement = HouseAnswers(basement = 0)
        assertEquals(7, HouseQuestions.asked(basement))
        assertEquals((1..7).toList(), listOf(1, 3, 4, 5, 6, 7, 8).map { HouseQuestions.position(it, basement) })
        for (answers in listOf(HouseAnswers(), HouseAnswers(basement = 1), HouseAnswers(basement = 2))) {
            assertEquals(8, HouseQuestions.asked(answers))
            assertEquals((1..8).toList(), (1..8).map { HouseQuestions.position(it, answers) })
        }
    }

    @Test
    fun basementNoOrOpenAsksQuestionTwo() {
        assertEquals(2, HouseQuestions.next(1, HouseAnswers(basement = 1)))
        assertEquals(2, HouseQuestions.previous(3, HouseAnswers(basement = 2)))
        assertEquals(0, HouseQuestions.previous(1, HouseAnswers()))
        assertEquals("no", plan(HouseAnswers(basement = 1)).basement)
        assertEquals("open", plan(HouseAnswers(basement = 2)).basement)
    }

    @Test
    fun noEarthworksRemovesThemAndMovesEveryFollowerEarlier() {
        val result = plan(HouseAnswers(basement = 1, earthworks = 1))
        assertEquals(listOf(RemovedTrade("earthworks", "Erdarbeiten", "keine Erdarbeiten")), result.removed)
        assertEquals(10, result.trades.size)
        // Erdarbeiten ran 0–1.5: Rohbau now starts at the Baubeginn, Außenanlagen 15.5–18 → 14–16.5.
        assertEquals(TradeWindow(0.0, 6.5), result.window("Rohbau"))
        assertEquals(TradeWindow(7.3, 8.0), result.window("Dachdecker"))
        assertEquals(TradeWindow(14.0, 16.5), result.window("Außenanlagen"))
    }

    @Test
    fun unknownEarthworksStayOptional() {
        val result = plan(HouseAnswers(basement = 2, earthworks = 2))
        assertTrue(result.isOptional("Erdarbeiten"))
        assertEquals(TradeWindow(1.5, 8.0), result.window("Rohbau"))
    }

    @Test
    fun flatRoofRemovesTheCarpenterWithShiftAndAnOpenRoofMakesItOptional() {
        val flat = plan(HouseAnswers(roof = 1))
        assertEquals(listOf(RemovedTrade("carpentry", "Zimmerer", "Flachdach")), flat.removed)
        assertEquals(TradeWindow(1.5, 8.0), flat.window("Rohbau"))
        // Zimmerer ran 8–8.9: Dachdecker 8.8–9.5 → 7.9–8.6.
        assertEquals(TradeWindow(7.9, 8.6), flat.window("Dachdecker"))
        assertTrue(plan(HouseAnswers(roof = 2)).isOptional("Zimmerer"))
        assertEquals(standard, plan(HouseAnswers(roof = 0)).trades)
    }

    @Test
    fun photovoltaicsFollowTheRooferForOneMonthAndPushNothing() {
        val yes = plan(HouseAnswers(pv = 0))
        assertEquals(listOf("Dachdecker", "Photovoltaik", "Fenster & Türen"), yes.names().subList(3, 6))
        assertEquals(PlanTrade(null, "Photovoltaik", TradeWindow(9.5, 10.5), optional = false), yes.trades[4])
        assertEquals(TradeWindow(9.4, 10.0), yes.window("Fenster & Türen"))
        assertTrue(plan(HouseAnswers(pv = 2)).isOptional("Photovoltaik"))
        assertEquals(11, plan(HouseAnswers(pv = 1)).trades.size)
    }

    @Test
    fun extrasArePlacedAfterTheirPredecessors() {
        val result = plan(HouseAnswers(extras = listOf(1, 0, 1, 0, 0)))
        assertEquals(
            listOf(
                "Erdarbeiten", "Rohbau", "Zimmerer", "Dachdecker", "Fenster & Türen", "Elektro", "Trockenbau", "Sanitär & Heizung",
                "Estrich", "Treppe", "Fliesen", "Maler", "Bodenleger", "Küche", "Außenanlagen",
            ),
            result.names(),
        )
        assertEquals(TradeWindow(12.0, 13.0), result.window("Trockenbau"))
        assertEquals(TradeWindow(13.0, 14.0), result.window("Treppe"))
        assertEquals(TradeWindow(15.0, 16.0), result.window("Bodenleger"))
        assertEquals(TradeWindow(15.0, 16.0), result.window("Küche"))
        assertTrue(result.isOptional("Außenanlagen"))
        assertTrue(result.isOptional("Trockenbau"))
        assertEquals(2, result.optionalCount)
        // Küche without Bodenleger still follows Maler.
        assertEquals("Küche", plan(HouseAnswers(extras = listOf(0, 2, 2, 0, 2))).names()[10])
    }

    @Test
    fun noOutdoorWorksRemovesThemWithoutShift() {
        val result = plan(HouseAnswers(extras = listOf(2, 2, 2, 2, 2)))
        assertEquals(listOf(RemovedTrade("landscaping", "Außenanlagen", "nicht geplant")), result.removed)
        assertEquals(10, result.trades.size)
    }

    @Test
    fun theSampleIsThePrototypesPlan() {
        val result = plan(HouseAnswers.SAMPLE)
        assertEquals(
            listOf(
                "Rohbau", "Zimmerer", "Dachdecker", "Photovoltaik", "Fenster & Türen", "Elektro", "Sanitär & Heizung", "Estrich",
                "Fliesen", "Maler", "Bodenleger", "Außenanlagen",
            ),
            result.names(),
        )
        assertEquals(listOf("Photovoltaik", "Bodenleger"), result.trades.filter { it.optional }.map { it.name })
        assertEquals("12 Gewerke · davon 2 optional", de.baupilot.screens.ScreenCopy.HouseQuestions.planSub(result.trades.size, result.optionalCount))
    }

    @Test
    fun answersSurviveTheSaver() {
        val answers = HouseAnswers(1, 2, 0, 2, listOf(0, 1, 2, 1, 0, 2, 0, 1, 2))
        assertEquals(answers, HouseAnswers.decode(answers.encode()))
        assertEquals(HouseAnswers(), HouseAnswers.decode(listOf("1", "2")))
        val own = HouseQuestions.choose(answers.copy(progress = "shell", added = listOf("Gerüstbau")), "painting", PlanChoice.Optional)
        assertEquals(own, HouseAnswers.decode(own.encode()))
    }

    // ---- docs/ux-review-2-felder.md FE-1 to FE-3 ----

    private val march2026 = 2026 * 12 + 2

    @Test
    fun theWarningComesOnlyWhenThePlanEndsAfterTheMoveIn() {
        val base = HouseQuestions.plan(standard, HouseAnswers.SAMPLE, start = march2026)
        val end = base.endMonth!!
        fun late(moveIn: String) = HouseQuestions.plan(standard, HouseAnswers.SAMPLE.copy(moveIn = moveIn), start = march2026).late
        val endText = HouseQuestions.monthLabel("${end % 12 + 1}.${end / 12}")
        val before = HouseQuestions.monthLabel("${(end - 1) % 12 + 1}.${(end - 1) / 12}")
        assertEquals("Ihr Zeitplan endet nach dem geplanten Einzug im $before.", late(before))
        assertEquals(null, late(endText))
        assertEquals(null, late(""))
        // Without a Baubeginn (durations) there is nothing to compare.
        assertEquals(null, HouseQuestions.plan(standard, HouseAnswers.SAMPLE.copy(moveIn = before)).late)
        assertEquals(null, HouseQuestions.plan(standard, HouseAnswers.SAMPLE.copy(start = "", moveIn = before), start = march2026).late)
    }

    @Test
    fun theWarningFollowsTheChoices() {
        // OB-39: taking the last trade out moves the end month before the Einzug.
        val answers = HouseAnswers.SAMPLE.copy(moveIn = "Juni 2027")
        val plan = HouseQuestions.plan(standard, answers, start = march2026)
        assertTrue(plan.late != null)
        val last = plan.trades.filter { !it.optional }.maxBy { it.window.endMonth }
        val without = HouseQuestions.plan(standard, HouseQuestions.choose(answers, last.key, PlanChoice.Excluded), start = march2026)
        assertTrue(without.endMonth!! < plan.endMonth!!)
    }

    @Test
    fun startAndMoveInComeFromTheAnswersElseTheProject() {
        val stored = HouseQuestions.plan(standard, HouseAnswers.SAMPLE, start = march2026, moveIn = "01.09.2027")
        assertEquals("September 2027", stored.moveInText)
        val changed = HouseQuestions.plan(standard, HouseAnswers.SAMPLE.copy(start = "März 2027"), start = march2026)
        assertEquals(2027 * 12 + 2, changed.start)
        assertEquals("", HouseQuestions.monthLabel("bald"))
        // Both survive the saver (OB-35e).
        val answers = HouseAnswers.SAMPLE.copy(start = "", moveIn = "Mai 2028")
        assertEquals(answers, HouseAnswers.decode(answers.encode()))
    }
}
