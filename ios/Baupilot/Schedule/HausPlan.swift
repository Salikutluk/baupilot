import Foundation

extension Trade.Window: Equatable {
    static func == (a: Self, b: Self) -> Bool { a.startMonth == b.startMonth && a.endMonth == b.endMonth }
}

/// docs/ux-review-onboarding.md OB-39: what the user chose for a row of „Ihr Zeitplan“.
enum HausChoice: String, Codable, Equatable, Sendable, CaseIterable {
    /// „Fest einplanen“ · „Optional“ · „Nicht einplanen“.
    case fixed, optional, excluded
}

/// docs/haus-fragen.md „Fragen zum Bauvorhaben“ (screen 65), the answers, index of the option chosen (`nil`: none yet);
/// docs/ux-review-onboarding.md: question 6 and the choices of „Ihr Zeitplan“. Codable for the draft (OB-35e).
struct HausAnswers: Equatable, Sendable, Codable {
    /// Ja, mit Keller · Nein, auf Bodenplatte · Noch offen.
    var basement: Int?
    /// Ja · Nein · Weiß ich noch nicht (only asked without a basement).
    var earthworks: Int?
    /// Steildach · Flachdach · Noch offen.
    var roof: Int?
    /// Ja · Nein · Vielleicht später.
    var pv: Int?
    /// Außenanlagen, Bodenleger, Trockenbau, Küche, Treppe, then (docs/ux-review-4.md UX4-B) Innenputz,
    /// Außenputz/Fassade, Innentüren, Garage/Carport: 0 Ja, 1 Optional, 2 Nein. Shorter lists (5 rows, saved before
    /// UX4-B) are filled with Nein.
    var extras = HausAnswers.defaultExtras
    /// docs/ux-review-4.md UX4-A: the project's Bauweise is „Fertighaus“ (`projects.construction`; not an answer).
    var prefab = false
    /// UX4-A „Wie weit baut Ihr Hausanbieter aus?“: Ausbauhaus · Technikfertig · Belagsfertig · Schlüsselfertig ·
    /// Weiß ich noch nicht (`nil`: unanswered, like Weiß ich noch nicht). Not stored; the result are the awards.
    var level: Int?
    /// OB-36 „Wie weit sind Sie?“: the name of the trade running now; `nil` „Wir haben noch nicht begonnen“.
    var progress: String?
    /// OB-39: the user's choice per trade (key: lower-cased name); it beats the answers.
    var overrides: [String: HausChoice] = [:]
    /// OB-39 „+ Gewerk“: the names added, in order.
    var added: [String] = []
    /// docs/ux-review-2-felder.md FE-1/FE-2, questions 6 and 7: Baubeginn and Einzug as „März 2027“; `nil` untouched
    /// (the project's stored value stands), "" removed.
    var start: String?
    var moveIn: String?

    init(
        basement: Int? = nil, earthworks: Int? = nil, roof: Int? = nil, pv: Int? = nil, extras: [Int] = HausAnswers.defaultExtras,
        progress: String? = nil, overrides: [String: HausChoice] = [:], added: [String] = [], start: String? = nil,
        moveIn: String? = nil, prefab: Bool = false, level: Int? = nil
    ) {
        self.prefab = prefab
        self.level = level
        self.start = start
        self.moveIn = moveIn
        self.basement = basement
        self.earthworks = earthworks
        self.roof = roof
        self.pv = pv
        self.extras = Self.filled(extras)
        self.progress = progress
        self.overrides = overrides
        self.added = added
    }

    /// VORLÄUFIG (docs/ux-review-4.md): the rows of question 5, Außenanlagen Ja, the others Nein.
    static let defaultExtras = [0, 2, 2, 2, 2, 2, 2, 2, 2]

    /// Old answers with fewer rows: the missing rows are Nein (UX4-B).
    static func filled(_ extras: [Int]) -> [Int] {
        extras.count >= defaultExtras.count ? extras : extras + defaultExtras[extras.count...]
    }

