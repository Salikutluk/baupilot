package de.baupilot.data

import java.math.BigDecimal

/**
 * Firm and gross price read from the text of an imported offer, so „Zuordnen“ starts filled in
 * (docs/angebot-auslesen.md). Both are guesses the user can still change; what cannot be found stays `null`.
 */
data class DocumentSuggestion(val firm: String? = null, val amount: BigDecimal? = null) {
    val isEmpty: Boolean get() = firm == null && amount == null

    /** Fills the empty firm and amount of [details]; what the user or an earlier save wrote stays. */
    fun filling(details: DocumentDetails): DocumentDetails = details.copy(
        firm = details.firm.ifBlank { firm ?: details.firm },
        amount = details.amount.ifBlank { amount?.let(Money::format) ?: details.amount },
    )
}

/** Pure text rules; `DocumentTextExtractor` supplies the text. Same rules as iOS `OfferTextReader`. */
object OfferTextReader {
    /** [text] may hold several pages, separated by [PAGE_BREAK]. */
    fun suggestion(text: String): DocumentSuggestion = suggestion(text.split(PAGE_BREAK))

    const val PAGE_BREAK = '\u000C'

    /**
     * The firm is looked for on the first page first (letterhead, sender line), so a legal form further down (an „AG“
     * in a position text) does not win; the price over all pages.
     */
    fun suggestion(pages: List<String>): DocumentSuggestion {
        val byPage = pages.map { page -> page.lines().map { it.trim() }.filter { it.isNotEmpty() } }
        val all = byPage.flatten()
        return DocumentSuggestion(
            byPage.firstOrNull()?.let(::firm) ?: firm(all),
            price(all)?.let { BigDecimal.valueOf(it, 2) },
        )
    }

    // price

    /** Labels of the gross total. */
    private val GROSS_LABELS = listOf(
        "brutto", "gesamtbetrag", "endbetrag", "endsumme", "gesamtsumme", "angebotssumme", "angebotsbetrag",
        "rechnungsbetrag", "zu zahlen", "zahlbetrag", "gesamtpreis", "inkl. mwst", "inkl mwst", "inkl. ust",
        "einschl. mwst",
    )

    /** Labels of some total; used when no gross label has an amount. */
    private val TOTAL_LABELS = listOf("summe", "gesamt", "total", "betrag")
    private val NET_LABELS = listOf("netto", "zwischensumme")
    private val TAX_WORDS = Regex("""\b(mwst|ust|mehrwertsteuer|umsatzsteuer)\b""")

    /** „9.793,70“, „9793,70 €“, „9.800,-“, „9.800 €“, „9.800 EUR“; thousands with a dot or a (narrow) no-break space. */
    private val AMOUNT = Regex("""(?<![\d.,])(\d{1,3}(?:[.\u00A0\u202F]\d{3})+|\d+)(?:,(\d{2})|,-{1,2}|(?=\s?(?:€|EUR)))(?!\d)(?!\s?%)""")
    private val LOWERCASE_WORD = Regex("""[a-zäöüß]{3}""")

    /** The gross total in cents: the largest amount on a gross line, else on a total line, else in the document. */
    fun price(lines: List<String>): Long? {
        val gross = mutableListOf<Long>()
        val total = mutableListOf<Long>()
        val all = mutableListOf<Long>()
        lines.forEachIndexed { index, line ->
            val lower = line.lowercase()
            var found = amounts(line)
            all += found
            val isGross = GROSS_LABELS.any { lower.contains(it) }
            if (!isGross) {
                if (NET_LABELS.any { lower.contains(it) } || TAX_WORDS.containsMatchIn(lower)) return@forEachIndexed
                if (TOTAL_LABELS.none { lower.contains(it) }) return@forEachIndexed
            }
            // A label whose amount stands on the next line (table cells, OCR rows).
            if (found.isEmpty() && index + 1 < lines.size && !LOWERCASE_WORD.containsMatchIn(lines[index + 1].lowercase())) {
                found = amounts(lines[index + 1])
            }
            if (isGross) gross += found else total += found
        }
        return gross.maxOrNull() ?: total.maxOrNull() ?: all.maxOrNull()
    }

    fun amounts(line: String): List<Long> = AMOUNT.findAll(line).mapNotNull { match ->
        val whole = match.groupValues[1].filter { it.isDigit() }
        val cents = match.groupValues[2].ifEmpty { "00" }
        if (whole.length > 10) return@mapNotNull null
        (whole.toLong() * 100 + cents.toLong()).takeIf { it > 0 }
    }.toList()

    // firm

    private val LEGAL_FORM = Regex("""\b(GmbH|mbH|AG|KG|OHG|UG|GbR|e\.\s?K\.|e\.\s?Kfm\.|Inh\.)(?!\w)""")

    /** Footer lines that name the firm next to a register, bank or tax number. */
    private val FOOTER_WORDS = listOf(
        "amtsgericht", "registergericht", "handelsregister", "hrb", "hra", "geschäftsführ", "ust-id", "ust.-id",
        "steuer", "iban", "bic", "bank", "sparkasse", "volksbank", "sitz der", "versicherung",
    )
    /** Text recognition reads a „|“ between spaces as „I“ or „l“, sometimes glued to the next word („IAm Rosenhag“). */
    private val SEPARATORS = Regex("""\s[·|•–—\-Il]\s|\s[Il|](?=[A-ZÄÖÜ][a-zäöüß])|[·|•]|,\s""")
    private val POSTCODE = Regex("""\b\d{5}\b""")
    private val DIGIT = Regex("""\d""")
    private val PREFIX = Regex("""^(firma|absender|von)\s*:?\s*""", RegexOption.IGNORE_CASE)

    /**
     * The first line with a legal form (GmbH, KG, e. K., …) outside the footer; else the first part of the sender line
     * above the address („Firma · Straße 1 · 12345 Ort“).
     */
    fun firm(lines: List<String>): String? {
        lines.forEachIndexed { index, line ->
            val lower = line.lowercase()
            if (FOOTER_WORDS.any { lower.contains(it) } || !LEGAL_FORM.containsMatchIn(line)) return@forEachIndexed
            // „Inh. Peter Schulz“ under „Malerbetrieb Schulz“: the firm is the line above.
            if (line.startsWith("Inh.") && index > 0 && !DIGIT.containsMatchIn(lines[index - 1])) {
                return clean(lines[index - 1])
            }
            split(line).filter { LEGAL_FORM.containsMatchIn(it) }.firstNotNullOfOrNull { clean(it) }?.let { return it }
        }
        for (line in lines) {
            if (!POSTCODE.containsMatchIn(line)) continue
            val parts = split(line)
            if (parts.size >= 2 && !DIGIT.containsMatchIn(parts[0])) clean(parts[0])?.let { return it }
        }
        return null
    }

    private fun split(line: String): List<String> = line.split(SEPARATORS).map { it.trim() }.filter { it.isNotEmpty() }

    private fun clean(text: String): String? =
        text.trim().replace(PREFIX, "").trim(' ', ':').takeIf { it.length in 3..80 }
}
