import XCTest
@testable import Baupilot

/// docs/ux-review-3.md „Tests (mindestens)“, iOS: UX3-2 (Bericht), UX3-5 (Heizplan, Druckprobe), UX3-11 (Foto ansehen).
final class UXReview3Tests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_797_584_400)

    private func day(_ iso: String) -> Date { ISO8601DateFormatter().date(from: iso)! }

    // MARK: - UX3-2 Bericht „Behobene Mängel“

    private var rows: [ResolvedDefectRow] {
        [
            ResolvedDefectRow(
                title: "Fuge offen", meta: "Fliesen · Fliesen Kaya", resolvedAt: day("2026-12-10T09:00:00Z"), photoId: "ph_1",
                tradeId: "tiles", reportedAt: day("2026-12-01T09:00:00Z")),
            ResolvedDefectRow(
                title: "Ortgang links nicht verklebt", meta: "Dach · Dachbau Huber", resolvedAt: day("2026-12-12T09:00:00Z"),
                photoId: nil, tradeId: "roof"),
            ResolvedDefectRow(
                title: "Kante beschädigt", meta: "Fliesen · Fliesen Kaya", resolvedAt: day("2026-12-14T09:00:00Z"), photoId: "ph_2",
                tradeId: "tiles"),
        ]
    }

    func testTheReportShowsOnlyTheTradesDefectsNewestFirstWithKnownDatesAndPresentPhotos() {
        let report = ResolvedReport.make(
            tradeId: "tiles", tradeName: "Fliesen", address: "Musterweg 12", rows: rows, now: now, hasPhoto: { $0 == "ph_1" })
        XCTAssertEqual(report.title, "Behobene Mängel")
        XCTAssertEqual(report.subtitle, "Fliesen · Musterweg 12")
        XCTAssertTrue(report.created.hasPrefix("Erstellt am "))
        XCTAssertEqual(report.items.map(\.title), ["Kante beschädigt", "Fuge offen"])
        XCTAssertEqual(report.items.map(\.line), ["Fliesen · Fliesen Kaya", "Fliesen · Fliesen Kaya"])
        // „Gemeldet am“ only with a known capture date.
        XCTAssertEqual(report.items.map(\.reported), [nil, "Gemeldet am 01.12.2026"])
        XCTAssertEqual(report.items.map(\.resolved), ["Behoben am 14.12.2026", "Behoben am 10.12.2026"])
        // A photo only when its file is on the device.
        XCTAssertEqual(report.items.map(\.photo), [nil, "ph_1"])
    }

    func testTheReportTradesFollowThePhasesAndAChoiceIsNeededForTwo() {
        XCTAssertEqual(ResolvedReport.trades(rows, tradeOrder: ["shell", "roof", "windows", "tiles"]), ["roof", "tiles"])
        XCTAssertEqual(ResolvedReport.trades([], tradeOrder: ["roof"]), [])
        XCTAssertEqual(ResolvedReport.trades(Array(rows.prefix(1)), tradeOrder: ["roof", "tiles"]), ["tiles"])
    }

    /// Demo (as Android): the prototype rows of 44 fill up to the counted total, with their trades and days, no capture
    /// date, no photo; a created project (total = its own) gets none.
    func testTheDemoReportUsesThePrototypeRowsUpToTheCount() {
        XCTAssertEqual(ResolvedReport.demoTrades, ["windows", "plumbing", "electrical", "shell", "roofing", "windows"])
        let demo = ResolvedReport.entries(live: [], total: 3)
        XCTAssertEqual(demo.map(\.title), ["Kratzer am Fensterrahmen", "Silikonfuge offen", "Abdeckung fehlt"])
        XCTAssertEqual(demo.map(\.tradeId), ["windows", "plumbing", "electrical"])
        XCTAssertEqual(demo.first?.meta, "F3 · Kind · Fensterbau Weber")
        XCTAssertTrue(demo.allSatisfy { $0.reportedAt == nil && $0.photoId == nil })
        XCTAssertEqual(ResolvedReport.trades(demo, tradeOrder: ["shell", "windows", "electrical", "plumbing", "screed"]),
                       ["windows", "electrical", "plumbing"])
        let report = ResolvedReport.make(tradeId: "windows", tradeName: "Fenster & Türen", address: "", rows: demo, now: now)
        XCTAssertEqual(report.items.map(\.resolved), ["Behoben am 14.12.2026"])
        XCTAssertEqual(report.items.map(\.reported), [nil])
        let all = ResolvedReport.entries(live: [], total: 12)
        XCTAssertEqual(all.count, 6)
        XCTAssertEqual(
            ResolvedReport.make(tradeId: "windows", tradeName: "", address: "", rows: all, now: now).items.map(\.resolved),
            ["Behoben am 14.12.2026", "Behoben am 20.11.2026"])
        // A defect resolved in the app counts first.
        let live = Array(rows.prefix(1))
        XCTAssertEqual(ResolvedReport.entries(live: live, total: 4).map(\.tradeId), ["tiles", "windows", "plumbing", "electrical"])
        XCTAssertEqual(ResolvedReport.entries(live: live, total: 1), live)
    }

    func testTheReportPdfCarriesTheTextsAndNoLegalStatement() throws {
        let report = ResolvedReport.make(tradeId: "tiles", tradeName: "Fliesen", address: "Musterweg 12", rows: rows, now: now)
        let pdf = ProtocolPDFWriter.resolvedReport(report)
        XCTAssertEqual(pdf, ProtocolPDFWriter.resolvedReport(report), "deterministic")
        let text = try XCTUnwrap(String(data: pdf, encoding: .isoLatin1))
        XCTAssertTrue(text.hasPrefix("%PDF-1.4"))
        for line in ["(Behobene Mängel)", "(Fliesen \u{B7} Musterweg 12)", "(Kante beschädigt)", "(Fuge offen)",
                     "(Gemeldet am 01.12.2026)", "(Behoben am 14.12.2026)", "(Seite 1/1)"] {
            XCTAssertTrue(text.contains(line), line)
        }
        XCTAssertEqual(text.components(separatedBy: "(Gemeldet am").count - 1, 1)
        XCTAssertFalse(text.contains("Ortgang"))
        XCTAssertFalse(text.contains("Abnahme"))
    }

    /// The store gives the trade and the capture time; reading for the report writes nothing (no protocol changes).
    func testResolvedRowsCarryTradeAndCaptureTimeAndTheReportWritesNothing() async throws {
        let (store, projects, capture, _) = try await created()
        let form = DefectFormValues(
            severity: 1, deadlineIndex: 0, deadlineText: "Fr, 15.01.2027", notify: false, description: "Fuge offen",
            title: "Fuge offen", responsible: "")
        let id = try await capture.saveDefect(projectId: "pnew", draftId: "df_1", tradeId: "tiles", stepKey: nil, values: form)
        try await capture.resolveDefect(projectId: "pnew", defectId: id, userId: nil, at: now, photo: nil)
        let before = (try await store.outbox(), try await store.records(projectId: "pnew", table: .protocols))
        let rows = try await projects.resolvedDefects(projectId: "pnew")
        XCTAssertEqual(rows.map(\.title), ["Fuge offen"])
        XCTAssertEqual(rows.first?.tradeId, "tiles")
        XCTAssertEqual(rows.first?.reportedAt, now)
        _ = ProtocolPDFWriter.resolvedReport(ResolvedReport.make(tradeId: "tiles", tradeName: "Fliesen", address: "", rows: rows, now: now))
        let after = (try await store.outbox(), try await store.records(projectId: "pnew", table: .protocols))
        XCTAssertEqual(before.0, after.0)
        XCTAssertEqual(before.1, after.1)
    }

    // MARK: - UX3-5 Druckprobe

    func testThePressureStepsKeepTheTimeAndTheHeatingStepAsksForThePlan() throws {
        let lists = try ProjectChecklists.bundled()
        let pressure = try XCTUnwrap(lists.trades["plumbing"]?.first { $0.id == "pressure" })
        XCTAssertEqual(pressure.steps.compactMap { $0.measure?.time }, [true, true])
        let heating = try XCTUnwrap(lists.trades["screed"]?.first { $0.id == "heating" })
        XCTAssertEqual(heating.steps[0].document, StepDocumentSpec(label: "Heizplan", kind: "plan"))
        XCTAssertEqual(lists.trades.values.flatMap { $0.flatMap(\.steps) }.compactMap(\.document).count, 1)
    }

    func testMeasuredAtIsSetChangedKeptAndCleared() {
        let first = StoredMeasure.values(
            measured: "10.0", target: nil, unit: "bar", before: .none, time: true, now: day("2026-12-30T09:02:00Z"))
        XCTAssertEqual(first["measuredAt"], .string("2026-12-30T09:02:00Z"))
        let stored = StoredMeasure(first)
        // The same value again keeps the time.
        XCTAssertNil(StoredMeasure.values(
            measured: "10.0", target: nil, unit: "bar", before: stored, time: true, now: day("2026-12-30T10:00:00Z"))["measuredAt"])
        XCTAssertEqual(StoredMeasure.values(
            measured: "9.8", target: nil, unit: "bar", before: stored, time: true, now: day("2026-12-30T10:00:00Z"))["measuredAt"],
            .string("2026-12-30T10:00:00Z"))
        XCTAssertEqual(StoredMeasure.values(measured: nil, target: nil, unit: "bar", before: stored, time: true)["measuredAt"], .null)
        // Steps without `time` never write it.
        XCTAssertNil(StoredMeasure.values(measured: "1.4", target: nil, unit: "%", before: .none)["measuredAt"])
    }

    func testTheDoneRowAndTheProtocolShowTheReadingTime() {
        let stored = StoredMeasure(measured: "10.0", unit: "bar", measuredAt: "2026-12-30T09:02:00Z")
        XCTAssertEqual(stored.summary("bar"), "10,0 bar · 10:02 Uhr")
        XCTAssertEqual(stored.protocolText("bar"), "10,0 bar · 30.12.2026, 10:02 Uhr")
        XCTAssertEqual(StoredMeasure(measured: "10.0", unit: "bar").summary("bar"), "10,0 bar")
    }

    // MARK: - UX3-5 Heizplan

    private var files: FileStore?

    private func created() async throws -> (LocalStore, LocalProjects, LocalCaptureRepository, LocalRepository) {
        let fixture = try Data(contentsOf: XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json")))
        let store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: fixture)
        let now = now
        let projects = LocalProjects(
            store: store, stamps: StampClock(deviceId: "device", now: { now }, maxSeen: 0, last: 0), fixture: fixture)
        try await projects.create(
            projectId: "pnew", project: NewProject(name: "Haus", address: "Weg 1", constructionStart: "März 2026", construction: "Massiv"),
            userId: "user", role: "bauherr")
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        addTeardownBlock { try? FileManager.default.removeItem(at: root) }
        let files = FileStore(root: root)
        try files.prepareRoot()
        self.files = files
        let capture = LocalCaptureRepository(
            store: store, files: files, stamps: StampClock(deviceId: "device", now: { now }, maxSeen: 0, last: 10), now: { now },
            fixture: fixture)
        return (store, projects, capture, LocalRepository(store: store, fixture: fixture, clock: { now }))
    }

    private let heating = AppRoute.inspectionStep(tradeId: "screed", elementId: "heating", step: 1)

    func testTheHeatingPlanIsLinkedOpenedAndGoneWhenDeleted() async throws {
        let (store, _, capture, repository) = try await created()
        let empty = try await AppData.load(from: repository)
        var document = try XCTUnwrap(empty.inspectionSteps[heating]?.document)
        XCTAssertNil(document.linked)
        XCTAssertEqual(document.addLabel, "Heizplan hinzufügen")
        XCTAssertFalse(document.locked)

        let pdf = Data("%PDF-1.4\n%%EOF".utf8)
        let id = try await capture.importDocument(projectId: "pnew", tradeId: "screed", kind: "plan", fileName: "Heizplan", data: pdf)
        _ = try await capture.recordStep(projectId: "pnew", route: heating, part: nil, status: nil, values: ["documentId": .string(id)])
        let data = try await AppData.load(from: repository)
        document = try XCTUnwrap(data.inspectionSteps[heating]?.document)
        XCTAssertEqual(document.linked?.id, id)
        XCTAssertEqual(document.linked?.title, "Heizplan")
        // Filed under Dokumente as a plan of Estrich; the step's status is untouched.
        let items = try await repository.documents().items
        let item = try XCTUnwrap(items.first { $0.id == id })
        XCTAssertEqual(item.kind, "plan")
        XCTAssertEqual(item.tradeId, "screed")
        let stepId = StepKeys.recordId(projectId: "pnew", stepKey: try XCTUnwrap(StepKeys.of(heating)))
        let stepRecord = try await store.record(table: .steps, id: stepId)
        let step = try XCTUnwrap(stepRecord)
        guard case let .object(values)? = step.fields["values"] else { return XCTFail("\(step.fields)") }
        XCTAssertEqual(values["documentId"], .string(id))
        XCTAssertTrue(step.fields["status"] == nil || step.fields["status"] == .null, "\(String(describing: step.fields["status"]))")

        // Deleted (as a pull applies it): the add button again.
        let documentRecord = try await store.record(table: .documents, id: id)
        let record = try XCTUnwrap(documentRecord)
        _ = try await store.apply(merged: SyncRecord(
            table: record.table, id: record.id, projectId: record.projectId, sortKey: record.sortKey, fields: record.fields,
            stamps: record.stamps, deleted: true))
        let gone = try await AppData.load(from: repository)
        XCTAssertNil(gone.inspectionSteps[heating]?.document?.linked)
    }

    func testAfterTheSignOffTheHeatingPlanCanOnlyBeViewed() async throws {
        let (_, _, capture, repository) = try await created()
        _ = try await capture.recordStep(projectId: "pnew", route: heating, part: nil, status: .ok, values: [:])
        let data = try await AppData.load(from: repository)
        let signOff = try XCTUnwrap(data.signOffs["screed"])
        var strokes = SignatureStrokes(bounds: CGRect(x: 0, y: 0, width: 10, height: 10))
        strokes.begin(at: CGPoint(x: 1, y: 1))
        strokes.extend(to: CGPoint(x: 5, y: 5))
        strokes.end()
        let files = try XCTUnwrap(files)
        let now = now
        let exported = try ProtocolExporter.export(
            signOff: signOff, project: try await repository.project(), tradeName: "Estrich", strokes: strokes, clock: { now },
            files: files)
        _ = try await capture.saveSignOff(projectId: "pnew", inspectionId: "screed", strokes: strokes, protocol: exported)
        let signed = try await AppData.load(from: repository)
        XCTAssertEqual(signed.inspectionSteps[heating]?.document?.locked, true)
    }

    // MARK: - UX3-11 Foto ansehen

    func testTheViewerCountsPagesAndNamesItsPhotos() {
        let content = PhotoViewerContent(files: [nil, URL(fileURLWithPath: "/x.jpg"), nil], index: 1, title: "Riss", sub: "s")
        XCTAssertEqual(content.photos, [.missing, .file(URL(fileURLWithPath: "/x.jpg")), .missing])
        XCTAssertEqual(content.index, 1)
        XCTAssertEqual(PhotoViewerContent(files: [nil], index: 5, title: "", sub: "").index, 0)
        XCTAssertEqual(PhotoViewerCopy.counter(1, 1), "Foto 1 von 1")
        XCTAssertEqual(PhotoViewerCopy.label(2, 3, "Riss"), "Foto 2 von 3: Riss")
        XCTAssertEqual(PhotoViewerCopy.step(0, by: 1, count: 3), 1)
        XCTAssertEqual(PhotoViewerCopy.step(2, by: 1, count: 3), 2)
        XCTAssertEqual(PhotoViewerCopy.step(0, by: -1, count: 3), 0)
        XCTAssertEqual(PhotoViewerCopy.next, "Nächstes Foto")
        XCTAssertEqual(PhotoViewerCopy.previous, "Vorheriges Foto")
    }

    func testEachEntryNamesItsKindAndTrade() {
        let names = ["roof": "Dachdecker"]
        let cases: [(PhotoRequest.Kind, String)] = [
            (.defect, "Foto vom Mangel · Dachdecker"), (.resolution, "Foto der Behebung · Dachdecker"),
            (.step, "Foto zum Prüfschritt · Dachdecker"), (.ownPoint, "Foto zum Prüfpunkt · Dachdecker"),
        ]
        for (kind, sub) in cases {
            let content = PhotoRequest(files: [nil, nil], index: 1, title: "Ortgang", kind: kind, tradeId: "roof").content(tradeNames: names)
            XCTAssertEqual(content.sub, sub)
            XCTAssertEqual(content.index, 1)
            XCTAssertEqual(content.title, "Ortgang")
        }
        XCTAssertEqual(
            PhotoRequest(photos: [.missing], index: 0, title: "", kind: .resolution, tradeName: "Dachdecker").content(tradeNames: [:]).sub,
            "Foto der Behebung · Dachdecker")
    }
}