    /// Every field may be missing in a saved draft (older versions); the missing ones take their defaults.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            basement: try c.decodeIfPresent(Int.self, forKey: .basement), earthworks: try c.decodeIfPresent(Int.self, forKey: .earthworks),
            roof: try c.decodeIfPresent(Int.self, forKey: .roof), pv: try c.decodeIfPresent(Int.self, forKey: .pv),
            extras: try c.decodeIfPresent([Int].self, forKey: .extras) ?? Self.defaultExtras,
            progress: try c.decodeIfPresent(String.self, forKey: .progress),
            overrides: try c.decodeIfPresent([String: HausChoice].self, forKey: .overrides) ?? [:],
            added: try c.decodeIfPresent([String].self, forKey: .added) ?? [],
            start: try c.decodeIfPresent(String.self, forKey: .start), moveIn: try c.decodeIfPresent(String.self, forKey: .moveIn),
            prefab: try c.decodeIfPresent(Bool.self, forKey: .prefab) ?? false, level: try c.decodeIfPresent(Int.self, forKey: .level))
    }

    /// The questions asked (1…9); „Ja, mit Keller“ skips question 2 (FE-1: N = 7 with a basement, else 8).
    /// 6 Baubeginn, 7 Einzug (FE-1/FE-2), 8 „Wie weit sind Sie?“ (OB-36). UX4-A: a Fertighaus asks question 9
    /// („Wie weit baut Ihr Hausanbieter aus?“) first (N = 9, with a basement 8).
    var questions: [Int] {
        (prefab ? [Self.levelQuestion] : []) + (basement == 0 ? [1, 3, 4, 5, 6, 7, 8] : [1, 2, 3, 4, 5, 6, 7, 8])
    }

    /// UX4-A: „Wie weit baut Ihr Hausanbieter aus?“.
    static let levelQuestion = 9

    /// FE-1/FE-2: question 6 or 7 shows a month field.
    static let monthQuestions = [6, 7]
    /// OB-36: „Wie weit sind Sie?“.
    static let progressQuestion = 8

    /// UX-31: „Frage n von N“ counts the questions asked.
    func position(of question: Int) -> Int { (questions.firstIndex(of: question) ?? question - 1) + 1 }

    /// FE-1/FE-2 „nur wenn geändert“: `answer` changes `stored` unless both name the same month (or both are empty);
    /// „01.03.2027“ stored and „März 2027“ answered is no change.
    static func changes(_ answer: String, _ stored: String) -> Bool {
        let a = answer.trimmingCharacters(in: .whitespaces), b = stored.trimmingCharacters(in: .whitespaces)
        if a.isEmpty || b.isEmpty { return a.isEmpty != b.isEmpty }
        return RealProject.month(a).map { $0 != RealProject.month(b) } ?? (a != b)
    }

    /// `projects.basement`.
    var basementValue: String { ["yes", "no", "open"][basement ?? 2] }

    /// Questions 5 to 8 always have an answer (their defaults; 6 and 7 may stay empty).
    func answer(_ question: Int) -> Int? {
        switch question {
        case 1: basement
        case 2: earthworks
        case 3: roof
        case 4: pv
        case Self.levelQuestion: level
        default: 0
        }
    }

    mutating func set(_ question: Int, _ value: Int) {
        switch question {
        case 1: basement = value
        case 2: earthworks = value
        case 3: roof = value
        case 4: pv = value
        case Self.levelQuestion: level = value
        default: break
        }
    }
}

/// One trade of the project as the plan sees it (id, name, window by phase, `trades.optional`).
struct PlanTrade: Equatable, Sendable {
    let id: String
    let name: String
    let window: Trade.Window
    var optional = false
}

