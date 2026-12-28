import Foundation

/// docs/eigene-pruefpunkte.md: an own inspection point („Eigener Prüfpunkt“). Stored as a `steps` record with the step
/// key `{tradeId}/own/{pointId}`, status ok/defect and `values = {"title": …, "text": …}`; its photos are step photos.
struct OwnPoint: Sendable, Equatable {
    let tradeId: String
    let id: String
    let title: String
    let text: String
    let status: StepStatus?
    /// One entry per photo: the local file, or `nil` when there is none (the demo's photos).
    var photoFiles: [URL?] = []

    static let maxTitle = 120
    static let maxText = 1000

    var route: AppRoute { .ownPoint(tradeId: tradeId, pointId: id) }

    /// „In Ordnung · 2 Fotos“, „Mangel · 1 Foto“; without photos only the result.
    var meta: String {
        let result = status == .defect ? String(localized: "Mangel") : String(localized: "In Ordnung")
        switch photoFiles.count {
        case 0: return result
        case 1: return String(localized: "\(result) · 1 Foto")
        default: return String(localized: "\(result) · \(photoFiles.count) Fotos")
        }
    }

    /// `{tradeId}/own/{pointId}`.
    static func stepKey(tradeId: String, pointId: String) -> String { "\(tradeId)/own/\(pointId)" }

    /// `op_` + a random UUID without dashes, lowercase.
    static func newId() -> String { "op_" + UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: "") }

    /// The point a step record holds; `nil` for any other step.
    init?(_ step: LiveStep) {
        let parts = step.key.split(separator: "/", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[1] == "own", !parts[2].isEmpty, String(parts[0]) == step.tradeId else { return nil }
        tradeId = step.tradeId
        id = String(parts[2])
        if case let .string(text)? = step.values["title"] { title = text } else { title = "" }
        if case let .string(body)? = step.values["text"] { text = body } else { text = "" }
        status = step.status
        photoFiles = step.photoFiles.count == step.photos ? step.photoFiles : Array(repeating: nil, count: step.photos)
    }

    init(tradeId: String, id: String, title: String, text: String, status: StepStatus?, photoFiles: [URL?] = []) {
        self.tradeId = tradeId
        self.id = id
        self.title = title
        self.text = text
        self.status = status
        self.photoFiles = photoFiles
    }

    /// The saved points by trade, in record order. A point without a result (only photos so far) is left out.
    static func byTrade(_ steps: [LiveStep]) -> [String: [OwnPoint]] {
        Dictionary(grouping: steps.compactMap(OwnPoint.init).filter { $0.status != nil }, by: \.tradeId)
    }

    /// The step records of the fixture's `ownPoints` (demo project): one step and its photos (without files) each.
    static func fixtureSteps(_ fixture: Data) -> [LiveStep] {
        fixtureEntries(fixture).map { entry in
            LiveStep(
                key: stepKey(tradeId: entry.tradeId, pointId: entry.id), tradeId: entry.tradeId, status: entry.status,
                capturedOn: nil, photos: entry.photos,
                values: ["title": .string(entry.title), "text": .string(entry.text)])
        }
    }

    struct FixtureEntry {
        let tradeId: String
        let id: String
        let title: String
        let text: String
        let status: StepStatus
        let photos: Int
    }

    static func fixtureEntries(_ fixture: Data) -> [FixtureEntry] {
        guard case let .object(root)? = try? WireJSON(data: fixture), case let .array(items)? = root["ownPoints"] else { return [] }
        return items.compactMap { item in
            guard case let .object(fields) = item, case let .string(tradeId)? = fields["tradeId"],
                  case let .string(id)? = fields["id"], case let .string(title)? = fields["title"],
                  case let .string(text)? = fields["text"], case let .string(raw)? = fields["status"],
                  let status = StepStatus(rawValue: raw) else { return nil }
            var photos = 0
            if case let .int(count)? = fields["photos"] { photos = Int(count) }
            return FixtureEntry(tradeId: tradeId, id: id, title: title, text: text, status: status, photos: photos)
        }
    }
}

/// A row of „Eigene Prüfpunkte“ (screen 14, the Prüfungen of a created project).
struct OwnPointRow: Sendable, Equatable {
    let id: String
    let title: String
    let meta: String
    let ok: Bool
    let route: AppRoute

    init(_ point: OwnPoint) {
        id = point.id
        title = point.title
        meta = point.meta
        ok = point.status != .defect
        route = point.route
    }
}

extension SignOffModel {
    /// Screen 14 with the trade's own points: listed, and counted in „geprüft“ (all) and „in Ordnung“ (ok ones).
    func adding(_ points: [OwnPoint]) -> SignOffModel {
        var model = self
        model.ownPoints = points.map(OwnPointRow.init)
        let ok = points.filter { $0.status == .ok }.count
        model.stats = stats.enumerated().map { index, stat in
            let extra = index == 0 ? points.count : index == 1 ? ok : 0
            guard extra > 0, let value = Int(stat.value) else { return stat }
            return Stat(value: String(value + extra), label: stat.label, tone: stat.tone)
        }
        return model
    }
}

extension DefectFormModel {
    /// „Mangel“ on screen 59: this form's severities and dates, the point as finding, its text as description, the
    /// point's title as the defect's title (EP-I6). `responsible` and `ownProject` as for a step of the project.
    func forOwnPoint(
        tradeId: String, tradeName: String, title: String, text: String, responsible: String, ownProject: Bool
    ) -> DefectFormModel {
        var model = DefectFormModel(
            tradeId: tradeId, title: self.title, saveLabel: saveLabel, cancelLabel: cancelLabel,
            context: "\(tradeName) · \(OwnPointCopy.title)", finding: title, descriptionLabel: descriptionLabel,
            description: text, photosLabel: String(localized: "Fotos"), photoLabels: [], addPhotoLabel: addPhotoLabel,
            severityLabel: severityLabel, severities: severities, initialSeverity: initialSeverity,
            deadlineLabel: deadlineLabel, deadlineOptions: deadlineOptions, deadlineBase: deadlineBase,
            initialDeadline: ownProject ? 0 : initialDeadline, responsibleLabel: responsibleLabel, responsible: responsible,
            notifyLabel: notifyLabel, notifyInitial: ownProject ? false : notifyInitial, ownProject: ownProject)
        model.fixedTitle = title
        return model
    }
}
