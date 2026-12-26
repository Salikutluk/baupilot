import XCTest
@testable import Baupilot

extension LocalStore {
    /// Queues an op of any kind, for tests that need an op the capture code would write.
    func appendOp(kind: OutboxKind, table: String, rowId: String, projectId: String, payload: Data?) throws {
        _ = try write { try appendOpInTransaction(kind: kind, table: table, rowId: rowId, projectId: projectId, payload: payload) }
    }
}

/// Everything one test needs: a seeded in-memory store, a fake gateway and a file root.
private final class Harness: @unchecked Sendable {
    let store: LocalStore
    let gateway = FakeGateway()
    let files: FileStore
    let root: URL
    let wallClock = FakeWallClock(millis: 1_767_225_600_000)
    let stampClock: StampClock
    let projectId: String

    init(store: LocalStore, root: URL, projectId: String) {
        self.store = store
        self.root = root
        self.files = FileStore(root: root)
        self.projectId = projectId
        self.stampClock = StampClock(deviceId: "devA", now: wallClock.wallClock, maxSeen: 0, last: 0)
    }

    deinit { try? FileManager.default.removeItem(at: root) }

    static func make() async throws -> Harness {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json"))
        let store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: Data(contentsOf: url))
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("sync-engine-\(UUID().uuidString)")
        let projectIds = try await store.localProjectIds()
        let projectId = try XCTUnwrap(projectIds.first)
        return Harness(store: store, root: root, projectId: projectId)
    }

    func engine(
        role: String? = "bauherr", session: SessionState? = nil, configured: Bool = true, pageSize: Int = 100
    ) -> SyncEngine {
        SyncEngine(
            store: store, gateway: configured ? gateway : nil,
            session: session ?? SessionState(userId: "user", role: role),
            clock: stampClock, files: files, queries: FakePullQueries(), pageSize: pageSize
        )
    }

    func record(_ table: SyncSchema.Table, _ id: String) async throws -> SyncRecord {
        let stored = try await store.record(table: table, id: id)
        return try XCTUnwrap(stored)
    }

    func tradeIds() async throws -> [String] {
        try await store.records(projectId: projectId, table: .trades).map(\.id)
    }

    /// A local edit of one field with a fresh stamp, queued like the repository does.
    func edit(_ table: SyncSchema.Table, _ id: String, _ key: String, _ value: String) async throws {
        let current = try await record(table, id)
        let touched = FieldMerge.touch(current, changes: [key: .string(value)], stamp: await stampClock.next())
        try await store.apply(merged: touched)
        try await store.enqueueUpsert(table: table, rowId: id, projectId: current.projectId)
    }

    func putRemoteProject() async throws {
        gateway.put(try await record(.projects, projectId))
    }

    func text(_ record: SyncRecord, _ key: String) -> String? {
        if case let .string(value)? = record.fields[key] { return value }
        return nil
    }

    func defect(_ id: String, extra: [String: WireJSON] = [:], stamps: [String: FieldStamp] = [:]) -> SyncRecord {
        SyncRecord(
            table: .defects, id: id, projectId: projectId, sortKey: 0,
            fields: ["id": .string(id), "title": .string("Title \(id)")].merging(extra) { $1 },
            stamps: stamps, deleted: false
        )
    }

    func defectIds(prefix: String) async throws -> Set<String> {
        Set(try await store.records(projectId: projectId, table: .defects).map(\.id).filter { $0.hasPrefix(prefix) })
    }

    func uploadOp(fileId: String, path: String) async throws {
        let payload = WireJSON.object([
            "bucket": .string("photos"), "fileId": .string(fileId), "path": .string(path),
            "name": .string("\(projectId)/photos/\(fileId).jpg"), "mime": .string("image/jpeg"), "sha256": .string("x"),
        ])
        try await store.appendOp(kind: .uploadFile, table: "", rowId: fileId, projectId: projectId, payload: payload.data())
    }

    func knownFlag() async -> String? { await store.state("known:\(projectId)") }
}

/// A counter shared with a `@Sendable` hook.
private final class Counter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    func next() -> Int {
        lock.lock(); defer { lock.unlock() }
        value += 1
        return value
    }
}

final class SyncEngineTests: XCTestCase {
    // MARK: - push

    func testPushSendsMergedRowAndClearsOp() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        let id = try await h.tradeIds()[0]
        try await h.edit(.trades, id, "statusLabel", "Fertig")

        let outcome = await h.engine().drain()

