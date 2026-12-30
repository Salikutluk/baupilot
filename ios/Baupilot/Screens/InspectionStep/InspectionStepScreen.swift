import SwiftUI

enum StepAction {
    case open(AppRoute)
    case record(status: StepStatus?, values: [String: WireJSON])
    case photo(part: String?)
}

/// Prüfschritt F8 (IosAbnPruefung.dc.html:18-70).
struct InspectionStepScreen: View {
    let model: StepModel
    let backLabel: String
    let onBack: () -> Void
    let onAction: (StepAction) -> Void
    @Environment(\.appActions) private var actions
    /// docs/ux-review-3.md UX3-11: a taken photo opens screen 76.
    @Environment(\.showPhotos) private var showPhotos
    /// docs/ux-review-2-messschritte.md MS-3/MS-5: the two field texts, their errors and the focused one.
    @State private var measured: String
    @State private var target: String
    @State private var errors: [String: String] = [:]
    @FocusState private var focused: String?
    /// MS-4: the day whose reading the W15 dialog asks for, and its text.
    @State private var day: Int?
    @State private var reading = ""

    static let measuredId = "step.measure.value"
    static let targetId = "step.measure.target"

    /// `showsErrors`: the gallery state „Formatfehler“ checks the fields at once.
    init(
        model: StepModel, backLabel: String, onBack: @escaping () -> Void, showsErrors: Bool = false,
        onAction: @escaping (StepAction) -> Void
    ) {
        self.model = model
        self.backLabel = backLabel
        self.onBack = onBack
        self.onAction = onAction
        let stored = model.measure?.stored ?? .none
        let measured = stored.measured.map(MeasureInput.display) ?? ""
        let target = stored.target.map(MeasureInput.display) ?? ""
        _measured = State(initialValue: measured)
        _target = State(initialValue: target)
        if showsErrors, let spec = model.measure?.spec {
            var errors: [String: String] = [:]
            for (id, text) in [(Self.measuredId, measured), (Self.targetId, target)] {
                if case let .error(message) = MeasureInput.parse(text, decimals: spec.decimals) { errors[id] = message }
            }
            _errors = State(initialValue: errors)
        }
    }

    private var identifier: String {
        guard case let .inspectionStep(tradeId, elementId, step) = model.route else { return "screen.inspection.step" }
        return "screen.inspection.\(tradeId).\(elementId).step.\(step)"
    }

