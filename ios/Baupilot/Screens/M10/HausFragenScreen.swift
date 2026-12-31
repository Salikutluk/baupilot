import SwiftUI

/// docs/haus-fragen.md: the texts of „Fragen zum Bauvorhaben“ (IosHausFragen.dc.html, screen 65) and „Ihr Zeitplan“
/// (IosZeitplanVorschau.dc.html, screen 66).
enum HausCopy {
    static let back = String(localized: "Zurück")
    /// UX-34: question 1 leaves the flow with „Später“ (no chevron); „Zurück“ from question 2 on.
    static let later = String(localized: "Später")
    static let skip = String(localized: "Überspringen")
    static let next = String(localized: "Weiter")
    static let show = String(localized: "Zeitplan ansehen")
    /// UX-31: n and N count the questions asked (N = 4 after „Ja, mit Keller“, else 5).
    static func progress(_ position: Int, of count: Int) -> String { String(localized: "Frage \(position) von \(count)") }
    /// UX-33: the message when the plan cannot be made or stored, and its retry.
    static let planFailed = String(localized: "Der Zeitplan konnte nicht erstellt werden.")
    static let applyFailed = String(localized: "Der Zeitplan konnte nicht übernommen werden.")
    static let retry = String(localized: "Erneut versuchen")
    static let working = String(localized: "Wird bearbeitet")
    static let cancel = String(localized: "Abbrechen")

    struct Question {
        let title: String
        let sub: String
        let options: [(String, String)]
        /// FE-1/FE-2: the month field's label („Baubeginn“, „Einzug“).
        var month: String?
    }

    /// FE-1/FE-2: the empty month field.
    static let chooseMonth = String(localized: "Monat wählen")

    /// docs/ux-review-onboarding.md OB-36: question 6.
    static let notBegun = String(localized: "Wir haben noch nicht begonnen")
    static let runningHeader = String(localized: "Aktuell läuft:")

    static let questions = [
        Question(title: String(localized: "Bekommt Ihr Haus einen Keller?"), sub: String(localized: "Danach richten wir Zeitplan und Prüfungen aus. Sie können alles später ändern."), options: [
            (String(localized: "Ja, mit Keller"), String(localized: "Erdarbeiten für die Baugrube und Prüfung der Kellerabdichtung")),
            (String(localized: "Nein, auf Bodenplatte"), String(localized: "Keine Kellerabdichtung zu prüfen")),
            (String(localized: "Noch offen"), String(localized: "Kellerabdichtung bleibt vorerst in den Prüfungen")),
        ]),
        Question(
            title: String(localized: "Vergeben Sie die Erdarbeiten an eine eigene Firma?"),
            sub: String(localized: "Zum Beispiel Mutterboden abtragen oder Aushub für Bodenplatte und Leitungen."),
            options: [
                (String(localized: "Ja, eigene Firma"), String(localized: "Erdarbeiten bleiben im Zeitplan")),
                (String(localized: "Nein, macht die Rohbaufirma mit"), String(localized: "Erdarbeiten fallen weg, der Rohbau rückt nach vorn")),
                (String(localized: "Weiß ich noch nicht"), String(localized: "Erdarbeiten bleiben als optional im Zeitplan")),
            ]),
        Question(title: String(localized: "Welche Dachform ist geplant?"), sub: String(localized: "Ein Steildach braucht Zimmerer und Dachdecker, ein Flachdach nur den Dachdecker."), options: [
            (String(localized: "Steildach"), String(localized: "Satteldach, Walmdach, Pultdach: Zimmerer und Dachdecker")),
            (String(localized: "Flachdach"), String(localized: "Zimmerer fällt weg, der Dachdecker dichtet ab")),
            (String(localized: "Noch offen"), String(localized: "Zimmerer bleibt als optional im Zeitplan")),
        ]),
        Question(title: String(localized: "Planen Sie eine Photovoltaik-Anlage?"), sub: String(localized: "Sie kommt nach dem Dachdecker in den Zeitplan."), options: [
            ("Ja", String(localized: "Photovoltaik kommt fest in den Zeitplan")),
            (String(localized: "Nein"), String(localized: "Kein Gewerk Photovoltaik")),
            (String(localized: "Vielleicht später"), String(localized: "Photovoltaik kommt als optional in den Zeitplan")),
        ]),
        Question(
            title: String(localized: "Was gehört noch dazu?"),
            sub: String(localized: "Optionale Gewerke stehen im Zeitplan, zählen aber erst mit, wenn Sie sie fest einplanen."), options: []),
        // docs/ux-review-2-felder.md FE-1/FE-2.
        Question(
            title: String(localized: "Wann soll es losgehen?"),
            sub: String(localized: "Ab diesem Monat zeigen wir Ihren Zeitplan in Monaten. Sie können den Baubeginn später ändern."), options: [],
            month: String(localized: "Baubeginn")),
        Question(
            title: String(localized: "Wann möchten Sie einziehen?"), sub: String(localized: "Optional. Wir vergleichen den Monat mit dem Ende Ihres Zeitplans."),
            options: [], month: String(localized: "Einzug")),
        Question(title: String(localized: "Wie weit sind Sie?"), sub: "", options: [(notBegun, "")]),
        // VORLÄUFIG (docs/ux-review-4.md UX4-A): question 9, asked first for a Fertighaus.
        Question(
            title: String(localized: "Wie weit baut Ihr Hausanbieter aus?"),
            sub: String(localized: "Was Ihr Hausanbieter liefert, ordnen wir ihm zu. Bodenplatte oder Keller und Außenanlagen vergeben Sie selbst."),
            options: [
                (String(localized: "Ausbauhaus"), String(localized: "Hülle mit Dach und Fenstern")),
                (String(localized: "Technikfertig"), String(localized: "Dazu Heizung, Elektro und Sanitär")),
                (String(localized: "Belagsfertig"), String(localized: "Dazu Estrich und Innenputz, die Böden machen Sie")),
                (String(localized: "Schlüsselfertig"), String(localized: "Alles ab Bodenplatte, ohne Außenanlagen")),
                (String(localized: "Weiß ich noch nicht"), String(localized: "Vorerst nur die Hülle über den Hausanbieter")),
            ]),
    ]

