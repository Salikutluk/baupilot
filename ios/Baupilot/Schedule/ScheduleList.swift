import Foundation

/// docs/ux-review-zeitplan.md ZP-3: exactly one chip, in this order of precedence.
enum ListStatus: String, Sendable {
    case done = "Erledigt", running = "Läuft", optional = "Optional", selfPerformed = "Eigenleistung", planned = "Geplant"

    /// The chip text: the raw value looked up in Localizable.xcstrings (P9: key = German text).
    var label: String { String(localized: String.LocalizationValue(rawValue)) }
}

/// ZP-2: one row of the Zeitplan list.
struct ScheduleListRow: Equatable, Sendable {
    let tradeId: String
    let name: String
    let status: ListStatus
    let range: String
    let firm: String

    /// ZP-7: „<Gewerk>, <Status>, <Monatsbereich>, <Firma>“.
    var label: String { "\(name), \(status.label), \(range), \(firm)" }
}

/// ZP-1/ZP-5: the rows in plan order and the index of the first row below „Heute“ (`nil`: no divider).
struct ScheduleList: Equatable, Sendable {
    var rows: [ScheduleListRow] = []
    var todayIndex: Int?

    static let noDate = String(localized: "Noch ohne Termin")
    static let noFirm = String(localized: "Noch keine Firma")

    /// `states` are the chart's row states, `start` the Baubeginn (months since year 0, `nil` unreadable), `today` the
    /// months since it, `firms` the awarded firm per trade, `selfPerformed` the Eigenleistung trades.
    static func make(
        trades: [Trade], states: [String: ScheduleState], optional: Set<String>, selfPerformed: Set<String>,
        firms: [String: String], start: Int?, today: Double
    ) -> ScheduleList {
        let rows = trades.map { trade in
            let status: ListStatus = switch states[trade.id] {
            case .done?: .done
            // Overdue trades show „Läuft“, like their bar.
            case .running?, .overdue?: .running
            default: optional.contains(trade.id) ? .optional : selfPerformed.contains(trade.id) ? .selfPerformed : .planned
            }
            return ScheduleListRow(
                tradeId: trade.id, name: trade.name, status: status,
                range: start.map { HausPlan.range(trade.window, start: $0) } ?? noDate,
                firm: selfPerformed.contains(trade.id) ? ListStatus.selfPerformed.label : firms[trade.id] ?? noFirm)
        }
        guard start != nil, let end = trades.map(\.window.endMonth).max(), today >= 0, today <= end else {
            return ScheduleList(rows: rows, todayIndex: nil)
        }
        // „Heute“ follows the last trade (in plan order) that ends before today's month; at the top when none has.
        let month = Int(today.rounded(.down))
        let index = trades.lastIndex { HausPlan.months($0.window).last < month }.map { $0 + 1 } ?? 0
        return ScheduleList(rows: rows, todayIndex: index)
    }
}
