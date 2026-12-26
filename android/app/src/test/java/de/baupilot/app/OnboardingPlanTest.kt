package de.baupilot.app

import de.baupilot.data.Fixture
import de.baupilot.data.FixtureJson
import de.baupilot.data.TradeWindow
import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/ux-review-onboarding.md OB-35d, OB-36, OB-38, OB-39: the plan over a project, question 6, ranges, own choices. */
class OnboardingPlanTest {
    private val standard: List<PlanTrade> = FixtureJson.decodeFromString(
        Fixture.serializer(), File(System.getProperty("baupilot.repoRoot"), "fixtures/baupilot.json").readText(),
    ).trades.sortedBy { it.phase }.map { PlanTrade(it.id, it.name, it.window) }

    /** März 2026. */
    private val march2026 = 2026 * 12 + 2

    private fun live(vararg reasons: Pair<String, String>) = standard.map { trade ->
        LiveTrade(trade.id!!, trade.name, trade.window, false, reasons.toMap()[trade.id])
    }

    private fun HousePlan.names() = trades.map { it.name }

    @Test
    fun questionSixMarksEverythingBeforeTheRunningTrade() {
        val plan = HouseQuestions.plan(standard, HouseAnswers.SAMPLE.copy(progress = "windows"))
        assertEquals("windows", plan.progress)
        assertEquals(listOf("Rohbau", "Zimmerer", "Dachdecker", "Photovoltaik"), plan.before.map { it.name })
        assertEquals("windows", plan.firstOpen(emptySet())?.id)
        // A key that left the plan means „not begun“.
        val gone = HouseQuestions.plan(standard, HouseAnswers.SAMPLE.copy(progress = "earthworks"))
        assertNull(gone.progress)
        assertEquals(emptyList<PlanTrade>(), gone.before)
        assertEquals("shell", gone.firstOpen(emptySet())?.id)
        assertEquals("roofing", gone.firstOpen(setOf("shell", "carpentry"))?.id)
    }

    @Test
    fun monthRangesFollowTheBaubeginn() {
        val plan = HouseQuestions.plan(standard, HouseAnswers.SAMPLE, start = march2026)
        val ranges = plan.trades.map { plan.range(it) }
        assertEquals("Mär – Sep 2026", ranges[0])
        assertEquals("Okt 2026", ranges[2])
        assertEquals("Nov 2026 – Jan 2027", ranges[5])
        assertEquals("Mai – Jul 2027", ranges.last())
        assertEquals("Letztes Gewerk endet voraussichtlich Juli 2027", plan.footer)
        assertFalse(plan.footer.contains("Einzug"))
    }

    @Test
    fun withoutABaubeginnThePlanShowsDurations() {
        val plan = HouseQuestions.plan(standard, HouseAnswers.SAMPLE)
        assertEquals("7 Monate", plan.range(plan.trades[0]))
        assertEquals("1 Monat", plan.range(plan.trades[2]))
        assertEquals(HouseQuestions.NO_START, plan.footer)
        assertEquals("1 Monat", HouseQuestions.range(TradeWindow(0.0, 0.4), null))
        assertEquals("2 Monate", HouseQuestions.range(TradeWindow(1.0, 3.0), null))
    }

    @Test
    fun theOwnChoiceBeatsTheAnswerWhileTheTradeStaysInThePlan() {
        var answers = HouseQuestions.choose(HouseAnswers.SAMPLE, HouseQuestions.PV, PlanChoice.Fixed)
        assertFalse(HouseQuestions.plan(standard, answers).trades.first { it.name == "Photovoltaik" }.optional)
        // Going back and choosing „Ja“ keeps the choice; „Nein“ takes Photovoltaik out, the answer wins.
        assertTrue(HouseQuestions.plan(standard, answers.copy(pv = 0)).names().contains("Photovoltaik"))
        assertFalse(HouseQuestions.plan(standard, answers.copy(pv = 1)).names().contains("Photovoltaik"))

        answers = HouseQuestions.choose(HouseAnswers.SAMPLE, "painting", PlanChoice.Excluded)
        val plan = HouseQuestions.plan(standard, answers)
        assertFalse(plan.names().contains("Maler"))
        assertTrue(RemovedTrade("painting", "Maler", "nicht geplant") in plan.removed)
        // Taking a trade out moves nothing.
        assertEquals(HouseQuestions.plan(standard, HouseAnswers.SAMPLE).trades.first { it.name == "Fliesen" }.window, plan.trades.first { it.name == "Fliesen" }.window)

        val optional = HouseQuestions.plan(standard, HouseQuestions.choose(HouseAnswers.SAMPLE, "shell", PlanChoice.Optional))
        assertTrue(optional.trades.first { it.name == "Rohbau" }.optional)
    }

