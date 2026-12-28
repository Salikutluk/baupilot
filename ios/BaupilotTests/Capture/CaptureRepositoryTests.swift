import XCTest
@testable import Baupilot

final class CaptureRepositoryTests: XCTestCase {
    private let projectId = "musterweg-12"
    private let step = AppRoute.inspectionStep(tradeId: "shell", elementId: "W1", step: 2)
    private let stepId = "st_effa47c4703274780bd088716134411f"
    private let jpeg = Data([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3])
    private var roots: [URL] = []

    override func tearDown() {
        for root in roots { try? FileManager.default.removeItem(at: root) }
        roots = []
        super.tearDown()
    }

    // MARK: - harness

    private struct Harness {
        let store: LocalStore
        let repo: LocalCaptureRepository
        let files: FileStore
        let clock: FakeWallClock
        let ids: FakeIds
        let fixture: Data
    }

    private struct State: Equatable {
        let records: [SyncRecord]
        let ops: [OutboxOp]
        let version: Int64
        let files: [String]
    }

    private func millis(_ iso: String) -> Int64 {
        Int64((ISO8601DateFormatter().date(from: iso)?.timeIntervalSince1970 ?? 0) * 1000)
    }

    private func harness(beforeCommit: CommitHook? = nil) async throws -> Harness {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json"))
        let fixture = try Data(contentsOf: url)
        let store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: fixture)
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("capture-\(UUID().uuidString)")
        roots.append(root)
        let files = FileStore(root: root)
        try files.prepareRoot()
        let clock = FakeWallClock(millis: millis("2026-12-18T10:00:00Z"))
        let ids = FakeIds()
        let repo = LocalCaptureRepository(
            store: store, files: files,
            stamps: StampClock(deviceId: "dev-1", now: clock.wallClock, maxSeen: 0, last: 0),
            now: clock.wallClock, fixture: fixture, makeId: ids.generator, beforeCommit: beforeCommit
        )
        return Harness(store: store, repo: repo, files: files, clock: clock, ids: ids, fixture: fixture)
    }

    private func state(_ h: Harness) async throws -> State {
        var records: [SyncRecord] = []
        for table in SyncSchema.Table.allCases {
            records += try await h.store.records(projectId: projectId, table: table)
        }
        let base = h.files.root.resolvingSymlinksInPath().path
        let listed = FileManager.default.enumerator(at: h.files.root, includingPropertiesForKeys: [.isRegularFileKey])?
            .compactMap { $0 as? URL }
            .filter { (try? $0.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true }
            .map { $0.resolvingSymlinksInPath().path.replacingOccurrences(of: base + "/", with: "") }
            .sorted() ?? []
        return State(
            records: records, ops: try await h.store.outbox(), version: await h.store.dataVersion(), files: listed
        )
    }

    private func ops(_ h: Harness) async throws -> [String] {
        try await h.store.outbox().map { "\($0.kind.rawValue) \($0.table)/\($0.rowId)" }
    }

    private func record(_ h: Harness, _ table: SyncSchema.Table, _ id: String) async throws -> SyncRecord {
        let found = try await h.store.record(table: table, id: id)
        return try XCTUnwrap(found, "\(table.rawValue)/\(id)")
    }

    private func pdf(_ count: Int) -> Data {
        var data = Data("%PDF-".utf8)
        data.append(Data(count: count - data.count))
        return data
    }

    private func assertRefused<T>(
        _ expected: CaptureError, file: StaticString = #filePath, line: UInt = #line,
        _ body: () async throws -> T
    ) async {
        do {
            _ = try await body()
            XCTFail("expected \(expected)", file: file, line: line)
        } catch {
            XCTAssertEqual(error as? CaptureError, expected, file: file, line: line)
        }
    }

    // MARK: - steps

    func testRecordStepWritesTheRowAndOneUpsert() async throws {
        let h = try await harness()
        let v0 = await h.store.dataVersion()
        let id = try await h.repo.recordStep(
            projectId: projectId, route: step, part: nil, status: .ok, values: ["actualW": .int(2400), "actualH": .int(1200)]
        )
        XCTAssertEqual(id, stepId)
        let row = try await record(h, .steps, id)
        XCTAssertEqual(row.fields, [
            "stepKey": .string("shell/element/W1/step/2"),
            "tradeId": .string("shell"),
            "status": .string("ok"),
            "capturedAt": .string("2026-12-18T10:00:00Z"),
            "values": .object(["actualW": .int(2400), "actualH": .int(1200)]),
        ])
        XCTAssertEqual(Set(row.stamps.keys), Set(row.fields.keys))
        XCTAssertTrue(row.stamps.values.allSatisfy { $0.by == "dev-1" && $0.at > 0 })
        let ops = try await h.store.outbox()
        XCTAssertEqual(ops.map(\.kind), [.upsert])
        XCTAssertEqual(ops.first?.state, .pending)
        let v1 = await h.store.dataVersion()
        XCTAssertEqual(v1, v0 + 1)
    }

    func testRepeatedStepWritesCoalesceAndUpdateTheSameRow() async throws {
        let h = try await harness()
        _ = try await h.repo.recordStep(projectId: projectId, route: step, part: nil, status: .ok, values: [:])
        h.clock.advance(by: 5_000)
        _ = try await h.repo.recordStep(projectId: projectId, route: step, part: nil, status: .defect, values: [:])
        let ops = try await h.store.outbox()
        XCTAssertEqual(ops.map(\.rowId), [stepId])
        XCTAssertEqual(ops.count, 1)
        let row = try await record(h, .steps, stepId)
        XCTAssertEqual(row.fields["status"], .string("defect"))
        XCTAssertNil(row.fields["values"])
        XCTAssertEqual(row.fields["capturedAt"], .string("2026-12-18T10:00:05Z"))
    }

    func testRecordStepPartAndRouteWithoutKey() async throws {
        let h = try await harness()
        let check = AppRoute.inspectionCheck(tradeId: "plumbing", check: "slope")
        let id = try await h.repo.recordStep(
            projectId: projectId, route: check, part: "gefaelle", status: nil, values: ["lenDm": .int(20), "dropMm": .int(5)]
        )
        XCTAssertEqual(id, StepKeys.recordId(projectId: projectId, stepKey: "plumbing/check/slope/gefaelle"))
        let row = try await record(h, .steps, id)
        XCTAssertEqual(row.fields["tradeId"], .string("plumbing"))
        XCTAssertNil(row.fields["status"])
        await assertRefused(.io("route captures nothing")) {
            try await h.repo.recordStep(projectId: projectId, route: .notifications, part: nil, status: .ok, values: [:])
        }
    }

    func testStepPhotoCreatesTheStepAndQueuesUploadBeforeRows() async throws {
        let h = try await harness()
        let id = try await h.repo.addStepPhoto(projectId: projectId, route: step, part: "foto", jpeg: jpeg)
        XCTAssertEqual(id, "ph_1")
        let stepRow = StepKeys.recordId(projectId: projectId, stepKey: "shell/element/W1/step/2/foto")
        let all = try await ops(h)
        XCTAssertEqual(all, ["uploadFile /ph_1", "upsert photos/ph_1", "upsert steps/\(stepRow)"])

        let photo = try await record(h, .photos, "ph_1")
        XCTAssertEqual(photo.fields["ownerTable"], .string("steps"))
        XCTAssertEqual(photo.fields["ownerId"], .string(stepRow))
        XCTAssertEqual(photo.fields["fileId"], .string("ph_1"))
        XCTAssertEqual(photo.fields["bytes"], .int(Int64(jpeg.count)))
        XCTAssertEqual(photo.fields["takenAt"], .string("2026-12-18T10:00:00Z"))
        let created = try await record(h, .steps, stepRow)
        XCTAssertEqual(created.fields["stepKey"], .string("shell/element/W1/step/2/foto"))
        XCTAssertNil(created.fields["status"])

        let upload = try await h.store.outbox().first
        guard case let .object(payload)? = try upload?.payload.map({ try WireJSON(data: $0) }) else {
            return XCTFail("no payload")
        }
        XCTAssertEqual(payload["bucket"], .string("photos"))
        XCTAssertEqual(payload["path"], .string("projects/\(projectId)/photos/ph_1.jpg"))
        XCTAssertEqual(payload["name"], .string("\(projectId)/photos/ph_1.jpg"))
        XCTAssertEqual(payload["mime"], .string("image/jpeg"))
        XCTAssertEqual(payload["sha256"], photo.fields["sha256"])
        let resolved = try h.files.resolve(relative: "projects/\(projectId)/photos/ph_1.jpg")
        XCTAssertEqual(try Data(contentsOf: resolved), jpeg)
    }

    func testRecordStepAfterAPhotoKeepsThePhotoUploadOp() async throws {
        let h = try await harness()
        _ = try await h.repo.addStepPhoto(projectId: projectId, route: step, part: nil, jpeg: jpeg)
        _ = try await h.repo.recordStep(projectId: projectId, route: step, part: nil, status: .ok, values: [:])
        let all = try await ops(h)
        XCTAssertEqual(all, ["uploadFile /ph_1", "upsert photos/ph_1", "upsert steps/\(stepId)"])
        let seqs = try await h.store.outbox().map(\.seq)
        XCTAssertEqual(seqs, seqs.sorted())
        XCTAssertEqual(Set(seqs).count, 3)
    }

    /// M9: a second write keeps the stored values it does not name.
    func testStepValuesAreMergedKeyByKey() async throws {
        let h = try await harness()
        _ = try await h.repo.recordStep(projectId: projectId, route: step, part: nil, status: nil, values: ["a": .int(1), "b": .int(2)])
        _ = try await h.repo.recordStep(projectId: projectId, route: step, part: nil, status: nil, values: ["b": .int(3)])
        let row = try await record(h, .steps, stepId)
        XCTAssertEqual(row.fields["values"], .object(["a": .int(1), "b": .int(3)]))
    }

    func testStepPhotoKeepsAnExistingStepRowUntouched() async throws {
        let h = try await harness()
        _ = try await h.repo.recordStep(projectId: projectId, route: step, part: nil, status: .ok, values: ["a": .int(1)])
        let before = try await record(h, .steps, stepId)
        h.clock.advance(by: 9_000)
        _ = try await h.repo.addStepPhoto(projectId: projectId, route: step, part: nil, jpeg: jpeg)
        _ = try await h.repo.addStepPhoto(projectId: projectId, route: step, part: nil, jpeg: jpeg)
        let after = try await record(h, .steps, stepId)
        XCTAssertEqual(after, before)
        let all = try await ops(h)
        XCTAssertEqual(all, [
            "uploadFile /ph_1", "upsert photos/ph_1", "uploadFile /ph_2", "upsert photos/ph_2", "upsert steps/\(stepId)",
        ])
        let first = try await record(h, .photos, "ph_1")
        let second = try await record(h, .photos, "ph_2")
        // The fixture seeds the demo's own-point photos first (docs/eigene-pruefpunkte.md).
        XCTAssertEqual(second.sortKey, first.sortKey + 1)
    }

    // MARK: - draft photos and defects

    func testDraftPhotoQueuesNothingAndIsDroppedOnDiscard() async throws {
        let h = try await harness()
        let v0 = await h.store.dataVersion()
        let id = try await h.repo.addDraftPhoto(projectId: projectId, draftId: "df_1", jpeg: jpeg)
        let photo = try await record(h, .photos, id)
        XCTAssertEqual(photo.fields["ownerTable"], .string("defects"))
        XCTAssertEqual(photo.fields["ownerId"], .string("df_1"))
        let pending = try await h.store.outbox()
        XCTAssertTrue(pending.isEmpty)
        let v1 = await h.store.dataVersion()
        XCTAssertEqual(v1, v0 + 1)

        try await h.repo.discardDraft(draftId: "df_1")
        let gone = try await h.store.record(table: .photos, id: id)
        XCTAssertNil(gone)
        let marker = await h.store.state("discarded:df_1")
        XCTAssertEqual(marker, "1")
        let left = try await state(h)
        XCTAssertEqual(left.files, [])
    }

    func testPhotoAfterDiscardIsRefusedAndWritesNothing() async throws {
        let h = try await harness()
        try await h.repo.discardDraft(draftId: "df_9")
        let before = try await state(h)
        await assertRefused(.draftDiscarded) {
            try await h.repo.addDraftPhoto(projectId: projectId, draftId: "df_9", jpeg: jpeg)
        }
        let after = try await state(h)
        XCTAssertEqual(after, before)
    }

    func testDiscardOfASavedDraftKeepsItsPhotos() async throws {
        let h = try await harness()
        _ = try await h.repo.addDraftPhoto(projectId: projectId, draftId: "df_1", jpeg: jpeg)
        _ = try await h.repo.saveDefect(
            projectId: projectId, draftId: "df_1", tradeId: "shell", stepKey: nil, values: defectValues()
        )
        try await h.repo.discardDraft(draftId: "df_1")
        let photo = try await h.store.record(table: .photos, id: "ph_1")
        XCTAssertNotNil(photo)
        let marker = await h.store.state("discarded:df_1")
        XCTAssertNil(marker)
    }

    private func defectValues(
        severity: Int = 1, text: String = "Fr, 15.01.2027", notify: Bool = true, description: String = "Riss, 3 mm"
    ) -> DefectFormValues {
        DefectFormValues(severity: severity, deadlineIndex: 1, deadlineText: text, notify: notify, description: description)
    }

    private let defectKeys: Set<String> = [
        "id", "tradeId", "trade", "title", "deadline", "deadlineLabel", "dueLabel", "urgency", "meta", "photos",
        "severity", "description", "elementId", "responsible", "notifyByEmail", "stepKey", "origin",
    ]

    func testSaveDefectWritesTheFixtureShapedRecordAndOpsInOrder() async throws {
        let h = try await harness()
        _ = try await h.repo.addDraftPhoto(projectId: projectId, draftId: "df_1", jpeg: jpeg)
        _ = try await h.repo.addDraftPhoto(projectId: projectId, draftId: "df_1", jpeg: jpeg + [9])
        let saved = try await h.repo.saveDefect(
            projectId: projectId, draftId: "df_1", tradeId: "windows", stepKey: "windows/element/F2/step/1",
            values: defectValues()
        )
        XCTAssertEqual(saved, "df_1")
        let defect = try await record(h, .defects, "df_1")
        XCTAssertEqual(Set(defect.fields.keys), defectKeys)
        XCTAssertEqual(defect.fields["trade"], .object(["ios": .string("Fenster & Türen"), "android": .string("FENSTER & TÜREN")]))
        XCTAssertEqual(defect.fields["title"], .string("Drehstellung: Flügel bleibt nicht stehen"))
        XCTAssertEqual(defect.fields["deadline"], .string("2027-01-15"))
        XCTAssertEqual(defect.fields["deadlineLabel"], .string("Frist 15.01.2027"))
        XCTAssertEqual(defect.fields["dueLabel"], .string("noch 28 Tage"))
        XCTAssertEqual(defect.fields["urgency"], .string("later"))
        XCTAssertEqual(defect.fields["meta"], .string("Frist 15.01.2027 · 2 Fotos"))
        XCTAssertEqual(defect.fields["photos"], .int(2))
        XCTAssertEqual(defect.fields["severity"], .string("Mittel"))
        XCTAssertEqual(defect.fields["description"], .string("Riss, 3 mm"))
        XCTAssertEqual(defect.fields["elementId"], .string("F2"))
        XCTAssertEqual(defect.fields["stepKey"], .string("windows/element/F2/step/1"))
        XCTAssertEqual(defect.fields["responsible"], .string("Fensterbau Weber GmbH"))
        XCTAssertEqual(defect.fields["notifyByEmail"], .bool(true))
        XCTAssertEqual(defect.fields["origin"], .string("app"))
        XCTAssertEqual(defect.sortKey, 3)

        let all = try await ops(h)
        XCTAssertEqual(all, [
            "uploadFile /ph_1", "upsert photos/ph_1", "uploadFile /ph_2", "upsert photos/ph_2", "upsert defects/df_1",
        ])
    }

    func testSavedDefectDecodesAsFixtureDefect() async throws {
        let h = try await harness()
        _ = try await h.repo.addDraftPhoto(projectId: projectId, draftId: "df_1", jpeg: jpeg)
        _ = try await h.repo.saveDefect(
            projectId: projectId, draftId: "df_1", tradeId: "shell", stepKey: nil, values: defectValues(severity: 2)
        )
        let defect = try await record(h, .defects, "df_1")
        let columns = Set(SyncSchema.fixtureColumns(.defects).map(\.name))
        let fixtureObject = WireJSON.object(defect.fields.filter { columns.contains($0.key) })
        let decoded = try JSONDecoder().decode(Defect.self, from: fixtureObject.data())
        XCTAssertEqual(decoded.tradeId, "shell")
        XCTAssertEqual(decoded.trade.value, "Rohbau")
        XCTAssertEqual(decoded.photos, 1)
        XCTAssertEqual(decoded.severity, "Erheblich")
        XCTAssertEqual(decoded.meta, "Frist 15.01.2027 · 1 Foto")

        let listed = try await LocalRepository(store: h.store, fixture: h.fixture).defects()
        XCTAssertEqual(listed.last?.id, "df_1")
        XCTAssertEqual(Set(defect.fields.keys), defectKeys.subtracting(["elementId", "stepKey"]))
    }

    func testDefectTradeTextCopiesAnExistingDefectElseUsesTheTradeName() async throws {
        let h = try await harness()
        _ = try await h.repo.saveDefect(
            projectId: projectId, draftId: "df_1", tradeId: "shell", stepKey: nil, values: defectValues()
        )
        _ = try await h.repo.saveDefect(
            projectId: projectId, draftId: "df_2", tradeId: "landscaping", stepKey: nil, values: defectValues()
        )
        _ = try await h.repo.saveDefect(
            projectId: projectId, draftId: "df_3", tradeId: "unknown-trade", stepKey: nil, values: defectValues()
        )
        let copied = try await record(h, .defects, "df_1")
        XCTAssertEqual(copied.fields["trade"], .object(["ios": .string("Rohbau"), "android": .string("ROHBAU")]))
        let named = try await record(h, .defects, "df_2")
        XCTAssertEqual(named.fields["trade"], .object(["ios": .string("Außenanlagen"), "android": .string("AUSSENANLAGEN")]))
        let unknown = try await record(h, .defects, "df_3")
        XCTAssertEqual(unknown.fields["trade"], .object(["ios": .string("unknown-trade"), "android": .string("UNKNOWN-TRADE")]))
    }

    /// M9 F1: the day count runs from today (the injected clock, 18.12.2026 in Berlin here).
    func testDueLabelsCountFromToday() async throws {
        let h = try await harness()
        h.clock.set(millis: millis("2026-12-18T09:00:00Z"))
        _ = try await h.repo.saveDefect(
            projectId: projectId, draftId: "df_1", tradeId: "shell", stepKey: nil, values: defectValues(text: "Di, 15.12.2026")
        )
        _ = try await h.repo.saveDefect(
            projectId: projectId, draftId: "df_2", tradeId: "shell", stepKey: nil, values: defectValues(text: "Fr, 18.12.2026")
        )
        _ = try await h.repo.saveDefect(
            projectId: projectId, draftId: "df_3", tradeId: "shell", stepKey: nil, values: defectValues(text: "Sa, 08.01.2027")
        )
        let late = try await record(h, .defects, "df_1")
        XCTAssertEqual(late.fields["dueLabel"], .string("3 Tage überfällig"))
        XCTAssertEqual(late.fields["urgency"], .string("late"))
        let today = try await record(h, .defects, "df_2")
        XCTAssertEqual(today.fields["dueLabel"], .string("heute fällig"))
        let soon = try await record(h, .defects, "df_3")
        XCTAssertEqual(soon.fields["dueLabel"], .string("noch 21 Tage"))
        XCTAssertEqual(soon.fields["urgency"], .string("soon"))
        XCTAssertEqual(soon.fields["meta"], .string("Frist 08.01.2027"))
        XCTAssertNil(soon.fields["photos"])
    }

    func testDefectWithoutDateTextUsesTheFormsInitialDeadlineAndBadSeverityRefuses() async throws {
        let h = try await harness()
        _ = try await h.repo.saveDefect(
            projectId: projectId, draftId: "df_1", tradeId: "shell", stepKey: nil, values: defectValues(text: "Eigenes Datum")
        )
        let defect = try await record(h, .defects, "df_1")
        XCTAssertEqual(defect.fields["deadline"], .string("2027-01-15"))
        let before = try await state(h)
        await assertRefused(.io("severity")) {
            try await h.repo.saveDefect(
                projectId: projectId, draftId: "df_2", tradeId: "shell", stepKey: nil, values: defectValues(severity: 3)
            )
        }
        let after = try await state(h)
        XCTAssertEqual(after, before)
    }

    func testPhotoAddedAfterSaveIsQueuedWithTheDefect() async throws {
        let h = try await harness()
        _ = try await h.repo.saveDefect(
            projectId: projectId, draftId: "df_1", tradeId: "shell", stepKey: nil, values: defectValues()
        )
        _ = try await h.repo.addDraftPhoto(projectId: projectId, draftId: "df_1", jpeg: jpeg)
        let defect = try await record(h, .defects, "df_1")
        XCTAssertEqual(defect.fields["photos"], .int(1))
        XCTAssertEqual(defect.fields["meta"], .string("Frist 15.01.2027 · 1 Foto"))
        let all = try await ops(h)
        XCTAssertEqual(all, ["uploadFile /ph_1", "upsert photos/ph_1", "upsert defects/df_1"])
    }

    // MARK: - documents

    func testImportWritesTheDocumentFileAndOpsInOrder() async throws {
        let h = try await harness()
        h.clock.set(millis: millis("2026-12-31T23:30:00Z"))
        let data = pdf(2_000)
        let id = try await h.repo.importDocument(
            projectId: projectId, tradeId: "screed", kind: "offer", fileName: " Angebot Estrich.PDF ", data: data
        )
        XCTAssertEqual(id, "dc_1")
        let doc = try await record(h, .documents, id)
        XCTAssertEqual(Set(doc.fields.keys), [
            "id", "kind", "tradeId", "title", "meta", "fileId", "fileSha256", "sizeBytes", "origin", "importedAt",
        ])
        XCTAssertEqual(doc.fields["title"], .string("Angebot Estrich"))
        XCTAssertEqual(doc.fields["meta"], .object(["ios": .string("PDF · 01.01.2027"), "android": .string("PDF · 01.01.2027")]))
        XCTAssertEqual(doc.fields["sizeBytes"], .int(2_000))
        XCTAssertEqual(doc.fields["origin"], .string("import"))
        XCTAssertEqual(doc.fields["importedAt"], .string("2026-12-31T23:30:00Z"))
        XCTAssertEqual(doc.fields["tradeId"], .string("screed"))
        let all = try await ops(h)
        XCTAssertEqual(all, ["uploadFile /dc_1", "upsert documents/dc_1"])
        let left = try await state(h)
        XCTAssertEqual(left.files, ["projects/\(projectId)/documents/dc_1.pdf"])
        let stored = try Data(contentsOf: h.files.url(projectId: projectId, kind: .documents, id: id))
        XCTAssertEqual(stored, data)
    }

    func testImportTitlesAndOptionalTrade() async throws {
        let h = try await harness()
        let long = String(repeating: "a", count: 300) + ".pdf"
        _ = try await h.repo.importDocument(projectId: projectId, tradeId: nil, kind: "plan", fileName: long, data: pdf(10))
        _ = try await h.repo.importDocument(projectId: projectId, tradeId: nil, kind: "plan", fileName: ".pdf", data: pdf(10))
        _ = try await h.repo.importDocument(projectId: projectId, tradeId: nil, kind: "plan", fileName: nil, data: pdf(10))
        let first = try await record(h, .documents, "dc_1")
        XCTAssertEqual(first.fields["title"], .string(String(repeating: "a", count: 255)))
        XCTAssertNil(first.fields["tradeId"])
        let second = try await record(h, .documents, "dc_2")
        let third = try await record(h, .documents, "dc_3")
        XCTAssertEqual(second.fields["title"], .string("Dokument"))
        XCTAssertEqual(third.fields["title"], .string("Dokument"))
        XCTAssertEqual([second.sortKey - first.sortKey, third.sortKey - second.sortKey], [1, 1])
    }

    func testImportRefusalsWriteNothing() async throws {
        let h = try await harness()
        let before = try await state(h)
        await assertRefused(.notPDF) {
            try await h.repo.importDocument(projectId: projectId, tradeId: nil, kind: "plan", fileName: "x.pdf", data: Data("hello world".utf8))
        }
        await assertRefused(.notPDF) {
            try await h.repo.importDocument(projectId: projectId, tradeId: nil, kind: "plan", fileName: "x.pdf", data: Data("%PDF".utf8))
        }
        await assertRefused(.notPDF) {
            try await h.repo.importDocument(projectId: projectId, tradeId: nil, kind: "plan", fileName: "x.pdf", data: Data())
        }
        await assertRefused(.tooLarge) {
            try await h.repo.importDocument(
                projectId: projectId, tradeId: nil, kind: "plan", fileName: "x.pdf", data: pdf(52_428_801)
            )
        }
        let after = try await state(h)
        XCTAssertEqual(after, before)
    }

    func testImportOfExactly50MiBIsAccepted() async throws {
        let h = try await harness()
        let id = try await h.repo.importDocument(
            projectId: projectId, tradeId: nil, kind: "plan", fileName: "big.pdf", data: pdf(52_428_800)
        )
        let doc = try await record(h, .documents, id)
        XCTAssertEqual(doc.fields["sizeBytes"], .int(52_428_800))
    }

    func testImportRaisesTheDocumentCounts() async throws {
        let h = try await harness()
        let repository = LocalRepository(store: h.store, fixture: h.fixture)
        let before = try await repository.documents().counts
        _ = try await h.repo.importDocument(projectId: projectId, tradeId: "screed", kind: "offer", fileName: "a.pdf", data: pdf(10))
        _ = try await h.repo.importDocument(projectId: projectId, tradeId: nil, kind: "plan", fileName: "b.pdf", data: pdf(10))
        let after = try await repository.documents().counts
        XCTAssertEqual(after.all, before.all + 2)
        XCTAssertEqual(after.offer, before.offer + 1)
        XCTAssertEqual(after.plan, before.plan + 1)
        XCTAssertEqual(after.contract, before.contract)
    }

    // MARK: - members

    func testEnsureMemberIsIdempotentAndRewritesOnChange() async throws {
        let h = try await harness()
        let id = "m_4a76a5fd70bf1b8a5482db72c6a8ad27"
        try await h.repo.ensureMember(projectId: projectId, userId: "user-1", role: "bauherr")
        let member = try await record(h, .members, id)
        XCTAssertEqual(member.fields, ["userId": .string("user-1"), "role": .string("bauherr")])
        let first = try await state(h)
        XCTAssertEqual(first.ops.map(\.rowId), [id])

        try await h.repo.ensureMember(projectId: projectId, userId: "user-1", role: "bauherr")
        let second = try await state(h)
        XCTAssertEqual(second, first)

        try await h.repo.ensureMember(projectId: projectId, userId: "user-1", role: "architekt")
        let changed = try await record(h, .members, id)
        XCTAssertEqual(changed.fields["role"], .string("architekt"))
        let third = try await state(h)
        XCTAssertEqual(third.version, first.version + 1)
        XCTAssertEqual(third.ops.count, 1)
    }

    func testEnsureMemberRewritesADeletedRecord() async throws {
        let h = try await harness()
        let id = "m_4a76a5fd70bf1b8a5482db72c6a8ad27"
        try await h.repo.ensureMember(projectId: projectId, userId: "user-1", role: "bauherr")
        let current = try await record(h, .members, id)
        let tombstone = FieldMerge.touch(current, changes: [:], stamp: FieldStamp(at: millis("2026-12-18T10:00:01Z"), by: "dev-2"), deleted: true)
        try await h.store.apply(merged: tombstone)
        try await h.repo.ensureMember(projectId: projectId, userId: "user-1", role: "bauherr")
        let revived = try await record(h, .members, id)
        XCTAssertFalse(revived.deleted)
    }

    // MARK: - projects

    func testDeleteProjectPurgesFiles() async throws {
        let h = try await harness()
        _ = try await h.repo.addStepPhoto(projectId: projectId, route: step, part: nil, jpeg: jpeg)
        _ = try await h.repo.importDocument(projectId: projectId, tradeId: nil, kind: "plan", fileName: "a.pdf", data: pdf(10))
        let created = try await state(h)
        XCTAssertEqual(created.files.count, 2)

        try await h.repo.deleteProject(projectId: projectId)
        let after = try await state(h)
        XCTAssertEqual(after.records, [])
        XCTAssertEqual(after.files, [])
        XCTAssertEqual(after.ops.map(\.kind), [.deleteProject])
        XCTAssertEqual(after.ops.first?.rowId, projectId)
        XCTAssertEqual(after.ops.first?.table, "projects")
        XCTAssertEqual(after.ops.first?.state, .pending)
        let known = try await h.store.localProjectIds()
        XCTAssertEqual(known, [])
        XCTAssertGreaterThan(after.version, created.version)
    }

    func testDeleteOfAnUnknownProjectIsRefused() async throws {
        let h = try await harness()
        let before = try await state(h)
        await assertRefused(.unknownProject) { try await h.repo.deleteProject(projectId: "nope") }
        let after = try await state(h)
        XCTAssertEqual(after, before)
    }

    // MARK: - sign-off

    private func signedStrokes() -> SignatureStrokes {
        var strokes = SignatureStrokes(bounds: CGRect(x: 0, y: 0, width: 300, height: 100))
        strokes.begin(at: CGPoint(x: 10, y: 10.5))
        strokes.extend(to: CGPoint(x: 100, y: 50))
        strokes.end()
        return strokes
    }

    /// A protocol whose PDF is already on disk, as `RootActions` hands it over after the export.
    private func exported(_ h: Harness, inspectionId: String = "windows", createdAt: String) throws -> ExportedProtocol {
        let id = ProtocolExporter.protocolId(inspectionId: inspectionId, createdAt: createdAt)
        let url = try h.files.url(projectId: projectId, kind: .protocols, id: id)
        let written = try h.files.write(pdf(64), to: url)
        let owner = SignatureBlock(
            role: "owner", name: "Familie Berger", label: "Bauherr",
            strokes: StrokesDTO(w: 300, h: 100, strokes: [[10, 10.5, 100, 50]]), signedAt: "18.12.2026 11:00"
        )
        let doc = ProtocolDocument(
            protocolId: id, projectId: projectId, address: "Musterweg 12", tradeId: inspectionId, tradeName: "Fenster",
            title: "Abnahme Fenster", stats: [], defects: [], reservation: nil, signatures: [owner],
            createdAt: createdAt, createdLocal: "18.12.2026 11:00"
        )
        return ExportedProtocol(
            doc: doc, contentJson: CanonicalJSON.encode(doc.wire()), contentSha256: String(repeating: "c", count: 64),
            fileURL: url, fileSha256: written.sha256
        )
    }

    func testSignOffUnsignedWritesNothingAndDeletesTheFile() async throws {
        let h = try await harness()
        let export = try exported(h, createdAt: "2026-12-18T10:00:00Z")
        let before = try await state(h)
        await assertRefused(.unsigned) {
            try await h.repo.saveSignOff(
                projectId: projectId, inspectionId: "windows",
                strokes: SignatureStrokes(bounds: CGRect(x: 0, y: 0, width: 300, height: 100)), protocol: export
            )
        }
        let after = try await state(h)
        XCTAssertEqual(after.records, before.records)
        XCTAssertEqual(after.ops, before.ops)
        XCTAssertEqual(after.version, before.version)
        XCTAssertEqual(after.files, [])
        XCTAssertFalse(FileManager.default.fileExists(atPath: export.fileURL.path))
    }

    func testSignOffWritesFourOpsInOrder() async throws {
        let h = try await harness()
        let export = try exported(h, createdAt: "2026-12-18T10:00:00Z")
        let pr = export.doc.protocolId
        let v0 = await h.store.dataVersion()
        let id = try await h.repo.saveSignOff(
            projectId: projectId, inspectionId: "windows", strokes: signedStrokes(), protocol: export
        )
        XCTAssertEqual(id, pr)
        let all = try await ops(h)
        XCTAssertEqual(all, ["uploadFile /\(pr)", "upsert signatures/sg_1", "upsert protocols/\(pr)", "upsert inspections/windows"])
        let v1 = await h.store.dataVersion()
        XCTAssertEqual(v1, v0 + 1)

        let signature = try await record(h, .signatures, "sg_1")
        XCTAssertEqual(signature.fields["inspectionId"], .string("windows"))
        XCTAssertEqual(signature.fields["role"], .string("owner"))
        XCTAssertEqual(signature.fields["name"], .string("Familie Berger"))
        XCTAssertEqual(signature.fields["signedAt"], .string("2026-12-18T10:00:00Z"))
        XCTAssertEqual(signature.fields["strokes"], StrokesDTO(w: 300, h: 100, strokes: [[10, 10.5, 100, 50]]).wire())

        let row = try await record(h, .protocols, pr)
        XCTAssertEqual(row.fields, [
            "inspectionId": .string("windows"), "fileId": .string(pr), "fileSha256": .string(export.fileSha256),
            "contentSha256": .string(export.contentSha256), "contentJson": .string(export.contentJson),
            "createdAt": .string("2026-12-18T10:00:00Z"),
        ])
        let inspection = try await record(h, .inspections, "windows")
        XCTAssertEqual(inspection.fields["signedAt"], .string("2026-12-18T10:00:00Z"))
        XCTAssertEqual(inspection.fields["protocolId"], .string(pr))

        let upload = try await h.store.outbox().first
        guard case let .object(payload)? = try upload?.payload.map({ try WireJSON(data: $0) }) else {
            return XCTFail("no payload")
        }
        XCTAssertEqual(payload["bucket"], .string("pdfs"))
        XCTAssertEqual(payload["fileId"], .string(pr))
        XCTAssertEqual(payload["path"], .string("projects/\(projectId)/protocols/\(pr).pdf"))
        XCTAssertEqual(payload["name"], .string("\(projectId)/protocols/\(pr).pdf"))
        XCTAssertEqual(payload["mime"], .string("application/pdf"))
        XCTAssertEqual(payload["sha256"], .string(export.fileSha256))
        XCTAssertTrue(FileManager.default.fileExists(atPath: export.fileURL.path))
    }

    func testSignOffDeletesPdfOnFailure() async throws {
        let failing = try await harness(beforeCommit: { throw InjectedFailure() })
        let export = try exported(failing, createdAt: "2026-12-18T10:00:00Z")
        let before = try await state(failing)
        do {
            _ = try await failing.repo.saveSignOff(
                projectId: projectId, inspectionId: "windows", strokes: signedStrokes(), protocol: export
            )
            XCTFail("expected a failure")
        } catch {
            XCTAssertEqual((error as? CaptureError).map { "\($0)" }?.hasPrefix("io"), true)
        }
        let after = try await state(failing)
        XCTAssertEqual(after.records, before.records)
        XCTAssertEqual(after.ops, before.ops)
        XCTAssertEqual(after.version, before.version)
        XCTAssertEqual(after.files, [])
    }

    func testSecondSignOffWritesNothingAndReturnsTheFirstId() async throws {
        let h = try await harness()
        let first = try exported(h, createdAt: "2026-12-18T10:00:00Z")
        let firstId = try await h.repo.saveSignOff(
            projectId: projectId, inspectionId: "windows", strokes: signedStrokes(), protocol: first
        )
        let before = try await state(h)
        let second = try exported(h, createdAt: "2026-12-18T10:05:00Z")
        XCTAssertNotEqual(second.doc.protocolId, firstId)
        let id = try await h.repo.saveSignOff(
            projectId: projectId, inspectionId: "windows", strokes: signedStrokes(), protocol: second
        )
        XCTAssertEqual(id, firstId)
        let after = try await state(h)
        XCTAssertEqual(after.records, before.records)
        XCTAssertEqual(after.ops, before.ops)
        XCTAssertEqual(after.version, before.version)
        XCTAssertFalse(FileManager.default.fileExists(atPath: second.fileURL.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: first.fileURL.path))
    }

    // MARK: - atomicity and refusals

    private struct InjectedFailure: Error {}

    func testWritesAreAtomic() async throws {
        let failing = try await harness(beforeCommit: { throw InjectedFailure() })
        // A healthy repository on the same store shows what a failure must not change.
        let writes: [(String, (Harness) async throws -> Void)] = [
            ("recordStep", { _ = try await $0.repo.recordStep(projectId: self.projectId, route: self.step, part: nil, status: .ok, values: [:]) }),
            ("addStepPhoto", { _ = try await $0.repo.addStepPhoto(projectId: self.projectId, route: self.step, part: nil, jpeg: self.jpeg) }),
            ("addDraftPhoto", { _ = try await $0.repo.addDraftPhoto(projectId: self.projectId, draftId: "df_1", jpeg: self.jpeg) }),
            ("saveDefect", { _ = try await $0.repo.saveDefect(projectId: self.projectId, draftId: "df_1", tradeId: "shell", stepKey: nil, values: self.defectValues()) }),
            ("importDocument", { _ = try await $0.repo.importDocument(projectId: self.projectId, tradeId: nil, kind: "plan", fileName: "a.pdf", data: self.pdf(10)) }),
            ("ensureMember", { try await $0.repo.ensureMember(projectId: self.projectId, userId: "u", role: "bauherr") }),
            ("deleteProject", { try await $0.repo.deleteProject(projectId: self.projectId) }),
        ]
        for (name, write) in writes {
            let before = try await state(failing)
            do {
                try await write(failing)
                XCTFail("\(name) should fail")
            } catch {
                XCTAssertEqual((error as? CaptureError).map { "\($0)" }?.hasPrefix("io"), true, name)
            }
            let after = try await state(failing)
            XCTAssertEqual(after, before, name)
        }
    }

    func testFailureAfterOtherWritesLeavesTheEarlierOnesIntact() async throws {
        let h = try await harness()
        _ = try await h.repo.recordStep(projectId: projectId, route: step, part: nil, status: .ok, values: [:])
        let before = try await state(h)
        let failing = LocalCaptureRepository(
            store: h.store, files: h.files, stamps: StampClock(deviceId: "dev-1", now: h.clock.wallClock, maxSeen: 0, last: 0),
            now: h.clock.wallClock, fixture: h.fixture, makeId: h.ids.generator, beforeCommit: { throw InjectedFailure() }
        )
        do {
            _ = try await failing.recordStep(projectId: projectId, route: step, part: nil, status: .defect, values: [:])
            XCTFail("expected a failure")
        } catch {}
        let after = try await state(h)
        XCTAssertEqual(after, before)
    }

    func testRefusalsWriteNothing() async throws {
        let h = try await harness()
        try await h.repo.discardDraft(draftId: "df_1")
        let before = try await state(h)
        await assertRefused(.draftDiscarded) {
            try await h.repo.addDraftPhoto(projectId: projectId, draftId: "df_1", jpeg: jpeg)
        }
        await assertRefused(.notPDF) {
            try await h.repo.importDocument(projectId: projectId, tradeId: nil, kind: "plan", fileName: "a.pdf", data: Data("x".utf8))
        }
        await assertRefused(.tooLarge) {
            try await h.repo.importDocument(projectId: projectId, tradeId: nil, kind: "plan", fileName: "a.pdf", data: pdf(52_428_801))
        }
        let after = try await state(h)
        XCTAssertEqual(after, before)
    }

    func testWriteRacingPurgeRefused() async throws {
        let h = try await harness()
        try await h.store.purge(projectId: projectId)
        let before = try await state(h)
        await assertRefused(.purged) {
            try await h.repo.recordStep(projectId: projectId, route: step, part: nil, status: .ok, values: [:])
        }
        await assertRefused(.purged) {
            try await h.repo.addStepPhoto(projectId: projectId, route: step, part: nil, jpeg: jpeg)
        }
        await assertRefused(.purged) {
            try await h.repo.addDraftPhoto(projectId: projectId, draftId: "df_1", jpeg: jpeg)
        }
        await assertRefused(.purged) {
            try await h.repo.saveDefect(projectId: projectId, draftId: "df_1", tradeId: "shell", stepKey: nil, values: defectValues())
        }
        await assertRefused(.purged) {
            try await h.repo.importDocument(projectId: projectId, tradeId: nil, kind: "plan", fileName: "a.pdf", data: pdf(10))
        }
        await assertRefused(.purged) {
            try await h.repo.ensureMember(projectId: projectId, userId: "u", role: "bauherr")
        }
        let after = try await state(h)
        XCTAssertEqual(after, before)
        XCTAssertEqual(after.files, [])
    }

    // MARK: - M9 actions (W4–W7)

    func testResolveMarksTheDefectAndTheSnapshotDropsIt() async throws {
        let h = try await harness()
        try await h.repo.resolveDefect(projectId: projectId, defectId: "defect-shell-crack", userId: "u1")
        let row = try await record(h, .defects, "defect-shell-crack")
        XCTAssertEqual(row.fields["status"], .string("resolved"))
        XCTAssertEqual(row.fields["resolvedBy"], .string("u1"))
        XCTAssertNotNil(row.fields["resolvedAt"])
        let ops = try await h.store.outbox()
        XCTAssertTrue(ops.contains { $0.rowId == "defect-shell-crack" })
        let repo = LocalRepository(store: h.store, fixture: h.fixture, clock: { Date(timeIntervalSince1970: 1_797_584_400) })
        let open = try await repo.defects()
        XCTAssertFalse(open.contains { $0.id == "defect-shell-crack" })
        let resolved = try await repo.resolvedDefects()
        let fixtureCount = try await MockRepository(data: h.fixture).resolvedDefects().count
        XCTAssertEqual(Int(resolved.count), Int(fixtureCount)! + 1)
    }

    /// MA-22c: „Behoben am“ is stored as given (an earlier day arrives as 12:00 Europe/Berlin).
    func testResolveStoresTheChosenTime() async throws {
        let h = try await harness()
        let noon = try XCTUnwrap(DefectResolve.time(day: Date(timeIntervalSince1970: 1_797_206_400), now: Date(timeIntervalSince1970: 1_797_584_400)))
        try await h.repo.resolveDefect(projectId: projectId, defectId: "defect-shell-crack", userId: "u1", at: noon)
        let row = try await record(h, .defects, "defect-shell-crack")
        XCTAssertEqual(row.fields["resolvedAt"], .string("2026-12-14T11:00:00Z"))
    }

    /// docs/ux-review-2-felder.md FE-7: with a photo the photo row (owner the defect), its upload and `resolvedPhotoId`
    /// are written together with the resolution.
    func testResolveWithAPhotoWritesPhotoUploadAndResolvedPhotoId() async throws {
        let h = try await harness()
        try await h.repo.resolveDefect(projectId: projectId, defectId: "defect-shell-crack", userId: "u1", at: nil, photo: jpeg)
        let all = try await ops(h)
        XCTAssertEqual(all, ["uploadFile /ph_1", "upsert photos/ph_1", "upsert defects/defect-shell-crack"])
        let photo = try await record(h, .photos, "ph_1")
        XCTAssertEqual(photo.fields["ownerTable"], .string("defects"))
        XCTAssertEqual(photo.fields["ownerId"], .string("defect-shell-crack"))
        let row = try await record(h, .defects, "defect-shell-crack")
        XCTAssertEqual(row.fields["status"], .string("resolved"))
        XCTAssertEqual(row.fields["resolvedPhotoId"], .string("ph_1"))
        let file = try h.files.resolve(relative: "projects/\(projectId)/photos/ph_1.jpg")
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
    }

    /// MA-16a: the craftsman's strokes write a second signatures row with role `craftsman`; empty strokes write none.
    func testSignOffWithACraftsmanWritesTwoSignatures() async throws {
        let h = try await harness()
        let export = try exported(h, createdAt: "2026-12-18T10:00:00Z")
        _ = try await h.repo.saveSignOff(
            projectId: projectId, inspectionId: "windows", strokes: signedStrokes(), craftsman: signedStrokes(),
            protocol: export)
        let all = try await ops(h)
        XCTAssertEqual(all.filter { $0.hasPrefix("upsert signatures/") }.count, 2)
        let craftsman = try await record(h, .signatures, "sg_2")
        XCTAssertEqual(craftsman.fields["role"], .string("craftsman"))
        XCTAssertEqual(craftsman.fields["inspectionId"], .string("windows"))
        XCTAssertEqual(craftsman.fields["signedAt"], .string("2026-12-18T10:00:00Z"))
        XCTAssertEqual(craftsman.fields["strokes"], StrokesDTO(w: 300, h: 100, strokes: [[10, 10.5, 100, 50]]).wire())

        let other = try await harness()
        _ = try await other.repo.saveSignOff(
            projectId: projectId, inspectionId: "windows", strokes: signedStrokes(),
            craftsman: SignatureStrokes(bounds: .zero), protocol: try exported(other, createdAt: "2026-12-18T10:00:00Z"))
        let none = try await ops(other)
        XCTAssertEqual(none.filter { $0.hasPrefix("upsert signatures/") }.count, 1)
    }

    func testQueueMailWritesAnOutgoingRowAndRefusesUnknownKinds() async throws {
        let h = try await harness()
        let id = try await h.repo.queueMail(projectId: projectId, kind: "offer-reminder", refId: "offer-lorenz", firmId: "firm-lorenz", userId: "u1")
        let row = try await record(h, .outgoing, id)
        XCTAssertEqual(row.fields["kind"], .string("offer-reminder"))
        XCTAssertEqual(row.fields["firmId"], .string("firm-lorenz"))
        XCTAssertEqual(row.fields["createdBy"], .string("u1"))
        do {
            _ = try await h.repo.queueMail(projectId: projectId, kind: "spam", refId: "x", firmId: "y", userId: nil)
            XCTFail("unknown kind")
        } catch {}
    }

    func testReadNotificationsAreNoLongerUnread() async throws {
        let h = try await harness()
        try await h.repo.markNotificationsRead(projectId: projectId, ids: ["notif-invoice-due", "nope"])
        let row = try await record(h, .notifications, "notif-invoice-due")
        XCTAssertNotNil(row.fields["readAt"])
        XCTAssertEqual(row.fields["unread"], .bool(false))
        let repo = LocalRepository(store: h.store, fixture: h.fixture)
        let unread = try await repo.notifications().flatMap(\.items).filter(\.unread).map(\.id)
        XCTAssertEqual(unread, ["notif-defect-overdue"])
    }

    func testAwardLeavesTheOthersOpenSetsTheTradeAndQueuesTheAwardMail() async throws {
        let h = try await harness()
        try await h.repo.awardOffer(projectId: projectId, offerId: "offer-wagner", userId: "u1")
        let wagner = try await record(h, .offers, "offer-wagner")
        XCTAssertEqual(wagner.fields["state"], .string("awarded"))
        let hahn = try await record(h, .offers, "offer-hahn")
        let lorenz = try await record(h, .offers, "offer-lorenz")
        let trade = try await record(h, .trades, "screed")
        XCTAssertNil(hahn.fields["state"])
        XCTAssertNil(lorenz.fields["state"])
        XCTAssertEqual(trade.fields["statusLabel"], .string("Beauftragt"))
        let mails = try await h.store.records(projectId: projectId, table: .outgoing)
        XCTAssertEqual(mails.map { $0.fields["kind"] }, [.string("award")])
        XCTAssertEqual(mails.first?.fields["firmId"], .string("firm-wagner"))
        // A later award of another offer reopens the earlier one.
        try await h.repo.awardOffer(projectId: projectId, offerId: "offer-hahn", userId: "u1")
        let reopened = try await record(h, .offers, "offer-wagner")
        let awarded = try await record(h, .offers, "offer-hahn")
        XCTAssertEqual(reopened.fields["state"], .string("open"))
        XCTAssertEqual(awarded.fields["state"], .string("awarded"))
    }

    func testUpdateDocumentSetsTradeAndKindAndRefusesUnknownKinds() async throws {
        let h = try await harness()
        try await h.repo.updateDocument(projectId: projectId, documentId: "doc-offer-wagner", tradeId: "tiles", kind: nil)
        try await h.repo.updateDocument(projectId: projectId, documentId: "doc-offer-wagner", tradeId: nil, kind: "contract")
        let row = try await record(h, .documents, "doc-offer-wagner")
        XCTAssertEqual(row.fields["tradeId"], .string("tiles"))
        XCTAssertEqual(row.fields["kind"], .string("contract"))
        do {
            try await h.repo.updateDocument(projectId: projectId, documentId: "doc-offer-wagner", tradeId: nil, kind: "spam")
            XCTFail("unknown kind")
        } catch {}
        do {
            try await h.repo.updateDocument(projectId: projectId, documentId: "nope", tradeId: "tiles", kind: nil)
            XCTFail("unknown document")
        } catch {}
    }

    // MARK: - M9 W9/W10 PdfCache

    private let pdf = Data("%PDF-1.4\n%test\n".utf8)

    func testPdfCacheUsesTheLocalFileAndNamesOnlyRecordsWithAFile() async throws {
        let h = try await harness()
        let id = try await h.repo.importDocument(projectId: projectId, tradeId: nil, kind: "offer", fileName: "a.pdf", data: pdf)
        let cache = PdfCache(store: h.store, files: h.files, remote: nil)
        let url = try await cache.file(.document, id)
        XCTAssertEqual(try url.map { try Data(contentsOf: $0) }, pdf)
        let hasFile = await cache.hasFile(.document, id)
        let fixtureHasFile = await cache.hasFile(.document, "doc-offer-wagner")
        XCTAssertTrue(hasFile)
        XCTAssertFalse(fixtureHasFile, "fixture documents have no file")
        let fixtureFile = try await cache.file(.document, "doc-offer-wagner")
        XCTAssertNil(fixtureFile)
        let repo = LocalRepository(store: h.store, fixture: h.fixture)
        let withFile = await repo.documentFiles()
        XCTAssertEqual(withFile, [id])
    }

    func testPdfCacheDownloadsAMissingFileAndChecksIt() async throws {
        let h = try await harness()
        let id = try await h.repo.importDocument(projectId: projectId, tradeId: nil, kind: "offer", fileName: "a.pdf", data: pdf)
        let target = try h.files.url(projectId: projectId, kind: .documents, id: id)
        try FileManager.default.removeItem(at: target)
        let gateway = FakeGateway()
        let cache = PdfCache(store: h.store, files: h.files, remote: gateway)
        gateway.files["pdfs/\(id)"] = Data("%PDF-other".utf8)
        let wrongHash = try await cache.file(.document, id)
        XCTAssertNil(wrongHash, "a file that does not match the record's SHA-256 is refused")
        gateway.files["pdfs/\(id)"] = pdf
        let url = try await cache.file(.document, id)
        XCTAssertEqual(url, target)
        XCTAssertEqual(try Data(contentsOf: target), pdf)
        gateway.setOnline(false)
        let again = try await cache.file(.document, id)
        XCTAssertEqual(again, target, "the kept file needs no second download")
    }

    func testPdfCacheFindsTheProtocolOfTheTrade() async throws {
        let h = try await harness()
        let cache = PdfCache(store: h.store, files: h.files, remote: nil)
        let before = await cache.hasFile(.signedProtocol, "carpentry")
        XCTAssertFalse(before)
        try await h.store.captureChanges(
            projectId: projectId,
            [(.protocols, "pr_1", ["inspectionId": .string("carpentry"), "fileId": .string("pr_1"), "createdAt": .string("2026-12-18T10:00:00Z")], false)],
            stamp: FieldStamp(at: 1, by: "dev-1"), hook: nil)
        try h.files.write(pdf, to: try h.files.url(projectId: projectId, kind: .protocols, id: "pr_1"))
        let after = await cache.hasFile(.signedProtocol, "carpentry")
        XCTAssertTrue(after)
        let url = try await cache.file(.signedProtocol, "carpentry")
        XCTAssertEqual(url?.lastPathComponent, "pr_1.pdf")
    }

    // MARK: - M9 S3

    func testWipeRemovesEveryCaptureAndSeedsTheFixtureAgain() async throws {
        let h = try await harness()
        let seeded = try await h.store.records(projectId: projectId, table: .steps).count
        let seededPhotos = try await h.store.records(projectId: projectId, table: .photos).map(\.id)
        _ = try await h.repo.recordStep(projectId: projectId, route: step, part: nil, status: .ok, values: [:])
        _ = try await h.repo.addStepPhoto(projectId: projectId, route: step, part: nil, jpeg: jpeg)
        try await h.store.setState("pref:weeklyDigest", "false")
        try await h.store.setState(StateKey.deviceId, "dev-1")
        let before = await h.store.dataVersion()
        try await h.store.wipe(fixture: h.fixture)
        h.files.deleteAll()

        let ops = try await h.store.outbox()
        XCTAssertTrue(ops.isEmpty)
        let steps = try await h.store.records(projectId: projectId, table: .steps).count
        XCTAssertEqual(steps, seeded)
        let photos = try await h.store.records(projectId: projectId, table: .photos)
        XCTAssertEqual(photos.map(\.id), seededPhotos, "only the fixture's own-point photos are seeded again")
        let pref = await h.store.state("pref:weeklyDigest")
        XCTAssertNil(pref)
        let device = await h.store.state(StateKey.deviceId)
        XCTAssertEqual(device, "dev-1")
        let after = await h.store.dataVersion()
        XCTAssertGreaterThan(after, before)
        XCTAssertFalse(FileManager.default.fileExists(atPath: h.files.root.appendingPathComponent("projects").path))
        let project = try await h.store.record(table: .projects, id: projectId)
        XCTAssertNotNil(project, "the fixture is seeded again")
    }
}
