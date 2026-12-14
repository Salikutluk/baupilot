package de.baupilot.data

import java.math.BigDecimal
import java.math.RoundingMode
import java.text.DecimalFormat
import java.text.DecimalFormatSymbols
import java.util.Locale

/** Euro amounts as the screens show them („9.800 €“, „9.800,50 €“). */
object Money {
    private val POINT_CENTS = Regex("""\d+\.\d{1,2}""")
    private val GERMAN = Regex("""(\d{1,3}(\.\d{3})+|\d+)(,\d{1,2})?""")

    /** „9.800 €“, „9800“, „9.800,50“, „9800.50“ → the amount; anything else, zero and negative amounts `null`. */
    fun parse(text: String): BigDecimal? {
        var digits = text.replace("€", "").replace("EUR", "").filterNot { it.isWhitespace() }
        if (!POINT_CENTS.matches(digits)) {
            if (!GERMAN.matches(digits)) return null
            digits = digits.replace(".", "").replace(",", ".")
        }
        return digits.takeIf { it.length <= 14 }?.toBigDecimalOrNull()?.takeIf { it.signum() > 0 }
    }

    /** Cents only when there are some. */
    fun format(value: BigDecimal): String {
        val whole = value.stripTrailingZeros().scale() <= 0
        val format = DecimalFormat(if (whole) "#,##0" else "#,##0.00", DecimalFormatSymbols(Locale.GERMANY))
        format.roundingMode = RoundingMode.HALF_UP
        return format.format(value) + " €"
    }
}

/** What the user says about an imported document: kind, trade and, for an offer, the firm and its price. */
data class DocumentDetails(val kind: String, val tradeId: String?, val firm: String = "", val amount: String = "") {
    companion object {
        /** Price text of an offer without an amount; it is listed but never compared. */
        const val MISSING_PRICE = "Preis fehlt"

        /** The status of a trade whose order is placed. */
        const val AWARDED = "Beauftragt"
    }
}