        XCTAssertEqual(outcome, .done(pushed: 1, pulled: 0, failed: 0, parked: 0))
        XCTAssertEqual(h.gateway.record(.trades, id)?.fields["statusLabel"], .string("Fertig"))
        let ops = try await h.store.outbox()
        XCTAssertTrue(ops.isEmpty)
        let known = await h.knownFlag()
        XCTAssertEqual(known, "1")
    }

    /// S2: with the `merge-row` Function the server merges; the engine neither reads nor writes the row itself.
    func testPushUsesTheServerMergeWhenAvailable() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        let id = try await h.tradeIds()[0]
        let base = try await h.record(.trades, id)
        h.gateway.put(FieldMerge.touch(base, changes: ["statusLabel": .string("Remote")], stamp: FieldStamp(at: 50, by: "devB")))
        try await h.edit(.trades, id, "weekLabel", "KW 12")

        let outcome = await h.engine().drain()

        XCTAssertEqual(outcome, .done(pushed: 1, pulled: 0, failed: 0, parked: 0))
        XCTAssertTrue(h.gateway.calls.contains("mergeRow:trades/\(id)"))
        XCTAssertFalse(h.gateway.calls.contains("getRow:trades/\(id)"))
        XCTAssertFalse(h.gateway.calls.contains { $0.hasPrefix("upsertRow:") })
        let sent = try XCTUnwrap(h.gateway.record(.trades, id))
        XCTAssertEqual(sent.fields["weekLabel"], .string("KW 12"))
        XCTAssertEqual(sent.fields["statusLabel"], .string("Remote"))
        let local = try await h.record(.trades, id)
        XCTAssertEqual(h.text(local, "statusLabel"), "Remote")
        let ops = try await h.store.outbox()
        XCTAssertTrue(ops.isEmpty)
    }

    /// S2: an answer of the Function is used only when it is status 200 with `{ ok: true, row }`.
    func testMergeRowAnswerIsCheckedBeforeUse() {
        let row = #"{"ok":true,"row":{"projectId":"p","sortKey":1}}"#
        let good: [String: WireJSON] = ["responseStatusCode": .int(200), "responseBody": .string(row)]
        XCTAssertEqual(AppwriteGateway.mergedRow(good, id: "t1")?["$id"], .string("t1"))
        XCTAssertNil(AppwriteGateway.mergedRow(["responseStatusCode": .int(500), "responseBody": .string(row)], id: "t1"))
        XCTAssertNil(AppwriteGateway.mergedRow(["responseStatusCode": .int(200), "responseBody": .string(#"{"ok":false}"#)], id: "t1"))
        XCTAssertNil(AppwriteGateway.mergedRow(["responseStatusCode": .int(200), "responseBody": .string("nope")], id: "t1"))
    }

    func testRemoteNewerFieldSurvivesLocalPush() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        let id = try await h.tradeIds()[0]
        let base = try await h.record(.trades, id)
        h.gateway.put(FieldMerge.touch(base, changes: ["statusLabel": .string("Remote")], stamp: FieldStamp(at: 50, by: "devB")))
        try await h.edit(.trades, id, "weekLabel", "KW 12")

        _ = await h.engine().drain()

        let sent = try XCTUnwrap(h.gateway.record(.trades, id))
        XCTAssertEqual(sent.fields["weekLabel"], .string("KW 12"))
        XCTAssertEqual(sent.fields["statusLabel"], .string("Remote"))
        let local = try await h.record(.trades, id)
        XCTAssertEqual(h.text(local, "statusLabel"), "Remote")
        XCTAssertEqual(h.text(local, "weekLabel"), "KW 12")
    }

    func testEditDuringUpsertKept() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        let id = try await h.tradeIds()[0]
        try await h.edit(.trades, id, "statusLabel", "v0")
        let counter = Counter()
        h.gateway.setBeforeUpsert { table, _ in
            if table == .trades { try? await h.edit(table, id, "statusLabel", "v\(counter.next())") }
        }

        _ = await h.engine().drain()

        // Three rounds, each sending the value read before the hook ran: the third edit is still queued.
        let local = try await h.record(.trades, id)
        XCTAssertEqual(h.text(local, "statusLabel"), "v3")
        XCTAssertEqual(h.gateway.record(.trades, id)?.fields["statusLabel"], .string("v2"))
        XCTAssertEqual(h.gateway.upserts.filter { $0.hasPrefix("mergeRow:trades/") }.count, 3, "at most 3 rounds")
        let pending = try await h.store.outbox()
        XCTAssertEqual(pending.map(\.rowId), [id])

        h.gateway.setBeforeUpsert(nil)
        _ = await h.engine().drain()

        XCTAssertEqual(h.gateway.record(.trades, id)?.fields["statusLabel"], .string("v3"))
        let after = try await h.store.outbox()
        XCTAssertTrue(after.isEmpty)
    }

    func testOpsWrittenDuringDrainAreSentInTheSameRun() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        let ids = try await h.tradeIds()
        let (a, b) = (ids[0], ids[1])
        try await h.edit(.trades, a, "statusLabel", "A")
        let counter = Counter()
        h.gateway.setBeforeUpsert { _, _ in
            if counter.next() == 1 { try? await h.edit(.trades, b, "statusLabel", "B") }
        }

        let outcome = await h.engine().drain()

        XCTAssertEqual(outcome, .done(pushed: 2, pulled: 0, failed: 0, parked: 0))
        XCTAssertEqual(h.gateway.record(.trades, b)?.fields["statusLabel"], .string("B"))
        let ops = try await h.store.outbox()
        XCTAssertTrue(ops.isEmpty)
    }

    /// docs/ux-review-feedback.md FB-17: only a completed drain stores its time; waiting ops are counted until sent,
    /// and a silent server (`.unavailable`) is retried like any network failure.
    func testACompletedDrainStoresItsTimeAndEmptiesThePendingCount() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        let ids = try await h.tradeIds()
        try await h.edit(.trades, ids[0], "statusLabel", "A")
        try await h.edit(.trades, ids[1], "statusLabel", "B")
        let at = Date(timeIntervalSince1970: 1_797_584_400)
        let engine = SyncEngine(
            store: h.store, gateway: h.gateway, session: SessionState(userId: "user", role: "bauherr"), clock: h.stampClock,
            files: h.files, queries: FakePullQueries(), now: { at })
        h.gateway.setFailure { op, _, _ in op == "mergeRow" ? .unavailable : nil }

        let stopped = await engine.drain()

        XCTAssertEqual(stopped, .retry)
        var pending = try await h.store.pendingCount()
        XCTAssertEqual(pending, 2)
        var last = await h.store.lastSyncAt()
        XCTAssertNil(last)

        h.gateway.setFailure(nil)
        _ = await engine.drain()

        pending = try await h.store.pendingCount()
        XCTAssertEqual(pending, 0)
        last = await h.store.lastSyncAt()
        XCTAssertEqual(last, at)
    }

    func testTransientErrorStopsAndKeepsTheQueue() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        let ids = try await h.tradeIds()
        try await h.edit(.trades, ids[0], "statusLabel", "A")
        try await h.edit(.trades, ids[1], "statusLabel", "B")
        h.gateway.setFailure { op, _, _ in op == "mergeRow" ? .transient : nil }

        let first = await h.engine().drain()

        XCTAssertEqual(first, .retry)
        var ops = try await h.store.outbox()
        XCTAssertEqual(ops.count, 2)
        XCTAssertTrue(ops.allSatisfy { $0.state == .pending })

        h.gateway.setFailure(nil)
        h.gateway.setOnline(false)
        let offline = await h.engine().drain()
        XCTAssertEqual(offline, .retry)
        h.gateway.setOnline(true)
        let third = await h.engine().drain()
        XCTAssertEqual(third, .done(pushed: 2, pulled: 0, failed: 0, parked: 0))
        ops = try await h.store.outbox()
        XCTAssertTrue(ops.isEmpty)
    }

    func testAuthErrorStopsAndClearsTheUser() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        try await h.edit(.trades, try await h.tradeIds()[0], "statusLabel", "A")
        h.gateway.setFailure { op, _, _ in op == "mergeRow" ? .auth : nil }
        let session = SessionState(userId: "user", role: "bauherr")
        try await h.store.setState(StateKey.cachedUser, "user")

        let outcome = await h.engine(session: session).drain()

        XCTAssertEqual(outcome, .authRequired)
        XCTAssertNil(session.userId)
        XCTAssertFalse(session.hasSession)
        let cached = await h.store.state(StateKey.cachedUser)
        XCTAssertNil(cached)
        let ops = try await h.store.outbox()
        XCTAssertEqual(ops.count, 1)
        let next = await h.engine(session: session).drain()
        XCTAssertEqual(next, .notLoggedIn)
    }

    func testForbiddenParksTheOpAndContinues() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        let ids = try await h.tradeIds()
        let (a, b) = (ids[0], ids[1])
        try await h.edit(.trades, a, "statusLabel", "A")
        try await h.edit(.trades, b, "statusLabel", "B")
        h.gateway.setFailure { op, _, id in op == "mergeRow" && id == a ? .forbidden : nil }

        let outcome = await h.engine().drain()

        XCTAssertEqual(outcome, .done(pushed: 1, pulled: 0, failed: 0, parked: 1))
        let ops = try await h.store.outbox()
        XCTAssertEqual(ops.map(\.rowId), [a])
        XCTAssertEqual(ops.map(\.state), [.parked])
        XCTAssertNotNil(h.gateway.record(.trades, b))
    }

    func testRequeueParkedRetriesAfterLogin() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        let a = try await h.tradeIds()[0]
        try await h.edit(.trades, a, "statusLabel", "A")
        h.gateway.setFailure { op, _, _ in op == "mergeRow" ? .forbidden : nil }
        _ = await h.engine().drain()
        let parked = try await h.store.outbox()
        XCTAssertEqual(parked.map(\.state), [.parked])

        h.gateway.setFailure(nil)
        let idle = await h.engine().drain()
        XCTAssertEqual(idle, .done(pushed: 0, pulled: 0, failed: 0, parked: 0))
        XCTAssertNil(h.gateway.record(.trades, a))

        try await h.store.requeueParked()
        let outcome = await h.engine().drain()
        XCTAssertEqual(outcome, .done(pushed: 1, pulled: 0, failed: 0, parked: 0))
        XCTAssertNotNil(h.gateway.record(.trades, a))
        let ops = try await h.store.outbox()
        XCTAssertTrue(ops.isEmpty)
    }

    func testPermanentErrorGoesToTheDeadLetterAndContinues() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        let ids = try await h.tradeIds()
        let (a, b) = (ids[0], ids[1])
        try await h.edit(.trades, a, "statusLabel", "A")
        try await h.edit(.trades, b, "statusLabel", "B")
        h.gateway.setFailure { op, _, id in op == "mergeRow" && id == a ? .permanent("bad") : nil }

        let outcome = await h.engine().drain()

        XCTAssertEqual(outcome, .done(pushed: 1, pulled: 0, failed: 1, parked: 0))
        let dead = try await h.store.outbox()
        XCTAssertEqual(dead.map(\.rowId), [a])
        XCTAssertEqual(dead.first?.state, .failed)
        XCTAssertEqual(dead.first?.lastError, "bad")
        XCTAssertEqual(dead.first?.attempts, 1)
        XCTAssertNotNil(h.gateway.record(.trades, b))
        let again = await h.engine().drain()
        XCTAssertEqual(again, .done(pushed: 0, pulled: 0, failed: 0, parked: 0))
    }

    func testConflictOnUpsertIsDeadLettered() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        try await h.edit(.trades, try await h.tradeIds()[0], "statusLabel", "A")
        h.gateway.setFailure { op, _, _ in op == "mergeRow" ? .conflict : nil }

        let outcome = await h.engine().drain()

        XCTAssertEqual(outcome, .done(pushed: 0, pulled: 0, failed: 1, parked: 0))
        let ops = try await h.store.outbox()
        XCTAssertEqual(ops.map(\.state), [.failed])
        XCTAssertEqual(ops.first?.lastError, "conflict")
    }

    func testMissingOrEscapingFileDropsTheUploadOp() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        let present = try h.files.url(projectId: h.projectId, kind: .photos, id: "ph1")
        try h.files.write(Data([1, 2, 3]), to: present)
        try await h.uploadOp(fileId: "gone", path: "projects/\(h.projectId)/photos/gone.jpg")
        try await h.uploadOp(fileId: "escape", path: "../escape.jpg")
        try await h.uploadOp(fileId: "ph1", path: "projects/\(h.projectId)/photos/ph1.jpg")

        let outcome = await h.engine().drain()

        XCTAssertEqual(outcome, .done(pushed: 3, pulled: 0, failed: 0, parked: 0))
        XCTAssertEqual(h.gateway.uploads, ["photos/ph1": "\(h.projectId)/photos/ph1.jpg"])
        let ops = try await h.store.outbox()
        XCTAssertTrue(ops.isEmpty)
    }

    func testAnUnreadableUploadPayloadIsDeadLettered() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        try await h.store.appendOp(kind: .uploadFile, table: "", rowId: "x", projectId: h.projectId, payload: Data("nope".utf8))

        let outcome = await h.engine().drain()

        XCTAssertEqual(outcome, .done(pushed: 0, pulled: 0, failed: 1, parked: 0))
    }

    func testDeleteProjectOpDeletesTheRemoteRow() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        _ = await h.engine().drain()
        try await h.store.purge(projectId: h.projectId)
        try await h.store.appendOp(kind: .deleteProject, table: "projects", rowId: h.projectId, projectId: h.projectId, payload: nil)

        let outcome = await h.engine().drain()

        XCTAssertEqual(outcome, .done(pushed: 1, pulled: 0, failed: 0, parked: 0))
        XCTAssertNil(h.gateway.record(.projects, h.projectId))
        let ops = try await h.store.outbox()
        XCTAssertTrue(ops.isEmpty)
    }

    func testDeleteProjectOpTreatsRowNotFoundAsSuccess() async throws {
        let h = try await Harness.make()
        try await h.store.purge(projectId: h.projectId)
        try await h.store.appendOp(kind: .deleteProject, table: "projects", rowId: h.projectId, projectId: h.projectId, payload: nil)
        h.gateway.setFailure { op, _, _ in op == "deleteRow" ? .notFound : nil }

        let outcome = await h.engine().drain()

        XCTAssertEqual(outcome, .done(pushed: 1, pulled: 0, failed: 0, parked: 0))
        let ops = try await h.store.outbox()
        XCTAssertTrue(ops.isEmpty)
    }

    // MARK: - pull

    func testPullPagesTerminateWith250RowsOfTheSameTimestamp() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        let at = Date(timeIntervalSince1970: 1_769_904_000)
        for index in 0..<250 { h.gateway.put(h.defect(String(format: "bulk-%03d", index)), at: at) }

        let outcome = await h.engine(pageSize: 100).drain()

        XCTAssertEqual(outcome, .done(pushed: 0, pulled: 250, failed: 0, parked: 0))
        let stored = try await h.defectIds(prefix: "bulk-")
        XCTAssertEqual(stored.count, 250)
        XCTAssertEqual(h.gateway.listCursors.filter { $0.table == .defects }.count, 3)

        h.gateway.clearListCursors()
        let again = await h.engine(pageSize: 100).drain()
        XCTAssertEqual(again, .done(pushed: 0, pulled: 0, failed: 0, parked: 0))
        XCTAssertEqual(h.gateway.listCursors.filter { $0.table == .defects }.count, 3)
    }

    func testPullDoesNotSkipRowsWhenTheCursorRowChangesBetweenDrains() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        let t = Date(timeIntervalSince1970: 1_769_904_000)
        h.gateway.put(h.defect("r1"), at: t)
        h.gateway.put(h.defect("r2"), at: t.addingTimeInterval(60))
        h.gateway.put(h.defect("r3"), at: t.addingTimeInterval(120))
        _ = await h.engine(pageSize: 2).drain()
        var ids = try await h.defectIds(prefix: "r")
        XCTAssertEqual(ids, ["r1", "r2", "r3"])

        h.gateway.put(h.defect("r4"), at: t.addingTimeInterval(180))
        h.gateway.put(
            h.defect("r3", extra: ["title": .string("Moved")], stamps: ["title": FieldStamp(at: 10, by: "devB")]),
            at: t.addingTimeInterval(240)
        )
        h.gateway.clearListCursors()
        _ = await h.engine(pageSize: 2).drain()
        let first = try XCTUnwrap(h.gateway.listCursors.first { $0.table == .defects }?.cursor)
        XCTAssertEqual(first.id, "")
        XCTAssertEqual(first.updatedAt, FakeGateway.format(t.addingTimeInterval(115)))
        ids = try await h.defectIds(prefix: "r")
        XCTAssertEqual(ids, ["r1", "r2", "r3", "r4"])
        let moved = try await h.record(.defects, "r3")
        XCTAssertEqual(h.text(moved, "title"), "Moved")

        h.gateway.remove(.defects, "r3")
        h.gateway.put(h.defect("r5"), at: t.addingTimeInterval(300))
        _ = await h.engine(pageSize: 2).drain()
        ids = try await h.defectIds(prefix: "r")
        XCTAssertTrue(ids.contains("r5"))
    }

    func testPullRereadsTheOverlapWindow() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        let t = Date(timeIntervalSince1970: 1_769_904_600)
        h.gateway.put(h.defect("x"), at: t)
        _ = await h.engine().drain()

        h.gateway.put(h.defect("late"), at: t.addingTimeInterval(-3))
        h.gateway.put(h.defect("tooLate"), at: t.addingTimeInterval(-10))
        _ = await h.engine().drain()

        let ids = try await h.store.records(projectId: h.projectId, table: .defects).map(\.id)
        XCTAssertTrue(ids.contains("x"))
        XCTAssertTrue(ids.contains("late"))
        XCTAssertFalse(ids.contains("tooLate"))
    }

    func testOverlapKeepsMillisecondsAndTheUtcFormat() {
        let shifted = SyncEngine.withOverlap(PullCursor(updatedAt: "2026-02-01T01:00:00.123+01:00", id: "row-9"))
        XCTAssertEqual(shifted, PullCursor(updatedAt: "2026-01-31T23:59:55.123+00:00", id: ""))
        let zulu = SyncEngine.withOverlap(PullCursor(updatedAt: "2026-01-01T00:00:03Z", id: "a"))
        XCTAssertEqual(zulu, PullCursor(updatedAt: "2025-12-31T23:59:58.000+00:00", id: ""))
        XCTAssertNil(SyncEngine.withOverlap(PullCursor(updatedAt: "yesterday", id: "a")))
    }

    func testPullDropsUnknownFieldsAndStamps() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        var data = RowCodec.encode(h.defect("u1", stamps: ["title": FieldStamp(at: 5, by: "x"), "junk": FieldStamp(at: 6, by: "x")]))
        data["evil"] = .string("x")
        data["bogus"] = .string("y")
        h.gateway.putRaw(.defects, id: "u1", data: data)

        _ = await h.engine().drain()

        let pulled = try await h.record(.defects, "u1")
        XCTAssertEqual(Set(pulled.fields.keys), ["id", "title"])
        XCTAssertEqual(Set(pulled.stamps.keys), ["title"])
    }

    func testPullMergesAndBumpsTheDataVersionAndMaxSeen() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        h.gateway.put(h.defect("m1", stamps: ["title": FieldStamp(at: 4_000, by: "devB")]))
        h.gateway.put(h.defect("m2", stamps: ["title": FieldStamp(at: 5_000, by: "devB")]))
        let before = await h.store.dataVersion()

        let outcome = await h.engine().drain()

        XCTAssertEqual(outcome, .done(pushed: 0, pulled: 2, failed: 0, parked: 0))
        let version = await h.store.dataVersion()
        XCTAssertEqual(version, before + 1)
        let maxSeen = await h.store.state("maxSeenAt")
        XCTAssertEqual(maxSeen, "5000")
        let m1 = try await h.record(.defects, "m1")
        XCTAssertEqual(m1.stamps["title"], FieldStamp(at: 4_000, by: "devB"))

        _ = await h.engine().drain()
        let afterSecond = await h.store.dataVersion()
        XCTAssertEqual(afterSecond, before + 1)
        let cursor = await h.store.state("cursor:\(h.projectId):defects")
        XCTAssertNotNil(cursor)
    }

    func testAForbiddenListSkipsOnlyThatTable() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        h.gateway.put(h.defect("blocked"))
        h.gateway.put(SyncRecord(
            table: .notifications, id: "n1", projectId: h.projectId, sortKey: 0,
            fields: ["id": .string("n1"), "title": .string("Hallo")], stamps: [:], deleted: false
        ))
        h.gateway.setFailure { op, table, _ in op == "listRows" && table == .defects ? .forbidden : nil }

        let outcome = await h.engine().drain()

        XCTAssertEqual(outcome, .done(pushed: 0, pulled: 1, failed: 0, parked: 0))
        let stored = try await h.store.record(table: .notifications, id: "n1")
        XCTAssertNotNil(stored)
    }

    func testRemoteDeletedFlagOnAProjectIsNotMergedIntoAPush() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        _ = await h.engine().drain()
        let base = try await h.record(.projects, h.projectId)
        h.gateway.put(SyncRecord(
            table: .projects, id: base.id, projectId: base.projectId, sortKey: base.sortKey, fields: base.fields,
            stamps: ["deleted": FieldStamp(at: 9_000_000_000_000, by: "other")], deleted: true
        ))
        try await h.edit(.projects, h.projectId, "address", "Neue Straße 1")

        _ = await h.engine().drain()

        let local = try await h.record(.projects, h.projectId)
        XCTAssertFalse(local.deleted)
        // S1-P3: `merge-row` merges on the server, where the newer flag stays; the device drops it (I17).
        XCTAssertEqual(h.text(local, "address"), "Neue Straße 1")
        XCTAssertEqual(h.gateway.record(.projects, h.projectId)?.fields["address"], .string("Neue Straße 1"))
    }

    func testRemoteDeletedFlagOnAProjectIsIgnoredOnPull() async throws {
        let h = try await Harness.make()
        let base = try await h.record(.projects, h.projectId)
        h.gateway.put(SyncRecord(
            table: .projects, id: base.id, projectId: base.projectId, sortKey: base.sortKey, fields: base.fields,
            stamps: ["deleted": FieldStamp(at: 9_000_000_000_000, by: "other")], deleted: true
        ))

        _ = await h.engine().drain()

        let ids = try await h.store.localProjectIds()
        XCTAssertEqual(ids, [h.projectId])
        let local = try await h.record(.projects, h.projectId)
        XCTAssertFalse(local.deleted)
        XCTAssertNil(local.stamps["deleted"])
    }

    // MARK: - bootstrap

    func testBootstrapEnqueuesEveryRecordOnceWhenTheRemoteProjectIsMissing() async throws {
        let h = try await Harness.make()
        var total = 0
        for table in SyncSchema.Table.allCases { total += try await h.store.records(projectId: h.projectId, table: table).count }

        let outcome = await h.engine(role: "bauherr").drain()

        guard case let .done(pushed, _, failed, _) = outcome else { return XCTFail("\(outcome)") }
        XCTAssertEqual(pushed, total)
        XCTAssertEqual(failed, 0)
        XCTAssertEqual(h.gateway.upserts.count, total)
        XCTAssertEqual(h.gateway.upserts.first, "mergeRow:projects/\(h.projectId)")
        let known = await h.knownFlag()
        XCTAssertEqual(known, "1")
        let ops = try await h.store.outbox()
        XCTAssertTrue(ops.isEmpty)

        _ = await h.engine(role: "architekt").drain()
        XCTAssertEqual(h.gateway.upserts.count, total)
    }

    func testHandwerkerNeverBootstraps() async throws {
        let h = try await Harness.make()
        for role in ["handwerker", nil] as [String?] {
            let outcome = await h.engine(role: role).drain()

            XCTAssertEqual(outcome, .done(pushed: 0, pulled: 0, failed: 0, parked: 0))
            XCTAssertTrue(h.gateway.upserts.isEmpty)
            let ops = try await h.store.outbox()
            XCTAssertTrue(ops.isEmpty)
            let known = await h.knownFlag()
            XCTAssertNil(known)
            let ids = try await h.store.localProjectIds()
            XCTAssertEqual(ids, [h.projectId])
        }
    }

    func testAFailedBootstrapIsNotTreatedAsADeletion() async throws {
        let h = try await Harness.make()
        h.gateway.setFailure { op, table, _ in op == "mergeRow" && table == .projects ? .permanent("rejected") : nil }

        let first = await h.engine().drain()
        guard case let .done(_, _, failed, _) = first else { return XCTFail("\(first)") }
        XCTAssertEqual(failed, 1)
        var known = await h.knownFlag()
        XCTAssertNil(known)

        h.gateway.setFailure(nil)
        _ = await h.engine().drain()

        let ids = try await h.store.localProjectIds()
        XCTAssertEqual(ids, [h.projectId])
        known = await h.knownFlag()
        XCTAssertNil(known)
        let ops = try await h.store.outbox()
        XCTAssertEqual(ops.filter { $0.table == "projects" && $0.state == .failed }.count, 1)
        XCTAssertNil(h.gateway.record(.projects, h.projectId))
    }

    func testAProjectUpsertInTheOutboxSuppressesTheBootstrap() async throws {
        let h = try await Harness.make()
        try await h.store.enqueueUpsert(table: .projects, rowId: h.projectId, projectId: h.projectId)

        let pending = await h.engine().drain()

        XCTAssertEqual(h.gateway.upserts, ["mergeRow:projects/\(h.projectId)"])
        guard case let .done(pushed, _, _, _) = pending else { return XCTFail("\(pending)") }
        XCTAssertEqual(pushed, 1)

        let other = try await Harness.make()
        try await other.store.enqueueUpsert(table: .projects, rowId: other.projectId, projectId: other.projectId)
        let head = try await other.store.head()
        try await other.store.park(op: try XCTUnwrap(head))
        _ = await other.engine().drain()
        XCTAssertTrue(other.gateway.upserts.isEmpty)
        let ops = try await other.store.outbox()
        XCTAssertEqual(ops.map(\.state), [.parked])
    }

    // MARK: - purge

    func testRemoteDeletionPurgesLocally() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        _ = await h.engine().drain()
        var known = await h.knownFlag()
        XCTAssertEqual(known, "1")
        try await h.edit(.trades, try await h.tradeIds()[0], "statusLabel", "A")
        try h.files.write(Data([1]), to: try h.files.url(projectId: h.projectId, kind: .photos, id: "ph9"))
        h.gateway.remove(.projects, h.projectId)
        let before = await h.store.dataVersion()

        let outcome = await h.engine().drain()

        XCTAssertEqual(outcome, .done(pushed: 0, pulled: 0, failed: 0, parked: 0))
        let ids = try await h.store.localProjectIds()
        XCTAssertTrue(ids.isEmpty)
        for table in SyncSchema.Table.allCases {
            let rows = try await h.store.records(projectId: h.projectId, table: table)
            XCTAssertTrue(rows.isEmpty, table.rawValue)
        }
        let ops = try await h.store.outbox()
        XCTAssertTrue(ops.isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: h.root.appendingPathComponent("projects/\(h.projectId)").path))
        let after = await h.store.dataVersion()
        XCTAssertGreaterThan(after, before)
        XCTAssertFalse(h.gateway.calls.contains { $0.hasPrefix("deleteRow") })
        known = await h.knownFlag()
        XCTAssertNil(known)
    }

    func testAMissingTableNeverPurgesAKnownProject() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        _ = await h.engine().drain()
        try await h.edit(.trades, try await h.tradeIds()[0], "statusLabel", "A")
        // A raw 404 `table_not_found` goes through the real classification and must keep everything.
        h.gateway.setFailure { op, table, _ in
            op == "getRow" && table == .projects ? RemoteError.classify(status: 404, type: "table_not_found") : nil
        }

        let outcome = await h.engine().drain()

        XCTAssertEqual(outcome, .retry)
        let ids = try await h.store.localProjectIds()
        XCTAssertEqual(ids, [h.projectId])
        let ops = try await h.store.outbox()
        XCTAssertEqual(ops.filter { $0.table == "trades" }.count, 1)
    }

    func testARowNotFoundForARemovedMemberNeverPurges() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        _ = await h.engine().drain()
        let id = try await h.tradeIds()[0]
        try await h.edit(.trades, id, "statusLabel", "A")
        try h.files.write(Data([1]), to: try h.files.url(projectId: h.projectId, kind: .photos, id: "ph9"))
        // The user is out of the team: the project row exists but answers 404, and the member row is not readable.
        h.gateway.remove(.projects, h.projectId)
        h.gateway.setAccess(false)

        _ = await h.engine().drain()

        let ids = try await h.store.localProjectIds()
        XCTAssertEqual(ids, [h.projectId])
        let known = await h.knownFlag()
        XCTAssertEqual(known, "1")
        let trade = try await h.record(.trades, id)
        XCTAssertEqual(h.text(trade, "statusLabel"), "A")
        XCTAssertTrue(FileManager.default.fileExists(atPath: h.root.appendingPathComponent("projects/\(h.projectId)").path))
    }

    func testARowNotFoundForAnExpiredSessionNeverPurgesAndAsksForALogin() async throws {
        let h = try await Harness.make()
        try await h.putRemoteProject()
        _ = await h.engine().drain()
        try await h.edit(.trades, try await h.tradeIds()[0], "statusLabel", "A")
        h.gateway.remove(.projects, h.projectId)
        // A revoked session is a guest: the account call answers 401 `general_unauthorized_scope`.
        h.gateway.setFailure { op, _, _ in
            op == "hasLiveMembership" ? RemoteError.classify(status: 401, type: "general_unauthorized_scope") : nil
        }
        let session = SessionState(userId: "user", role: "bauherr")

        let outcome = await h.engine(session: session).drain()

        XCTAssertEqual(outcome, .authRequired)
        XCTAssertNil(session.userId)
        let ids = try await h.store.localProjectIds()
        XCTAssertEqual(ids, [h.projectId])
        let ops = try await h.store.outbox()
        XCTAssertEqual(ops.filter { $0.table == "trades" }.count, 1)
    }

    // MARK: - guards

    func testNotConfiguredAndNotLoggedInAreNoOps() async throws {
        let h = try await Harness.make()
        try await h.edit(.trades, try await h.tradeIds()[0], "statusLabel", "A")

        let unconfigured = await h.engine(configured: false).drain()
        let loggedOut = await h.engine(session: SessionState()).drain()

        XCTAssertEqual(unconfigured, .notConfigured)
        XCTAssertEqual(loggedOut, .notLoggedIn)
        XCTAssertTrue(h.gateway.calls.isEmpty)
        let ops = try await h.store.outbox()
        XCTAssertEqual(ops.count, 1)
    }
}
