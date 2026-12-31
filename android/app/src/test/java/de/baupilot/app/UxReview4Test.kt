package de.baupilot.app

import de.baupilot.data.CostInputs
import de.baupilot.data.CostKind
import de.baupilot.data.CostModel
import de.baupilot.data.Fixture
import de.baupilot.data.FixtureJson
import de.baupilot.data.Offer
import de.baupilot.data.PlatformText
import de.baupilot.data.TradeWindow
import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** docs/ux-review-4.md UX4-A/UX4-B: the plan rules of a Fertighaus and the four new rows of question 5. */
class UxReview4Test {
    private val fixture = FixtureJson.decodeFromString(
        Fixture.serializer(), File(System.getProperty("baupilot.repoRoot"), "fixtures/baupilot.json").readText(),
    )
    private val standard: List<PlanTrade> = fixture.trades.sortedBy { it.phase }.map { PlanTrade(it.id, it.name, it.window) }

    private fun prefab(answers: HouseAnswers, start: Int? = null) = HouseQuestions.plan(standard, answers, start = start, prefab = true)
    private fun HousePlan.window(name: String) = trades.first { it.name == name }.window
    private fun HousePlan.provider(name: String) = trades.first { it.name == name }.provider

    /** AndZeitplanVorschau `fertig = true`: Technikfertig, the sample answers, Baubeginn März 2027. */
    @Test
    fun theSampleIsThePrototypesFertighausPlan() {
        val plan = prefab(HouseAnswers.SAMPLE.copy(prefab = 1), start = 2027 * 12 + 2)
        val m = HouseQuestions.ASSEMBLY
        val h = HouseQuestions.PROVIDER
        assertEquals(
            listOf(
                Triple("Bodenplatte", "Mär 2027", null), Triple("Rohbau", "Apr 2027", m), Triple("Zimmerer", "Apr 2027", m),
                Triple("Dachdecker", "Apr 2027", m), Triple("Photovoltaik", "Mai 2027", null), Triple("Fenster & Türen", "Apr 2027", m),
                Triple("Elektro", "Mai – Jun 2027", h), Triple("Sanitär & Heizung", "Mai – Jul 2027", h), Triple("Estrich", "Jun – Jul 2027", null),
                Triple("Fliesen", "Jul – Aug 2027", null), Triple("Maler", "Aug – Sep 2027", null), Triple("Bodenleger", "Okt 2027", null),
                Triple("Außenanlagen", "Okt – Dez 2027", null),
            ),
            plan.trades.map { Triple(it.name, plan.range(it), it.provider) },
        )
        assertEquals(2, plan.optionalCount)
        assertEquals("Letztes Gewerk endet voraussichtlich Dezember 2027", plan.footer)
        assertEquals(listOf("Rohbau", "Zimmerer", "Dachdecker", "Fenster & Türen", "Elektro", "Sanitär & Heizung"), plan.providerTrades.map { it.name })
    }

    @Test
    fun eachAusbaustufeTakesItsTradesAndThoseBefore() {
        val extras = listOf(0, 0, 0, 2, 0, 0, 0, 0, 2) // Bodenleger, Trockenbau, Treppe, Innenputz, Außenputz, Innentüren Ja
        fun taken(stage: Int) = prefab(HouseAnswers(basement = 1, earthworks = 0, roof = 0, pv = 1, extras = extras, prefab = stage)).providerTrades.map { it.name }.toSet()
        val hull = setOf("Rohbau", "Zimmerer", "Dachdecker", "Fenster & Türen", "Außenputz/Fassade")
        val technik = hull + setOf("Elektro", "Sanitär & Heizung")
        val belag = technik + setOf("Estrich", "Innenputz", "Trockenbau")
        val key = belag + setOf("Fliesen", "Maler", "Bodenleger", "Innentüren", "Treppe")
        assertEquals(hull, taken(0))
        assertEquals(technik, taken(1))
        assertEquals(belag, taken(2))
        assertEquals(key, taken(3))
        // „Weiß ich noch nicht“ and unanswered: the hull.
        assertEquals(hull, taken(4))
        assertEquals(hull, taken(-1))
        // Never: Erdarbeiten, Bodenplatte, Außenanlagen, Photovoltaik, Küche, Garage/Carport.
        val never = setOf("Erdarbeiten", "Bodenplatte", "Außenanlagen", "Photovoltaik", "Küche", "Garage/Carport")
        assertTrue(never.none { it in taken(3) })
        // A new trade of the stage counts only when it is in the plan (Außenputz/Fassade „Nein“).
        val without = prefab(HouseAnswers(basement = 1, prefab = 0)).providerTrades.map { it.name }.toSet()
        assertEquals(hull - "Außenputz/Fassade", without)
    }