    /// Question 5: name and hint per row; the segments.
    static let extras = [
        (String(localized: "Außenanlagen"), String(localized: "Garten, Einfahrt, Terrasse")), (String(localized: "Bodenleger"), String(localized: "Parkett, Vinyl, Teppich")), (String(localized: "Trockenbau"), String(localized: "Dachausbau, Vorwände")),
        (String(localized: "Küche"), String(localized: "Montage der Küche")), (String(localized: "Treppe"), String(localized: "Innentreppe")),
        // VORLÄUFIG (docs/ux-review-4.md UX4-B).
        (String(localized: "Innenputz"), String(localized: "Wände und Decken innen")), (String(localized: "Außenputz/Fassade"), String(localized: "Putz oder Verkleidung")),
        (String(localized: "Innentüren"), String(localized: "Türen und Zargen")), (String(localized: "Garage/Carport"), String(localized: "Stellplatz am Haus")),
    ]
    static let segments = ["Ja", String(localized: "Vielleicht"), String(localized: "Nein")]

    // Screen 66.
    static let planTitle = String(localized: "Ihr Zeitplan")
    static func optionalCount(_ count: Int) -> String { count == 0 ? "" : String(localized: "\(count) optional") }
    static let optional = String(localized: "Optional")
    static let removed = String(localized: "Nicht im Zeitplan")
    static let note = String(localized: "Optionale Gewerke zählen erst mit, wenn Sie sie fest einplanen. Alles lässt sich später im Zeitplan ändern.")
    static let apply = String(localized: "Zeitplan übernehmen")
    /// OB-38: without a readable Baubeginn the rows show durations.
    static let noStart = String(localized: "Mit einem Baubeginn zeigen wir hier Monate statt Dauern.")
    /// OB-39: the choice per row and the add row (FA-7: „Gewerk hinzufügen“).
    static let addTrade = String(localized: "Gewerk hinzufügen")
    static func choice(_ choice: HausChoice) -> String {
        switch choice {
        case .fixed: String(localized: "Fest einplanen")
        case .optional: String(localized: "Optional")
        case .excluded: String(localized: "Nicht einplanen")
        }
    }

    // OB-41a, screen 67.
    static let doneTitle = String(localized: "Ihr Plan steht")
    static let doneText = String(localized: "Als Nächstes holen Sie Angebote für das erste offene Gewerk ein.")
    static let allDone = String(localized: "Alle Gewerke sind erledigt.")
    static func offers(_ trade: String) -> String { String(localized: "Angebote für \(trade) einholen") }
    static let overview = String(localized: "Zur Übersicht")
    /// The prototype's first open trade.
    static let sampleNext = String(localized: "Rohbau")

