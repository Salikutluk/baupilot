import Foundation
import SwiftUI

/// docs/mehrsprachigkeit.md (step 2): German texts that don't come from the String Catalog, in the app's language when
/// they are shown. That is the copy of `fixtures/baupilot.json`, the check lists and inspection content, the names the
/// app stores (trades, construction types, roles) and texts still composed in code.
///
/// The data and the logic stay German: only `display` translates, and `Text(_ content: String)` below calls it. The
/// translations come from `fixtures/content-<lang>.json`, written by `scripts/i18n` from `i18n/<lang>.json`. Without a
/// file for the language (German, or a language the app doesn't have) every text stays as it is.
final class ContentText: @unchecked Sendable {
    static let shared = ContentText(language: Bundle.main.preferredLocalizations.first ?? "de", bundle: .main)

    private struct Template {
        let regex: NSRegularExpression
        let numbers: [Int]
        let translation: String
    }

    private let lock = NSLock()
    private var exact: [String: String] = [:]
    private var templates: [Template] = []
    private var cache: [String: String] = [:]

    init(language: String, bundle: Bundle) {
        if let url = bundle.url(forResource: "content-\(language)", withExtension: "json"),
           let data = try? Data(contentsOf: url) {
            load(data)
        }
    }

    init(data: Data?) {
        if let data { load(data) }
    }

    var isActive: Bool { lock.withLock { !exact.isEmpty || !templates.isEmpty } }

    /// `text` as the user sees it: translated when it is a known German text, else unchanged.
    func display(_ text: String) -> String {
        lock.lock()
        defer { lock.unlock() }
        guard !exact.isEmpty || !templates.isEmpty, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return text }
        if let hit = cache[text] { return hit }
        let result = translate(text, depth: 0)
        if cache.count < Self.cacheLimit { cache[text] = result }
        return result
    }

    private func load(_ data: Data) {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        let exact = (root["exact"] as? [String: String] ?? [:]).filter { !$0.value.isEmpty }
        let templates = (root["templates"] as? [[String]] ?? []).compactMap { pair in
            pair.count == 2 ? Self.template(pair[0], pair[1]) : nil
        }
        lock.withLock {
            self.exact = exact
            self.templates = templates
            self.cache = [:]
        }
    }

    private func translate(_ text: String, depth: Int) -> String {
        if let hit = exact[text] { return hit }
        // Surrounding spaces belong to the layout, not the text („Beleg · “).
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        if trimmed.count != text.count, !trimmed.isEmpty, let hit = exact[trimmed] {
            return text.replacingOccurrences(of: trimmed, with: hit)
        }
        guard depth < Self.maxDepth else { return text }
        let range = NSRange(text.startIndex..., in: text)
        for template in templates {
            guard let match = template.regex.firstMatch(in: text, range: range) else { continue }
            var out = ""
            var rest = Substring(template.translation)
            while let open = rest.range(of: "{") {
                out += rest[..<open.lowerBound]
                let after = rest[open.upperBound...]
                guard let close = after.firstIndex(of: "}"), let number = Int(after[..<close]),
                      let index = template.numbers.firstIndex(of: number),
                      let argRange = Range(match.range(at: index + 1), in: text) else {
                    out += "{"
                    rest = after
                    continue
                }
                out += translate(String(text[argRange]), depth: depth + 1)
                rest = after[after.index(after: close)...]
            }
            return out + rest
        }
        // Composed rows: „Bad OG · Dusche“, „Estrich · 10.12.“.
        for separator in Self.separators where text.contains(separator) {
            let parts = text.components(separatedBy: separator)
            let translated = parts.map { translate($0, depth: depth + 1) }
            if translated != parts { return translated.joined(separator: separator) }
        }
        return text
    }

    private static func template(_ german: String, _ translation: String) -> Template? {
        guard let placeholder = try? NSRegularExpression(pattern: "\\{(\\d+)\\}") else { return nil }
        var pattern = "^"
        var numbers: [Int] = []
        var last = german.startIndex
        for match in placeholder.matches(in: german, range: NSRange(german.startIndex..., in: german)) {
            guard let whole = Range(match.range, in: german), let digits = Range(match.range(at: 1), in: german),
                  let number = Int(german[digits]) else { continue }
            pattern += NSRegularExpression.escapedPattern(for: String(german[last..<whole.lowerBound]))
            pattern += "(.+?)"
            numbers.append(number)
            last = whole.upperBound
        }
        pattern += NSRegularExpression.escapedPattern(for: String(german[last...])) + "$"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else { return nil }
        return Template(regex: regex, numbers: numbers, translation: translation)
    }

    private static let separators = [" · ", ", ", ": "]
    private static let maxDepth = 3
    private static let cacheLimit = 4096
}

extension Text {
    /// docs/mehrsprachigkeit.md: a text held in a `String` (fixture copy, names, composed texts) in the app's language.
    /// Literals still go to the String Catalog: SwiftUI prefers its `LocalizedStringKey` initializer for them, and this
    /// one beats SwiftUI's generic `StringProtocol` initializer for a `String` because it is not generic.
    @_disfavoredOverload
    init(_ content: String) {
        self.init(verbatim: ContentText.shared.display(content))
    }
}
