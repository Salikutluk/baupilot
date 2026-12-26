package de.baupilot.data

import java.math.BigDecimal

/**
 * Firm and gross price read from the text of an imported offer, so „Zuordnen“ starts filled in
 * (docs/angebot-auslesen.md). Both are guesses the user can still change; what cannot be found stays `null`.
 */
data class DocumentSuggestion(
    val firm: String? = null,
    val amount: BigDecimal? = null,
    /** docs/rechnungen.md: an invoice's number, its date (ISO) and whether it says „Schlussrechnung“. */
    val invoiceNumber: String? = null,
    val invoiceDate: String? = null,
    val final: Boolean = false,
) {
    val isEmpty: Boolean get() = firm == null && amount == null && invoiceNumber == null && invoiceDate == null && !final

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
            invoiceNumber(all),
            invoiceDate(all),
            all.any { it.lowercase().replace(" ", "").contains("schlussrechnung") },
        )
    }

    // invoice (docs/rechnungen.md)

    /** „Rechnungsnummer: 2026-118“, „Rechnung Nr. R-4711“, „Rechnungs-Nr.: 118/26“; the value may stand on the next line. */
    private val NUMBER_LABEL = Regex("""(?i)\b(rechnungs-?\s?nummer|rechnungs-?\s?nr\.?|rechnung\s+nr\.?|re-?nr\.?)\s*[:.]?\s*""")
    private val NUMBER_VALUE = Regex("""^([A-Za-z]{0,4}[-/]?\d[\w\-/.]{0,30})""")

    fun invoiceNumber(lines: List<String>): String? {
        lines.forEachIndexed { index, line ->
            val label = NUMBER_LABEL.find(line) ?: return@forEachIndexed
            val after = line.substring(label.range.last + 1).trim()
            val value = NUMBER_VALUE.find(after) ?: lines.getOrNull(index + 1)?.trim()?.let { NUMBER_VALUE.find(it) }
            value?.let { return it.groupValues[1].trimEnd('.', '/', '-') }
        }
        return null
    }

    private val DATE = Regex("""(\d{1,2})\.\s?(\d{1,2})\.\s?(\d{4}|\d{2})(?!\d)""")
    private val INVOICE_DATE_LABEL = Regex("""(?i)rechnungsdatum""")
    private val DATE_LABEL = Regex("""(?i)\bdatum\b""")

    /** „Rechnungsdatum 08.12.2026“ wins over „Datum: 8.12.26“; ISO `yyyy-MM-dd`, `null` when none is readable. */
    fun invoiceDate(lines: List<String>): String? = listOf(INVOICE_DATE_LABEL, DATE_LABEL).firstNotNullOfOrNull { label ->
        lines.withIndex().firstNotNullOfOrNull { (index, line) ->
            val found = label.find(line) ?: return@firstNotNullOfOrNull null
            (DATE.find(line, found.range.last + 1) ?: lines.getOrNull(index + 1)?.let { DATE.find(it) })?.let(::iso)
        }
    }

    private fun iso(match: MatchResult): String? {
        val (d, m, y) = match.destructured
        val year = if (y.length == 2) "20$y" else y
        return try {
            java.time.LocalDate.of(year.toInt(), m.toInt(), d.toInt()).toString()
        } catch (e: java.time.DateTimeException) {
            null
        }
    }

    // price

    /** Labels of the gross total. */
    private val GROSS_LABELS by lazy {
        EXPLICIT_GROSS_LABELS + listOf("gesamtbetrag", "endsumme", "gesamtsumme", "angebotssumme", "angebotsbetrag", "gesamtpreis")
    }

    /**
     * Labels that name the gross total outright; they win over the other gross labels, which some offers also use for
     * a discount or a list price („die Gesamtsumme der zusätzlichen Rabatte“).
     */
    private val EXPLICIT_GROSS_LABELS = listOf(
        "brutto", "rechnungsbetrag", "zu zahlen", "zahlbetrag", "endbetrag", "inkl. mwst", "inkl mwst", "inkl. ust",
        "einschl. mwst",
    )

    /** Labels of some total; used when no gross label has an amount. */
    private val TOTAL_LABELS = listOf("summe", "gesamt", "total", "betrag")
    private val NET_LABELS = listOf("netto", "zwischensumme")
    private val TAX_WORDS = Regex("""\b(mwst|ust|mehrwertsteuer|umsatzsteuer)\b""")

    /** Tax words that are safe to find in a line without its spaces („M w s t 1 9 %“ in a letter-spaced scan). */
    private val COMPACT_TAX_WORDS = listOf("mwst", "mehrwertsteuer", "umsatzsteuer")

    /** „9.793,70“, „9793,70 €“, „9.800,-“, „9.800 €“, „9.800 EUR“; thousands with a dot or a (narrow) no-break space. */
    private val AMOUNT = Regex("""(?<![\d.,])(\d{1,3}(?:[.\u00A0\u202F]\d{3})+|\d+)(?:,(\d{2})|,-{1,2}|(?=\s?(?:€|EUR)))(?!\d)(?!\s?%)""")
    private val LOWERCASE_WORD = Regex("""[a-zäöüß]{3}""")

    /**
     * „€29 265,14“: thousands with a plain space, only right after the euro sign (elsewhere a space can separate a
     * quantity from a price).
     */
    private val SPACED_AFTER_EURO = Regex("""(?<=€)\s?\d{1,3}(?: \d{3})+(?=,\d{2})""")

    /**
     * The gross total in cents: the largest amount on an explicit gross line („Brutto“), else on another gross line,
     * else on a total line, else in the document. Labels are also matched without spaces, for letter-spaced headings
     * („G e s a m t b e t r a g“). A gross label without an amount takes the next of the following three lines that has one (a table with the labels as header).
     */
    fun price(lines: List<String>): Long? {
        val explicit = mutableListOf<Long>()
        val gross = mutableListOf<Long>()
        val total = mutableListOf<Long>()
        val all = mutableListOf<Long>()
        lines.forEachIndexed { index, line ->
            val lower = line.lowercase()
            val compact = lower.replace(" ", "")
            var found = amounts(line)
            all += found
            val isGross = GROSS_LABELS.any { lower.contains(it) || compact.contains(it.replace(" ", "")) }
            if (!isGross) {
                if (NET_LABELS.any { compact.contains(it) } || TAX_WORDS.containsMatchIn(lower) ||
                    COMPACT_TAX_WORDS.any { compact.contains(it) }
                ) return@forEachIndexed
                if (TOTAL_LABELS.none { compact.contains(it) }) return@forEachIndexed
            }
            if (found.isEmpty() && isGross) {
                found = lines.drop(index + 1).take(3).map(::amounts).firstOrNull { it.isNotEmpty() }.orEmpty()
            } else if (found.isEmpty() && index + 1 < lines.size && !LOWERCASE_WORD.containsMatchIn(lines[index + 1].lowercase())) {
                // A label whose amount stands on the next line (table cells, OCR rows).
                found = amounts(lines[index + 1])
            }
            if (isGross) gross += found else total += found
            if (EXPLICIT_GROSS_LABELS.any { lower.contains(it) || compact.contains(it.replace(" ", "")) }) explicit += found
        }
        return explicit.maxOrNull() ?: gross.maxOrNull() ?: total.maxOrNull() ?: all.maxOrNull()
    }

    fun amounts(text: String): List<Long> {
        val line = SPACED_AFTER_EURO.replace(text) { it.value.trim().replace(' ', '.') }
        return amountsIn(line)
    }

    private fun amountsIn(line: String): List<Long> = AMOUNT.findAll(line).mapNotNull { match ->
        val whole = match.groupValues[1].filter { it.isDigit() }
        val cents = match.groupValues[2].ifEmpty { "00" }
        if (whole.length > 10) return@mapNotNull null
        (whole.toLong() * 100 + cents.toLong()).takeIf { it > 0 }
    }.toList()

    // firm

    /** „AG“, „KG“, „UG“ followed by a number are floors („Aufbau KG 150 mm“), not legal forms. */
    private val LEGAL_FORM = Regex("""\b(GmbH|mbH|OHG|GbR|e\.\s?K\.|e\.\s?Kfm\.|Inh\.)(?!\w)|\b(AG|KG|UG)(?!\w)(?!\s*\d)""")

    /** Footer lines that name the firm next to a register, bank or tax number. */
    private val FOOTER_WORDS = listOf(
        "amtsgericht", "registergericht", "handelsregister", "hrb", "hra", "geschäftsführ", "ust-id", "ust.-id",
        "steuer", "iban", "bic", "bank", "sparkasse", "volksbank", "sitz der", "versicherung",
    )
    /** Text recognition reads a „|“ between spaces as „I“ or „l“, sometimes glued to the next word („IAm Rosenhag“). Two or more spaces join the cells of one printed row. */
    private val SEPARATORS = Regex("""\s[·|•–—\-Il]\s|\s[Il|](?=[A-ZÄÖÜ][a-zäöüß])|[·|•]|,\s|\s{2,}""")
    /** A legal form followed by a lowercase word: running text. */
    private val IN_PROSE = Regex("""\b(GmbH|mbH|AG|KG|OHG|UG|GbR)\s+[a-zäöüß]""")
    private val POSTCODE = Regex("""\b\d{5}\b""")
    private val DIGIT = Regex("""\d""")
    /** „Robert-Koch-Str. 36“: where the street starts in a sender line without separators. */
    private val STREET = Regex("""[\wäöüßÄÖÜ-]*(straße|strasse|str\.|weg|allee|platz|ring|gasse|damm|ufer)\s*\d+""", RegexOption.IGNORE_CASE)
    private val WORD = Regex("""[A-Za-zÄÖÜäöüß]{3}""")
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
            // „… der Muster GmbH und unsere Kompetenz …“: a sentence about the firm, not its name.
            split(line).filter { LEGAL_FORM.containsMatchIn(it) && !IN_PROSE.containsMatchIn(it) }.firstNotNullOfOrNull { clean(upToLegalForm(it)) }?.let { return it }
        }
        for (line in lines) {
            if (!POSTCODE.containsMatchIn(line)) continue
            val lower = line.lowercase()
            if (FOOTER_WORDS.any { lower.contains(it) }) continue
            val parts = split(line)
            if (parts.size >= 2 && !DIGIT.containsMatchIn(parts[0])) clean(parts[0])?.let { return it }
            // „DB Estrichbau.Robert-Koch-Str. 36.68535 Ort“: a separator text recognition did not keep.
            STREET.find(line)?.let { match ->
                val head = line.substring(0, match.range.first).trim(' ', '.', '•', '·', '|', '*', ',', '-', '–', '—')
                if (!DIGIT.containsMatchIn(head)) clean(head)?.let { return it }
            }
        }
        return null
    }

    /** „Günes Heiztechnik GmbH Sanitär-Heizung-Gas“ → „Günes Heiztechnik GmbH“ (up to the last legal form). */
    private fun upToLegalForm(part: String): String =
        LEGAL_FORM.findAll(part).lastOrNull()?.let { part.substring(0, it.range.last + 1) } ?: part

    private fun split(line: String): List<String> = line.split(SEPARATORS).map { it.trim() }.filter { it.isNotEmpty() }

    /** A name has a word of its own: „2 KG“ (Kellergeschoss in a table row) is none. */
    private fun clean(text: String): String? =
        text.trim().replace(PREFIX, "").trim(' ', ':').takeIf {
            it.length in 3..80 && !it.first().isDigit() && WORD.containsMatchIn(it.replace(LEGAL_FORM, ""))
        }
}
