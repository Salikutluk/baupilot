import SwiftUI

/// UX-5: how a date field is picked. The field keeps its look and text (TT.MM.JJJJ, or „Mai 2027“ for `.month`);
/// a tap opens `DateEntrySheet` on the field's date (else today). „Entfernen“ only on optional fields.
public enum DateEntry: Equatable {
    case day(removable: Bool)
    case month(removable: Bool)

    var removable: Bool {
        switch self {
        case .day(let removable), .month(let removable): return removable
        }
    }

    static let monthNames = [
        String(localized: "Januar"), String(localized: "Februar"), String(localized: "März"), String(localized: "April"), String(localized: "Mai"), String(localized: "Juni"), String(localized: "Juli"), String(localized: "August"), String(localized: "September"), String(localized: "Oktober"), String(localized: "November"),
        String(localized: "Dezember"),
    ]

    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .current
        return calendar
    }

    private static let dayFormat: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE_POSIX")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "dd.MM.yyyy"
        formatter.isLenient = false
        return formatter
    }()

    /// The field's text for `date`: „05.03.2027“ or „März 2027“.
    func text(_ date: Date) -> String {
        switch self {
        case .day: return Self.dayFormat.string(from: date)
        case .month:
            let parts = Self.calendar.dateComponents([.year, .month], from: date)
            return "\(Self.monthNames[(parts.month ?? 1) - 1]) \(parts.year ?? 2026)"
        }
    }

    /// The date a field's text stands for; `nil` when it is empty or unreadable (the sheet then opens on today).
    func date(_ text: String) -> Date? {
        switch self {
        case .day: return Self.dayFormat.date(from: text.trimmingCharacters(in: .whitespaces))
        case .month:
            guard let months = RealProject.month(text) else { return nil }
            return Self.calendar.date(from: DateComponents(year: months / 12, month: months % 12 + 1, day: 1))
        }
    }

    /// Month (1...12) and year of `date`.
    static func monthYear(_ date: Date) -> (month: Int, year: Int) {
        let parts = calendar.dateComponents([.year, .month], from: date)
        return (parts.month ?? 1, parts.year ?? 2026)
    }

    static func firstOf(month: Int, year: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: 1)) ?? Date()
    }
}

/// The system date picker in a sheet: „Abbrechen“ leaves the field, „OK“ writes the picked date, „Entfernen“
/// (optional fields) empties it. `.month` shows month and year wheels.
public struct DateEntrySheet: View {
    static let ok = "OK"
    static let cancel = String(localized: "Abbrechen")
    static let remove = String(localized: "Entfernen")

    let title: String
    let entry: DateEntry
    let onDone: (String) -> Void

    @State private var date: Date
    @State private var month: Int
    @State private var year: Int
    @Environment(\.dismiss) private var dismiss

    public init(title: String, entry: DateEntry, text: String, onDone: @escaping (String) -> Void) {
        self.title = title
        self.entry = entry
        self.onDone = onDone
        let start = entry.date(text) ?? Date()
        let parts = DateEntry.monthYear(start)
        _date = State(initialValue: start)
        _month = State(initialValue: parts.month)
        _year = State(initialValue: parts.year)
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                switch entry {
                case .day:
                    DatePicker(title, selection: $date, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .labelsHidden()
                        .tint(Tokens.accent.color)
                case .month:
                    HStack(spacing: 0) {
                        Picker(title, selection: $month) {
                            ForEach(1...12, id: \.self) { Text(DateEntry.monthNames[$0 - 1]).tag($0) }
                        }
                        Picker(title, selection: $year) {
                            let now = DateEntry.monthYear(Date()).year
                            ForEach(min(year, now - 5)...max(year, now + 15), id: \.self) { Text(String($0)).tag($0) }
                        }
                    }
                    .pickerStyle(.wheel)
                }
                if entry.removable {
                    Button(Self.remove, role: .destructive) { finish("") }
                        .font(.inter(17, .regular))
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("date.remove")
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Self.cancel) { dismiss() }.accessibilityIdentifier("date.cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(Self.ok) {
                        if case .month = entry { finish(entry.text(DateEntry.firstOf(month: month, year: year))) }
                        else { finish(entry.text(date)) }
                    }
                    .accessibilityIdentifier("date.ok")
                }
            }
        }
        .environment(\.locale, Locale(identifier: "de_DE"))
        .presentationDetents([.medium, .large])
    }

    private func finish(_ text: String) {
        onDone(text)
        dismiss()
    }
}

/// Makes `content` (a field drawn as before) open `DateEntrySheet` on tap.
struct DateEntryButton<Label: View>: View {
    let title: String
    let entry: DateEntry
    @Binding var text: String
    let identifier: String
    @ViewBuilder let label: () -> Label
    @State private var picking = false

    var body: some View {
        Button { picking = true } label: { label().contentShape(Rectangle()) }
            .buttonStyle(.plain)
            .accessibilityLabel(title)
            .accessibilityValue(text)
            .accessibilityIdentifier(identifier)
            .sheet(isPresented: $picking) {
                DateEntrySheet(title: title, entry: entry, text: text) { text = $0 }
            }
    }
}