    // OB-35a/c: the way back to the questions.
    static let cardTitle = String(localized: "Zeitplan an Ihr Haus anpassen")
    static let cardText = String(localized: "Ein paar Fragen zu Keller, Dach und Ausbau. Danach passt der Plan zu Ihrem Haus.")
    static let cardAction = String(localized: "Fragen beantworten")
    static let cardDismiss = String(localized: "Nicht mehr anzeigen")
    static let profileRow = String(localized: "Fragen zum Bauvorhaben")

    /// The prototype's samples (snapshots, gallery): question 1 with „Nein, auf Bodenplatte“, and the plan of screen 66.
    static let sampleAnswers = HausAnswers(basement: 1, earthworks: 1, roof: 0, pv: 2, extras: [0, 1, 2, 2, 2])
    /// The 11 standard trades of the fixture (id, name, window), the input of the sample plan.
    static let standardTrades = HausPlan.standard
    /// OB-38: the prototype's Baubeginn (März 2027).
    static let sampleStart = RealProject.month(String(localized: "März 2027"))
    static var samplePlan: HausPlan { HausPlan.make(sampleAnswers, trades: standardTrades, startMonth: sampleStart) }
    /// docs/ux-review-4.md UX4-A (VORLÄUFIG): the prototype's Fertighaus, „Technikfertig“, the same answers otherwise.
    static var samplePrefabPlan: HausPlan {
        var answers = sampleAnswers
        answers.prefab = true
        answers.level = 1
        return HausPlan.make(answers, trades: standardTrades, startMonth: sampleStart)
    }
}

/// Screen 65: one question per page. `answers` drive the marks; the callbacks are `nil` in the prototype sample.
struct HausFragenScreen: View {
    /// 1…8.
    let question: Int
    let answers: HausAnswers
    /// OB-36: the trades of the plan for question 6 (fixed and optional, in plan order).
    var running: [String] = []
    var onPick: ((Int) -> Void)?
    /// OB-36: a trade of question 8 (`nil`: „Wir haben noch nicht begonnen“).
    var onRunning: ((String?) -> Void)?
    /// FE-1/FE-2: the month of question 6 or 7 as shown (the answer, else the stored value; "" none), and its change.
    var month: String?
    var onMonth: ((String) -> Void)?
    var onExtra: ((Int, Int) -> Void)?
    var onNext: (() -> Void)?
    var onBack: (() -> Void)?
    var onSkip: (() -> Void)?
    /// UX-33: „Zeitplan ansehen“ is working (spinner, no taps).
    var working = false

    private var asked: [Int] { answers.questions }
    private var position: Int { answers.position(of: question) }