/// docs/haus-fragen.md: the plan the answers make of a project's trades (screen 66, „Zeitplan übernehmen“);
/// docs/ux-review-onboarding.md OB-35d (protected trades), OB-38 (months), OB-39 (choices).
struct HausPlan: Equatable, Sendable {
    struct Entry: Equatable, Sendable {
        /// The existing trade, `nil` for a new one (or one restored by name).
        var id: String?
        var name: String
        var window: Trade.Window
        var optional: Bool
        /// OB-35d: the trade has data and stays as it is („bleibt, weil …“); its row offers no choice.
        var protectedReason: String?
        /// docs/ux-review-4.md UX4-A: the trade goes to the Hausanbieter (awarded on „Zeitplan übernehmen“).
        var provider: Provider?

        /// The line under the name: OB-35d's reason, else UX4-A's provider hint.
        var hint: String? { protectedReason ?? provider?.hint }
    }

    /// UX4-A: one of the four hull trades in the one month „Hausmontage“, or another trade of the Ausbaustufe.
    enum Provider: Equatable, Sendable {
        case assembly, covered

        var hint: String {
            switch self {
            case .assembly: String(localized: "Hausmontage · über Hausanbieter")
            case .covered: String(localized: "über Hausanbieter")
            }
        }
    }

    struct Removed: Equatable, Sendable {
        /// `nil`: a trade the project does not have (listed so it can be planned again).
        let id: String?
        let name: String
        let reason: String
    }

    var entries: [Entry]
    var removed: [Removed]
    /// OB-38: the project's Baubeginn as months since year 0; `nil` when it does not read (durations instead of months).
    var startMonth: Int?
    /// FE-2/FE-3: the planned Einzug, months since year 0; `nil` without one.
    var moveInMonth: Int?

    var optionalCount: Int { entries.filter(\.optional).count }

    /// VORLÄUFIG (docs/ux-review-4.md): the last four rows are UX4-B's.
    static let extraNames = [
        "Außenanlagen", "Bodenleger", "Trockenbau", "Küche", "Treppe", "Innenputz", "Außenputz/Fassade", "Innentüren", "Garage/Carport",
    ]
    static let photovoltaics = "Photovoltaik"
    /// The reasons of „Nicht im Zeitplan“.
    static let noEarthworks = String(localized: "keine Erdarbeiten")
    static let flatRoof = String(localized: "Flachdach")
    static let notPlanned = String(localized: "nicht geplant")

    /// The 11 standard trades of a created project (the fixture's id, name, window), in the order of their standard place.
    static let standard: [PlanTrade] = [
        ("earthworks", "Erdarbeiten", 0, 1.5), ("shell", "Rohbau", 1.5, 8), ("carpentry", "Zimmerer", 8, 8.9),
        ("roofing", "Dachdecker", 8.8, 9.5), ("windows", "Fenster & Türen", 9.4, 10), ("electrical", "Elektro", 10.1, 12),
        ("plumbing", "Sanitär & Heizung", 10.6, 12.2), ("screed", "Estrich", 11.6, 13), ("tiles", "Fliesen", 12.6, 14),
        ("painting", "Maler", 13.4, 15), ("landscaping", "Außenanlagen", 15.5, 18),
    ].map { PlanTrade(id: $0.0, name: $0.1, window: Trade.Window(startMonth: $0.2, endMonth: $0.3)) }

    /// Where the trades the questions add go: after this standard trade, one month each, pushing nothing.
    /// VORLÄUFIG (docs/ux-review-4.md UX4-B): Innenputz, Außenputz/Fassade, Innentüren (behind Bodenleger and Küche),
    /// Garage/Carport.
    static let anchors = [
        photovoltaics: "roofing", "Bodenleger": "painting", "Trockenbau": "electrical", "Küche": "painting", "Treppe": "screed",
        "Innenputz": "plumbing", "Außenputz/Fassade": "windows", "Innentüren": "painting", "Garage/Carport": "landscaping",
    ]

    // MARK: - UX4-A, VORLÄUFIG (docs/ux-review-4.md): Fertighaus