    @Test
    fun bodenplatteOrKellerComesBeforeTheHouseAtTheRohbausStart() {
        // „Ja, mit Keller“: Erdarbeiten stay (0–1.5), Keller 2 months from the Rohbau's start, Hausmontage after it.
        val keller = prefab(HouseAnswers(basement = 0, prefab = 0))
        assertEquals(listOf("Erdarbeiten", "Keller", "Rohbau"), keller.trades.take(3).map { it.name })
        assertEquals(TradeWindow(1.5, 3.5), keller.window("Keller"))
        assertEquals(TradeWindow(3.5, 4.5), keller.window("Rohbau"))
        assertNull(keller.provider("Keller"))
        // „Nein, auf Bodenplatte“: Bodenplatte, 1 month.
        val plate = prefab(HouseAnswers(basement = 1, earthworks = 0, prefab = 0))
        assertEquals(TradeWindow(1.5, 2.5), plate.window("Bodenplatte"))
        // „Noch offen“ or unanswered: Bodenplatte/Keller, 1 month.
        assertEquals(TradeWindow(1.5, 2.5), prefab(HouseAnswers(basement = 2, prefab = 0)).window("Bodenplatte/Keller"))
        assertEquals(TradeWindow(1.5, 2.5), prefab(HouseAnswers(prefab = 0)).window("Bodenplatte/Keller"))
        // No Fertighaus: no such trade.
        assertFalse(HouseQuestions.plan(standard, HouseAnswers()).trades.any { it.name.startsWith("Bodenplatte") })
    }

    @Test
    fun theHausmontageSharesOneMonthAndTheFollowersMoveOnByTheMonthsSaved() {
        val plan = prefab(HouseAnswers(basement = 1, earthworks = 0, prefab = 0))
        for (name in listOf("Rohbau", "Zimmerer", "Dachdecker", "Fenster & Türen")) {
            assertEquals(name, TradeWindow(2.5, 3.5), plan.window(name))
            assertEquals(HouseQuestions.ASSEMBLY, plan.provider(name))
        }
        // Fenster & Türen ended at 10, the Hausmontage ends at 3.5: 6.5 months earlier.
        assertEquals(TradeWindow(3.6, 5.5), plan.window("Elektro"))
        assertEquals(TradeWindow(9.0, 11.5), plan.window("Außenanlagen"))
        assertEquals(TradeWindow(0.0, 1.5), plan.window("Erdarbeiten"))
        // Flachdach: Zimmerer gone, the other three still share the month.
        val flat = prefab(HouseAnswers(basement = 1, earthworks = 0, roof = 1, prefab = 0))
        assertFalse(flat.trades.any { it.name == "Zimmerer" })
        assertEquals(TradeWindow(2.5, 3.5), flat.window("Dachdecker"))
        assertEquals(TradeWindow(3.6, 5.5), flat.window("Elektro"))
    }

    @Test
    fun massivAndHolzStayAsBefore() {
        val before = HouseQuestions.plan(standard, HouseAnswers.SAMPLE)
        assertEquals(before, HouseQuestions.plan(standard, HouseAnswers.SAMPLE.copy(prefab = 1)))
        assertTrue(before.providerTrades.isEmpty())
    }

