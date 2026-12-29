import Foundation

/// Due text and urgency of a defect from the days left until its deadline. The overdue and "noch" plurals follow the
/// fixture; "heute fällig" and the singular `Tag` are not in the prototype (offene Punkte). Dates are `yyyy-MM-dd`
/// strings; the day count runs from the fixture date (D4), never the wall clock.
enum DueLabels {
    /// The fixture's "today" (`meta.now`).
    static let now = "2026-12-18"
    private static let soonDays = 21

    static func dueLabel(days: Int) -> String {
        if days < 0 { return String(localized: "\(-days) \(tag(-days)) überfällig") }
        if days == 0 { return String(localized: "heute fällig") }
        return String(localized: "noch \(days) \(tag(days))")
    }

    /// `late` when overdue, `soon` up to 21 days, otherwise `later` (calibrated on the fixture: 21 soon, 28 later).
    static func urgency(days: Int) -> String {
        if days < 0 { return "late" }
        return days <= soonDays ? "soon" : "later"
    }

    /// Whole days from `from` to `deadline` (negative when overdue); `nil` when either is not `yyyy-MM-dd`.
    static func days(until deadline: String, from: String = now) -> Int? {
        guard let end = parse(deadline), let start = parse(from) else { return nil }
        return calendar.dateComponents([.day], from: start, to: end).day
    }

    /// `Frist dd.MM.yyyy`; `nil` when `deadline` is not `yyyy-MM-dd`.
    static func deadlineLabel(_ deadline: String) -> String? {
        guard let date = parse(deadline) else { return nil }
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: String(localized: "Frist %02d.%02d.%04d"), c.day ?? 0, c.month ?? 0, c.year ?? 0)
    }

    /// `yyyy-MM-dd` of `base` plus `offset` days; `nil` when `base` is not `yyyy-MM-dd`.
    static func deadline(daysFrom base: String, offset: Int) -> String? {
        guard let start = parse(base), let day = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
        let c = calendar.dateComponents([.year, .month, .day], from: day)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// M9 F1: the `yyyy-MM-dd` of `date` in Europe/Berlin (the app's "today").
    static func isoDay(_ date: Date) -> String {
        var berlin = Calendar(identifier: .gregorian)
        berlin.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .gmt
        let c = berlin.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    private static func tag(_ count: Int) -> String { count == 1 ? String(localized: "Tag") : String(localized: "Tage") }

    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()

    private static func parse(_ text: String) -> Date? {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]),
              let date = calendar.date(from: DateComponents(year: y, month: m, day: d)),
              calendar.dateComponents([.year, .month, .day], from: date) == DateComponents(year: y, month: m, day: d)
        else { return nil }
        return date
    }
}
