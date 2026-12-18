import Foundation

/// The check lists of a created project (`fixtures/project-checklists.json`): per trade its checks with their steps.
nonisolated struct ProjectChecklists: Decodable, Sendable {
    struct Step: Decodable, Sendable, Equatable {
        let label: String
        let text: String
    }

    struct Check: Decodable, Sendable {
        let id: String
        let name: String
        let steps: [Step]
    }

    let trades: [String: [Check]]

    static func bundled(_ bundle: Bundle = .main) throws -> ProjectChecklists {
        guard let url = bundle.url(forResource: "project-checklists", withExtension: "json") else {
            throw RepositoryError.fixtureMissing("project-checklists")
        }
        return try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
    }
}

/// Steps the user adds to a trade's inspection („Eigene Prüfschritte“): check `own`, step n is the step record
/// `<trade>/element/own/step/<n>`, its title and free text are in the record's values; photos and the result are
/// captured on the step screen like every other step.
nonisolated enum OwnSteps {
    static let checkId = "own"
    static let name = "Eigene Prüfschritte"
    static let titleLimit = 80
    /// `values` is at most 2048 bytes on the server.
    static let textLimit = 500

    static func route(_ tradeId: String, _ n: Int) -> AppRoute {
        .inspectionStep(tradeId: tradeId, elementId: checkId, step: n)
    }

    /// The trade's own steps by number; step n is index n − 1.
    static func steps(_ tradeId: String, _ steps: [LiveStep]) -> [ProjectChecklists.Step] {
        let prefix = "\(tradeId)/element/\(checkId)/step/"
        let own = steps.compactMap { step -> (Int, ProjectChecklists.Step)? in
            guard step.key.hasPrefix(prefix), let n = Int(step.key.dropFirst(prefix.count)), n > 0 else { return nil }
            guard case let .string(title)? = step.values["title"] else { return nil }
            var text = ""
            if case let .string(stored)? = step.values["text"] { text = stored }
            return (n, ProjectChecklists.Step(label: title, text: text))
        }
        return own.sorted { $0.0 < $1.0 }.map(\.1)
    }

    // ponytail: two devices adding offline at once both take the same number; the later write wins. A random id per
    // step would need the routes to take strings.
    static func next(_ tradeId: String, _ steps: [LiveStep]) -> Int { Self.steps(tradeId, steps).count + 1 }

    static func values(title: String, text: String) -> [String: WireJSON]? {
        let title = String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(titleLimit))
        let text = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(textLimit))
        return title.isEmpty ? nil : ["title": .string(title), "text": .string(text)]
    }
}

/// One trade's inspection in a created project: its checks, then the sign-off or the signed protocol.
struct ProjectInspectionModel: Sendable, Equatable {
    struct Row: Sendable, Equatable {
        let id: String
        let name: String
        let sub: String
        let statusLabel: String
        let status: ElementStatus
        let target: AppRoute
    }

    let tradeId: String
    let title: String
    let subtitle: String
    let rows: [Row]
    let canSign: Bool
    let signed: Bool
}

