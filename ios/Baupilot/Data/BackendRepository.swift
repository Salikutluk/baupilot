import Foundation

protocol BackendRepository: Sendable {
    func now() async throws -> Date
    func project() async throws -> Project
    func trades() async throws -> [Trade]
    func schedule() async throws -> Schedule
    func offers(tradeId: String?) async throws -> [Offer]
    func comparison(tradeId: String) async throws -> Comparison?
    func documents() async throws -> Documents
    func defects() async throws -> [Defect]
    func resolvedDefects() async throws -> ResolvedDefects
    func notifications() async throws -> [NotificationGroup]
    func inspections() async throws -> JSONValue
    func measurements() async throws -> JSONValue
    func screen(_ name: String) async throws -> JSONValue?
    /// docs/kosten-endpreis.md: trades, offers, final prices, expenses and budget of the active project.
    func costInputs() async throws -> CostInputs
    /// M9: the day the fixture was designed on (`meta.now`); frozen design texts such as the default Frist are relative to it.
    func designNow() async throws -> Date
    /// M9 F2: the captured steps; none means the read models show exactly the fixture.
    func steps() async throws -> [LiveStep]
    /// M9 W2: the stored settings switches by prefs key; none means the fixture's `checked`.
    func preferences() async -> [String: Bool]
    /// M10 N4: the name and phone saved in „Profil bearbeiten“; `nil` keeps the project owner's (fixture).
    func savedProfile() async -> SavedProfile?
    /// M10 A-P3: „light“, „dark“ or „system“ (Profil → Darstellung).
    func appearance() async -> String
    /// M9 W9: ids of the documents whose record names a PDF file (imported or synced); none for the fixture.
    func documentFiles() async -> Set<String>
    /// M10 „Foto ändern“: the profile photo on this device, if one was chosen.
    func avatar() async -> URL?
    /// M10 A-P8: whether the screens show the fixture's demo project; a real project shows only its own data.
    func isDemoProject() async -> Bool
    /// The firm with the order per trade.
    func awardedFirms() async -> [String: String]
    /// docs/haus-fragen.md: the optional trades and the `basement` answer of the active project („“ when unknown).
    func planFlags() async -> (optional: Set<String>, basement: String)
    /// docs/ux-review-onboarding.md OB-35a/b: the Zeitplan offers „Zeitplan an Ihr Haus anpassen“ (real projects only).
    func hausCard() async -> Bool
    /// docs/ux-review-2-erster-start.md ES-1–ES-3: „Erste Schritte“ (real projects created on this device only).
    func firstSteps() async -> FirstSteps?
}

extension BackendRepository {
    func designNow() async throws -> Date { try await now() }
    func steps() async throws -> [LiveStep] { [] }
    func preferences() async -> [String: Bool] { [:] }
    func savedProfile() async -> SavedProfile? { nil }
    func appearance() async -> String { "system" }
    func documentFiles() async -> Set<String> { [] }
    func avatar() async -> URL? { nil }
    func isDemoProject() async -> Bool { true }
    func awardedFirms() async -> [String: String] { [:] }
    func planFlags() async -> (optional: Set<String>, basement: String) { ([], "") }
    func hausCard() async -> Bool { false }
    func firstSteps() async -> FirstSteps? { nil }
}

/// M10 N4: what „Profil bearbeiten“ stores on the device (Android: `SavedProfile`).
struct SavedProfile: Equatable, Sendable {
    let name: String
    let phone: String

    /// „Max Mustermann“ → „MM“; one word gives its first letter.
    static func initials(_ name: String) -> String {
        let words = name.split(whereSeparator: \.isWhitespace)
        return (words.prefix(1) + words.dropFirst().suffix(1)).map { String($0.prefix(1)).uppercased() }.joined()
    }
}
