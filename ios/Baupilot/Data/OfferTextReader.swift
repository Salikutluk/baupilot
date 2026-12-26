import Foundation

/// Firm and gross price read from the text of an imported offer, so „Zuordnen“ starts filled in
/// (docs/angebot-auslesen.md). Pure text rules; `DocumentTextExtractor` supplies the text. Both values are guesses the
/// user can still change, so a value that cannot be found stays `nil` rather than being made up.
struct DocumentSuggestion: Equatable, Sendable {
    var firm: String?
    var amount: Decimal?
    /// docs/rechnungen.md: what an invoice says about itself (number, ISO date, „Schlussrechnung“).
    var invoiceNumber: String?
    var invoiceDate: String?
    var invoiceFinal = false

    var isEmpty: Bool { firm == nil && amount == nil && invoiceNumber == nil && invoiceDate == nil && !invoiceFinal }

    /// Fills the empty firm and amount of `details`; what the user or an earlier save wrote stays.
    func filling(_ details: DocumentDetails) -> DocumentDetails {
        var result = details
        if result.firm.trimmingCharacters(in: .whitespaces).isEmpty, let firm { result.firm = firm }
        if result.amount.trimmingCharacters(in: .whitespaces).isEmpty, let amount { result.amount = Money.format(amount) }
        return result
    }
}

enum OfferTextReader {
    /// Separates the pages in the text of `DocumentTextExtractor`.
    static let pageBreak: Character = "\u{0C}"

    /// `text` may hold several pages, separated by `pageBreak`.
    static func suggestion(from text: String) -> DocumentSuggestion {
        suggestion(pages: text.split(separator: pageBreak, omittingEmptySubsequences: false).map(String.init))
    }

    /// The firm is looked for on the first page first (letterhead, sender line), so a legal form further down (an
    /// „AG“ in a position text) does not win; the price over all pages.
    static func suggestion(pages: [String]) -> DocumentSuggestion {
        let byPage = pages.map(lines)
        let all = byPage.flatMap { $0 }
        let invoice = invoice(all)
        return DocumentSuggestion(
            firm: byPage.first.flatMap(firm) ?? firm(all), amount: price(all).map { Decimal($0) / 100 },
            invoiceNumber: invoice.number, invoiceDate: invoice.date, invoiceFinal: invoice.final)
    }

    // MARK: - invoice (docs/rechnungen.md)

