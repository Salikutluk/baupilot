package de.baupilot.screens

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** docs/ux-review-feedback.md FB-18c: the field rules and their texts. */
class FieldRulesTest {
    @Test
    fun requiredIsEmptyOrBlank() {
        assertEquals(FieldRules.PROJECT_NAME, FieldRules.required("", FieldRules.PROJECT_NAME))
        assertEquals(FieldRules.PROJECT_NAME, FieldRules.required("   ", FieldRules.PROJECT_NAME))
        assertNull(FieldRules.required("Haus", FieldRules.PROJECT_NAME))
        assertEquals("Bitte geben Sie einen Namen ein.", FieldRules.PROJECT_NAME)
    }

    @Test
    fun emailMustLookLikeAnAddressUnlessOptionalAndEmpty() {
        assertEquals("Bitte geben Sie eine gültige E-Mail-Adresse ein.", FieldRules.email(""))
        assertEquals(FieldRules.EMAIL, FieldRules.email("erika@beispiel"))
        assertNull(FieldRules.email(" erika@beispiel.de "))
        assertNull(FieldRules.email("", optional = true))
        assertEquals(FieldRules.EMAIL, FieldRules.email("kein-at", optional = true))
    }

    @Test
    fun passwordIsTheExistingMinimumAsASentence() {
        assertEquals("Mindestens 8 Zeichen.", FieldRules.password("kurz"))
        assertNull(FieldRules.password("sicheres-pw"))
    }

    @Test
    fun amountsEmptyWrongAndOptional() {
        assertEquals("Bitte geben Sie einen Betrag ein.", FieldRules.amount(""))
        assertEquals("Bitte geben Sie einen Betrag wie 1.250,00 ein.", FieldRules.amount("zwölf"))
        assertNull(FieldRules.amount("1.250,00"))
        assertNull(FieldRules.amount("42,15 €"))
        assertNull(FieldRules.amount("", optional = true))
        assertEquals(FieldRules.AMOUNT, FieldRules.amount("x", optional = true))
    }

    @Test
    fun sharesAndDates() {
        assertEquals("Bitte geben Sie einen Anteil ein.", FieldRules.share(""))
        assertEquals("Bitte geben Sie einen Anteil wie 30 % ein.", FieldRules.share("dreißig"))
        assertNull(FieldRules.share("30 %"))
        assertEquals("Bitte wählen Sie ein Datum.", FieldRules.date(""))
        assertNull(FieldRules.date("15.03.2026"))
    }
}
