package de.baupilot.screens

import de.baupilot.data.CostModel

/**
 * docs/ux-review-feedback.md FB-18c: the field errors of the forms. The checks are the ones the actions already made
 * (RootActions keeps them as the last guard); only the place of the message moved to the field. Each rule returns the
 * text to show under the field, or null when the input is fine.
 */
object FieldRules {
    val EMAIL_PATTERN = Regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$")
    const val MIN_PASSWORD = 8

    const val EMAIL = "Bitte geben Sie eine gültige E-Mail-Adresse ein."
    const val AMOUNT = "Bitte geben Sie einen Betrag wie 1.250,00 ein."
    const val SHARE = "Bitte geben Sie einen Anteil wie 30 % ein."
    const val DATE = "Bitte wählen Sie ein Datum."
    const val PASSWORD = "Mindestens $MIN_PASSWORD Zeichen."

    // „Bitte geben Sie <Feldname> ein.“, the field name in the accusative the sentence needs.
    const val NAME = "Bitte geben Sie Ihren Namen ein."
    const val PROJECT_NAME = "Bitte geben Sie einen Namen ein."
    const val FIRM_NAME = "Bitte geben Sie den Namen der Firma ein."
    const val EXPENSE_TITLE = "Bitte geben Sie ein, was gekauft wurde."
    const val PAYMENT_TITLE = "Bitte geben Sie ein, wofür der Abschlag ist."
    const val SOURCE_TITLE = "Bitte geben Sie eine Bezeichnung ein."
    const val AMOUNT_MISSING = "Bitte geben Sie einen Betrag ein."
    const val SHARE_MISSING = "Bitte geben Sie einen Anteil ein."

    fun required(value: String, missing: String): String? = missing.takeIf { value.isBlank() }

    /** An e-mail address; an [optional] one may stay empty. */
    fun email(value: String, optional: Boolean = false): String? = when {
        optional && value.isBlank() -> null
        EMAIL_PATTERN.matches(value.trim()) -> null
        else -> EMAIL
    }

    fun password(value: String): String? = PASSWORD.takeIf { value.length < MIN_PASSWORD }

    /** An amount like „1.250,00“; an [optional] one may stay empty (Budget: empty is 0 €). */
    fun amount(value: String, optional: Boolean = false): String? = when {
        value.isBlank() -> if (optional) null else AMOUNT_MISSING
        CostModel.parseInput(value) == null -> AMOUNT
        else -> null
    }

    fun share(value: String): String? = when {
        value.isBlank() -> SHARE_MISSING
        CostModel.parsePercent(value) == null -> SHARE
        else -> null
    }

    /** A date as the date field writes it (TT.MM.JJJJ). */
    fun date(value: String): String? = DATE.takeIf { CostModel.isoDate(value) == null }
}