    var body: some View {
        let q = HausCopy.questions[question - 1]
        let answered = answers.answer(question) != nil
        ZStack(alignment: .bottom) {
            Tokens.bg.color
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 16) {
                    BackBar(
                        label: position == 1 ? HausCopy.later : HausCopy.back, chevron: position != 1, action: onBack,
                        trailing: .text(HausCopy.skip, action: onSkip), trailingIdentifier: "haus.skip")
                    progress
                    VStack(alignment: .leading, spacing: 8) {
                        // Chrome breaks the title greedily („… einen / Keller?“); SwiftUI would push „einen“ down.
                        GreedyLabel(text: q.title, size: 26, weight: .bold, color: Tokens.text, lineHeight: .factor(32.0 / 26))
                            .accessibilityAddTraits(.isHeader)
                        if !q.sub.isEmpty {
                            Text(q.sub).interText(15, .regular, lineHeight: .factor(1.4), lines: .block).foregroundStyle(Tokens.muted.color)
                        }
                    }
                    .padding(.top, 8)
                    if let label = q.month { monthField(label) } else if q.options.isEmpty { extras } else { options(q) }
                    if question == HausAnswers.progressQuestion, !running.isEmpty { runningList }
                }
                .padding(EdgeInsets(top: 50, leading: 20, bottom: 120, trailing: 20))
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
            HausBar(label: position < asked.count ? HausCopy.next : HausCopy.show, enabled: answered, working: working, action: onNext)
        }
        .foregroundStyle(Tokens.text.color)
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(M10Screen.hausFragen.identifier)
    }

    /// „Frage n von N“ 13 600 `muted` and the 4 high `seg` track with the `accent` share.
    private var progress: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(HausCopy.progress(position, of: asked.count)).interText(13, .semibold).foregroundStyle(Tokens.muted.color)
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2).fill(Tokens.seg.color)
                    RoundedRectangle(cornerRadius: 2).fill(Tokens.accent.color)
                        .frame(width: geometry.size.width * CGFloat(position) / CGFloat(asked.count))
                }
            }
            .frame(height: 4)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(HausCopy.progress(position, of: asked.count))
        .accessibilityValue("\(position) von \(asked.count)")
    }

    /// UX-32: one card per answer, 8 apart: min 68 high, radius 12, `surface`; the chosen one `aSoft` with a 2 `accent`
    /// border, 600 and a 20 `accent` check. The border is always there (transparent), so padding 12 16 sits inside it.
    private func options(_ q: HausCopy.Question) -> some View {
        VStack(spacing: 8) {
            ForEach(Array(q.options.enumerated()), id: \.offset) { index, option in
                let on = question == HausAnswers.progressQuestion ? answers.progress == nil : answers.answer(question) == index
                Button { if question == HausAnswers.progressQuestion { onRunning?(nil) } else { onPick?(index) } } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(option.0).interText(17, on ? .semibold : .regular)
                            if !option.1.isEmpty {
                                Text(option.1).interText(14, .regular, lines: .block).foregroundStyle(Tokens.muted.color)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Icon(.checkW26, size: 20, color: on ? Tokens.accent.color : .clear)
                    }
                    .padding(EdgeInsets(top: 14, leading: 18, bottom: 14, trailing: 18))
                    .frame(maxWidth: .infinity, minHeight: 68)
                    .background((on ? Tokens.aSoft : Tokens.surface).color, in: RoundedRectangle(cornerRadius: 12))
                    .overlay {
                        if on { RoundedRectangle(cornerRadius: 12).strokeBorder(Tokens.accent.color, lineWidth: 2) }
                    }
                    .contentShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? [.isSelected] : [])
                .accessibilityIdentifier("haus.option.\(index)")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(q.title)
    }

    /// FE-1/FE-2 (IosHausFragen:32-37): the label 13/600 `muted`, 6 above the 48 high field (radius 12, 1 `fieldBorder`,
    /// `surface`, padding 0 14, 16 `text`; empty „Monat wählen“ `muted`). A tap opens the month picker with „Entfernen“.
    private func monthField(_ label: String) -> some View {
        let value = month ?? (question == 6 ? answers.start : answers.moveIn) ?? ""
        return VStack(alignment: .leading, spacing: 6) {
            Text(label).interText(13, .semibold).foregroundStyle(Tokens.muted.color)
            DateEntryButton(
                title: label, entry: .month(removable: true),
                text: Binding(get: { value }, set: { onMonth?($0) }), identifier: "haus.month"
            ) {
                Text(value.isEmpty ? HausCopy.chooseMonth : value).interText(16, .regular)
                    .foregroundStyle((value.isEmpty ? Tokens.muted : Tokens.text).color)
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                    .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 12))
                    .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Tokens.fieldBorder.color, lineWidth: 1) }
            }
            .accessibilityValue(value.isEmpty ? HausCopy.chooseMonth : value)
        }
    }

    /// OB-36: „Aktuell läuft:“ 13 600 `muted`, then one 48 high row per trade in a `surface` card; the chosen one `aSoft`,
    /// 600 and a 20 `accent` check.
    private var runningList: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(HausCopy.runningHeader).interText(13, .semibold).foregroundStyle(Tokens.muted.color)
            VStack(spacing: 0) {
                ForEach(Array(running.enumerated()), id: \.offset) { index, name in
                    let on = answers.progress?.lowercased() == name.lowercased()
                    if index > 0 { Rectangle().fill(Tokens.border.color).frame(height: 1) }
                    Button { onRunning?(name) } label: {
                        HStack(spacing: 12) {
                            Text(name).interText(17, on ? .semibold : .regular).frame(maxWidth: .infinity, alignment: .leading)
                            Icon(.checkW26, size: 20, color: on ? Tokens.accent.color : .clear)
                        }
                        .padding(.horizontal, 16)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(on ? Tokens.aSoft.color : .clear)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? [.isSelected] : [])
                    .accessibilityIdentifier("haus.running.\(index)")
                }
            }
            .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 12))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .accessibilityElement(children: .contain)
            .accessibilityLabel(HausCopy.runningHeader)
        }
    }

    /// Question 5: per row name 17 and hint 13 `muted`, then Ja / Vielleicht / Nein.
    private var extras: some View {
        VStack(spacing: 0) {
            ForEach(Array(HausCopy.extras.enumerated()), id: \.offset) { row, extra in
                if row > 0 { Rectangle().fill(Tokens.border.color).frame(height: 1) }
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(extra.0).interText(17, .regular)
                        Text(extra.1).interText(13, .regular).foregroundStyle(Tokens.muted.color)
                    }
                    // Chrome's line box of the 17er name, so the nine rows add up as in the design.
                    .frame(height: ZeitplanVorschauScreen.lineBox(17), alignment: .top)
                    HStack(spacing: 0) {
                        ForEach(Array(HausCopy.segments.enumerated()), id: \.offset) { index, label in
                            let on = answers.extras[safe: row] == index
                            Button { onExtra?(row, index) } label: {
                                Text(label).interText(14, on ? .semibold : .medium)
                                    .frame(maxWidth: .infinity, minHeight: 32)
                                    .background {
                                        if on {
                                            RoundedRectangle(cornerRadius: 7).fill(Tokens.surface.color)
                                                .shadow(color: .black.opacity(0.12), radius: 1.5, y: 1)
                                        }
                                    }
                                    .contentShape(Rectangle().inset(by: -6))
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(on ? [.isSelected] : [])
                            .accessibilityIdentifier("haus.extra.\(row).\(index)")
                        }
                    }
                    .padding(2)
                    .background(Tokens.seg.color, in: RoundedRectangle(cornerRadius: 9))
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel(extra.0)
                }
                .padding(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 12))
    }
}

