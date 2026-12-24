import SwiftUI

/// docs/haus-fragen.md: the texts of „Fragen zum Bauvorhaben“ (IosHausFragen.dc.html, screen 65) and „Ihr Zeitplan“
/// (IosZeitplanVorschau.dc.html, screen 66).
enum HausCopy {
    static let back = "Zurück"
    /// UX-34: question 1 leaves the flow with „Später“ (no chevron); „Zurück“ from question 2 on.
    static let later = "Später"
    static let skip = "Überspringen"
    static let next = "Weiter"
    static let show = "Zeitplan ansehen"
    /// UX-31: n and N count the questions asked (N = 4 after „Ja, mit Keller“, else 5).
    static func progress(_ position: Int, of count: Int) -> String { "Frage \(position) von \(count)" }
    /// UX-33: the message when the plan cannot be made or stored, and its retry.
    static let planFailed = "Der Zeitplan konnte nicht erstellt werden."
    static let applyFailed = "Der Zeitplan konnte nicht übernommen werden."
    static let retry = "Erneut versuchen"
    static let working = "Wird bearbeitet"
    static let cancel = "Abbrechen"

    struct Question {
        let title: String
        let sub: String
        let options: [(String, String)]
    }

    static let questions = [
        Question(title: "Bekommt Ihr Haus einen Keller?", sub: "Danach richten wir Zeitplan und Abnahmen aus. Sie können alles später ändern.", options: [
            ("Ja, mit Keller", "Erdarbeiten für die Baugrube und Prüfung der Kellerabdichtung"),
            ("Nein, auf Bodenplatte", "Keine Kellerabdichtung zu prüfen"),
            ("Noch offen", "Kellerabdichtung bleibt vorerst in den Abnahmen"),
        ]),
        Question(
            title: "Vergeben Sie die Erdarbeiten an eine eigene Firma?",
            sub: "Zum Beispiel Mutterboden abtragen oder Aushub für Bodenplatte und Leitungen. Macht das Ihre Rohbaufirma oder der "
                + "Hausanbieter mit, wählen Sie „Nein“.",
            options: [
                ("Ja, eigene Firma", "Erdarbeiten bleiben im Zeitplan"),
                ("Nein, macht die Rohbaufirma mit", "Erdarbeiten fallen weg, der Rohbau rückt nach vorn"),
                ("Weiß ich noch nicht", "Erdarbeiten bleiben als optional im Zeitplan"),
            ]),
        Question(title: "Welche Dachform ist geplant?", sub: "Ein Steildach braucht Zimmerer und Dachdecker, ein Flachdach nur den Dachdecker.", options: [
            ("Steildach", "Satteldach, Walmdach, Pultdach: Zimmerer und Dachdecker"),
            ("Flachdach", "Zimmerer fällt weg, der Dachdecker dichtet ab"),
            ("Noch offen", "Zimmerer bleibt als optional im Zeitplan"),
        ]),
        Question(title: "Planen Sie eine Photovoltaik-Anlage?", sub: "Sie kommt nach dem Dachdecker in den Zeitplan.", options: [
            ("Ja", "Photovoltaik kommt fest in den Zeitplan"),
            ("Nein", "Kein Gewerk Photovoltaik"),
            ("Vielleicht später", "Photovoltaik kommt als optional in den Zeitplan"),
        ]),
        Question(
            title: "Was gehört noch dazu?",
            sub: "Optionale Gewerke stehen im Zeitplan, zählen aber erst mit, wenn Sie sie fest einplanen.", options: []),
    ]

    /// Question 5: name and hint per row; the segments.
    static let extras = [
        ("Außenanlagen", "Garten, Einfahrt, Terrasse"), ("Bodenleger", "Parkett, Vinyl, Teppich"), ("Trockenbau", "Dachausbau, Vorwände"),
        ("Küche", "Montage der Küche"), ("Treppe", "Innentreppe"),
    ]
    static let segments = ["Ja", "Vielleicht", "Nein"]

    // Screen 66.
    static let planTitle = "Ihr Zeitplan"
    static func optionalCount(_ count: Int) -> String { count == 0 ? "" : "\(count) optional" }
    static let optional = "Optional"
    static let removed = "Nicht im Zeitplan"
    static let note = "Optionale Gewerke zählen erst mit, wenn Sie sie fest einplanen. Alles lässt sich später im Zeitplan ändern."
    static let apply = "Zeitplan übernehmen"

    /// The prototype's samples (snapshots, gallery): question 1 with „Nein, auf Bodenplatte“, and the plan of screen 66.
    static let sampleAnswers = HausAnswers(basement: 1, earthworks: 1, roof: 0, pv: 2, extras: [0, 1, 2, 2, 2])
    /// The 11 standard trades of the fixture (id, name, window), the input of the sample plan.
    static let standardTrades: [(id: String, name: String, window: Trade.Window)] = [
        ("earthworks", "Erdarbeiten", 0, 1.5), ("shell", "Rohbau", 1.5, 8), ("carpentry", "Zimmerer", 8, 8.9),
        ("roofing", "Dachdecker", 8.8, 9.5), ("windows", "Fenster & Türen", 9.4, 10), ("electrical", "Elektro", 10.1, 12),
        ("plumbing", "Sanitär & Heizung", 10.6, 12.2), ("screed", "Estrich", 11.6, 13), ("tiles", "Fliesen", 12.6, 14),
        ("painting", "Maler", 13.4, 15), ("landscaping", "Außenanlagen", 15.5, 18),
    ].map { ($0.0, $0.1, Trade.Window(startMonth: $0.2, endMonth: $0.3)) }
    static var samplePlan: HausPlan { HausPlan.make(sampleAnswers, trades: standardTrades) }
}

