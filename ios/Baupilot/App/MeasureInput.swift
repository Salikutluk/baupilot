import Foundation

/// docs/ux-review-2-messschritte.md MS-1: the measurement of a step in `fixtures/project-checklists.json`.
nonisolated struct MeasureSpec: Decodable, Sendable, Equatable {
    enum Kind: String, Decodable, Sendable { case value, days }

    let kind: Kind
    let unit: String
    let decimals: Int
    let label: String
    /// The optional „Soll“ field's label; `nil`: no such field.
    var target: String? = nil
    /// docs/ux-review-3.md UX3-5: the time of the reading is kept (`values.measuredAt`) and shown (the pressure test).
    var time: Bool? = nil
}

/// docs/ux-review-3.md UX3-5: a document a step asks for (`document` in `fixtures/project-checklists.json`).
nonisolated struct StepDocumentSpec: Decodable, Sendable, Equatable {
    let label: String
    let kind: String
}

/// MS-5: the format check of a measured value (no judgement of the value itself). Port of Android `MeasureInput`.
nonisolated enum MeasureInput {
    static let notANumber = String(localized: "Bitte eine Zahl eingeben.")
    static let wholeNumber = String(localized: "Bitte eine ganze Zahl eingeben.")
    static func tooManyDecimals(_ decimals: Int) -> String {
        decimals == 1 ? String(localized: "Höchstens 1 Nachkommastelle.") : String(localized: "Höchstens \(decimals) Nachkommastellen.")
    }

    enum Result: Equatable {
        case empty
        /// With a point as decimal separator and the digits as typed („1.4“, „1005“).
        case value(String)
        case error(String)
    }

    static func parse(_ text: String, decimals: Int) -> Result {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return .empty }
        guard let match = trimmed.wholeMatch(of: /(\d{1,6})(?:[.,](\d*))?/) else { return .error(notANumber) }
        let whole = String(match.1)
        let fraction = match.2.map(String.init)
        if let fraction, fraction.count > decimals { return .error(decimals == 0 ? wholeNumber : tooManyDecimals(decimals)) }
        return .value(fraction.map { $0.isEmpty ? whole : "\(whole).\($0)" } ?? whole)
    }

    /// A stored value as shown, with a comma („1.4“ → „1,4“).
    static func display(_ stored: String) -> String { stored.replacingOccurrences(of: ".", with: ",") }

    /// „1,4 %“, „1005 mm“.
    static func withUnit(_ stored: String, _ unit: String) -> String { "\(display(stored)) \(unit)" }
}

/// MS-6: the stored measurement of one step (`steps.values`).
nonisolated struct StoredMeasure: Sendable, Equatable {
    var measured: String?
    var target: String?
    var unit: String?
    var days: [Int: Int] = [:]
    /// UX3-5: when `measured` was read (ISO-8601, UTC); only for a step with `measure.time`.
    var measuredAt: String?

    static let none = StoredMeasure()

    init(measured: String? = nil, target: String? = nil, unit: String? = nil, days: [Int: Int] = [:], measuredAt: String? = nil) {
        self.measured = measured
        self.target = target
        self.unit = unit
        self.days = days
        self.measuredAt = measuredAt
    }

    init(_ values: [String: WireJSON]) {
        func text(_ key: String) -> String? { if case let .string(s)? = values[key] { s } else { nil } }
        var days: [Int: Int] = [:]
        if case let .object(stored)? = values["days"] {
            for (day, value) in stored {
                if let n = Int(day), case let .int(celsius) = value { days[n] = Int(celsius) }
            }
        }
        self.init(
            measured: text("measured"), target: text("target"), unit: text("unit"), days: days, measuredAt: text("measuredAt"))
    }

    /// UX3-5: the reading's time in Berlin, `HH:mm` and `dd.MM.yyyy`; `nil` without a (parsable) `measuredAt`.
    private func readAt(_ format: String) -> String? {
        guard let measuredAt, let date = ISO8601DateFormatter().date(from: measuredAt) else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.timeZone = TimeZone(identifier: "Europe/Berlin")
        formatter.dateFormat = format
        return formatter.string(from: date)
    }

    /// The done row's text: „1,4 %“, „3 Tage“, with a reading time „10,0 bar · 10:02 Uhr“; `nil` without a value.
    func summary(_ fallbackUnit: String) -> String? {
        if let measured {
            let value = MeasureInput.withUnit(measured, unit ?? fallbackUnit)
            return readAt("HH:mm").map { String(localized: "\(value) · \($0) Uhr") } ?? value
        }
        if !days.isEmpty { return days.count == 1 ? String(localized: "1 Tag") : String(localized: "\(days.count) Tage") }
        return nil
    }

    /// MS-D1: the protocol's text, „1,4 % · Soll 1,0 %“ or „Tag 1: 25 °C · Tag 2: 25 °C“; `nil` without a value.
    func protocolText(_ fallbackUnit: String) -> String? {
        let unit = unit ?? fallbackUnit
        var parts: [String] = []
        if let measured { parts.append(MeasureInput.withUnit(measured, unit)) }
        // UX3-5: „10,0 bar · 30.12.2026, 10:02 Uhr“.
        if measured != nil, let day = readAt("dd.MM.yyyy"), let time = readAt("HH:mm") { parts.append(String(localized: "\(day), \(time) Uhr")) }
        if let target { parts.append(String(localized: "Soll ") + MeasureInput.withUnit(target, unit)) }
        for day in days.keys.sorted() { parts.append(String(localized: "Tag \(day): \(days[day] ?? 0) \(unit)")) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// MS-6: the values written with the status. A set value is a string, a cleared one that was stored is `null`, one
    /// never stored is left out; `unit` only while a value is set. UX3-5 (`time`): a new or changed `measured` writes
    /// `measuredAt` (`now`, ISO-8601 UTC), a cleared one `measuredAt = null`.
    static func values(
        measured: String?, target: String?, unit: String, before: StoredMeasure, time: Bool = false, now: Date = Date()
    ) -> [String: WireJSON] {
        var out: [String: WireJSON] = [:]
        func put(_ key: String, _ value: String?, _ old: String?) {
            if let value { out[key] = .string(value) } else if old != nil { out[key] = .null }
        }
        put("measured", measured, before.measured)
        put("target", target, before.target)
        put("unit", measured != nil || target != nil ? unit : nil, before.unit)
        if time {
            if let measured, measured != before.measured {
                out["measuredAt"] = .string(ISO8601DateFormatter().string(from: now))
            } else if measured == nil, before.measured != nil || before.measuredAt != nil {
                out["measuredAt"] = .null
            }
        }
        return out
    }
}

/// The measurement block of a step screen (screen 75): what to ask, what is stored, and whether it is still editable.
struct StepMeasure: Sendable, Equatable {
    let spec: MeasureSpec
    var stored = StoredMeasure.none
    /// MS-D2: the trade's protocol is signed; the values only show.
    var locked = false
}
