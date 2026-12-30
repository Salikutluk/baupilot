import Foundation

/// One line of „Heute wichtig“ and what it opens.
struct ImportantItem: Equatable, Sendable {
    let text: String
    let target: NavigationTarget
}

/// docs/ux-review-maengel.md MA-21a/b and docs/ux-review-2-demo.md DM-2/3 (every project, the demo included), as Android `TodayImportant`: the Übersicht card „Heute
/// wichtig“ (at most three lines: overdue defects oldest first, then the due inspection) and the Abnahmen badge
/// (overdue defects + due inspections). A due inspection has the status `today`. docs/ux-review-2-felder.md FE-5: due
/// installments come third (only for roles that see costs; the badge leaves them out).
enum TodayImportant {
    static let title = String(localized: "Heute wichtig")
    static let max = 3

    private static func overdue(_ defects: [Defect]) -> [Defect] {
        defects.filter { $0.urgency == DefectUrgency.late.rawValue }.sorted { $0.deadline < $1.deadline }
    }

    private static func due(_ rows: [InspectionTradeRow]) -> [InspectionTradeRow] {
        rows.filter { $0.status == .today }
    }

    static func items(defects: [Defect], rows: [InspectionTradeRow], payments: [ImportantItem] = []) -> [ImportantItem] {
        let late = overdue(defects).map { ImportantItem(text: String(localized: "Mangel überfällig: \($0.title)"), target: .defects) }
        let inspections = due(rows).prefix(1).map { row in
            ImportantItem(text: String(localized: "Prüfung fällig: \(row.name)"), target: .push(row.target ?? .inspection(tradeId: row.tradeId)))
        }
        return Array((late + inspections + payments).prefix(max))
    }

    /// FE-5: „Abschlag fällig: Fenster & Türen · 11.040 €“ for each unpaid installment due on or before `today` (ISO),
    /// oldest due date first, then in order; without a computable amount (no award, no fixed amount) only the trade.
    static func payments(_ trades: [TradeCost], today: String) -> [ImportantItem] {
        let due = trades.flatMap { trade in trade.payments.filter { $0.isDue(today: today) }.map { (trade, $0) } }
        return due.enumerated()
            .sorted { ($0.element.1.dueDate ?? "", $0.offset) < ($1.element.1.dueDate ?? "", $1.offset) }
            .map { _, pair in
                let (trade, payment) = pair
                let amount = payment.amountCents != nil || trade.awardCents != nil ? CostModel.sum(payment.cents(trade.awardCents)) : nil
                return ImportantItem(
                    text: String(localized: "Abschlag fällig: \(trade.name)") + (amount.map { " · \($0)" } ?? ""), target: .payments(tradeId: trade.tradeId))
            }
    }

    static func badge(defects: [Defect], rows: [InspectionTradeRow]) -> Int { overdue(defects).count + due(rows).count }

    /// The badge text: none at 0, „9+“ above nine.
    static func badgeText(_ count: Int) -> String? { count <= 0 ? nil : count > 9 ? "9+" : String(count) }

    static func badgeLabel(_ count: Int) -> String { String(localized: "Prüfungen, \(count) fällig") }
}

/// docs/ux-review-maengel.md MA-22a, as Android `TemplateOrder`: the choices of „Vorlage einfügen“: the trade's
/// templates first (own ones by trade id, the prototype's by their „<Gewerk> · “ prefix), then all others; own before
/// the prototype's in each part.
enum TemplateOrder {
    static let button = String(localized: "Vorlage einfügen")

    static func of(own: [(title: String, text: String, tradeId: String)], tradeId: String, tradeName: String) -> [(String, String)] {
        let all = own.map { ($0.title, $0.text, $0.tradeId == tradeId) }
            + M10Copy.templates.map { ($0.0, $0.1, $0.1.hasPrefix("\(tradeName) · ")) }
        return (all.filter(\.2) + all.filter { !$0.2 }).map { ($0.0, $0.1) }
    }

    /// A chosen template fills an empty description, else it follows on a new line.
    static func insert(_ description: String, _ text: String) -> String {
        description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? text : description.replacingOccurrences(of: #"\s+$"#, with: "", options: .regularExpression) + "\n" + text
    }
}