/// Screen 65: one question per page. `answers` drive the marks; the callbacks are `nil` in the prototype sample.
struct HausFragenScreen: View {
    /// 1…5.
    let question: Int
    let answers: HausAnswers
    var onPick: ((Int) -> Void)?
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
                        label: question == 1 ? HausCopy.later : HausCopy.back, chevron: question != 1, action: onBack,
                        trailing: .text(HausCopy.skip, action: onSkip), trailingIdentifier: "haus.skip")
                    progress
                    VStack(alignment: .leading, spacing: 8) {
                        // Chrome breaks the title greedily („… einen / Keller?“); SwiftUI would push „einen“ down.
                        GreedyLabel(text: q.title, size: 26, weight: .bold, color: Tokens.text, lineHeight: .factor(32.0 / 26))
                            .accessibilityAddTraits(.isHeader)
                        Text(q.sub).interText(15, .regular, lineHeight: .factor(1.4), lines: .block).foregroundStyle(Tokens.muted.color)
                    }
                    .padding(.top, 8)
                    if q.options.isEmpty { extras } else { options(q) }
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
                let on = answers.answer(question) == index
                Button { onPick?(index) } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(option.0).interText(17, on ? .semibold : .regular)
                            Text(option.1).interText(14, .regular, lines: .block).foregroundStyle(Tokens.muted.color)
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
                    HStack(spacing: 0) {
                        ForEach(Array(HausCopy.segments.enumerated()), id: \.offset) { index, label in
                            let on = answers.extras[row] == index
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

/// Screen 66: the planned trades by phase, the removed ones with their reason, the note and „Zeitplan übernehmen“.
struct ZeitplanVorschauScreen: View {
    let plan: HausPlan
    var onBack: (() -> Void)?
    var onApply: (() -> Void)?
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
                        AnyView(row(number: "\(index + 1)", name: entry.name, optional: entry.optional))
                    })
                    if !plan.removed.isEmpty {
                        Text(HausCopy.removed).interText(13, .semibold).foregroundStyle(Tokens.muted.color)
                        card(plan.removed.map { gone in
                            AnyView(HStack(spacing: 12) {
                                Color.clear.frame(width: 20, height: 1)
                                Text(gone.name).interText(16, .regular).strikethrough().foregroundStyle(Tokens.muted.color)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Text(gone.reason).interText(13, .regular).foregroundStyle(Tokens.muted.color)
                            }
                            .accessibilityElement(children: .combine))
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

    /// 34 high rows, padding 0 16, a 1 `border` top line on all but the first (CSS: the line adds to the height).
    private func card(_ rows: [AnyView], dividers: Bool = true) -> some View {
        VStack(spacing: 0) {
            ForEach(rows.indices, id: \.self) { index in
                if dividers, index > 0 { Rectangle().fill(Tokens.border.color).frame(height: 1) }
                rows[index].padding(.horizontal, 16).frame(height: 34)
            }
        }
        .background(Tokens.surface.color, in: RoundedRectangle(cornerRadius: 12))
    }

    private func row(number: String, name: String, optional: Bool) -> some View {
        HStack(spacing: 12) {
            Text(number).interText(13, .regular).foregroundStyle(Tokens.muted.color).frame(width: 20, alignment: .trailing)
            Text(name).interText(16, .regular).frame(maxWidth: .infinity, alignment: .leading)
            if optional {
                Text(HausCopy.optional).interText(12, .semibold).foregroundStyle(Tokens.muted.color)
                    .padding(.horizontal, 8)
                    .frame(height: 22)
                    .overlay(Capsule().strokeBorder(Tokens.muted.color, style: StrokeStyle(lineWidth: 1, dash: [3, 2])))
            }
        }
        .accessibilityElement(children: .combine)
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

/// The live flow after „Bauvorhaben anlegen“: the questions, then screen 66; „Überspringen“, „Später“ on question 1 and
/// a stored plan leave through `onDone` (Home). UX-33: making and storing the plan show a spinner and lock the button;
/// a failure asks „Erneut versuchen“.
struct HausFragenFlow: View {
    let actions: any AppActions
    let onDone: () -> Void

    private enum Failure { case plan, apply }

    @State private var answers = HausAnswers()
    @State private var step = 0
    @State private var plan: HausPlan?
    @State private var working = false
    @State private var failure: Failure?

    var body: some View {
        content
            .alert(
                failure == .apply ? HausCopy.applyFailed : HausCopy.planFailed,
                isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })
            ) {
                Button(HausCopy.retry) { if failure == .apply { apply() } else { makePlan() } }
                    .accessibilityIdentifier("haus.retry")
                Button(HausCopy.cancel, role: .cancel) {}
            }
    }

    @ViewBuilder
    private var content: some View {
        let questions = answers.questions
        if let plan {
            ZeitplanVorschauScreen(plan: plan, onBack: { if !working { self.plan = nil } }, onApply: apply, working: working)
        } else {
            let question = questions[min(step, questions.count - 1)]
            HausFragenScreen(
                question: question, answers: answers,
                onPick: { answers.set(question, $0) },
                onExtra: { answers.extras[$0] = $1 },
                onNext: { if step + 1 < answers.questions.count { step += 1 } else { makePlan() } },
                onBack: { if step == 0 { onDone() } else { step -= 1 } },
                onSkip: onDone, working: working)
        }
    }

    private func makePlan() {
        guard !working else { return }
        working = true
        let actions = actions, answers = answers
        Task {
            let made = await actions.hausPlan(answers)
            working = false
            if let made { plan = made } else { failure = .plan }
        }
    }

    private func apply() {
        guard !working else { return }
        working = true
        let actions = actions, answers = answers, done = onDone
        Task {
            let stored = await actions.applyHausPlan(answers)
            working = false
            if stored { done() } else { failure = .apply }
        }
    }
}
