import Foundation

/// The read side of the local store: every read assembles (or reuses) the fixture-shaped snapshot and hands it to
/// `MockRepository`, so the fixture models do all the decoding.
final class LocalRepository: BackendRepository {
    let store: LocalStore
    let fixture: Data
    /// The wall clock (M9 F1); tests pass a fixed one.
    let clock: @Sendable () -> Date
    /// M10 N1 (I-D32): the provisional `fixtures/n1-content.json`, laid over the inspections by `N1Content`; `nil` (no
    /// file) keeps the fixture alone.
    let n1: JSONValue?
    /// Where the photos lie; `nil` (tests) gives no thumbnails.
    let files: FileStore?
    /// OB-35b: the device's per-project flags of the questions.
    let hausPrefs: HausPrefs

    init(
        store: LocalStore, fixture: Data, clock: @escaping @Sendable () -> Date = { Date() }, avatarURL: URL? = nil,
        n1: Data? = nil, files: FileStore? = nil, hausPrefs: HausPrefs = .shared
    ) {
        self.files = files
        self.hausPrefs = hausPrefs
        self.store = store
        self.fixture = fixture
        self.clock = clock
        self.avatarURL = avatarURL
        self.n1 = n1.map(N1Content.parse)
    }

    /// Bumped whenever the stored data changes; the UI reloads on a new value.
    func dataVersion() async -> Int64 {
        await store.dataVersion()
    }

    /// Number of records the reads currently leave out because they fail strict decoding (D23).
    func skippedRecords() async -> Int {
        _ = try? await snapshot()
        return await store.skippedRecords()
    }

    /// M9 F1 (R21): the start of today in Europe/Berlin; the fixture's `meta.now` stays available as `designNow()`.
    func now() async throws -> Date {
        var berlin = Calendar(identifier: .gregorian)
        guard let zone = TimeZone(identifier: "Europe/Berlin") else { throw RepositoryError.fixtureMissing("Europe/Berlin") }
        berlin.timeZone = zone
        return berlin.startOfDay(for: clock())
    }

    func designNow() async throws -> Date { try await snapshot().now() }

    /// M9: firm contacts.
    func firms() async throws -> [Firm] {
        guard let projectId = try await store.activeProjectId() else { return [] }
        return try await store.records(projectId: projectId, table: .firms).compactMap { record in
            guard !record.deleted, case let .string(id)? = record.fields["id"], case let .string(name)? = record.fields["name"] else {
                return nil
            }
            var email: String?
            if case let .string(text)? = record.fields["email"] { email = text }
            var phone: String?
            if case let .string(text)? = record.fields["phone"] { phone = text }
            return Firm(id: id, name: name, email: email, phone: phone)
        }
    }

    /// M9 W2: the prefs keys of the Profil switches „Fristen & Termine“, „Neue Dokumente“, „Wochenrückblick“ (row order).
    static let preferenceKeys = ["notifyDeadlines", "notifyDocuments", "weeklyDigest"]

    /// M9 W2: the stored switches; none means the fixture's `checked`.
    func preferences() async -> [String: Bool] {
        var out: [String: Bool] = [:]
        for key in Self.preferenceKeys {
            if let value = await store.state("pref:" + key) { out[key] = value == "true" }
        }
        return out
    }

    func appearance() async -> String { await store.state("appearance") ?? "system" }

    /// M10 „Foto ändern“: where the profile photo lies (`FileStore.avatarURL`).
    let avatarURL: URL?

    func avatar() async -> URL? { avatarURL.flatMap { FileManager.default.fileExists(atPath: $0.path) ? $0 : nil } }

    /// M10 N4: the profile saved on this device, or `nil` before the first „Sichern“.
    func savedProfile() async -> SavedProfile? {
        guard let name = await store.state("profile:name") else { return nil }
        return SavedProfile(name: name, phone: await store.state("profile:phone") ?? "")
    }

    /// M9 W2: stores one switch on the device (not synced).
    func setPreference(_ key: String, _ on: Bool) async throws {
        guard Self.preferenceKeys.contains(key) else { return }
        try await store.setState("pref:" + key, on ? "true" : "false")
    }

    /// M9 W9: the documents whose record names a PDF file.
    func documentFiles() async -> Set<String> {
        guard let projectId = try? await store.activeProjectId(),
              let rows = try? await store.records(projectId: projectId, table: .documents) else { return [] }
        return Set(rows.filter { !$0.deleted && LocalStore.string($0.fields["fileId"]) != nil }.map(\.id))
    }

    func awardedFirms() async -> [String: String] {
        guard let projectId = try? await store.activeProjectId(),
              let rows = try? await store.records(projectId: projectId, table: .offers) else { return [:] }
        return Dictionary(rows.compactMap { row in
            guard !row.deleted, row.fields["state"] == .string("awarded"), let trade = LocalStore.string(row.fields["tradeId"]),
                  let firm = LocalStore.string(row.fields["firm"]) else { return nil }
            return (trade, firm)
        }, uniquingKeysWith: { _, last in last })
    }