    /// The firm, the offers' `meta` and `firm` of „Zeitplan übernehmen“ (the same on Android).
    static let providerName = "Hausanbieter"
    /// `projects.construction` of „Bauvorhaben anlegen“ („Massiv“, „Holz“, „Fertighaus“; stored untranslated).
    static let prefabConstruction = "Fertighaus"
    static let providerMeta = "über Hausanbieter"
    /// The four trades of the one month „Hausmontage“.
    static let hull = ["Rohbau", "Zimmerer", "Dachdecker", "Fenster & Türen"]
    /// The trades over the Hausanbieter per answer (Ausbauhaus, Technikfertig, Belagsfertig, Schlüsselfertig, Weiß ich
    /// noch nicht); trades from question 5 only when they are in the plan.
    static func covered(level: Int?) -> [String] {
        let shell = hull + ["Außenputz/Fassade"]
        let technical = shell + ["Elektro", "Sanitär & Heizung"]
        let surfaces = technical + ["Estrich", "Innenputz", "Trockenbau"]
        let turnkey = surfaces + ["Fliesen", "Maler", "Bodenleger", "Innentüren", "Treppe"]
        return [shell, technical, surfaces, turnkey, shell][safe: level ?? 4] ?? shell
    }
    /// The trade before the house by the basement answer (Ja, Nein, Noch offen / none) and its months.
    static func foundation(_ basement: Int?) -> (name: String, months: Double) {
        switch basement {
        case 0: ("Keller", 2)
        case 1: ("Bodenplatte", 1)
        default: ("Bodenplatte/Keller", 1)
        }
    }
    static let foundationNames = ["Bodenplatte", "Keller", "Bodenplatte/Keller"]

    /// What the answers want for each trade they decide on (key: lower-cased name) and the reason of a removal.
    /// OB-35d: any other trade (the user's own) is never changed by an answer.
    static func wanted(_ answers: HausAnswers) -> [String: (choice: HausChoice, reason: String)] {
        var out: [String: (choice: HausChoice, reason: String)] = [:]
        func set(_ name: String, _ choice: HausChoice?, _ reason: String = notPlanned) {
            if let choice { out[name.lowercased()] = (choice, reason) }
        }
        let yesNoOpen: [HausChoice] = [.fixed, .excluded, .optional]
        if answers.basement == 0 {
            set("Erdarbeiten", .fixed)
        } else {
            set("Erdarbeiten", answers.earthworks.flatMap { yesNoOpen[safe: $0] }, noEarthworks)
        }
        set("Zimmerer", answers.roof.flatMap { yesNoOpen[safe: $0] }, flatRoof)
        set(photovoltaics, answers.pv.flatMap { yesNoOpen[safe: $0] })
        let segments: [HausChoice] = [.fixed, .optional, .excluded]
        for (index, name) in extraNames.enumerated() { set(name, segments[safe: answers.extras[safe: index] ?? 2]) }
        return out
    }