    @Test
    fun theFertighausQuestionComesFirst() {
        val answers = HouseAnswers(basement = 1)
        assertEquals(HouseQuestions.PREFAB_STEP, HouseQuestions.first(true))
        assertEquals(1, HouseQuestions.first(false))
        assertEquals(9, HouseQuestions.asked(answers, prefab = true))
        assertEquals(8, HouseQuestions.asked(HouseAnswers(basement = 0), prefab = true))
        assertEquals(1, HouseQuestions.position(HouseQuestions.PREFAB_STEP, answers, prefab = true))
        assertEquals(2, HouseQuestions.position(1, answers, prefab = true))
        assertEquals(9, HouseQuestions.position(8, answers, prefab = true))
        assertEquals(1, HouseQuestions.next(HouseQuestions.PREFAB_STEP, answers))
        assertEquals(HouseQuestions.PREFAB_STEP, HouseQuestions.previous(1, answers, prefab = true))
        assertEquals(0, HouseQuestions.previous(HouseQuestions.PREFAB_STEP, answers, prefab = true))
        assertEquals(0, HouseQuestions.previous(1, answers))
        assertEquals(2, HouseAnswers().with(HouseQuestions.PREFAB_STEP, 2).of(HouseQuestions.PREFAB_STEP))
    }

    @Test
    fun theFourNewRowsTakeTheirPlaces() {
        val plan = HouseQuestions.plan(standard, HouseAnswers(extras = listOf(0, 0, 2, 0, 2, 0, 0, 0, 1)))
        val names = plan.trades.map { it.name }
        fun after(name: String) = names[names.indexOf(name) - 1]
        assertEquals("Sanitär & Heizung", after("Innenputz"))
        assertEquals("Fenster & Türen", after("Außenputz/Fassade"))
        assertEquals("Küche", after("Innentüren"))
        assertEquals("Außenanlagen", after("Garage/Carport"))
        assertTrue(plan.trades.first { it.name == "Garage/Carport" }.optional)
        // One month from the predecessor's end; nothing moves.
        assertEquals(TradeWindow(12.2, 13.2), plan.trades.first { it.name == "Innenputz" }.window)
        assertEquals(TradeWindow(15.0, 16.0), plan.trades.first { it.name == "Innentüren" }.window)
        assertEquals(TradeWindow(15.5, 18.0), plan.trades.first { it.name == "Außenanlagen" }.window)
        // Default Nein: none of them.
        assertTrue(HouseQuestions.plan(standard, HouseAnswers()).trades.none { it.name in HouseQuestions.EXTRAS.drop(5) })
    }

    @Test
    fun answersSavedWithFiveRowsStillDecode() {
        val old = listOf("1", "1", "0", "2", "0", "1", "2", "2", "0", "p:", "s:März 2027")
        val decoded = HouseAnswers.decode(old)
        assertEquals(listOf(0, 1, 2, 2, 0, 2, 2, 2, 2), decoded.extras)
        assertEquals(1, decoded.basement)
        assertEquals("März 2027", decoded.start)
        assertEquals(-1, decoded.prefab)
        val now = HouseAnswers(basement = 1, extras = listOf(0, 1, 2, 2, 0, 0, 1, 2, 0), prefab = 3)
        assertEquals(now, HouseAnswers.decode(now.encode()))
    }

    /** UX4-A: an awarded offer without a price is awarded, without a figure and outside the forecast. */
    @Test
    fun anAwardedOfferWithoutAPriceBreaksNoCosts() {
        val trades = fixture.trades.filter { it.id == "shell" || it.id == "electrical" }
        val house = Offer("of_h", "shell", Provider.NAME, "", best = false, pending = false, meta = PlatformText(HouseQuestions.PROVIDER, HouseQuestions.PROVIDER))
        val other = Offer("of_e", "electrical", "Elektro Kraft", "8.000 €", best = false, pending = false, meta = PlatformText("x", "x"))
        val extra = Offer("of_s", "shell", "Bau GmbH", "90.000 €", best = false, pending = false, meta = PlatformText("x", "x"))
        val summary = CostModel.summary(CostInputs(trades, listOf(house, other, extra), setOf("of_h"), emptyMap(), emptyList(), null))
        val shell = summary.trades.first { it.tradeId == "shell" }
        assertEquals(CostKind.Open, shell.kind)
        assertNull(shell.cents)
        assertTrue(shell.offerAwarded)
        assertEquals(Provider.NAME, shell.offerFirm)
        assertNull(shell.awardCents)
        assertEquals(0L, summary.openCents)
        // Only Elektro's cheapest offer counts in the forecast.
        assertEquals(800_000L, summary.forecastCents)
        assertFalse("Rohbau" in summary.missing)
    }
}
