import Foundation

/// A captured step as the read models see it (M9 F2): the `StepKeys` key, the Berlin day of the capture, the number of
/// photos it owns and the stored values.
struct LiveStep: Sendable, Equatable {
    let key: String
    let tradeId: String
    let status: StepStatus?
    let capturedOn: CalendarDay?
    var photos: Int = 0
    var values: [String: WireJSON] = [:]
    /// The photo ids in record order (docs/eigene-pruefpunkte.md); `LocalRepository` resolves them to `photoFiles`.
    var photoIds: [String] = []
    /// One entry per photo: the local file, or `nil` when there is none.
    var photoFiles: [URL?] = []
}

/// M9 F2 (R22): the read models that follow the captured `steps` records. Every function is pure and returns its
/// input unchanged when no step concerns it, so a store without records shows exactly the fixture. The frozen design
/// texts are kept; only their numbers are replaced ("7 von 12 Elementen geprüft" → "8 von 12 Elementen geprüft").
/// Port of Android's `LiveStatus.kt`.
nonisolated enum LiveStatus {
    static let running = "Läuft"
    private static let notStarted: Set<String> = ["Offen", "Geplant", "Heute"]

    /// "1 Mangel", "2 Mängel" (the singular is the fixture's).
    static func defectLabel(_ count: Int) -> String { count == 1 ? "1 Mangel" : "\(count) Mängel" }

    /// `^[1-9][0-9]* (Mangel|Mängel)$`.
    static func isDefectLabel(_ label: String) -> Bool {
        for suffix in [" Mangel", " Mängel"] where label.hasSuffix(suffix) {
            return positiveNumber(String(label.dropLast(suffix.count))) != nil
        }
        return false
    }

    /// "Schritt k/n", the label of an element in progress (fixture F8).
    static func stepLabel(_ step: Int, of total: Int) -> String { "Schritt \(step)/\(total)" }

    /// Replaces the numbers of `text` in order; numbers beyond `values` stay.
    static func withNumbers(_ text: String, _ values: Int...) -> String {
        var out = ""
        var index = 0
        var digits = ""
        func flush() {
            guard !digits.isEmpty else { return }
            out += index < values.count ? String(values[index]) : digits
            index += 1
            digits = ""
        }
        for ch in text {
            if ch.isASCII, ch.isNumber { digits.append(ch) } else {
                flush()
                out.append(ch)
            }
        }
        flush()
        return out
    }

    /// M9 W17: the elements "Alle n" adds to each floor. Floor i holds the elements i·n+1 … i·n+n (EG F1–F6, OG F7–F12, as
    /// the fixture numbers them); the listed ones are left out. The status is the progress segment; the prototype has no
    /// room or type for them, so the row shows the id only. M10 N1: a row opens its step 1 when `stepRoutes` holds it.
    static func floorMore(
        _ model: ElementsModel, okLabel: String, defectLabel: String, openLabel: String, stepRoutes: Set<AppRoute> = []
    ) -> ElementsModel {
        guard let prefix = model.floors.flatMap(\.items).first.map({ String($0.id.prefix { $0.isLetter }) }) else { return model }
        var out = model
        out.floors = model.floors.enumerated().map { index, floor in
            guard let size = Int(floor.moreLabel.filter(\.isNumber)), size > 0 else { return floor }
            let listed = Set(floor.items.map(\.id))
            var f = floor
            f.more = (index * size + 1...index * size + size).compactMap { number in
                let id = "\(prefix)\(number)"
                guard !listed.contains(id), number - 1 < model.progress.count else { return nil }
                let status = model.progress[number - 1]
                let label = status == .ok ? okLabel : status == .defect ? defectLabel : openLabel
                let first = AppRoute.inspectionStep(tradeId: model.tradeId, elementId: id, step: 1)
                return ElementsModel.ElementRow(
                    id: id, room: id, type: "", label: label, status: status,
                    target: stepRoutes.contains(first) ? first : nil)
            }
            return f
        }
        return out
    }

    /// `<trade>/element/<id>/step/<n>` → (trade, element, n).
    private static func elementStep(_ key: String) -> (String, String, Int)? {
        let parts = key.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 5, parts[1] == "element", parts[3] == "step", let n = positiveNumber(parts[4]) else { return nil }
        return (parts[0], parts[2], n)
    }

    /// Step statuses per element of `tradeId`: element id → (step number → status).
    static func elementSteps(_ tradeId: String, _ steps: [LiveStep]) -> [String: [Int: StepStatus]] {
        var out: [String: [Int: StepStatus]] = [:]
        for step in steps {
            guard let status = step.status, let (trade, element, n) = elementStep(step.key), trade == tradeId else { continue }
            out[element, default: [:]][n] = status
        }
        return out
    }

    /// The fixture's steps of an element, from its row (if shown) or its progress segment; index 0 is step 1.
    private static func baseline(_ row: ElementsModel.ElementRow?, _ segment: ElementStatus?, total: Int) -> [StepStatus?] {
        switch row?.status ?? segment ?? .open {
        case .ok: return Array(repeating: .ok, count: total)
        // Fixture F2: the defect is in step 1 ("F2 · Wohnen · Schritt 1"), the element counts as checked.
        case .defect: return (0..<total).map { $0 == 0 ? .defect : .ok }
        case .now:
            let next = row.flatMap { r -> Int? in
                guard r.label.hasPrefix("Schritt "), let slash = r.label.firstIndex(of: "/") else { return nil }
                return positiveNumber(String(r.label[r.label.index(r.label.startIndex, offsetBy: 8)..<slash]))
            } ?? 1
            return (0..<total).map { $0 < next - 1 ? .ok : nil }
        case .open: return Array(repeating: nil, count: total)
        }
    }

    private static func merged(_ base: [StepStatus?], _ recorded: [Int: StepStatus]?) -> [StepStatus?] {
        guard let recorded else { return base }
        return base.enumerated().map { recorded[$0.offset + 1] ?? $0.element }
    }

    private static func status(of steps: [StepStatus?]) -> ElementStatus {
        if steps.contains(.defect) { return .defect }
        if steps.allSatisfy({ $0 == .ok }) { return .ok }
        if steps.contains(where: { $0 != nil }) { return .now }
        return .open
    }

    /// Element F(i+1) is progress segment i (the fixture orders the segments by number).
    private static func index(of id: String) -> Int? {
        let digits = id.drop(while: { $0.isLetter })
        guard let n = positiveNumber(String(digits)) else { return nil }
        return n - 1
    }

    /// The element list (AbnElemente): status and label per element, the progress segments, the counter, the legend
    /// and "Weiter prüfen". `total` is the number of steps per element.
    static func elements(
        _ model: ElementsModel, steps: [LiveStep], total: Int, okLabel: String, openLabel: String
    ) -> ElementsModel {
        let recorded = elementSteps(model.tradeId, steps)
        guard !recorded.isEmpty else { return model }
        let rows = Dictionary(model.floors.flatMap(\.items).map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let prefix = String((model.floors.first?.items.first?.id ?? "").prefix(while: { $0.isLetter }))

        func stepsOf(_ id: String) -> [StepStatus?] {
            let segment = index(of: id).flatMap { model.progress.indices.contains($0) ? model.progress[$0] : nil }
            return merged(baseline(rows[id], segment, total: total), recorded[id])
        }

        func live(_ row: ElementsModel.ElementRow) -> ElementsModel.ElementRow {
            guard recorded[row.id] != nil else { return row }
            let statuses = stepsOf(row.id)
            let state = status(of: statuses)
            let nextStep = (statuses.firstIndex(where: { $0 == nil }) ?? 0) + 1
            let label: String
            switch state {
            case .ok: label = okLabel
            case .defect: label = defectLabel(statuses.filter { $0 == .defect }.count)
            case .now: label = stepLabel(nextStep, of: total)
            case .open: label = openLabel
            }
            guard state != row.status || label != row.label else { return row }
            var out = row
            out.label = label
            out.status = state
            switch state {
            case .now: out.target = .inspectionStep(tradeId: model.tradeId, elementId: row.id, step: nextStep)
            case .defect: out.target = row.status == .defect ? row.target : .newDefect
            default: out.target = nil
            }
            return out
        }

        var result = model
        result.floors = model.floors.map { floor in
            var f = floor
            f.items = floor.items.map(live)
            return f
        }
        result.progress = model.progress.enumerated().map { index, segment in
            let id = "\(prefix)\(index + 1)"
            guard recorded[id] != nil else { return segment }
            let state = status(of: stepsOf(id))
            return state == .now ? .open : state
        }
        let checked = result.progress.filter { $0 != .open }.count
        let defects = result.progress.filter { $0 == .defect }.count
        let oks = result.progress.filter { $0 == .ok }.count
        result.counter = withNumbers(model.counter, checked, model.progress.count)
        result.legend = model.legend.map { entry in
            var e = entry
            switch entry.status {
            case .ok: e.label = withNumbers(entry.label, oks)
            case .defect:
                e.label = withNumbers(entry.label, defects)
                    .replacingOccurrences(of: defects == 1 ? " Mängel" : " Mangel", with: defects == 1 ? " Mangel" : " Mängel")
            case .open, .now: e.label = withNumbers(entry.label, model.progress.count - checked)
            }
            return e
        }
        let now = result.floors.flatMap(\.items).first { $0.status == .now && $0.target != nil }
        let previous = model.floors.flatMap(\.items).first { $0.target == model.nextTarget }
        if let now, let previous, now.id != previous.id {
            let suffix = "\(previous.id) · \(previous.room)"
            if model.nextLabel.hasSuffix(suffix) {
                result.nextLabel = String(model.nextLabel.dropLast(suffix.count)) + "\(now.id) · \(now.room)"
            }
        }
        if let target = now?.target { result.nextTarget = target }
        return result
    }

    /// The step screens of the element of `base` (AbnPruefung), one per step (F4). `labels` are the step titles in
    /// order; the fixture step keeps its card, the others take their title from `labels` and the photo texts of
    /// `base`. Done rows show the photo count or the captured status; `nextOpen` is the first later step without one.
    /// Without `elements` (M10 N1: a check of another trade) every step starts open.
    static func stepScreens(
        _ base: StepModel, elements: ElementsModel?, steps: [LiveStep], labels: [String], okLabel: String, openLabel: String
    ) -> [AppRoute: StepModel] {
        guard case let .inspectionStep(tradeId, elementId, current) = base.route else { return [base.route: base] }
        let total = labels.count
        let row = elements?.floors.flatMap(\.items).first { $0.id == elementId }
        let segment = elements.flatMap { elements in
            index(of: elementId).flatMap { elements.progress.indices.contains($0) ? elements.progress[$0] : nil }
        }
        let recorded = elementSteps(tradeId, steps)[elementId] ?? [:]
        let statuses = merged(baseline(row, segment, total: total), recorded)
        var photos: [Int: Int] = [:]
        for step in steps {
            if let (trade, element, n) = elementStep(step.key), trade == tradeId, element == elementId { photos[n] = step.photos }
        }

        func meta(_ step: Int) -> String {
            if recorded[step] == nil, base.done.indices.contains(step - 1) { return base.done[step - 1].meta }
            switch photos[step] ?? 0 {
            case 1: return "1 Foto"
            case let count where count > 1: return "\(count) Fotos"
            default: break
            }
            switch statuses[step - 1] {
            case .ok: return okLabel
            case .defect: return base.defectLabel
            case nil: return openLabel
            }
        }

        func nextOpen(_ step: Int) -> AppRoute? {
            guard step < total, let next = ((step + 1)...total).first(where: { statuses[$0 - 1] == nil }) else { return nil }
            return .inspectionStep(tradeId: tradeId, elementId: elementId, step: next)
        }

        var out: [AppRoute: StepModel] = [:]
        for n in 1...max(total, 1) where total > 0 {
            let route = AppRoute.inspectionStep(tradeId: tradeId, elementId: elementId, step: n)
            let done = (1..<n).map { StepModel.Done(label: labels[$0 - 1], meta: meta($0)) }
            var model = base
            if n == current {
                if recorded.keys.contains(where: { $0 < n }) { model.done = done }
            } else {
                model.route = route
                model.counter = withNumbers(base.counter, n, total)
                model.done = done
                model.current = StepModel.Current(
                    n: n, title: labels[n - 1], text: "", photoCaption: base.current.photoCaption,
                    addPhotoLabel: base.current.addPhotoLabel)
                model.next = n < total ? ((n + 1)...total).map { StepModel.Next(n: $0, label: labels[$0 - 1]) } : []
            }
            model.nextOpen = nextOpen(n)
            out[route] = model
        }
        return out
    }

    /// "Abnahmen je Gewerk": the element counter of `elements`' trade follows the live elements, and a planned trade
    /// with a step captured `today` shows `todayLabel`.
    static func inspections(
        _ model: InspectionsModel, steps: [LiveStep], elements: ElementsModel, today: CalendarDay, todayLabel: String
    ) -> InspectionsModel {
        guard !steps.isEmpty else { return model }
        let checked = elements.progress.filter { $0 != .open }.count
        let capturedToday = Set(steps.filter { $0.capturedOn == today }.map(\.tradeId))
        var result = model
        result.rows = model.rows.map { row in
            var r = row
            if row.tradeId == elements.tradeId, !elementSteps(row.tradeId, steps).isEmpty,
               let range = row.subtitle.range(of: #"[0-9]+ von [0-9]+$"#, options: .regularExpression) {
                r.subtitle = row.subtitle.replacingCharacters(in: range, with: "\(checked) von \(elements.progress.count)")
            }
            if row.status == .planned, capturedToday.contains(row.tradeId) {
                r.status = .today
                r.statusLabel = todayLabel
            }
            return r
        }
        return result
    }

    /// The badge of an overview row that links to a check, a room or a check item: a captured defect shows
    /// "n Mangel/Mängel", any other capture turns a row that had not started into "Läuft". nil keeps `label`.
    static func rowLabel(target: AppRoute?, label: String, steps: [LiveStep]) -> String? {
        // M10 N1: a row opening step 1 of a check counts every step of that check.
        let key: String
        switch target {
        case nil: return nil
        case let .inspectionStep(tradeId, elementId, _)?: key = "\(tradeId)/element/\(elementId)"
        case let target?:
            guard let stepKey = StepKeys.of(target) else { return nil }
            key = stepKey
        }
        let captured = steps.filter { $0.key == key || $0.key.hasPrefix(key + "/") }
        guard !captured.isEmpty else { return nil }
        let defects = captured.filter { $0.status == .defect }.count
        if defects > 0 { return defectLabel(defects) }
        return notStarted.contains(label) ? running : nil
    }

    /// Sanitär, Estrich, Fliesen, Maler overviews with live badges.
    static func overview(
        _ model: TradeOverviewModel, steps: [LiveStep], tone: (String) -> OverviewTone?
    ) -> TradeOverviewModel {
        guard !steps.isEmpty else { return model }
        var result = model
        result.groups = model.groups.map { group in
            var g = group
            g.rows = group.rows.map { row in
                guard let label = rowLabel(target: row.target, label: row.statusLabel, steps: steps) else { return row }
                var r = row
                r.statusLabel = label
                r.tone = tone(label) ?? row.tone
                return r
            }
            return g
        }
        return result
    }

    /// Elektro overview with live badges.
    static func electrical(
        _ model: ElectricalOverviewModel, steps: [LiveStep], tone: (String) -> ElectricalTone?
    ) -> ElectricalOverviewModel {
        guard !steps.isEmpty else { return model }
        var result = model
        result.groups = model.groups.map { group in
            var g = group
            g.rows = group.rows.map { row in
                guard let label = rowLabel(target: row.target, label: row.statusLabel, steps: steps) else { return row }
                var r = row
                r.statusLabel = label
                r.tone = tone(label) ?? row.tone
                return r
            }
            return g
        }
        return result
    }
}