    /// M9 F2: the step records of the active project with the photos each owns.
    /// docs/eigene-pruefpunkte.md: a photo with its file on the device carries that file (thumbnails).
    func steps() async throws -> [LiveStep] {
        let steps = try await store.liveSteps()
        guard let files, let projectId = try await store.activeProjectId() else { return steps }
        return steps.map { step in
            var step = step
            step.photoFiles = step.photoIds.map { id in
                (try? files.url(projectId: projectId, kind: .photos, id: id)).flatMap {
                    FileManager.default.fileExists(atPath: $0.path) ? $0 : nil
                }
            }
            return step
        }
    }
    func project() async throws -> Project { try await snapshot().project() }
    func trades() async throws -> [Trade] { try await snapshot().trades() }
    func schedule() async throws -> Schedule { try await snapshot().schedule() }
    func offers(tradeId: String?) async throws -> [Offer] { try await snapshot().offers(tradeId: tradeId) }
    func comparison(tradeId: String) async throws -> Comparison? { try await snapshot().comparison(tradeId: tradeId) }
    func documents() async throws -> Documents { try await snapshot().documents() }
    /// M9 F1: due text and urgency count from today; a defect whose deadline does not parse keeps its stored texts.
    func defects() async throws -> [Defect] {
        let today = DueLabels.isoDay(clock())
        return try await snapshot().defects().map { d in
            guard let days = DueLabels.days(until: d.deadline, from: today) else { return d }
            return Defect(
                id: d.id, tradeId: d.tradeId, trade: d.trade, title: d.title, deadline: d.deadline,
                deadlineLabel: d.deadlineLabel, dueLabel: DueLabels.dueLabel(days: days),
                urgency: DueLabels.urgency(days: days), meta: d.meta, photos: d.photos, severity: d.severity,
                description: d.description, elementId: d.elementId, responsible: d.responsible,
                notifyByEmail: d.notifyByEmail)
        }
    }
    func resolvedDefects() async throws -> ResolvedDefects { try await snapshot().resolvedDefects() }
    func notifications() async throws -> [NotificationGroup] { try await snapshot().notifications() }
    func inspections() async throws -> JSONValue {
        let base = try await snapshot().inspections()
        guard let n1 else { return base }
        return try N1Content.overlay(base, n1)
    }
    func measurements() async throws -> JSONValue { try await snapshot().measurements() }
    func screen(_ name: String) async throws -> JSONValue? { try await snapshot().screen(name) }

    /// docs/kosten-endpreis.md: the snapshot's trades and offers with the cost fields of the active project's records.
    func costInputs() async throws -> CostInputs {
        let trades = try await trades()
        let offers = try await offers(tradeId: nil)
        guard let projectId = try await store.activeProjectId() else {
            return CostInputs(trades: trades, offers: offers, awardedOfferIds: [], finalPrices: [:], expenses: [], budget: nil)
        }
        let costs = try await store.costRecords(projectId: projectId)
        return CostInputs(
            trades: trades, offers: offers, awardedOfferIds: costs.awarded, finalPrices: costs.finals, expenses: costs.expenses,
            budget: costs.budget, selfTrades: costs.selfTrades, payments: costs.payments, funding: costs.funding, projectId: projectId)
    }

    /// M10 A-P8: the active project is the fixture's „Musterweg 12“ (demo store, tests); a created or synced project is not.
    func isDemoProject() async -> Bool {
        guard let active = try? await project().id, let demo = try? await MockRepository(data: fixture).project().id else { return true }
        return active == demo
    }

    func planFlags() async -> (optional: Set<String>, basement: String) {
        guard let projectId = try? await store.activeProjectId(), let flags = try? await store.planFlags(projectId: projectId) else {
            return ([], "")
        }
        return flags
    }

    /// OB-35b, ES-4: every real project until its questions were applied (`basement` set, synced) or „Nicht mehr
    /// anzeigen“ was chosen; never the demo. The shell also hides it while „Erste Schritte“ shows.
    func hausCard() async -> Bool {
        guard !(await isDemoProject()), let projectId = try? await store.activeProjectId() else { return false }
        return await planFlags().basement.isEmpty && !hausPrefs.isSettled(projectId)
    }

    /// ES-2/ES-3: the steps of a project created on this device while its state is `open`; once all four are done the
    /// state becomes `done` and the card never returns.
    func firstSteps() async -> FirstSteps? {
        guard !(await isDemoProject()), let projectId = try? await store.activeProjectId(),
              hausPrefs.firstSteps(projectId) == .open else { return nil }
        func rows(_ table: SyncSchema.Table) async -> [SyncRecord] {
            ((try? await store.records(projectId: projectId, table: table)) ?? []).filter { !$0.deleted }
        }
        let firms = await rows(.firms)
        let steps = FirstSteps(
            done: [
                !(await planFlags().basement.isEmpty), !firms.isEmpty,
                await rows(.members).count > 1 || hausPrefs.invited(projectId), !(await rows(.documents).isEmpty),
            ],
            firmTrades: Set(firms.compactMap { LocalStore.string($0.fields["tradeId"]) }))
        guard !steps.allDone else {
            hausPrefs.setFirstSteps(.done, projectId: projectId)
            return nil
        }
        return steps
    }

    private func snapshot() async throws -> MockRepository {
        try await store.snapshotRepository(fixture: fixture)
    }
}
