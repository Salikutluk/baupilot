import Foundation

/// docs/gewerk-erledigt.md: months since the Baubeginn ↔ days, and the texts of „Plan anpassen“. `start` is the
/// Baubeginn as `year·12 + month−1` (`RealProject.month`). Days are UTC midnights of the Gregorian calendar.
nonisolated enum PlanShift {
    static let done = "done"
    static let signed = "Abgenommen" // stored data: German, shown through ContentText
    static let keep = String(localized: "Plan lassen")

    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    static func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    static func adding(_ days: Int, to date: Date) -> Date {
        calendar.date(byAdding: .day, value: days, to: date)!
    }

    private static func lengthOfMonth(_ date: Date) -> Int {
        calendar.range(of: .day, in: .month, for: date)!.count
    }

    /// The day of month `m` counted from `start`: the 1st of month `start + floor(m)` plus the fraction of its days.
    static func date(_ start: Int, _ m: Double) -> Date {
        let whole = Int(m.rounded(.down))
        let index = start + whole
        let year = index >= 0 ? index / 12 : (index - 11) / 12
        let first = day(year, index - year * 12 + 1, 1)
        return adding(Int(((m - Double(whole)) * Double(lengthOfMonth(first))).rounded(.toNearestOrAwayFromZero)), to: first)
    }

    /// The month of `date` counted from `start`; `date(start, month(start, d)) == d`.
    static func month(_ start: Int, _ date: Date) -> Double {
        let p = calendar.dateComponents([.year, .month, .day], from: date)
        return Double(p.year! * 12 + p.month! - 1 - start) + Double(p.day! - 1) / Double(lengthOfMonth(date))
    }

    /// `yyyy-MM-dd` → day, else nil.
    static func parse(_ iso: String) -> Date? {
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, (1...12).contains(parts[1]), (1...31).contains(parts[2]) else { return nil }
        let date = day(parts[0], parts[1], parts[2])
        return calendar.component(.day, from: date) == parts[2] ? date : nil
    }

    static func iso(_ date: Date) -> String {
        let p = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", p.year!, p.month!, p.day!)
    }

    static func german(_ date: Date) -> String {
        let p = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%02d.%02d.%04d", p.day!, p.month!, p.year!)
    }

    static func days(from: Date, to: Date) -> Int {
        calendar.dateComponents([.day], from: from, to: to).day!
    }

    /// The effective end: the stored `endDate` (ISO), else the window's end.
    static func end(_ start: Int, _ window: Trade.Window, _ endDate: String?) -> Date {
        endDate.flatMap(parse) ?? date(start, window.endMonth)
    }

    /// The window moved by `days` (through the dates), never starting before the Baubeginn.
    static func shift(_ start: Int, _ window: Trade.Window, _ days: Int) -> Trade.Window {
        Trade.Window(
            startMonth: max(0, month(start, adding(days, to: date(start, window.startMonth)))),
            endMonth: max(0, month(start, adding(days, to: date(start, window.endMonth)))))
    }

    /// Following open trades: a higher phase, neither done nor signed off.
    static func followers(_ trades: [Trade], of tradeId: String) -> [Trade] {
        guard let phase = trades.first(where: { $0.id == tradeId })?.phase else { return [] }
        return trades.filter { $0.phase > phase && $0.scheduleState != done && $0.statusLabel != signed }.sorted { $0.phase < $1.phase }
    }

    /// „1 Tag“, „N Tage“ below a week, else rounded „1 Woche“/„N Wochen“.
    static func duration(_ days: Int) -> String {
        let n = abs(days)
        if n < 7 { return n == 1 ? String(localized: "1 Tag") : String(localized: "\(n) Tage") }
        let weeks = Int((Double(n) / 7).rounded(.toNearestOrAwayFromZero))
        return weeks == 1 ? String(localized: "1 Woche") : String(localized: "\(weeks) Wochen")
    }

    /// „A“, „A und B“, „A, B und C“, „A, B und N weitere Gewerke“.
    static func names(_ names: [String]) -> String {
        if names.count <= 1 { return names.joined() }
        if names.count <= 3 { return names.dropLast().joined(separator: ", ") + String(localized: " und ") + names.last! }
        return String(localized: "\(names[0]), \(names[1]) und \(names.count - 2) weitere Gewerke")
    }

    struct Dialog: Equatable, Sendable {
        let title: String
        let body: String
        let keep: String
        let move: String
    }

    /// `days` < 0: earlier („vorziehen“), else later („verschieben“). `end` is the trade's new end.
    static func dialog(trade: String, end: Date, days: Int, followers: [String]) -> Dialog {
        let span = duration(days)
        let date = german(end)
        let who = names(followers)
        if days < 0 {
            return Dialog(
                title: String(localized: "Folgende Gewerke vorziehen?"),
                body: String(localized: "\(trade) ist am \(date) fertig, \(span) früher als geplant. \(who) auch \(span) früher einplanen?"),
                keep: keep, move: String(localized: "Vorziehen"))
        }
        return Dialog(
            title: String(localized: "Folgende Gewerke verschieben?"),
            body: String(localized: "\(trade) endet jetzt am \(date), \(span) später als geplant. \(who) auch \(span) später einplanen?"),
            keep: keep, move: String(localized: "Verschieben"))
    }
}
