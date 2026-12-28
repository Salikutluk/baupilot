package de.baupilot.app

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import de.baupilot.R
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

/** docs/ux-review-2-strings.md (P9): moved texts resolve to the German text they had in code, character for character. */
@RunWith(RobolectricTestRunner::class)
class StringResourcesTest {
    private val context: Context = ApplicationProvider.getApplicationContext()

    @Test
    fun movedTextsKeepTheirGermanWording() {
        assertEquals("Übersicht", context.getString(R.string.home_title))
        assertEquals("Ich habe die ", context.getString(R.string.registrieren_privacy_before))
        assertEquals("Frage 2 von 7", context.getString(R.string.house_questions_progress, 2, 7))
        assertEquals("Zeitplan wird übernommen …", context.getString(R.string.house_questions_applying))
        assertEquals("Fenster & Türen · 6 Schritte je Element", context.getString(R.string.m10_lists_guide_sub))
        assertEquals("„Bad“ verschwindet aus Zeitplan, Kosten und Abnahmen. Angebote und Dokumente " +
            "bleiben unter Dokumente, Ausgaben unter Kosten. Über „Gewerk hinzufügen“ holen Sie es mit allen Daten zurück.",
            context.getString(R.string.root_trade_delete_message, "Bad"))
        assertEquals("Puffer unter 10 % der Prognose. Banken empfehlen 10–15 % Reserve.", context.getString(R.string.costs_reserve))
        assertEquals("42 % von 3.500 €", context.getString(R.string.costs_material_progress, 42, "3.500 €"))
        assertEquals("Einziges Angebot", context.resources.getQuantityString(R.plurals.costs_sub_forecast, 1, 1))
        assertEquals("Günstigstes von 3 Angeboten", context.resources.getQuantityString(R.plurals.costs_sub_forecast, 3, 3))
    }
}
