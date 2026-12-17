import SwiftData
import XCTest
@testable import Baupilot

final class LocalRepositoryTests: XCTestCase {
    private let projectId = "musterweg-12"
    private let early = FieldStamp(at: 10, by: "device-a")
    private let late = FieldStamp(at: 20, by: "device-a")

    // MARK: - helpers

    private func fixtureData() throws -> Data {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json"))
        return try Data(contentsOf: url)
    }

    private func seededStore() async throws -> (LocalStore, LocalRepository, Data) {
        let fixture = try fixtureData()
        let store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: fixture)
        // The design day 18.12.2026, 10:00 in Berlin: today (M9 F1) is the fixture's `meta.now`.
        return (store, LocalRepository(store: store, fixture: fixture, clock: { Date(timeIntervalSince1970: 1_797_584_400) }), fixture)
    }

    private func mutatedFixture(_ change: (inout [String: WireJSON]) -> Void) throws -> Data {
        guard case var .object(root) = try WireJSON(data: fixtureData()) else { return Data() }
        change(&root)
        return WireJSON.object(root).data()
    }

    private func record(_ store: LocalStore, _ table: SyncSchema.Table, _ id: String) async throws -> SyncRecord {
        let found = try await store.record(table: table, id: id)
        return try XCTUnwrap(found)
    }

    /// Writes `changes` as a newer edit of an existing record.
    private func edit(
        _ store: LocalStore,
        _ table: SyncSchema.Table,
        _ id: String,
        _ changes: [String: WireJSON?],
        stamp: FieldStamp? = nil,
        deleted: Bool? = nil
    ) async throws {
        let current = try await record(store, table, id)
        try await store.apply(merged: FieldMerge.touch(current, changes: changes, stamp: stamp ?? late, deleted: deleted))
    }

    private func newRecord(
        _ table: SyncSchema.Table,
        _ id: String,
        fields: [String: WireJSON],
        sortKey: Int64 = 100
    ) -> SyncRecord {
        let stamps = Dictionary(uniqueKeysWithValues: fields.keys.map { ($0, early) })
        return SyncRecord(
            table: table, id: id, projectId: projectId, sortKey: sortKey,
            fields: fields, stamps: stamps, deleted: false
        )
    }

    private func defectFields(id: String, urgency: String = "soon") -> [String: WireJSON] {
        [
            "id": .string(id), "tradeId": .string("shell"), "trade": .string("Rohbau"),
            "title": .string("Neuer Mangel"), "deadline": .string("2026-12-30"),
            "deadlineLabel": .string("Frist 30.12.2026"), "dueLabel": .string("in 12 Tagen"),
            "urgency": .string(urgency), "meta": .string("Frist 30.12.2026"),
        ]
    }

    // MARK: - seeding and snapshot

    func testSeededSnapshotEqualsFixture() async throws {
        let (store, repo, fixture) = try await seededStore()
        let snapshot = try await store.snapshotData(fixture: fixture)
        XCTAssertEqual(try WireJSON(data: snapshot), try WireJSON(data: fixture))
        _ = try await AppData.load(from: repo)
        let skipped = await store.skippedRecords()
        XCTAssertEqual(skipped, 0)
    }

    func testSeederProducesTheD3Records() throws {
        let records = try FixtureSeeder.records(from: fixtureData())
        func ids(_ table: SyncSchema.Table) -> [String] { records.filter { $0.table == table }.map(\.id) }
        XCTAssertEqual(ids(.projects), ["musterweg-12"])
        XCTAssertEqual(ids(.trades).count, 11)
        // docs/kosten-endpreis.md: the demo's offers for the cost overview, its expenses and its budget.
        XCTAssertEqual(ids(.offers).count, 11)
        XCTAssertEqual(ids(.expenses).count, 5)
        XCTAssertEqual(ids(.budget), [FixtureSeeder.budgetRow])
        XCTAssertEqual(records.first { $0.table == .trades && $0.id == "earthworks" }?.fields["finalPriceCents"], .int(1_538_000))
        // docs/eigenleistung.md: Maler is the demo's Eigenleistung.
        XCTAssertEqual(records.first { $0.table == .trades && $0.id == "painting" }?.fields["selfPerformed"], .bool(true))
        XCTAssertEqual(records.first { $0.table == .trades && $0.id == "painting" }?.fields["materialEstimateCents"], .int(350_000))
        XCTAssertEqual(ids(.documents).count, 5)
        XCTAssertEqual(ids(.defects).count, 3)
        XCTAssertEqual(ids(.inspections).first, "earthworks")
        XCTAssertEqual(ids(.notifications).count, 5)
        XCTAssertTrue(records.allSatisfy { $0.projectId == projectId && $0.stamps.isEmpty && !$0.deleted })
        let trades = records.filter { $0.table == .trades }
        XCTAssertEqual(trades.map(\.sortKey), Array(0..<11).map(Int64.init))
        let notifications = records.filter { $0.table == .notifications }
        XCTAssertEqual(notifications.map(\.sortKey), Array(0..<5).map(Int64.init))
        XCTAssertEqual(notifications.first?.fields["group"], .string("Heute"))
        XCTAssertEqual(records.first { $0.table == .projects }?.sortKey, 0)
    }

    func testSeederRejectsARowWithoutAnId() throws {
        let broken = try mutatedFixture { root in
            guard case var .array(trades)? = root["trades"], case var .object(first)? = trades.first else { return }
            first["id"] = nil
            trades[0] = .object(first)
            root["trades"] = .array(trades)
        }
        XCTAssertThrowsError(try FixtureSeeder.records(from: broken)) { error in
            guard case RepositoryError.decoding = error else { return XCTFail("unexpected \(error)") }
        }
    }

    func testSeedingIsIdempotent() async throws {
        let (store, _, fixture) = try await seededStore()
        let before = try await store.records(projectId: projectId, table: .trades)
        try await store.seedIfNeeded(fixture: fixture)
        let after = try await store.records(projectId: projectId, table: .trades)
        XCTAssertEqual(before, after)
        XCTAssertEqual(before.count, 11)
        let sha = await store.state("seededFixtureSha")
        XCTAssertEqual(sha?.count, 64)
    }

    func testReseedingKeepsATouchedRecordAndReplacesAnUntouchedOne() async throws {
        let (store, _, _) = try await seededStore()
        try await edit(store, .trades, "earthworks", ["name": .string("Mein Aushub")])
        let changed = try mutatedFixture { root in
            guard case var .array(trades)? = root["trades"] else { return }
            for index in [0, 1] {
                guard case var .object(row) = trades[index] else { continue }
                row["name"] = .string("Neu \(index)")
                trades[index] = .object(row)
            }
            root["trades"] = .array(trades)
        }
        try await store.seedIfNeeded(fixture: changed)
        let touched = try await record(store, .trades, "earthworks")
        let untouched = try await record(store, .trades, "shell")
        XCTAssertEqual(touched.fields["name"], .string("Mein Aushub"))
        XCTAssertEqual(untouched.fields["name"], .string("Neu 1"))
    }

    func testReseedingInsertsAMissingRecord() async throws {
        let (store, _, fixture) = try await seededStore()
        try await store.purge(projectId: projectId)
        let missing = try await store.record(table: .trades, id: "shell")
        XCTAssertNil(missing)
        try await store.setState("seededFixtureSha", nil)
        try await store.seedIfNeeded(fixture: fixture)
        let restored = try await store.record(table: .trades, id: "shell")
        XCTAssertNotNil(restored)
    }

    func testUnparseableStampsCountAsTouched() async throws {
        let (store, _, _) = try await seededStore()
        try await store.corruptStamps(table: .trades, id: "earthworks")
        let changed = try mutatedFixture { root in
            guard case var .array(trades)? = root["trades"], case var .object(row) = trades[0] else { return }
            row["name"] = .string("Neu")
            trades[0] = .object(row)
            root["trades"] = .array(trades)
        }
        try await store.seedIfNeeded(fixture: changed)
        let fields = try await store.fieldsData(table: .trades, id: "earthworks")
        XCTAssertEqual(try WireJSON(data: fields), try WireJSON(data: seededFields("earthworks")))
    }

    private func seededFields(_ id: String) throws -> Data {
        let records = try FixtureSeeder.records(from: fixtureData())
        let match = try XCTUnwrap(records.first { $0.table == .trades && $0.id == id })
        return WireJSON.object(match.fields).data()
    }

    // MARK: - reads

    /// M9 F1: due texts count from today; on the design day they are the fixture's.
    func testDefectDueTextsCountFromToday() async throws {
        let (store, repo, fixture) = try await seededStore()
        let onDesignDay = try await repo.defects()
        XCTAssertEqual(onDesignDay.map(\.dueLabel), ["3 Tage überfällig", "noch 21 Tage", "noch 28 Tage"])
        // Four days later: 22.12.2026.
        let later = LocalRepository(store: store, fixture: fixture, clock: { Date(timeIntervalSince1970: 1_797_930_000) })
        let defects = try await later.defects()
        XCTAssertEqual(defects.map(\.dueLabel), ["7 Tage überfällig", "noch 17 Tage", "noch 24 Tage"])
        XCTAssertEqual(defects.map(\.urgency), ["late", "soon", "later"])
    }

    /// M9 F1: today is the clock's day in Berlin; `designNow` stays the fixture's day.
    func testNowIsTheClockDayInBerlin() async throws {
        let (store, _, fixture) = try await seededStore()
        // 23:30 UTC on New Year's Eve is already 1 January in Berlin.
        let late = LocalRepository(store: store, fixture: fixture, clock: { Date(timeIntervalSince1970: 1_798_759_800) })
        let day = DateFormatter()
        day.calendar = Calendar(identifier: .gregorian)
        day.timeZone = TimeZone(identifier: "Europe/Berlin")
        day.locale = Locale(identifier: "en_US_POSIX")
        day.dateFormat = "yyyy-MM-dd"
        let today = try await late.now()
        XCTAssertEqual(day.string(from: today), "2027-01-01")
        let now = try await late.designNow()
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(identifier: "Europe/Berlin")
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        XCTAssertEqual(formatter.string(from: now), "2026-12-18")
    }

    func testRemoteEditShowsInTheReads() async throws {
        let (store, repo, _) = try await seededStore()
        let before = try await repo.trades()
        try await edit(store, .trades, "shell", ["name": .string("Rohbau neu")])
        let after = try await repo.trades()
        XCTAssertEqual(before.first { $0.id == "shell" }?.name, "Rohbau")
        XCTAssertEqual(after.first { $0.id == "shell" }?.name, "Rohbau neu")
        XCTAssertEqual(after.count, before.count)
    }

    func testMalformedRemoteDefectIsSkippedAndCountedThenUnskipped() async throws {
        let (store, repo, _) = try await seededStore()
        let base = try await repo.defects().count
        try await store.apply(merged: newRecord(.defects, "defect-bad", fields: defectFields(id: "defect-bad", urgency: "never")))
        var broken = defectFields(id: "defect-broken")
        broken["title"] = nil
        try await store.apply(merged: newRecord(.defects, "defect-broken", fields: broken, sortKey: 101))

        let skippedDefects = try await repo.defects()
        let skipped = await repo.skippedRecords()
        XCTAssertEqual(skippedDefects.count, base)
        XCTAssertEqual(skipped, 2)

        try await edit(store, .defects, "defect-bad", ["urgency": .string("later")])
        let defects = try await repo.defects()
        let remaining = await repo.skippedRecords()
        XCTAssertEqual(defects.count, base + 1)
        XCTAssertEqual(defects.last?.id, "defect-bad")
        XCTAssertEqual(remaining, 1)
    }

    func testStrictDecodingIgnoresUnknownRemoteColumns() async throws {
        let (store, repo, _) = try await seededStore()
        var fields = defectFields(id: "defect-extra")
        fields["stepKey"] = .string("windows/element/e1/step/1")
        fields["origin"] = .string("app")
        fields["notAColumn"] = .string("x")
        try await store.apply(merged: newRecord(.defects, "defect-extra", fields: fields))
        let defects = try await repo.defects()
        let skipped = await repo.skippedRecords()
        XCTAssertTrue(defects.contains { $0.id == "defect-extra" })
        XCTAssertEqual(skipped, 0)
    }

    func testIosNullFallsBackToAndroidText() async throws {
        let (store, repo, _) = try await seededStore()
        let meta: WireJSON = .object(["ios": .null, "android": .string("PDF · 10.12.2026")])
        try await edit(store, .offers, "offer-wagner", ["meta": meta])
        let offers = try await repo.offers(tradeId: nil)
        XCTAssertEqual(offers.first { $0.id == "offer-wagner" }?.meta.value, "PDF · 10.12.2026")
        let skipped = await repo.skippedRecords()
        XCTAssertEqual(skipped, 0)
    }

    func testBothPlatformsNullSkipsTheRecord() async throws {
        let (store, repo, _) = try await seededStore()
        let before = try await repo.offers(tradeId: nil).count
        try await edit(store, .offers, "offer-wagner", ["meta": .object(["ios": .null, "android": .null])])
        let offers = try await repo.offers(tradeId: nil)
        let skipped = await repo.skippedRecords()
        XCTAssertEqual(offers.count, before - 1)
        XCTAssertEqual(skipped, 1)
    }

    func testTombstonedDefectDisappears() async throws {
        let (store, repo, _) = try await seededStore()
        let before = try await repo.defects()
        try await edit(store, .defects, "defect-shell-crack", [:], deleted: true)
        let after = try await repo.defects()
        XCTAssertEqual(after.count, before.count - 1)
        XCTAssertFalse(after.contains { $0.id == "defect-shell-crack" })
        let skipped = await repo.skippedRecords()
        XCTAssertEqual(skipped, 0)
    }

    func testDeletedOfferDropsComparison() async throws {
        let (store, repo, _) = try await seededStore()
        let before = try await repo.comparison(tradeId: "screed")
        XCTAssertNotNil(before)
        try await edit(store, .offers, "offer-hahn", [:], deleted: true)
        let after = try await repo.comparison(tradeId: "screed")
        XCTAssertNil(after)
        _ = try await AppData.load(from: repo)
    }

    func testImportedDocumentRaisesItsKindsCount() async throws {
        let (store, repo, _) = try await seededStore()
        let base = try await repo.documents()
        let fields: [String: WireJSON] = [
            "id": .string("doc-import-1"), "kind": .string("contract"), "title": .string("Vertrag.pdf"),
            "meta": .string("Import · 18.12."), "origin": .string("import"), "fileId": .string("f1"),
        ]
        try await store.apply(merged: newRecord(.documents, "doc-import-1", fields: fields))
        let documents = try await repo.documents()
        XCTAssertEqual(documents.counts.all, base.counts.all + 1)
        XCTAssertEqual(documents.counts.contract, base.counts.contract + 1)
        XCTAssertEqual(documents.counts.offer, base.counts.offer)
        XCTAssertEqual(documents.counts.trades, base.counts.trades)
        XCTAssertEqual(documents.categories.first { $0.kind == "contract" }?.count, String(base.counts.contract + 1))
        XCTAssertEqual(documents.items.count, base.items.count + 1)
    }

    func testUnknownDocumentKindAndThinViewerAreSkipped() async throws {
        let (store, repo, _) = try await seededStore()
        let base = try await repo.documents().items.count
        let weird: [String: WireJSON] = [
            "id": .string("doc-weird"), "kind": .string("memo"), "title": .string("x"), "meta": .string("y"),
        ]
        try await store.apply(merged: newRecord(.documents, "doc-weird", fields: weird))
        let items = try await repo.documents().items
        let skipped = await repo.skippedRecords()
        XCTAssertEqual(items.count, base)
        XCTAssertEqual(skipped, 1)
    }

    func testNotificationWithoutGroupIsSkippedAndGroupedOnesAreGrouped() async throws {
        let (store, repo, _) = try await seededStore()
        let item: [String: WireJSON] = [
            "id": .string("n-new"), "kind": .string("frist"), "title": .string("T"), "text": .string("X"),
            "when": .string("09:00"), "unread": .bool(true), "target": .string("defects"),
        ]
        try await store.apply(merged: newRecord(.notifications, "n-new", fields: item))
        let ungrouped = try await repo.notifications().flatMap(\.items)
        let skipped = await repo.skippedRecords()
        XCTAssertFalse(ungrouped.contains { $0.id == "n-new" })
        XCTAssertEqual(skipped, 1)

        try await edit(store, .notifications, "n-new", ["group": .string("Heute")])
        let groups = try await repo.notifications()
        XCTAssertEqual(groups.first { $0.title == "Heute" }?.items.last?.id, "n-new")
    }

    func testTradeWithDetailButNoStatusLabelIsSkippedAndPhaseTradeStandsIn() async throws {
        let (store, repo, _) = try await seededStore()
        let detail: WireJSON = .object([
            "phaseLabel": .string("x"), "facts": .array([]), "offersSummary": .string("y"),
        ])
        try await edit(store, .trades, "windows", ["detail": detail])
        let trades = try await repo.trades()
        XCTAssertEqual(trades.last?.id, "windows")
        XCTAssertNil(trades.last?.detail)
        XCTAssertEqual(trades.filter { $0.id == "windows" }.count, 1)
        let skipped = await repo.skippedRecords()
        XCTAssertEqual(skipped, 1)
    }

    func testOverviewRowOfAProtocolTradeFallsBackToTheFixtureRow() async throws {
        let (store, repo, _) = try await seededStore()
        try await edit(store, .inspections, "shell", ["status": .string("planned")])
        let overview = try await repo.inspectionSlice(InspectionOverview.self, at: ["overview"])
        XCTAssertEqual(overview.rows.first { $0.tradeId == "shell" }?.status, "reserved")
        XCTAssertEqual(overview.rows.count, 10)
    }

    func testOverviewRowWithAMalformedRouteIsSkipped() async throws {
        let (store, repo, _) = try await seededStore()
        try await edit(store, .inspections, "roofing", ["route": .string("nowhere//")])
        let overview = try await repo.inspectionSlice(InspectionOverview.self, at: ["overview"])
        let skipped = await repo.skippedRecords()
        XCTAssertFalse(overview.rows.contains { $0.tradeId == "roofing" })
        XCTAssertEqual(skipped, 1)
    }

    func testProjectIdIsTheRecordIdAndAPhaseWithoutTradeFallsBack() async throws {
        let (store, repo, _) = try await seededStore()
        let phase: WireJSON = .object([
            "current": .int(2), "total": .int(11), "tradeId": .string("nobody"), "progressPercent": .int(10),
        ])
        try await edit(store, .projects, projectId, ["id": .string("hijack"), "phase": phase])
        let project = try await repo.project()
        XCTAssertEqual(project.id, projectId)
        XCTAssertEqual(project.phase.tradeId, "windows")
    }

    func testWithoutAProjectRecordTheFixtureProjectIsServed() async throws {
        let fixture = try fixtureData()
        let store = try LocalStore.make(inMemory: true, url: nil)
        let repo = LocalRepository(store: store, fixture: fixture)
        let project = try await repo.project()
        let trades = try await repo.trades()
        XCTAssertEqual(project.id, projectId)
        XCTAssertEqual(trades.map(\.id), ["windows"])
    }

    func testSnapshotIsCachedPerWriteAndRefreshedAfterOne() async throws {
        let (store, repo, fixture) = try await seededStore()
        let first = try await store.snapshotData(fixture: fixture)
        let second = try await store.snapshotData(fixture: fixture)
        XCTAssertEqual(first, second)
        let version = await repo.dataVersion()
        try await edit(store, .trades, "shell", ["name": .string("Rohbau neu")])
        let third = try await store.snapshotData(fixture: fixture)
        XCTAssertNotEqual(first, third)
        let bumped = await repo.dataVersion()
        XCTAssertEqual(bumped, version + 1)
    }
}

extension LocalStore {
    /// Test hook: overwrites the stamps of one record with bytes that are not a stamp map.
    func corruptStamps(table: SyncSchema.Table, id: String) throws {
        let key = "\(table.rawValue)/\(id)"
        let found = try modelContext.fetch(FetchDescriptor<RecordEntity>(predicate: #Predicate { $0.key == key }))
        found.first?.stamps = Data("not json".utf8)
        try modelContext.save()
    }

    /// Test hook: the stored `fields` bytes of one record.
    func fieldsData(table: SyncSchema.Table, id: String) throws -> Data {
        let key = "\(table.rawValue)/\(id)"
        let found = try modelContext.fetch(FetchDescriptor<RecordEntity>(predicate: #Predicate { $0.key == key }))
        return try XCTUnwrap(found.first).fields
    }
}