/// Screen 66: the planned trades by phase with their months (OB-38), the removed ones with their reason, the note and
/// „Zeitplan übernehmen“. OB-39: with `onChoose` a row asks its choice and „+ Gewerk“ adds one (`onAdd`).
struct ZeitplanVorschauScreen: View {
    /// The height of a `line-height: normal` Inter line as Chrome lays it out on the 3× design renders: ascender
    /// (0.96875) and descender (0.2421875) each rounded to device pixels (16 → 19.67, 13 → 15.67, 17 → 20.33).
    static func lineBox(_ size: CGFloat) -> CGFloat { ((0.96875 * size * 3).rounded() + (0.2421875 * size * 3).rounded()) / 3 }
    let plan: HausPlan
    var onBack: (() -> Void)?
    var onApply: (() -> Void)?
    /// OB-39: a row's name (planned or removed; not a protected one) and „+ Gewerk“.
    var onChoose: ((String) -> Void)?
    var onAdd: (() -> Void)?
    /// UX-33: „Zeitplan übernehmen“ is working (spinner, no taps).
    var working = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Tokens.bg.color
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 12) {
                    ZStack {
                        BackBar(label: HausCopy.back, action: onBack, trailing: .none)
                        Text(HausCopy.planTitle).interText(17, .semibold).accessibilityAddTraits(.isHeader)
                        Text(HausCopy.optionalCount(plan.optionalCount)).interText(13, .regular).foregroundStyle(Tokens.muted.color)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                    .frame(height: 44)
                    card(plan.entries.enumerated().map { index, entry in
                        AnyView(tappable(entry.name, enabled: entry.protectedReason == nil, identifier: "haus.plan.\(index)") {
                            row(number: "\(index + 1)", entry: entry)
                        })
                    } + [AnyView(addRow)])
                    Text(plan.lastEnd ?? HausCopy.noStart).interText(13, .regular, lines: .greedy).foregroundStyle(Tokens.muted.color)
                    if let late = plan.late { lateBanner(late) }
                    if !plan.removed.isEmpty {
                        Text(HausCopy.removed).interText(13, .semibold).foregroundStyle(Tokens.muted.color)
                        card(plan.removed.enumerated().map { index, gone in
                            AnyView(tappable(gone.name, enabled: true, identifier: "haus.removed.\(index)") {
                                HStack(spacing: 12) {
                                    Color.clear.frame(width: 20, height: 1)
                                    Text(gone.name).interText(16, .regular).strikethrough().foregroundStyle(Tokens.muted.color)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    Text(gone.reason).interText(13, .regular).foregroundStyle(Tokens.muted.color)
                                }
                            })
                        }, dividers: false)
                    }
                    M10Note(text: HausCopy.note)
                }
                .padding(EdgeInsets(top: 50, leading: 20, bottom: 120, trailing: 20))
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
            HausBar(label: HausCopy.apply, enabled: true, working: working, action: onApply, identifier: "haus.apply")
        }
        .foregroundStyle(Tokens.text.color)
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(M10Screen.zeitplanVorschau.identifier)
    }

    /// FE-3 (IosZeitplanVorschau:41-46): padding 12 14, radius 12, `wSoft`, the 20 pt triangle and 14 / 1.4 `wFg`, 10 apart.
    private func lateBanner(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Icon(.alertTriangleW22, size: 20, color: Tokens.wFg.color)
            Text(text).interText(14, .regular, lineHeight: .factor(1.4), lines: .block).foregroundStyle(Tokens.wFg.color)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(EdgeInsets(top: 12, leading: 14, bottom: 12, trailing: 14))
        .background(Tokens.wSoft.color, in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
        .accessibilityIdentifier("haus.plan.late")
    }

    /// At least 34 high rows, padding 0 16, a 1 `border` top line on all but the first (CSS: the line adds to the height).
    private func card(_ rows: [AnyView], dividers: Bool = true) -> some View {
        VStack(spacing: 0) {
            ForEach(rows.indices, id: \.self) { index in
                if dividers, index > 0 { Rectangle().fill(Tokens.border.color).frame(height: 1) }
                rows[index].padding(.horizontal, 16).frame(minHeight: 34)
            }
        }
        .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 12))
    }

    /// OB-39: the row asks its choice; without `onChoose` (prototype) or for a protected trade it has no action.
    private func tappable<Content: View>(
        _ name: String, enabled: Bool, identifier: String, @ViewBuilder content: () -> Content
    ) -> some View {
        Button { if enabled { onChoose?(name) } } label: {
            content().frame(maxWidth: .infinity, minHeight: 34).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(identifier)
    }

    /// Number 13 `muted`, name 16 (OB-35d: its hint 13 `muted` below), the dashed „Optional“ chip, the months 13 `muted`.
    private func row(number: String, entry: HausPlan.Entry) -> some View {
        HStack(spacing: 12) {
            Text(number).interText(13, .regular).foregroundStyle(Tokens.muted.color).frame(width: 20, alignment: .trailing)
            VStack(alignment: .leading, spacing: 0) {
                if entry.protectedReason == nil, let hint = entry.provider?.hint {
                    // docs/ux-review-4.md UX4-A: Chrome's line boxes, so the rows sit as in the design.
                    Text(entry.name).interText(16, .regular).frame(height: Self.lineBox(16), alignment: .top)
                    Text(hint).interText(13, .regular).foregroundStyle(Tokens.muted.color)
                        .frame(height: Self.lineBox(13), alignment: .top).padding(.bottom, 6)
                } else {
                    Text(entry.name).interText(16, .regular)
                    if let hint = entry.protectedReason {
                        Text(hint).interText(13, .regular, lines: .greedy).foregroundStyle(Tokens.muted.color).padding(.bottom, 6)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if entry.optional { StatusChip(HausCopy.optional, kind: .optional) }
            // Chrome draws the 13er months 1 pt below the row's centre (the 16er name sits where SwiftUI puts it).
            Text(plan.label(entry)).interText(13, .regular).foregroundStyle(Tokens.muted.color).fixedSize().offset(y: 1)
        }
    }

    /// OB-39, FA-7 (IosZeitplanVorschau:33): „Gewerk hinzufügen“ with the 20 pt plus in the number column.
    private var addRow: some View {
        AddRow(HausCopy.addTrade, action: onAdd)
            .frame(maxWidth: .infinity, minHeight: 34)
            .accessibilityLabel(TradeNewCopy.addLabel)
        .accessibilityIdentifier("haus.plan.add")
    }
}

/// The bottom bar of screens 65/66: padding 12 20 34 on `bar`, 1 `border` above; a 50 high `accent` button, radius 12.
private struct HausBar: View {
    let label: String
    let enabled: Bool
    var working = false
    var action: (() -> Void)?
    var identifier = "haus.next"

    var body: some View {
        Button { if enabled, !working { action?() } } label: {
            Text(label).interText(17, .semibold).foregroundStyle(Tokens.onAccent.color)
                // UX-33: while working the label gives way to a spinner of the same size.
                .opacity(working ? 0 : 1)
                .overlay { if working { ProgressView().tint(Tokens.onAccent.color) } }
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(Tokens.accent.color, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        // A question without an answer: „Weiter“ waits (HF-I3).
        .opacity(enabled || action == nil ? 1 : 0.4)
        .disabled((!enabled || working) && action != nil)
        .accessibilityLabel(label)
        .accessibilityValue(working ? HausCopy.working : "")
        .accessibilityIdentifier(identifier)
        .padding(EdgeInsets(top: 12, leading: 20, bottom: 34, trailing: 20))
        .background(Tokens.bar.color)
        .overlay(alignment: .top) { Rectangle().fill(Tokens.border.color).frame(height: 1) }
    }
}

/// The live flow after „Bauvorhaben anlegen“, from the Zeitplan card and from Profil: the questions, then screen 66,
/// then screen 67 („Ihr Plan steht“). „Überspringen“ and „Später“ on question 1 leave through `onLeave`; „Zur Übersicht“
/// through `onDone`, „Angebote für … einholen“ through `onOpenTrade`. UX-33: making and storing the plan show a spinner
/// and lock the button; a failure asks „Erneut versuchen“. OB-35e: the answers are kept as a draft on every change.
struct HausFragenFlow: View {
    let actions: any AppActions
    let onLeave: () -> Void
    let onDone: () -> Void
    var onOpenTrade: (String) -> Void = { _ in }

    private enum Failure { case plan, apply }

    @State private var answers = HausAnswers()
    @State private var step = 0
    /// The plan of questions 6–8 and screen 66.
    @State private var plan: HausPlan?
    @State private var preview = false
    @State private var applied: HausApplied?
    @State private var working = false
    @State private var failure: Failure?
    @State private var restored = false
    /// UX4-A: the first question waits for the Bauweise (question 9 first for a Fertighaus).
    @State private var ready = false
    /// OB-39: the row whose choice is asked, and the suggestions of „+ Gewerk“ while they show.
    @State private var choosing: String?
    @State private var suggestions: [String]?

    var body: some View {
        content
            .task {
                guard !restored else { return }
                restored = true
                let draft = await actions.hausDraft()
                if let draft {
                    answers = draft.answers
                    step = min(draft.step, draft.answers.questions.count - 1)
                }
                // UX4-A: the project's Bauweise decides question 9 (also for a draft from before).
                let prefab = await actions.hausPrefab()
                if answers.prefab != prefab {
                    let question = answers.questions[min(step, answers.questions.count - 1)]
                    answers.prefab = prefab
                    // A draft stays on its question; a new start begins with the first one (question 9).
                    step = draft == nil ? 0 : answers.questions.firstIndex(of: question) ?? 0
                }
                if let draft, draft.preview || (6...8).contains(answers.questions[step]) { makePlan(thenPreview: draft.preview) }
                ready = true
            }
            .onChange(of: answers) { save() }
            .onChange(of: step) { save() }
            .onChange(of: preview) { save() }
            .alert(
                failure == .apply ? HausCopy.applyFailed : HausCopy.planFailed,
                isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })
            ) {
                Button(HausCopy.retry) { if failure == .apply { apply() } else { makePlan(thenPreview: preview || isLast) } }
                    .accessibilityIdentifier("haus.retry")
                Button(HausCopy.cancel, role: .cancel) {}
            }
            .confirmationDialog(
                choosing ?? "", isPresented: Binding(get: { choosing != nil }, set: { if !$0 { choosing = nil } }),
                titleVisibility: .visible, presenting: choosing
            ) { name in
                // The dialog clears `choosing` before a button's action runs, so the name comes with the dialog.
                ForEach(HausChoice.allCases, id: \.self) { choice in
                    Button(HausCopy.choice(choice)) { choose(choice, for: name) }
                        .accessibilityIdentifier("haus.choice.\(choice.rawValue)")
                }
                Button(HausCopy.cancel, role: .cancel) {}
            }
            .confirmationDialog(
                TradeNewCopy.addLabel, isPresented: Binding(get: { suggestions != nil }, set: { if !$0 { suggestions = nil } }),
                titleVisibility: .visible
            ) {
                ForEach(suggestions ?? [], id: \.self) { name in
                    Button(name) { add(name) }
                }
                Button(HausCopy.cancel, role: .cancel) {}
            }
    }

    private var isLast: Bool { step >= answers.questions.count - 1 }

    @ViewBuilder
    private var content: some View {
        let questions = answers.questions
        if !ready {
            Tokens.bg.color.ignoresSafeArea()
        } else if let applied {
            PlanStehtScreen(
                next: applied.firstOpen?.name,
                onOffers: applied.firstOpen.map { open in { onOpenTrade(open.id) } }, onOverview: onDone)
        } else if preview, let plan {
            ZeitplanVorschauScreen(
                plan: plan, onBack: { if !working { preview = false } }, onApply: apply,
                onChoose: { choosing = $0 }, onAdd: { Task { await loadSuggestions() } }, working: working)
        } else {
            let question = questions[min(step, questions.count - 1)]
            HausFragenScreen(
                question: question, answers: answers,
                running: plan?.entries.map(\.name) ?? [],
                onPick: { answers.set(question, $0) },
                onRunning: { answers.progress = $0 },
                // FE-1/FE-2: preset from the project (the plan reads the stored Baubeginn and Einzug).
                month: question == 6 ? answers.start ?? plan?.startMonth.map(HausPlan.monthLabel) ?? ""
                    : answers.moveIn ?? plan?.moveInMonth.map(HausPlan.monthLabel) ?? "",
                onMonth: { if question == 6 { answers.start = $0 } else { answers.moveIn = $0 } },
                onExtra: { answers.extras[$0] = $1 },
                onNext: {
                    // The plan comes before question 6 (the stored months) and again before question 8 (its trades).
                    if let next = questions[safe: step + 1], next == 6 || next == HausAnswers.progressQuestion {
                        makePlan(thenStep: step + 1)
                    }
                    else if step + 1 < questions.count { step += 1 }
                    else { makePlan(thenPreview: true) }
                },
                onBack: { if step == 0 { onLeave() } else { step -= 1 } },
                onSkip: onLeave, working: working)
        }
    }

    private func save() {
        guard applied == nil else { return }
        let draft = HausDraft(answers: answers, step: step, preview: preview)
        let actions = actions
        Task { await actions.saveHausDraft(draft) }
    }

    /// The plan of the answers; then question 6 or 8 (`thenStep`) or screen 66.
    private func makePlan(thenStep: Int? = nil, thenPreview: Bool = false) {
        guard !working else { return }
        working = true
        let actions = actions, answers = answers
        Task {
            let made = await actions.hausPlan(answers)
            working = false
            guard let made else {
                failure = .plan
                return
            }
            plan = made
            // OB-36: a running trade that left the plan falls back to „Wir haben noch nicht begonnen“.
            if self.answers.progress != nil, made.running(self.answers) == nil { self.answers.progress = nil }
            if let thenStep { step = thenStep }
            if thenPreview { preview = true }
        }
    }

    /// OB-39: the choice wins over the answers; the plan is made again.
    private func choose(_ choice: HausChoice, for name: String) {
        choosing = nil
        answers.overrides[name.lowercased()] = choice
        makePlan(thenPreview: true)
    }

    private func loadSuggestions() async {
        let shown = Set(((plan?.entries.map(\.name) ?? []) + (plan?.removed.map(\.name) ?? [])).map { $0.lowercased() })
        let all = await actions.loadTradeSuggestions()
        var seen: Set<String> = []
        suggestions = all.filter { !shown.contains($0.lowercased()) && seen.insert($0.lowercased()).inserted }
    }

    private func add(_ name: String) {
        suggestions = nil
        if !answers.added.contains(where: { $0.lowercased() == name.lowercased() }) { answers.added.append(name) }
        answers.overrides[name.lowercased()] = nil
        makePlan(thenPreview: true)
    }

    private func apply() {
        guard !working else { return }
        working = true
        let actions = actions, answers = answers
        Task {
            let stored = await actions.applyHausPlan(answers)
            working = false
            if let stored { applied = stored } else { failure = .apply }
        }
    }
}