    /// „Rechnungsnummer: RE-2026-0418“, „Rechnung Nr. 418“, „Rechnungs-Nr. 2026/18“.
    private static let invoiceNumber = try! NSRegularExpression(
        pattern: #"rechnungs?\s*-?\s*(?:nummer|nr\.?)\s*:?\s*([A-Za-z0-9][A-Za-z0-9/._-]{0,40})"#, options: .caseInsensitive)
    private static let invoiceDate = try! NSRegularExpression(
        pattern: #"(?:rechnungs|leistungs)?datum\s*:?\s*(\d{1,2}\.\d{1,2}\.\d{4})"#, options: .caseInsensitive)
    private static let anyDate = try! NSRegularExpression(pattern: #"\b(\d{1,2}\.\d{1,2}\.\d{4})\b"#)

    /// Number and date of an invoice and whether it is a Schlussrechnung; a „Rechnungsdatum“ wins over other dates,
    /// else the first date on a line that names the invoice. Nothing found stays `nil`.
    static func invoice(_ lines: [String]) -> (number: String?, date: String?, final: Bool) {
        var number: String?
        var date: String?
        var final = false
        for line in lines {
            let lower = line.lowercased()
            if lower.replacingOccurrences(of: " ", with: "").contains("schlussrechnung") { final = true }
            let range = NSRange(line.startIndex..., in: line)
            if number == nil, let match = invoiceNumber.firstMatch(in: line, range: range),
               let value = Range(match.range(at: 1), in: line), line[value].contains(where: \.isNumber) {
                number = String(line[value]).trimmingCharacters(in: CharacterSet(charactersIn: ".,;:"))
            }
            if date == nil, let match = invoiceDate.firstMatch(in: line, range: range), let value = Range(match.range(at: 1), in: line) {
                date = CostModel.isoDate(String(line[value]))
            }
        }
        if date == nil {
            for line in lines where line.lowercased().contains("rechnung") {
                let range = NSRange(line.startIndex..., in: line)
                if let match = anyDate.firstMatch(in: line, range: range), let value = Range(match.range(at: 1), in: line),
                   let iso = CostModel.isoDate(String(line[value])) {
                    date = iso
                    break
                }
            }
        }
        return (number, date, final)
    }

    private static func lines(_ text: String) -> [String] {
        text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    // MARK: - price

    /// Labels that name the gross total outright; they win over the other gross labels, which some offers also use
    /// for a discount or a list price („die Gesamtsumme der zusätzlichen Rabatte“).
    private static let explicitGrossLabels = [
        "brutto", "rechnungsbetrag", "zu zahlen", "zahlbetrag", "endbetrag", "inkl. mwst", "inkl mwst", "inkl. ust",
        "einschl. mwst",
    ]
    /// Labels of the gross total.
    private static let grossLabels = explicitGrossLabels + [
        "gesamtbetrag", "endsumme", "gesamtsumme", "angebotssumme", "angebotsbetrag", "gesamtpreis",
    ]
    /// Labels of some total; used when no gross label has an amount.
    private static let totalLabels = ["summe", "gesamt", "total", "betrag"]
    private static let netLabels = ["netto", "zwischensumme"]
    private static let taxWords = try! NSRegularExpression(pattern: #"\b(mwst|ust|mehrwertsteuer|umsatzsteuer)\b"#)
    /// Tax words that are safe to find in a line without its spaces („M w s t 1 9 %“ in a letter-spaced scan).
    private static let compactTaxWords = ["mwst", "mehrwertsteuer", "umsatzsteuer"]
    /// „9.793,70“, „9793,70 €“, „9.800,-“, „9.800 €“, „9.800 EUR“; thousands with a dot or a (narrow) no-break space.
    private static let amountPattern = try! NSRegularExpression(
        pattern: #"(?<![\d.,])(\d{1,3}(?:[.\u00A0\u202F]\d{3})+|\d+)(?:,(\d{2})|,-{1,2}|(?=\s?(?:€|EUR)))(?!\d)(?!\s?%)"#)
    /// „€29 265,14“: thousands with a plain space, only right after the euro sign (elsewhere a space can separate a
    /// quantity from a price).
    private static let spacedAfterEuro = try! NSRegularExpression(pattern: #"(?<=€)\s?\d{1,3}(?: \d{3})+(?=,\d{2})"#)
    private static let lowercaseWord = try! NSRegularExpression(pattern: #"[a-zäöüß]{3}"#)

    /// The gross total in cents: the largest amount on an explicit gross line („Brutto“), else on another gross line,
    /// else on a total line, else in the document.
    /// Labels are also matched without spaces, for letter-spaced headings („G e s a m t b e t r a g“). A gross label
    /// without an amount takes the next of the following three lines that has one (a table with the labels as header).
    static func price(_ lines: [String]) -> Int64? {
        var explicit: [Int64] = []
        var gross: [Int64] = []
        var total: [Int64] = []
        var all: [Int64] = []
        for (index, line) in lines.enumerated() {
            let lower = line.lowercased()
            let compact = lower.replacingOccurrences(of: " ", with: "")
            var found = amounts(line)
            all += found
            let isGross = grossLabels.contains { lower.contains($0) || compact.contains($0.replacingOccurrences(of: " ", with: "")) }
            if !isGross {
                if netLabels.contains(where: { compact.contains($0) }) || matches(taxWords, lower)
                    || compactTaxWords.contains(where: { compact.contains($0) }) { continue }
                guard totalLabels.contains(where: { compact.contains($0) }) else { continue }
            }
            if found.isEmpty, isGross {
                found = lines.dropFirst(index + 1).prefix(3).lazy.map(amounts).first { !$0.isEmpty } ?? []
            } else if found.isEmpty, index + 1 < lines.count, !matches(lowercaseWord, lines[index + 1].lowercased()) {
                // A label whose amount stands on the next line (table cells, OCR rows).
                found = amounts(lines[index + 1])
            }
            if isGross { gross += found } else { total += found }
            if explicitGrossLabels.contains(where: { lower.contains($0) || compact.contains($0.replacingOccurrences(of: " ", with: "")) }) {
                explicit += found
            }
        }
        return explicit.max() ?? gross.max() ?? total.max() ?? all.max()
    }

    static func amounts(_ text: String) -> [Int64] {
        var line = text
        for match in spacedAfterEuro.matches(in: text, range: NSRange(text.startIndex..., in: text)).reversed() {
            guard let range = Range(match.range, in: line) else { continue }
            let digits = line[range].trimmingCharacters(in: .whitespaces).replacingOccurrences(of: " ", with: ".")
            line.replaceSubrange(range, with: digits)
        }
        let range = NSRange(line.startIndex..., in: line)
        return amountPattern.matches(in: line, range: range).compactMap { match in
            guard let wholeRange = Range(match.range(at: 1), in: line) else { return nil }
            let whole = line[wholeRange].filter(\.isNumber)
            let cents = Range(match.range(at: 2), in: line).map { String(line[$0]) } ?? "00"
            guard whole.count <= 10, let euros = Int64(whole), let c = Int64(cents) else { return nil }
            let value = euros * 100 + c
            return value > 0 ? value : nil
        }
    }

    // MARK: - firm

    /// „AG“, „KG“, „UG“ followed by a number are floors („Aufbau KG 150 mm“), not legal forms.
    private static let legalForm = try! NSRegularExpression(
        pattern: #"\b(GmbH|mbH|OHG|GbR|e\.\s?K\.|e\.\s?Kfm\.|Inh\.)(?!\w)|\b(AG|KG|UG)(?!\w)(?!\s*\d)"#)
    /// Footer lines that name the firm next to a register, bank or tax number.
    private static let footerWords = [
        "amtsgericht", "registergericht", "handelsregister", "hrb", "hra", "geschäftsführ", "ust-id", "ust.-id",
        "steuer", "iban", "bic", "bank", "sparkasse", "volksbank", "sitz der", "versicherung",
    ]
    /// Text recognition reads a „|“ between spaces as „I“ or „l“, sometimes glued to the next word („IAm Rosenhag“).
    /// Two or more spaces join the cells of one printed row (a logo „ETIK“ beside „ETIK Fenster Support GmbH“).
    private static let separators = try! NSRegularExpression(pattern: #"\s[·|•–—\-Il]\s|\s[Il|](?=[A-ZÄÖÜ][a-zäöüß])|[·|•]|,\s|\s{2,}"#)
    /// A legal form followed by a lowercase word: running text.
    private static let inProse = try! NSRegularExpression(pattern: #"\b(GmbH|mbH|AG|KG|OHG|UG|GbR)\s+[a-zäöüß]"#)
    private static let postcode = try! NSRegularExpression(pattern: #"\b\d{5}\b"#)
    private static let digit = try! NSRegularExpression(pattern: #"\d"#)
    /// „Robert-Koch-Str. 36“: where the street starts in a sender line without separators.
    private static let street = try! NSRegularExpression(
        pattern: #"[\wäöüßÄÖÜ-]*(straße|strasse|str\.|weg|allee|platz|ring|gasse|damm|ufer)\s*\d+"#, options: .caseInsensitive)
    private static let word = try! NSRegularExpression(pattern: #"[A-Za-zÄÖÜäöüß]{3}"#)
    private static let prefix = try! NSRegularExpression(pattern: #"^(firma|absender|von)\s*:?\s*"#, options: .caseInsensitive)

    /// The first line with a legal form (GmbH, KG, e. K., …) outside the footer; else the first part of the sender
    /// line above the address („Firma · Straße 1 · 12345 Ort“).
    static func firm(_ lines: [String]) -> String? {
        for (index, line) in lines.enumerated() {
            let lower = line.lowercased()
            guard !footerWords.contains(where: { lower.contains($0) }), matches(legalForm, line) else { continue }
            // „Inh. Peter Schulz“ under „Malerbetrieb Schulz“: the firm is the line above.
            if line.hasPrefix("Inh."), index > 0, !matches(digit, lines[index - 1]) {
                return clean(lines[index - 1])
            }
            // „… der Muster GmbH und unsere Kompetenz …“: a sentence about the firm, not its name.
            for part in split(line) where matches(legalForm, part) && !matches(inProse, part) {
                if let name = clean(upToLegalForm(part)) { return name }
            }
        }
        for line in lines where matches(postcode, line) {
            let lower = line.lowercased()
            guard !footerWords.contains(where: { lower.contains($0) }) else { continue }
            let parts = split(line)
            if parts.count >= 2, !matches(digit, parts[0]), let name = clean(parts[0]) { return name }
            // „DB Estrichbau.Robert-Koch-Str. 36.68535 Ort“: a separator text recognition did not keep.
            if let match = street.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
               let start = Range(match.range, in: line)?.lowerBound {
                let head = String(line[..<start]).trimmingCharacters(in: CharacterSet(charactersIn: " .•·|*,-–—"))
                if !matches(digit, head), let name = clean(head) { return name }
            }
        }
        return nil
    }

    /// „Günes Heiztechnik GmbH Sanitär-Heizung-Gas“ → „Günes Heiztechnik GmbH“ (up to the last legal form).
    private static func upToLegalForm(_ part: String) -> String {
        guard let last = legalForm.matches(in: part, range: NSRange(part.startIndex..., in: part)).last,
              let range = Range(last.range, in: part) else { return part }
        return String(part[..<range.upperBound])
    }

    private static func split(_ line: String) -> [String] {
        let marked = separators.stringByReplacingMatches(
            in: line, range: NSRange(line.startIndex..., in: line), withTemplate: "\u{1F}")
        return marked.components(separatedBy: "\u{1F}")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    private static func clean(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        let name = prefix.stringByReplacingMatches(
            in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed), withTemplate: "")
            .trimmingCharacters(in: CharacterSet(charactersIn: " :"))
        // A name has a word of its own: „2 KG“ (Kellergeschoss in a table row) is none.
        let rest = legalForm.stringByReplacingMatches(in: name, range: NSRange(name.startIndex..., in: name), withTemplate: "")
        guard (3...80).contains(name.count), name.first?.isNumber == false, matches(word, rest) else { return nil }
        return name
    }

    private static func matches(_ pattern: NSRegularExpression, _ text: String) -> Bool {
        pattern.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }
}
