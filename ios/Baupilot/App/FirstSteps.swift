import Foundation

/// docs/ux-review-2-erster-start.md ES-1/ES-2: „Erste Schritte“ of a new real project, from data that already exists.
struct FirstSteps: Equatable, Sendable {
    /// Fragen zum Haus, erste Firma, Beteiligte, erstes Dokument.
    var done: [Bool]
    /// Trades with a firm (step 2 opens „Firma hinzufügen“ of the first trade without one).
    var firmTrades: Set<String> = []

    var count: Int { done.filter { $0 }.count }
    var allDone: Bool { count == FirstStepsCopy.steps.count }
}

enum FirstStepsCopy {
    static let title = String(localized: "Erste Schritte")
    static let hide = String(localized: "Ausblenden")
    static let hideLabel = String(localized: "Erste Schritte ausblenden")
    static let doneLine = String(localized: "Erledigt")
    static let steps = [String(localized: "Fragen zum Haus beantworten"), String(localized: "Erste Firma hinzufügen"), String(localized: "Beteiligte einladen"), String(localized: "Erstes Dokument hinzufügen")]

    static func progress(_ count: Int) -> String { String(localized: "\(count) von \(steps.count) erledigt") }
    static func groupLabel(_ count: Int) -> String { "\(title), \(progress(count))" }
    static func rowLabel(_ index: Int, done: Bool) -> String { "\(done ? "Erledigt" : "Offen"): \(steps[index])" }

    /// The prototype's day 1 (`state = 'schritte'`): step 1 done.
    static let sample = FirstSteps(done: [true, false, false, false])
}