    var body: some View {
        ScreenScaffold(kind: .detailNoBar) {
            BackBar(label: backLabel, action: onBack, trailing: .counter(model.counter))
            DetailTitle(model.title, subtitle: model.subtitle, style: .size28)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(model.done.enumerated()), id: \.offset) { index, step in
                    // IosMessschritt: done labels and the step title wrap; other step screens keep one line.
                    StepRow(
                        number: index + 1, title: step.label, state: .done, meta: .text(step.meta),
                        titleLines: messLayout ? .greedy : .single)
                }
                currentCard
                ForEach(model.next, id: \.n) { step in
                    nextRow(step)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
    }

    /// IosAbnPruefung:61-65: an open step whose label wraps (`StepRow` keeps one line, and is outside this task).
    private func nextRow(_ step: StepModel.Next) -> some View {
        HStack(spacing: 12) {
            StepRow.OpenRing(number: step.n, track: Tokens.track.abnPruefung)
            Text(step.label)
                .interText(15, .regular, lines: .block)
                .foregroundStyle(Tokens.text.color)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 44)
        .accessibilityElement(children: .combine)
    }

    /// IosMessschritt (and docs/ux-review-3.md UX3-5, the step with a document): wrapping titles, the 3-column tile grid.
    private var messLayout: Bool { model.measure != nil || model.document != nil }

    /// IosAbnPruefung:43-69: the tile grid (3 columns, gap 8) and the two buttons (2 columns, gap 10).
    private var currentCard: some View {
        CurrentStepCard(
            number: model.current.n, title: model.current.title, titleLines: messLayout ? .greedy : .single
        ) {
            // IosAbnPruefung:47: `line-height: 1.45` is 21.75 pt a line, but Chrome puts the baselines of the three lines
            // 22 pt apart inside a 65 pt block (same case as `EsEbenheitScreen.swift:84-90`): a 22 pt line box with
            // 1 pt trimmed off the bottom reproduces both.
            GreedyLabel(
                text: model.current.text, size: 15, weight: .regular, color: Tokens.muted,
                lineHeight: .factor(22.0 / 15.0)
            )
            .padding(.bottom, -1)
            if let measure = model.measure {
                switch measure.spec.kind {
                case .value: valueFields(measure)
                case .days: dayRows(measure)
                }
            }
            if let document = model.document { documentBlock(document) }
            HStack(spacing: 8) {
                if let photos = model.photos {
                    ForEach(0..<min(photos, 2), id: \.self) { index in
                        let file = model.photoFiles.indices.contains(index) ? model.photoFiles[index] : nil
                        PhotoTile(
                            kind: file.map { .file($0) } ?? .icon(.image), height: .h84, chip: Tokens.chip.abnMangel,
                            accessibilityLabel: String(localized: "Foto \(index + 1) von \(photos)"),
                            identifier: "step.photo.\(index)", action: showPhotos.map { show in { show(photoRequest(index, of: photos)) } })
                    }
                } else {
                    PhotoTile(
                        kind: .guide(
                            title: model.guideLabel,
                            illustration: AnyView(
                                WindowLevelSketchView(
                                    stroke: Tokens.muted, level: Tokens.accent, bubble: Tokens.chip.core))),
                        height: .h84)
                    PhotoTile(
                        kind: .scene(AnyView(PhotoPlaceholder()), caption: model.current.photoCaption, checked: true),
                        height: .h84)
                }
                PhotoTile(
                    kind: .add(label: model.current.addPhotoLabel), height: .h84,
                    identifier: "step.photo.add", action: { onAction(.photo(part: nil)) })
                // IosMessschritt: the tiles keep the 3-column grid.
                if messLayout, let photos = model.photos {
                    ForEach(0..<max(0, 2 - min(photos, 2)), id: \.self) { _ in Color.clear.frame(maxWidth: .infinity, maxHeight: 0) }
                }
            }
            HStack(alignment: .top, spacing: 10) {
                DefectButton(
                    model.defectLabel, size: .medium, showsIcon: true,
                    action: {
                        guard let values = checkedValues() else { return }
                        onAction(.record(status: .defect, values: values))
                        onAction(.open(model.defectTarget))
                    }
                )
                .accessibilityIdentifier("step.defect")
                OkButton(
                    model.okLabel, size: .medium, showsIcon: true,
                    action: {
                        guard let values = checkedValues() else { return }
                        onAction(.record(status: .ok, values: values))
                    }
                )
                .accessibilityIdentifier("ph.AbnPruefung.ok")
            }
        }
    }

    /// UX3-11: every photo of the step, the tapped one first shown; the trade by the route.
    private func photoRequest(_ index: Int, of photos: Int) -> PhotoRequest {
        let tradeId: String? = if case let .inspectionStep(tradeId, _, _) = model.route { tradeId } else { nil }
        return PhotoRequest(
            files: (0..<photos).map { model.photoFiles.indices.contains($0) ? model.photoFiles[$0] : nil }, index: index,
            title: model.current.title, kind: .step, tradeId: tradeId)
    }

    // MARK: - docs/ux-review-2-messschritte.md (screen 75)

    /// MS-3 (IosMessschritt:43-56): two columns 10 apart; without a „Soll“ field one field on the left half.
    private func valueFields(_ measure: StepMeasure) -> some View {
        HStack(alignment: .top, spacing: 10) {
            field(measure, label: measure.spec.label, text: $measured, id: Self.measuredId)
            if let label = measure.spec.target {
                field(measure, label: label, text: $target, id: Self.targetId)
            } else {
                Color.clear.frame(maxWidth: .infinity, maxHeight: 0)
            }
        }
        .onChange(of: focused) { old, _ in if let old { check(old) } }
    }

    private func field(_ measure: StepMeasure, label: String, text: Binding<String>, id: String) -> some View {
        MeasureField(
            label: label, unit: measure.stored.unit ?? measure.spec.unit, text: measure.locked ? nil : text,
            sample: text.wrappedValue, error: errors[id], decimals: measure.spec.decimals, identifier: id, focus: $focused)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// MS-4 (IosMessschritt:57-66): the recorded days in `chip` (r12, 44 pt rows, 1 pt `border` from row 2) and
    /// „Tag <n+1> eintragen“ (44 pt, r12, 1.5 pt `accent`); after the sign-off only the rows, without action.
    @ViewBuilder
    private func dayRows(_ measure: StepMeasure) -> some View {
        let days = measure.stored.days.keys.sorted()
        let unit = measure.stored.unit ?? measure.spec.unit
        if !days.isEmpty {
            VStack(spacing: 0) {
                ForEach(Array(days.enumerated()), id: \.element) { index, n in
                    Button { if !measure.locked { enter(n, measure) } } label: {
                        HStack {
                            Text("Tag \(n)").interText(16, .regular).foregroundStyle(Tokens.text.color)
                            Spacer(minLength: 8)
                            Text("\(measure.stored.days[n] ?? 0) \(unit)").interText(16, .regular).foregroundStyle(Tokens.muted.color)
                        }
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        // IosMessschritt:68: the 1 px `border-top` adds to the 44 px row.
                        .padding(.top, index > 0 ? 1 : 0)
                        .contentShape(Rectangle())
                        .overlay(alignment: .top) {
                            if index > 0 { Rectangle().fill(Tokens.border.core.color).frame(height: 1) }
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(measure.locked)
                    .accessibilityIdentifier("step.measure.day.\(n)")
                }
            }
            .background(Tokens.chip.core.color, in: RoundedRectangle(cornerRadius: 12))
        }
        if !measure.locked {
            let next = (days.last ?? 0) + 1
            Button { enter(next, measure) } label: {
                HStack(spacing: 6) {
                    Icon(.plusW24, size: 18, color: Tokens.accent.color)
                    Text(Self.dayAction(next)).interText(16, .semibold).foregroundStyle(Tokens.accent.color)
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Tokens.accent.color, lineWidth: 1.5) }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("step.measure.addDay")
            .alert(day.map(Self.dayAction) ?? "", isPresented: Binding(get: { day != nil }, set: { if !$0 { day = nil } })) {
                TextField(EsBelegreifeScreen.readingHint, text: $reading)
                    .keyboardType(.numberPad)
                    .accessibilityIdentifier("readiness.reading")
                Button("Speichern") { saveDay(measure) }
                    .accessibilityIdentifier("readiness.save")
                Button("Abbrechen", role: .cancel) {}
            }
        }
    }

    static func dayAction(_ n: Int) -> String { String(localized: "Tag \(n) eintragen") }

    private func enter(_ n: Int, _ measure: StepMeasure) {
        reading = measure.stored.days[n].map(String.init) ?? ""
        day = n
    }

    /// W15 like EsBelegreife: a whole number, stored at once with the days recorded before (no status).
    private func saveDay(_ measure: StepMeasure) {
        guard let n = day, case let .value(stored) = MeasureInput.parse(reading, decimals: 0), let celsius = Int64(stored) else { return }
        var days: [String: WireJSON] = [:]
        for (key, value) in measure.stored.days { days[String(key)] = .int(Int64(value)) }
        days[String(n)] = .int(celsius)
        let actions = actions
        let route = model.route
        Task { await actions.recordStep(route: route, part: nil, status: nil, values: ["days": .object(days)]) }
    }

    @discardableResult
    private func check(_ id: String) -> Bool {
        guard let spec = model.measure?.spec, id == Self.measuredId || id == Self.targetId else { return true }
        if case let .error(message) = MeasureInput.parse(id == Self.measuredId ? measured : target, decimals: spec.decimals) {
            errors[id] = message
            return false
        }
        errors[id] = nil
        return true
    }

    /// MS-5/MS-6: the values written with the status; `nil` (and the focus in the first wrong field) while a field is
    /// wrong. Nothing is written after the sign-off (MS-D2) and for daily readings (stored by the dialog).
    private func checkedValues() -> [String: WireJSON]? {
        guard let measure = model.measure, measure.spec.kind == .value, !measure.locked else { return [:] }
        let ids = measure.spec.target == nil ? [Self.measuredId] : [Self.measuredId, Self.targetId]
        let wrong = ids.filter { !check($0) }
        if let first = wrong.first {
            focused = first
            return nil
        }
        func parsed(_ text: String) -> String? {
            if case let .value(value) = MeasureInput.parse(text, decimals: measure.spec.decimals) { return value }
            return nil
        }
        return StoredMeasure.values(
            measured: parsed(measured), target: measure.spec.target == nil ? nil : parsed(target), unit: measure.spec.unit,
            before: measure.stored, time: measure.spec.time == true, now: Date())
    }

    // MARK: - docs/ux-review-3.md UX3-5 (the heating plan)

    /// Without a linked document „<label> hinzufügen“ (the „Tag n eintragen“ button: 44 pt, r12, 1.5 pt `accent`, `+` 18 pt,
    /// 16/600), which runs „Dokument hinzufügen“ (74); with one its row (`chip`, r12, min 44 pt, padding 0 14, gap 10,
    /// document 20 pt `muted`, title 16 `text`, chevron 16 pt `muted`), which opens it. After the sign-off only the row.
    @ViewBuilder
    private func documentBlock(_ document: StepDocument) -> some View {
        if let linked = document.linked {
            Button { onAction(.open(.pdf(source: .document, id: linked.id))) } label: {
                HStack(spacing: 10) {
                    Icon(.document, size: 20, color: Tokens.muted.color)
                    Text(linked.title).interText(16, .regular).foregroundStyle(Tokens.text.color)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Icon(.chevronRightW22, size: 16, color: Tokens.muted.color)
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(Tokens.chip.core.color, in: RoundedRectangle(cornerRadius: 12))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(String(localized: "\(linked.title), Dokument öffnen"))
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("step.document.open")
        } else if !document.locked {
            Button {
                guard case let .inspectionStep(tradeId, _, _) = model.route else { return }
                let actions = actions
                let route = model.route
                Task {
                    await actions.addStepDocument(
                        route: route, tradeId: tradeId, kind: document.spec.kind, title: document.spec.label)
                }
            } label: {
                HStack(spacing: 6) {
                    Icon(.plusW24, size: 18, color: Tokens.accent.color)
                    Text(document.addLabel).interText(16, .semibold).foregroundStyle(Tokens.accent.color)
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Tokens.accent.color, lineWidth: 1.5) }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("step.document.add")
        }
    }
}