    /// The plan of `trades` (by phase). A removed trade moves every later one earlier by its duration; a new trade
    /// follows its predecessor for one month and pushes nothing (Bodenleger then Küche after Maler). OB-35d: a trade in
    /// `protected` (id → hint) is neither removed, moved nor switched. OB-39: `answers.overrides` beat the answers for
    /// the trades in the plan; `answers.added` come at their standard place (else at the end, one month).
    static func make(
        _ answers: HausAnswers, trades: [PlanTrade], protected: [String: String] = [:], startMonth: Int? = nil,
        moveInMonth: Int? = nil
    ) -> HausPlan {
        let wanted = wanted(answers)
        var entries = trades.map {
            Entry(id: $0.id, name: $0.name, window: $0.window, optional: $0.optional, protectedReason: protected[$0.id])
        }
        var removed: [Removed] = []
        func key(_ name: String) -> String { name.lowercased() }
        func index(name: String) -> Int? { entries.firstIndex { key($0.name) == key(name) } }
        func index(id: String) -> Int? { entries.firstIndex { $0.id == id } }
        func isRemoved(_ name: String) -> Bool { removed.contains { key($0.name) == key(name) } }
        /// The choice for `name`: the user's, else the answers'.
        func choice(_ name: String) -> HausChoice? { answers.overrides[key(name)] ?? wanted[key(name)]?.choice }
        func reason(_ name: String) -> String {
            answers.overrides[key(name)] == nil ? wanted[key(name)]?.reason ?? notPlanned : notPlanned
        }
        /// The last present standard trade before standard position `order` (`nil`: the plan's start).
        func before(_ order: Int) -> Int? {
            standard[..<order].reversed().lazy.compactMap { index(id: $0.id) ?? index(name: $0.name) }.first
        }
        /// The index a standard or question trade follows: `.some(nil)` the start, `nil` not such a trade.
        func standardPlace(_ name: String) -> Int?? {
            if let anchor = anchors.first(where: { key($0.key) == key(name) })?.value,
               let order = standard.firstIndex(where: { $0.id == anchor }) {
                return .some(index(id: anchor) ?? before(order))
            }
            guard let order = standard.firstIndex(where: { key($0.name) == key(name) }) else { return nil }
            return .some(before(order))
        }
        /// A new entry after `after` (`nil`: first), behind the new ones already there; `months` long, pushing nothing.
        func insert(_ name: String, after: Int?, months: Double, optional: Bool) {
            let i = after.map { $0 + 1 } ?? 0
            let start = i > 0 ? entries[i - 1].window.endMonth : 0
            var at = i
            while at < entries.count, entries[at].id == nil { at += 1 }
            entries.insert(
                Entry(id: nil, name: name, window: Trade.Window(startMonth: start, endMonth: start + months), optional: optional),
                at: at)
        }

        // Standard trades the project lacks (an earlier „Zeitplan übernehmen“ removed them) come back when wanted.
        for trade in standard where index(id: trade.id) == nil && index(name: trade.name) == nil {
            guard let chosen = choice(trade.name), let place = standardPlace(trade.name) else { continue }
            if chosen == .excluded {
                removed.append(Removed(id: nil, name: trade.name, reason: reason(trade.name)))
            } else {
                insert(trade.name, after: place, months: trade.window.endMonth - trade.window.startMonth, optional: chosen == .optional)
            }
        }

        // Removals and the optional marks of the trades there are.
        var i = 0
        while i < entries.count {
            let entry = entries[i]
            guard entry.protectedReason == nil, let chosen = choice(entry.name) else {
                i += 1
                continue
            }
            guard chosen == .excluded else {
                entries[i].optional = chosen == .optional
                i += 1
                continue
            }
            entries.remove(at: i)
            // OB-39: „Nicht einplanen“ (a choice) moves nothing, so choosing again gives the same plan back.
            let shift = entry.window.endMonth - entry.window.startMonth
            let byAnswer = answers.overrides[key(entry.name)] == nil
            for j in i..<entries.count where entries[j].protectedReason == nil && entry.id != nil && byAnswer {
                let w = entries[j].window
                entries[j].window = Trade.Window(startMonth: max(0, w.startMonth - shift), endMonth: max(0, w.endMonth - shift))
            }
            removed.append(Removed(id: entry.id, name: entry.name, reason: reason(entry.name)))
        }

        if answers.prefab { prefab(answers, &entries, &removed) }

        // The questions' new trades (Photovoltaik, Trockenbau, Treppe, Bodenleger, Küche, UX4-B): a „Nein“ lists nothing.
        for name in [photovoltaics] + extraNames.dropFirst() where index(name: name) == nil && !isRemoved(name) {
            guard let wish = wanted[key(name)]?.choice, wish != .excluded, let place = standardPlace(name) else { continue }
            let chosen = answers.overrides[key(name)] ?? wish
            if chosen == .excluded {
                removed.append(Removed(id: nil, name: name, reason: notPlanned))
            } else {
                insert(name, after: place, months: 1, optional: chosen == .optional)
            }
        }

        // OB-39 „+ Gewerk“.
        for name in answers.added where index(name: name) == nil && !isRemoved(name) {
            let chosen = answers.overrides[key(name)] ?? .fixed
            if chosen == .excluded {
                removed.append(Removed(id: nil, name: name, reason: notPlanned))
            } else if let place = standardPlace(name) {
                insert(name, after: place, months: 1, optional: chosen == .optional)
            } else {
                let start = entries.last?.window.endMonth ?? 0
                entries.append(
                    Entry(id: nil, name: name, window: Trade.Window(startMonth: start, endMonth: start + 1), optional: chosen == .optional))
            }
        }
        // UX4-A: what goes to the Hausanbieter (OB-35d: a trade with data stays as it is).
        if answers.prefab {
            let coveredKeys = Set(Self.covered(level: answers.level).map(key))
            for i in entries.indices
            where entries[i].protectedReason == nil && entries[i].provider == nil && coveredKeys.contains(key(entries[i].name)) {
                entries[i].provider = .covered
            }
        }
        return HausPlan(entries: entries, removed: removed, startMonth: startMonth, moveInMonth: moveInMonth)
    }

