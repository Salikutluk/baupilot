import SwiftUI

/// docs/ux-review-feedback.md FB-18c: the field errors of the forms. The checks are the ones the actions already made
/// (`RootActions` keeps them as the last guard); only the place of the message moved to the field. Each rule returns
/// the text to show under the field, or `nil` when the input is fine. Port of Android `screens/FieldRules.kt`.
enum FieldRules {
    nonisolated(unsafe) static let emailPattern = /^[^@\s]+@[^@\s]+\.[^@\s]+$/
    static let minPassword = 8

    /// The sentences under the fields.
    enum Copy {
        static let email = String(localized: "Bitte geben Sie eine gültige E-Mail-Adresse ein.")
        static let amount = String(localized: "Bitte geben Sie einen Betrag wie 1.250,00 ein.")
        static let share = String(localized: "Bitte geben Sie einen Anteil wie 30 % ein.")
        static let date = String(localized: "Bitte wählen Sie ein Datum.")
        static let password = String(localized: "Mindestens \(minPassword) Zeichen.")

        // „Bitte geben Sie <Feldname> ein.“, the field name in the accusative the sentence needs.
        static let name = String(localized: "Bitte geben Sie Ihren Namen ein.")
        static let projectName = String(localized: "Bitte geben Sie einen Namen ein.")
        static let firmName = String(localized: "Bitte geben Sie den Namen der Firma ein.")
        static let expenseTitle = String(localized: "Bitte geben Sie ein, was gekauft wurde.")
        static let paymentTitle = String(localized: "Bitte geben Sie ein, wofür der Abschlag ist.")
        static let sourceTitle = String(localized: "Bitte geben Sie eine Bezeichnung ein.")
        static let amountMissing = String(localized: "Bitte geben Sie einen Betrag ein.")
        static let shareMissing = String(localized: "Bitte geben Sie einen Anteil ein.")
    }

    private static func blank(_ value: String) -> Bool { value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    static func required(_ value: String, _ missing: String) -> String? { blank(value) ? missing : nil }

    /// An e-mail address; an `optional` one may stay empty.
    static func email(_ value: String, optional: Bool = false) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if optional, trimmed.isEmpty { return nil }
        return trimmed.wholeMatch(of: emailPattern) == nil ? Copy.email : nil
    }

    static func password(_ value: String) -> String? { value.count < minPassword ? Copy.password : nil }

    /// An amount like „1.250,00“; an `optional` one may stay empty (Budget: empty is 0 €).
    static func amount(_ value: String, optional: Bool = false) -> String? {
        if blank(value) { return optional ? nil : Copy.amountMissing }
        return CostModel.parseInput(value) == nil ? Copy.amount : nil
    }

    static func share(_ value: String) -> String? {
        if blank(value) { return Copy.shareMissing }
        return CostModel.parsePercent(value) == nil ? Copy.share : nil
    }

    /// A date as the date field writes it (TT.MM.JJJJ).
    static func date(_ value: String) -> String? { CostModel.isoDate(value) == nil ? Copy.date : nil }

    /// „Konto erstellen“ and „Profil“: one of first and last name is enough; the error stands under „Vorname“.
    static func name(first: String, last: String) -> String? { blank(first) && blank(last) ? Copy.name : nil }
}

/// The errors of a form in field order: the field's identifier and its error (`nil`: valid).
typealias FieldErrors = [(id: String, error: String?)]

/// FB-18b: when a field shows its error. A field shows it once it lost the focus, every field after „Sichern“; from
/// then on the error follows the input (it goes as soon as the input is valid).
struct FieldChecks: Equatable {
    private(set) var left: Set<String> = []
    private(set) var submitted = false

    func shows(_ id: String) -> Bool { submitted || left.contains(id) }

    /// The focus moved away from `id`.
    mutating func leave(_ id: String?) {
        if let id { left.insert(id) }
    }

    /// „Sichern“: every error shows; returns the id of the first faulty field in form order, `nil` when all are valid.
    mutating func submit(_ errors: FieldErrors) -> String? {
        submitted = true
        return errors.first { $0.error != nil }?.id
    }

    /// The shown error of `id`.
    func error(_ id: String, in errors: FieldErrors) -> String? {
        guard shows(id) else { return nil }
        return errors.first { $0.id == id }?.error ?? nil
    }

    /// „Sichern“: shows every error; with one the first faulty field gets the focus (`focus`, VoiceOver hears its
    /// error) and nothing is saved, else `act` runs.
    @MainActor
    mutating func check(_ errors: FieldErrors, focus: (String) -> Void, then act: () -> Void) {
        guard let first = submit(errors) else { return act() }
        focus(first)
        if let text = errors.first(where: { $0.id == first })?.error { AccessibilityNotification.Announcement(text).post() }
    }
}