/// The inspections of a created project, built from its own step, defect and inspection records.
nonisolated struct ProjectInspections: Sendable {
    let checklists: ProjectChecklists
    let project: Project
    let trades: [Trade]
    /// The firm with the order per trade.
    let firms: [String: String]
    let defects: [Defect]
    let steps: [LiveStep]
    /// The signed inspections.
    let overview: InspectionOverview
    let okLabel: String
    let defectLabel: String
    let openLabel: String
    /// „14.12.2026“.
    let today: String

    private func checks(_ trade: Trade) -> [ProjectChecklists.Check] {
        let catalog = checklists.trades[trade.id] ?? []
        let own = OwnSteps.steps(trade.id, steps)
        return own.isEmpty ? catalog : catalog + [ProjectChecklists.Check(id: OwnSteps.checkId, name: OwnSteps.name, steps: own)]
    }

    private func statuses(_ trade: Trade, _ check: ProjectChecklists.Check) -> [StepStatus?] {
        let recorded = LiveStatus.elementSteps(trade.id, steps)[check.id] ?? [:]
        return check.steps.indices.map { recorded[$0 + 1] }
    }

    private func signedRow(_ trade: Trade) -> InspectionOverview.Row? {
        overview.rows.first { $0.tradeId == trade.id && ["accepted", "reserved"].contains($0.status) }
    }

    private static func count(_ n: Int) -> String { n == 1 ? "1 Prüfschritt" : "\(n) Prüfschritte" }

    private static func checked(_ done: Int, of total: Int) -> String { "\(done) von \(total) geprüft" }

    func rows(label: (String) throws -> String, text: (PlatformText) throws -> String) throws -> [InspectionTradeRow] {
        try trades.sorted { $0.phase < $1.phase }.compactMap { trade in
            let all = checks(trade).flatMap { statuses(trade, $0) }
            guard !all.isEmpty else { return nil }
            let route = AppRoute.inspection(tradeId: trade.id)
            if let row = signedRow(trade), let status = InspectionStatus(rawValue: row.status) {
                return InspectionTradeRow(
                    tradeId: trade.id, name: trade.name, subtitle: try text(row.sub), status: status,
                    statusLabel: try label(row.status), target: route)
            }
            let done = all.compactMap { $0 }.count
            return InspectionTradeRow(
                tradeId: trade.id, name: trade.name,
                subtitle: done == 0 ? Self.count(all.count) : Self.checked(done, of: all.count),
                status: done == 0 ? .planned : .today, statusLabel: done == 0 ? try label("planned") : LiveStatus.running,
                target: route)
        }
    }

    func models() -> [String: ProjectInspectionModel] {
        var out: [String: ProjectInspectionModel] = [:]
        for trade in trades where !checks(trade).isEmpty {
            let rows = checks(trade).map { check -> ProjectInspectionModel.Row in
                let statuses = statuses(trade, check)
                let bad = statuses.filter { $0 == .defect }.count
                let done = statuses.compactMap { $0 }.count
                let status: ElementStatus = bad > 0 ? .defect : done == 0 ? .open : done == statuses.count ? .ok : .now
                let next = (statuses.firstIndex { $0 == nil } ?? statuses.firstIndex { $0 == .defect } ?? 0) + 1
                let label = switch status {
                case .defect: LiveStatus.defectLabel(bad)
                case .ok: okLabel
                case .now: LiveStatus.running
                case .open: openLabel
                }
                return ProjectInspectionModel.Row(
                    id: check.id, name: check.name,
                    sub: done == 0 ? Self.count(statuses.count) : Self.checked(done, of: statuses.count),
                    statusLabel: label, status: status,
                    target: .inspectionStep(tradeId: trade.id, elementId: check.id, step: next))
            }
            let all = checks(trade).flatMap { statuses(trade, $0) }
            out[trade.id] = ProjectInspectionModel(
                tradeId: trade.id, title: trade.name, subtitle: Self.checked(all.compactMap { $0 }.count, of: all.count),
                rows: rows, canSign: all.contains { $0 != nil }, signed: signedRow(trade) != nil)
        }
        return out
    }

    func stepScreens() -> [AppRoute: StepModel] {
        var out: [AppRoute: StepModel] = [:]
        for trade in trades {
            for check in checks(trade) {
                guard let first = check.steps.first else { continue }
                let route = AppRoute.inspectionStep(tradeId: trade.id, elementId: check.id, step: 1)
                var base = StepModel(
                    route: route, counter: "Schritt 1 von \(check.steps.count)", title: check.name, subtitle: trade.name,
                    done: [],
                    current: StepModel.Current(
                        n: 1, title: first.label, text: first.text, photoCaption: "", addPhotoLabel: "Foto"),
                    guideLabel: "", defectLabel: defectLabel, okLabel: okLabel,
                    next: check.steps.dropFirst().enumerated().map { StepModel.Next(n: $0.offset + 2, label: $0.element.label) },
                    defectTarget: .newDefect)
                base.photos = 0
                for (route, model) in LiveStatus.stepScreens(
                    base, elements: nil, steps: steps, labels: check.steps.map(\.label), okLabel: okLabel, openLabel: openLabel) {
                    guard case let .inspectionStep(_, _, n) = route else { continue }
                    var model = model
                    model.current = StepModel.Current(
                        n: n, title: check.steps[n - 1].label, text: check.steps[n - 1].text, photoCaption: "", addPhotoLabel: "Foto")
                    model.photos = steps.first { $0.key == StepKeys.of(route) }?.photos ?? 0
                    out[route] = model
                }
            }
        }
        return out
    }

    /// The defect form of a step: the form's severities and dates, nothing of the prototype's defect.
    func defectForms(_ form: DefectFormModel) -> [AppRoute: DefectFormModel] {
        var out: [AppRoute: DefectFormModel] = [:]
        for trade in trades {
            for check in checks(trade) {
                for (index, step) in check.steps.enumerated() {
                    out[.inspectionStep(tradeId: trade.id, elementId: check.id, step: index + 1)] = DefectFormModel(
                        tradeId: trade.id, title: form.title, saveLabel: form.saveLabel, cancelLabel: form.cancelLabel,
                        context: "\(trade.name) · \(check.name)", finding: step.label, descriptionLabel: form.descriptionLabel,
                        description: "", photosLabel: "Fotos", photoLabels: [], addPhotoLabel: form.addPhotoLabel,
                        severityLabel: form.severityLabel, severities: form.severities, initialSeverity: form.initialSeverity,
                        deadlineLabel: form.deadlineLabel, deadlineOptions: form.deadlineOptions,
                        deadlineBase: form.deadlineBase, initialDeadline: 0, responsibleLabel: form.responsibleLabel,
                        responsible: firms[trade.id] ?? "Noch offen", notifyLabel: form.notifyLabel, notifyInitial: false,
                        ownProject: true)
                }
            }
        }
        return out
    }

    func signOffs() -> [String: SignOffModel] {
        var out: [String: SignOffModel] = [:]
        for trade in trades {
            let all = checks(trade).flatMap { statuses(trade, $0) }
            let done = all.compactMap { $0 }.count
            guard done > 0 else { continue }
            let open = defects.filter { $0.tradeId == trade.id }
            let bad = all.filter { $0 == .defect }.count
            var reservation = open.isEmpty
                ? "Es sind keine offenen Mängel erfasst."
                : "Die Abnahme erfolgt unter Vorbehalt der aufgeführten Mängel und Fristen."
            if done < all.count {
                reservation += " \(all.count - done) von \(all.count) Prüfschritten \(all.count - done == 1 ? "wurde" : "wurden") nicht geprüft."
            }
            out[trade.id] = SignOffModel(
                inspectionId: trade.id, title: "Abnahme abschließen",
                subtitle: [trade.name, today].joined(separator: " · "),
                stats: [
                    .init(value: String(done), label: "geprüft", tone: .surface),
                    .init(value: String(done - bad), label: "in Ordnung", tone: .ok),
                    .init(value: String(open.count), label: open.count == 1 ? "Mangel" : "Mängel", tone: .error),
                ],
                defects: open.map { .init(title: $0.title, meta: $0.severity ?? "", due: "bis " + $0.deadlineLabel.replacingOccurrences(of: "Frist ", with: "")) },
                reservation: reservation,
                craftsmanLabel: ScreenCopy.AbnSignatur.craftsmanLabel, craftsmanName: firms[trade.id] ?? "Nicht benannt",
                craftsmanStatus: "",
                ownerLabel: ScreenCopy.AbnSignatur.ownerLabel, ownerName: project.owner.name,
                ownerPending: ScreenCopy.AbnSignatur.ownerPending, signHereLabel: ScreenCopy.AbnSignatur.signHereLabel,
                signatureLabel: ScreenCopy.AbnSignatur.signatureLabel, finishLabel: ScreenCopy.AbnSignatur.finishLabel,
                note: "Das Protokoll wird als PDF gespeichert", craftsmanSample: false,
                finishTarget: .push(.inspection(tradeId: trade.id)))
        }
        return out
    }
}