    /// UX4-A: Bodenplatte or Keller before the house, at the Rohbau's start (unless the plan has one); the hull trades
    /// share one month „Hausmontage“ right after it; the trades after the last hull trade move earlier by the months
    /// saved (old end of the hull minus the end of the Hausmontage). Protected trades neither move nor go to the provider.
    private static func prefab(_ answers: HausAnswers, _ entries: inout [Entry], _ removed: inout [Removed]) {
        func key(_ name: String) -> String { name.lowercased() }
        let hullKeys = Set(hull.map(key))
        let hullIndices = entries.indices.filter { entries[$0].protectedReason == nil && hullKeys.contains(key(entries[$0].name)) }
        guard let first = hullIndices.first, let last = hullIndices.last else { return }
        let oldEnd = hullIndices.map { entries[$0].window.endMonth }.max() ?? 0
        var start = entries[first].window.startMonth
        var offset = 0
        let foundationKeys = Set(foundationNames.map(key))
        if !entries.contains(where: { foundationKeys.contains(key($0.name)) }) {
            let (name, months) = foundation(answers.basement)
            switch answers.overrides[key(name)] {
            case .excluded?:
                removed.append(Removed(id: nil, name: name, reason: notPlanned))
            case let choice:
                entries.insert(
                    Entry(id: nil, name: name, window: Trade.Window(startMonth: start, endMonth: start + months), optional: choice == .optional),
                    at: first)
                start += months
                offset = 1
            }
        }
        let assembly = Trade.Window(startMonth: start, endMonth: start + 1)
        for i in hullIndices {
            entries[i + offset].window = assembly
            entries[i + offset].provider = .assembly
        }
        let saved = oldEnd - assembly.endMonth
        for j in (last + offset + 1)..<entries.count where entries[j].protectedReason == nil && entries[j].provider == nil {
            let w = entries[j].window
            entries[j].window = Trade.Window(startMonth: max(0, w.startMonth - saved), endMonth: max(0, w.endMonth - saved))
        }
    }

    // MARK: - OB-36

    /// The index of the trade running now (question 6), if it is still in the plan.
    func running(_ answers: HausAnswers) -> Int? {
        answers.progress.flatMap { name in entries.firstIndex { $0.name.lowercased() == name.lowercased() } }
    }

    /// OB-41a: the trade „Angebote für … einholen“ opens: the running one, else the first fixed trade not done.
    /// `done`: the ids done before; the trades before the running one count as done.
    func firstOpen(_ answers: HausAnswers, done: Set<String>) -> Int? {
        func open(_ i: Int) -> Bool { !(entries[i].id.map(done.contains) ?? false) }
        let running = running(answers)
        if let running, open(running) { return running }
        return entries.indices.first { $0 >= (running ?? 0) && !entries[$0].optional && open($0) }
    }

    // MARK: - OB-38