    @Test
    fun plusGewerkPlacesKnownTradesAtTheirPlaceAndOthersAtTheEnd() {
        val template = standard
        var answers = HouseQuestions.add(HouseAnswers.SAMPLE, "Erdarbeiten", template)
        var plan = HouseQuestions.plan(standard, answers)
        assertEquals("Erdarbeiten", plan.names().first())
        assertFalse(plan.trades.first().optional)
        assertTrue(plan.removed.isEmpty())

        answers = HouseQuestions.add(HouseAnswers.SAMPLE, "Küche", template)
        plan = HouseQuestions.plan(standard, answers)
        assertEquals("Küche", plan.names()[plan.names().indexOf("Bodenleger") + 1])

        answers = HouseQuestions.add(HouseAnswers.SAMPLE, "Gerüstbau", template)
        plan = HouseQuestions.plan(standard, answers)
        assertEquals("Gerüstbau", plan.names().last())
        assertEquals(TradeWindow(16.5, 17.5), plan.trades.last().window)

        val suggestions = HouseQuestions.suggestions(listOf("Erdarbeiten", "Photovoltaik", "Küche", "Gerüstbau"), HouseQuestions.plan(standard, HouseAnswers.SAMPLE))
        assertEquals(listOf("Erdarbeiten", "Küche", "Gerüstbau"), suggestions)
    }

    @Test
    fun protectedTradesStayWithTheirHintAndOwnTradesAlwaysStay() {
        val pool = LiveTrade("t_pool", "Pool", TradeWindow(18.0, 19.0), false)
        val projectTrades = live("carpentry" to HouseQuestions.KEPT_OFFERS, "shell" to HouseQuestions.KEPT_DONE) + pool
        // Flachdach would remove Zimmerer, but it has offers.
        val plan = HouseQuestions.plan(standard, HouseAnswers(roof = 1), projectTrades, march2026)
        val carpentry = plan.trades.first { it.name == "Zimmerer" }
        assertEquals(HouseQuestions.KEPT_OFFERS, carpentry.kept)
        assertTrue(carpentry.locked)
        assertEquals(TradeWindow(8.0, 8.9), carpentry.window)
        assertEquals(listOf("Rohbau", "Zimmerer", "Dachdecker"), plan.names().subList(1, 4))
        assertTrue(plan.removed.isEmpty())
        assertEquals(HouseQuestions.KEPT_DONE, plan.trades.first { it.name == "Rohbau" }.kept)
        // The user's own trade stays, after its live predecessor, without a hint and without a choice.
        val own = plan.trades.last()
        assertEquals("Pool", own.name)
        assertTrue(own.locked)
        assertNull(own.kept)
        // Unprotected trades get the plan's windows and their live ids.
        assertEquals("roofing", plan.trades.first { it.name == "Dachdecker" }.id)
    }

    @Test
    fun aNewTradeOfAnEarlierPlanLeavesWhenTheAnswersDropIt() {
        val earlier = HouseQuestions.plan(standard, HouseAnswers(pv = 0))
        val projectTrades = earlier.trades.mapIndexed { i, t -> LiveTrade(t.id ?: "t_$i", t.name, t.window, t.optional) }
        val again = HouseQuestions.plan(standard, HouseAnswers(pv = 0), projectTrades)
        assertEquals(1, again.trades.count { it.name == "Photovoltaik" })
        assertEquals("t_4", again.trades.first { it.name == "Photovoltaik" }.id)
        val without = HouseQuestions.plan(standard, HouseAnswers(pv = 1), projectTrades)
        assertEquals(listOf(RemovedTrade("Photovoltaik", "Photovoltaik", "nicht geplant", liveId = "t_4")), without.removed)
        // With offers it stays.
        val kept = HouseQuestions.plan(standard, HouseAnswers(pv = 1), projectTrades.map { if (it.name == "Photovoltaik") it.copy(reason = HouseQuestions.KEPT_OFFERS) else it })
        assertTrue(kept.names().contains("Photovoltaik"))
        assertTrue(kept.removed.isEmpty())
    }
}
