import Foundation

/// M10 N6, docs/ux-review-3.md UX3-2: a defect resolved in the app (screen 44 and the report).
struct ResolvedDefectRow: Sendable, Equatable {
    let title: String
    /// „Gewerk · zuständig“, the line of screen 44.
    let meta: String
    let resolvedAt: Date?
    /// FE-8: the `resolvedPhotoId`.
    let photoId: String?
    var tradeId = ""
    /// When the defect was captured: the stamp of its `id` field, written once on capture; `nil` when unknown (e.g. a
    /// row of the bundled fixture, which carries no stamps).
    var reportedAt: Date? = nil
}

/// UX3-2: what the PDF „Behobene Mängel“ of one trade shows; built on the device from the current data, never stored.
struct ResolvedReport: Sendable, Equatable {
    struct Item: Sendable, Equatable {
        let title: String
        let line: String
        /// „Gemeldet am TT.MM.JJJJ“; `nil` when the app does not know when the defect was captured.
        let reported: String?
        /// „Behoben am TT.MM.JJJJ“.
        let resolved: String
        /// The photo id of the resolution; only when its file is on the device.
        let photo: String?
    }

    var title = String(localized: "Behobene Mängel")
    let tradeName: String
    /// „<Gewerk> · <Adresse>“.
    let subtitle: String
    /// „Erstellt am TT.MM.JJJJ HH:mm“ (Berlin).
    let created: String
    /// ISO-8601 of the moment, for the PDF's creation date.
    let createdAt: String
    let items: [Item]

    /// The trade's resolved defects, newest resolution first (as screen 44); `hasPhoto` says whether a photo's file is
    /// on this device.
    static func make(
        tradeId: String, tradeName: String, address: String, rows: [ResolvedDefectRow], now: Date,
        hasPhoto: (String) -> Bool = { _ in false }
    ) -> ResolvedReport {
        func berlin(_ format: String, _ date: Date) -> String {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "de_DE")
            formatter.timeZone = TimeZone(identifier: "Europe/Berlin")
            formatter.dateFormat = format
            return formatter.string(from: date)
        }
        let items = rows.filter { $0.tradeId == tradeId }
            .sorted { ($0.resolvedAt ?? .distantPast) > ($1.resolvedAt ?? .distantPast) }
            .map { row in
                Item(
                    title: row.title, line: row.meta,
                    reported: row.reportedAt.map { String(localized: "Gemeldet am \(berlin("dd.MM.yyyy", $0))") },
                    resolved: String(localized: "Behoben am \(row.resolvedAt.map { berlin("dd.MM.yyyy", $0) } ?? "–")"),
                    photo: row.photoId.flatMap { hasPhoto($0) ? $0 : nil })
            }
        return ResolvedReport(
            tradeName: tradeName, subtitle: [tradeName, address].filter { !$0.isEmpty }.joined(separator: " · "),
            created: String(localized: "Erstellt am \(berlin("dd.MM.yyyy HH:mm", now))"),
            createdAt: ISO8601DateFormatter().string(from: now), items: items)
    }

    /// The trades with at least one resolved defect, in the order of `tradeOrder` (the phases).
    static func trades(_ rows: [ResolvedDefectRow], tradeOrder: [String]) -> [String] {
        let with = Set(rows.map(\.tradeId))
        return tradeOrder.filter(with.contains)
    }
}