    /// The first and last month of `window`, counted from the Baubeginn (an end on a month's first day ends before it).
    static func months(_ window: Trade.Window) -> (first: Int, last: Int) {
        let first = Int(window.startMonth.rounded(.down))
        return (first, max(first, Int(window.endMonth.rounded(.up)) - 1))
    }

    /// „Mär – Apr 2027“, „Mär 2027“, „Dez 2026 – Jan 2027“; without a Baubeginn the duration („1 Monat“, „2 Monate“).
    func label(_ entry: Entry) -> String {
        guard let startMonth else {
            let months = max(1, Int((entry.window.endMonth - entry.window.startMonth).rounded(.toNearestOrAwayFromZero)))
            return months == 1 ? String(localized: "1 Monat") : String(localized: "\(months) Monate")
        }
        return Self.range(entry.window, start: startMonth)
    }

    /// The months of `window` from the Baubeginn `start` (months since year 0), as on screen 66 and the Zeitplan list.
    static func range(_ window: Trade.Window, start: Int) -> String {
        let (first, last) = months(window)
        let a = start + first, b = start + last
        func short(_ m: Int) -> String { RealProject.monthNames[m % 12] }
        if a == b { return "\(short(a)) \(a / 12)" }
        if a / 12 == b / 12 { return "\(short(a)) – \(short(b)) \(b / 12)" }
        return "\(short(a)) \(a / 12) – \(short(b)) \(b / 12)"
    }

    /// The month the last trade ends in; `nil` without a Baubeginn or trades.
    var endMonth: Int? {
        guard let startMonth, let last = entries.map({ Self.months($0.window).last }).max() else { return nil }
        return startMonth + last
    }

    /// „Letztes Gewerk endet voraussichtlich Oktober 2027“; `nil` without a Baubeginn or trades.
    var lastEnd: String? { endMonth.map { String(localized: "Letztes Gewerk endet voraussichtlich \(Self.monthLabel($0))") } }

    /// FE-3: „Ihr Zeitplan endet nach dem geplanten Einzug im Mai 2028.“ when the end month is later than the Einzug.
    var late: String? {
        guard let end = endMonth, let moveIn = moveInMonth, end > moveIn else { return nil }
        return String(localized: "Ihr Zeitplan endet nach dem geplanten Einzug im \(Self.monthLabel(moveIn)).")
    }

    /// „März 2027“ for months since year 0.
    static func monthLabel(_ month: Int) -> String { "\(DateEntry.monthNames[month % 12]) \(month / 12)" }
}

/// OB-35d: why a trade with data stays, in this order: erledigt, Firma, Angebote, Zahlungen, Prüfungen, Dokumente.
enum HausProtection: CaseIterable, Sendable {
    case done, firm, offers, payments, inspections, documents

    var hint: String {
        switch self {
        case .done: String(localized: "bleibt, weil es erledigt ist")
        case .firm: String(localized: "bleibt, weil eine Firma beauftragt ist")
        case .offers: String(localized: "bleibt, weil bereits Angebote vorliegen")
        case .payments: String(localized: "bleibt, weil Zahlungen erfasst sind")
        case .inspections: String(localized: "bleibt, weil Prüfungen erfasst sind")
        case .documents: String(localized: "bleibt, weil Dokumente vorliegen")
        }
    }

    /// The first reason that applies.
    static func hint(_ reasons: Set<HausProtection>) -> String? { allCases.first(where: reasons.contains)?.hint }
}

/// docs/ux-review-4.md UX4-A: the firm „Hausanbieter“ as „Hausanbieter bearbeiten“ shows and saves it.
struct HouseProvider: Equatable, Sendable {
    let firmId: String
    var name: String
    var contact: String
    var email: String
    var phone: String
}

/// OB-41a: what „Zeitplan übernehmen“ stored; `firstOpen` is the trade „Angebote für … einholen“ opens (`nil`: all done).
struct HausApplied: Equatable, Sendable {
    struct Open: Equatable, Sendable {
        let id: String
        let name: String
    }

    var firstOpen: Open?
}
