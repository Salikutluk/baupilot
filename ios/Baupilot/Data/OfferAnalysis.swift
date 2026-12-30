import Foundation

/// The AI comparison of a trade's offers (`trades.offerComparison`, written by the backend function `offer-analysis`).
enum OfferAnalysis {
    struct Row: Equatable {
        let label: String
        /// One value per requested offer, in the order of the ids.
        let values: [String]
    }

    static let disclaimer = String(localized: "Von der KI aus den Angebots-PDFs gelesen. Wichtiges bitte im Angebot nachprüfen.")

    /// The rows for [offerIds] ("–" for an offer the comparison lacks) and the text after the price sentence; `nil`
    /// without a usable comparison of at least two of them.
    static func comparison(_ text: String?, _ offerIds: [String]) -> (rows: [Row], note: String)? {
        guard let data = text?.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any], root["error"] == nil,
              let ids = root["offerIds"] as? [String]
        else { return nil }
        let indexes = offerIds.map { ids.firstIndex(of: $0) }
        guard indexes.compactMap({ $0 }).count >= 2 else { return nil }
        let rows = (root["rows"] as? [[String: Any]] ?? []).compactMap { row -> Row? in
            guard let label = row["label"] as? String, let values = row["values"] as? [String], values.count == ids.count
            else { return nil }
            return Row(label: label, values: indexes.map { $0.map { values[$0] } ?? "–" })
        }
        var note = ""
        let differences = root["differences"] as? [String] ?? []
        if !differences.isEmpty { note += "\n\n" + differences.map { "• " + $0 }.joined(separator: "\n") }
        let watch = (root["watch"] as? [[String: Any]] ?? []).compactMap { item -> String? in
            guard let firm = item["firm"] as? String, let text = item["text"] as? String else { return nil }
            return "• \(firm): \(text)"
        }
        if !watch.isEmpty { note += String(localized: "\n\nDarauf achten:\n") + watch.joined(separator: "\n") }
        return (rows, note + "\n\n" + disclaimer)
    }
}
