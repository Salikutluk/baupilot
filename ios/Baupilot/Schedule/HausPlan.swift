import Foundation

extension Trade.Window: Equatable {
    static func == (a: Self, b: Self) -> Bool { a.startMonth == b.startMonth && a.endMonth == b.endMonth }
}

/// docs/haus-fragen.md „Fragen zum Bauvorhaben“ (screen 65): the answers, index of the option chosen (`nil`: none yet).
struct HausAnswers: Equatable, Sendable {
    /// Ja, mit Keller · Nein, auf Bodenplatte · Noch offen.
    var basement: Int?
    /// Ja · Nein · Weiß ich noch nicht (only asked without a basement).
    var earthworks: Int?
    /// Steildach · Flachdach · Noch offen.
    var roof: Int?
    /// Ja · Nein · Vielleicht später.
    var pv: Int?
    /// Außenanlagen, Bodenleger, Trockenbau, Küche, Treppe: 0 Ja, 1 Optional, 2 Nein.
    var extras = [0, 2, 2, 2, 2]

    /// The questions asked (1…5); „Ja, mit Keller“ skips question 2.
    var questions: [Int] { basement == 0 ? [1, 3, 4, 5] : [1, 2, 3, 4, 5] }

    /// UX-31: „Frage n von N“ counts the questions asked.
    func position(of question: Int) -> Int { (questions.firstIndex(of: question) ?? question - 1) + 1 }

    /// `projects.basement`.
    var basementValue: String { ["yes", "no", "open"][basement ?? 2] }

    func answer(_ question: Int) -> Int? {
        switch question {
        case 1: basement
        case 2: earthworks
        case 3: roof
        case 4: pv
        default: 0
        }
    }

    mutating func set(_ question: Int, _ value: Int) {
        switch question {
        case 1: basement = value
        case 2: earthworks = value
        case 3: roof = value
        case 4: pv = value
        default: break
        }
    }
}

/// docs/haus-fragen.md: the plan the answers make of a new project's standard trades (screen 66, „Zeitplan übernehmen“).
struct HausPlan: Equatable, Sendable {
    struct Entry: Equatable, Sendable {
        /// The existing trade, `nil` for a new one.
        var id: String?
        var name: String
        var window: Trade.Window
        var optional: Bool
    }

    struct Removed: Equatable, Sendable {
        let id: String
        let name: String
        let reason: String
    }

    var entries: [Entry]
    var removed: [Removed]

    var optionalCount: Int { entries.filter(\.optional).count }

    static let extraNames = ["Außenanlagen", "Bodenleger", "Trockenbau", "Küche", "Treppe"]

    /// `trades` by phase (id, name, window). Removing a trade moves every later one earlier by its duration; a new trade
    /// follows its predecessor for one month and pushes nothing (Bodenleger then Küche after Maler).
    static func make(_ answers: HausAnswers, trades: [(id: String, name: String, window: Trade.Window)]) -> HausPlan {
        var entries = trades.map { Entry(id: $0.id, name: $0.name, window: $0.window, optional: false) }
        var removed: [Removed] = []
        func index(_ id: String) -> Int? { entries.firstIndex { $0.id == id } }
        func remove(_ id: String, _ reason: String) {
            guard let i = index(id) else { return }
            let gone = entries.remove(at: i)
            let shift = gone.window.endMonth - gone.window.startMonth
            for j in i..<entries.count {
                let w = entries[j].window
                entries[j].window = Trade.Window(startMonth: max(0, w.startMonth - shift), endMonth: max(0, w.endMonth - shift))
            }
            removed.append(Removed(id: id, name: gone.name, reason: reason))
        }
        func markOptional(_ id: String) { if let i = index(id) { entries[i].optional = true } }
        func add(_ name: String, after id: String, optional: Bool) {
            let i = index(id).map { $0 + 1 } ?? entries.count
            let start = i > 0 ? entries[i - 1].window.endMonth : 0
            // Several new trades after the same one keep their order (Bodenleger, then Küche).
            var at = i
            while at < entries.count, entries[at].id == nil { at += 1 }
            entries.insert(Entry(id: nil, name: name, window: Trade.Window(startMonth: start, endMonth: start + 1), optional: optional), at: at)
        }

        if answers.basement != 0 {
            switch answers.earthworks {
            case 1: remove("earthworks", "keine Erdarbeiten")
            case 2: markOptional("earthworks")
            default: break
            }
        }
        switch answers.roof {
        case 1: remove("carpentry", "Flachdach")
        case 2: markOptional("carpentry")
        default: break
        }
        switch answers.extras[0] {
        case 1: markOptional("landscaping")
        case 2: remove("landscaping", "nicht geplant")
        default: break
        }
        if answers.pv == 0 || answers.pv == 2 { add("Photovoltaik", after: "roofing", optional: answers.pv == 2) }
        let anchors = ["Bodenleger": "painting", "Trockenbau": "electrical", "Küche": "painting", "Treppe": "screed"]
        for (offset, name) in extraNames.enumerated().dropFirst() where answers.extras[offset] != 2 {
            add(name, after: anchors[name] ?? "", optional: answers.extras[offset] == 1)
        }
        return HausPlan(entries: entries, removed: removed)
    }
}
