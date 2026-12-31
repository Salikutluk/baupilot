import Foundation

/// The check lists of a created project (`fixtures/project-checklists.json`): per trade its checks with their steps.
nonisolated struct ProjectChecklists: Decodable, Sendable {
    struct Step: Decodable, Sendable {
        let label: String
        let text: String
        /// docs/ux-review-2-messschritte.md MS-1: the seven measured steps.
        var measure: MeasureSpec? = nil
        /// docs/ux-review-3.md UX3-5: the heating plan of the Aufheizprotokoll.
        var document: StepDocumentSpec? = nil
    }

    struct Check: Decodable, Sendable {
        let id: String
        let name: String
        let steps: [Step]
    }

    let trades: [String: [Check]]

    /// docs/haus-fragen.md: without a basement („no“) the Rohbau check „Kellerabdichtung“ is left out.
    func hidingBasementSealing(_ hide: Bool) -> ProjectChecklists {
        guard hide else { return self }
        var trades = trades
        trades["shell"] = trades["shell"]?.filter { $0.id != "basementSealing" }
        return ProjectChecklists(trades: trades)
    }

    static func bundled(_ bundle: Bundle = .main) throws -> ProjectChecklists {
        guard let url = bundle.url(forResource: "project-checklists", withExtension: "json") else {
            throw RepositoryError.fixtureMissing("project-checklists")
        }
        return try JSONDecoder().decode(Self.self, from: Data(contentsOf: url))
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
    /// docs/eigene-pruefpunkte.md: „Eigene Prüfpunkte“ below the checks.
    var ownPoints: [OwnPointRow] = []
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
    /// UX3-5: the titles of the project's documents by id (a linked document that is gone counts as none).
    var documentTitles: [String: String] = [:]

    private func checks(_ trade: Trade) -> [ProjectChecklists.Check] { checklists.trades[trade.id] ?? [] }

    private func statuses(_ trade: Trade, _ check: ProjectChecklists.Check) -> [StepStatus?] {
        let recorded = LiveStatus.elementSteps(trade.id, steps)[check.id] ?? [:]
        return check.steps.indices.map { recorded[$0 + 1] }
    }

    private func signedRow(_ trade: Trade) -> InspectionOverview.Row? {
        overview.rows.first { $0.tradeId == trade.id && ["accepted", "reserved"].contains($0.status) }
    }

    private static func checked(_ done: Int, of total: Int) -> String { String(localized: "\(done) von \(total) geprüft") }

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
            let own = ownPoints(trade).count
            let done = all.compactMap { $0 }.count + own
            return InspectionTradeRow(
                tradeId: trade.id, name: trade.name,
                subtitle: done == 0 ? String(localized: "\(all.count) Prüfschritte") : Self.checked(done, of: all.count + own),
                status: done == 0 ? .planned : .today, statusLabel: done == 0 ? try label("planned") : LiveStatus.running,
                target: route)
        }
    }

    /// docs/eigene-pruefpunkte.md: a trade's own points count as checked steps of its inspection.
    private func ownPoints(_ trade: Trade) -> [OwnPoint] { OwnPoint.byTrade(steps)[trade.id] ?? [] }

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
                    sub: done == 0 ? String(localized: "\(statuses.count) Prüfschritte") : Self.checked(done, of: statuses.count),
                    statusLabel: label, status: status,
                    target: .inspectionStep(tradeId: trade.id, elementId: check.id, step: next))
            }
            let all = checks(trade).flatMap { statuses(trade, $0) }
            let points = ownPoints(trade)
            out[trade.id] = ProjectInspectionModel(
                tradeId: trade.id, title: trade.name,
                subtitle: Self.checked(all.compactMap { $0 }.count + points.count, of: all.count + points.count),
                rows: rows, canSign: all.contains { $0 != nil } || !points.isEmpty, signed: signedRow(trade) != nil,
                ownPoints: points.map(OwnPointRow.init))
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
                    route: route, counter: String(localized: "Schritt 1 von \(check.steps.count)"), title: check.name, subtitle: trade.name,
                    done: [],
                    current: StepModel.Current(
                        n: 1, title: first.label, text: first.text, photoCaption: "", addPhotoLabel: String(localized: "Foto")),
                    guideLabel: "", defectLabel: defectLabel, okLabel: okLabel,
                    next: check.steps.dropFirst().enumerated().map { StepModel.Next(n: $0.offset + 2, label: $0.element.label) },
                    defectTarget: .newDefect)
                base.photos = 0
                for (route, model) in LiveStatus.stepScreens(
                    base, elements: nil, steps: steps, labels: check.steps.map(\.label), okLabel: okLabel, openLabel: openLabel) {
                    guard case let .inspectionStep(_, _, n) = route else { continue }
                    var model = model
                    model.current = StepModel.Current(
                        n: n, title: check.steps[n - 1].label, text: check.steps[n - 1].text, photoCaption: "", addPhotoLabel: String(localized: "Foto"))
                    let step = steps.first { $0.key == StepKeys.of(route) }
                    model.photos = step?.photos ?? 0
                    model.photoFiles = step?.photoFiles ?? []
                    // docs/ux-review-2-messschritte.md MS-2, MS-D2: the measurement, read-only once the trade is signed.
                    model.measure = check.steps[n - 1].measure.map {
                        StepMeasure(spec: $0, stored: stored(trade, check, n), locked: signedRow(trade) != nil)
                    }
                    // docs/ux-review-3.md UX3-5: the document of the step, linked by `values.documentId`.
                    model.document = check.steps[n - 1].document.map { spec in
                        let id = step.flatMap { if case let .string(id)? = $0.values["documentId"] { id } else { nil } }
                        return StepDocument(
                            spec: spec, linked: id.flatMap { id in documentTitles[id].map { (id: id, title: $0) } },
                            locked: signedRow(trade) != nil)
                    }
                    // MS-2: a done measured step shows its value, „1,4 %“ or „3 Tage“, with its photos „1,4 % · 1 Foto“.
                    for index in model.done.indices {
                        guard let spec = check.steps[index].measure,
                              let value = stored(trade, check, index + 1).summary(spec.unit) else { continue }
                        let photos = steps.first {
                            $0.key == StepKeys.of(.inspectionStep(tradeId: trade.id, elementId: check.id, step: index + 1))
                        }?.photos ?? 0
                        let meta = photos == 0 ? value : "\(value) · \(photos == 1 ? "1 Foto" : "\(photos) Fotos")"
                        model.done[index] = StepModel.Done(label: model.done[index].label, meta: meta)
                    }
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
                        description: "", photosLabel: String(localized: "Fotos"), photoLabels: [], addPhotoLabel: form.addPhotoLabel,
                        severityLabel: form.severityLabel, severities: form.severities, initialSeverity: form.initialSeverity,
                        deadlineLabel: form.deadlineLabel, deadlineOptions: form.deadlineOptions,
                        deadlineBase: form.deadlineBase, initialDeadline: 0, responsibleLabel: form.responsibleLabel,
                        responsible: firms[trade.id] ?? String(localized: "Noch offen"), notifyLabel: form.notifyLabel, notifyInitial: false,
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
            guard done > 0 || !ownPoints(trade).isEmpty else { continue }
            let open = defects.filter { $0.tradeId == trade.id }
            let bad = all.filter { $0 == .defect }.count
            var reservation = open.isEmpty
                ? String(localized: "Es sind keine offenen Mängel erfasst.")
                // docs/ux-review-4.md UX4-D (VORLÄUFIG): the text only records; signed protocols keep theirs.
                : String(localized: "Die aufgeführten Mängel und Fristen wurden gemeinsam festgehalten.")
            if done < all.count {
                reservation += String(localized: " \(all.count - done) von \(all.count) Prüfschritten \(all.count - done == 1 ? String(localized: "wurde") : String(localized: "wurden")) nicht geprüft.")
            }
            out[trade.id] = SignOffModel(
                inspectionId: trade.id, title: String(localized: "Protokoll abschließen"),
                subtitle: [trade.name, today].joined(separator: " · "),
                stats: [
                    .init(value: String(done), label: String(localized: "geprüft"), tone: .surface),
                    .init(value: String(done - bad), label: String(localized: "in Ordnung"), tone: .ok),
                    .init(value: String(open.count), label: open.count == 1 ? String(localized: "Mangel") : String(localized: "Mängel"), tone: .error),
                ],
                defects: open.map { .init(title: $0.title, meta: $0.severity ?? "", due: String(localized: "bis ") + $0.deadlineLabel.replacingOccurrences(of: "Frist ", with: "")) },
                reservation: reservation,
                craftsmanLabel: ScreenCopy.AbnSignatur.craftsmanLabel, craftsmanName: firms[trade.id] ?? String(localized: "Nicht benannt"),
                craftsmanStatus: "",
                ownerLabel: ScreenCopy.AbnSignatur.ownerLabel, ownerName: project.owner.name,
                ownerPending: ScreenCopy.AbnSignatur.ownerPending, signHereLabel: ScreenCopy.AbnSignatur.signHereLabel,
                signatureLabel: ScreenCopy.AbnSignatur.signatureLabel, finishLabel: ScreenCopy.AbnSignatur.finishLabel,
                note: String(localized: "Das Protokoll wird als PDF gespeichert"), craftsmanSample: false,
                finishTarget: .push(.inspection(tradeId: trade.id)), checkedTotal: all.count,
                measurements: measurements(trade))
        }
        return out
    }

    /// The stored values of a step of `trade`'s `check`.
    private func stored(_ trade: Trade, _ check: ProjectChecklists.Check, _ n: Int) -> StoredMeasure {
        let route = AppRoute.inspectionStep(tradeId: trade.id, elementId: check.id, step: n)
        return steps.first { $0.key == StepKeys.of(route) }.map { StoredMeasure($0.values) } ?? .none
    }

    /// MS-D1: „<Prüfung> · <Schritt>“ and its value, for every measured step with a value.
    private func measurements(_ trade: Trade) -> [ProtocolMeasurement] {
        checks(trade).flatMap { check in
            check.steps.enumerated().compactMap { index, step -> ProtocolMeasurement? in
                guard let spec = step.measure, let text = stored(trade, check, index + 1).protocolText(spec.unit) else { return nil }
                return ProtocolMeasurement(step: "\(check.name) · \(step.label)", value: text)
            }
        }
    }
}
