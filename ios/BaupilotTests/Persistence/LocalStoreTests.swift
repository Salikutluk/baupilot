import XCTest
@testable import Baupilot

final class LocalStoreTests: XCTestCase {
    private func makeStore() throws -> LocalStore {
        try LocalStore.make(inMemory: true, url: nil)
    }

    private func trade(_ id: String, name: String = "n", stamp: FieldStamp? = nil, projectId: String = "p1") -> SyncRecord {
        let stamps = stamp.map { ["name": $0] } ?? [:]
        return SyncRecord(
            table: .trades, id: id, projectId: projectId, sortKey: 1,
            fields: ["id": .string(id), "name": .string(name)], stamps: stamps, deleted: false
        )
    }

    // MARK: - outbox

    func testEnqueueUpsertCoalescesOpenOpsAndKeepsFailedOnes() async throws {
        let store = try makeStore()
        try await store.enqueueUpsert(table: .trades, rowId: "a", projectId: "p1")
        try await store.enqueueUpsert(table: .trades, rowId: "b", projectId: "p1")
        try await store.enqueueUpsert(table: .trades, rowId: "a", projectId: "p1")
        var ops = try await store.outbox()
        XCTAssertEqual(ops.map(\.rowId), ["b", "a"])
        XCTAssertEqual(ops.map(\.seq), [2, 3])
        XCTAssertTrue(ops.allSatisfy { $0.state == .pending && $0.kind == .upsert })

        let failing = try XCTUnwrap(ops.first)
        try await store.markFailed(op: failing, error: "boom")
        try await store.enqueueUpsert(table: .trades, rowId: "b", projectId: "p1")
        ops = try await store.outbox()
        XCTAssertEqual(ops.map(\.rowId), ["b", "a", "b"])
        XCTAssertEqual(ops.map(\.state), [.failed, .pending, .pending])
        XCTAssertEqual(ops.first?.lastError, "boom")
        XCTAssertEqual(ops.first?.attempts, 1)

        let head = try await store.head()
        XCTAssertEqual(head?.rowId, "a")
        let last = try await store.lastSeq()
        XCTAssertEqual(last, 4)
    }

    func testReEditingTheTailOpKeepsEarlierOpsAndSeqOnlyGrows() async throws {
        let store = try makeStore()
        try await store.enqueueUpsert(table: .trades, rowId: "a", projectId: "p1")
        try await store.enqueueUpsert(table: .trades, rowId: "b", projectId: "p1")
        try await store.enqueueUpsert(table: .trades, rowId: "b", projectId: "p1")
        let ops = try await store.outbox()
        XCTAssertEqual(ops.map(\.rowId), ["a", "b"])
        XCTAssertEqual(ops.map(\.seq), [1, 3])

        for op in ops { try await store.delete(op: op) }
        try await store.enqueueUpsert(table: .trades, rowId: "c", projectId: "p1")
        let after = try await store.outbox()
        XCTAssertEqual(after.map(\.seq), [4])
    }

    /// docs/ux-review-2-erster-start.md ES-8/ES-9: failed entries count (parked ones do not) and „Erneut senden“ makes
    /// them wait again.
    func testFailedEntriesCountAndRequeueMakesThemPending() async throws {
        let store = try makeStore()
        for row in ["a", "b", "c"] { try await store.enqueueUpsert(table: .trades, rowId: row, projectId: "p1") }
        var ops = try await store.outbox()
        try await store.markFailed(op: ops[0], error: "conflict")
        try await store.park(op: ops[1])
        let failed = try await store.failedCount()
        let pending = try await store.pendingCount()
        XCTAssertEqual(failed, 1)
        XCTAssertEqual(pending, 1)
        try await store.requeueFailed()
        ops = try await store.outbox()
        XCTAssertEqual(ops.map(\.state), [.pending, .parked, .pending])
        let after = try await store.failedCount()
        XCTAssertEqual(after, 0)
    }

    func testParkedUpsertIsReplacedAndRequeueMakesParkedPending() async throws {
        let store = try makeStore()
        try await store.enqueueUpsert(table: .trades, rowId: "a", projectId: "p1")
        try await store.enqueueUpsert(table: .trades, rowId: "z", projectId: "p1")
        let firstHead = try await store.head()
        let first = try XCTUnwrap(firstHead)
        try await store.park(op: first)
        var ops = try await store.outbox()
        XCTAssertEqual(ops.map(\.state), [.parked, .pending])
        let head = try await store.head()
        XCTAssertEqual(head?.rowId, "z")

        try await store.requeueParked()
        ops = try await store.outbox()
        XCTAssertEqual(ops.map(\.state), [.pending, .pending])

        try await store.park(op: try XCTUnwrap(ops.first))
        try await store.enqueueUpsert(table: .trades, rowId: "a", projectId: "p1")
        ops = try await store.outbox()
        XCTAssertEqual(ops.map(\.rowId), ["z", "a"])
        XCTAssertEqual(ops.map(\.state), [.pending, .pending])
    }

    func testDeleteRemovesTheOpAndSeqNeverGoesBackwardsWhileOpsRemain() async throws {
        let store = try makeStore()
        try await store.enqueueUpsert(table: .trades, rowId: "a", projectId: "p1")
        try await store.enqueueUpsert(table: .offers, rowId: "a", projectId: "p1")
        let headHead = try await store.head()
        let head = try XCTUnwrap(headHead)
        try await store.delete(op: head)
        let ops = try await store.outbox()
        XCTAssertEqual(ops.map(\.table), ["offers"])
        let last = try await store.lastSeq()
        XCTAssertEqual(last, 2)
    }

    // MARK: - records

    func testApplyMergedMergesWithTheStoredRecordAndCompletesTheOp() async throws {
        let store = try makeStore()
        let stampA = FieldStamp(at: 5, by: "a")
        try await store.apply(merged: trade("t1", name: "local", stamp: stampA))
        try await store.enqueueUpsert(table: .trades, rowId: "t1", projectId: "p1")
        let opHead = try await store.head()
        let op = try XCTUnwrap(opHead)

        // a newer remote name arrives; an older write must not win
        let remote = trade("t1", name: "remote", stamp: FieldStamp(at: 9, by: "b"))
        try await store.apply(merged: remote, completing: op)
        let stored = try await store.record(table: .trades, id: "t1")
        XCTAssertEqual(stored?.fields["name"], .string("remote"))
        let outbox = try await store.outbox()
        XCTAssertTrue(outbox.isEmpty)

        let before = await store.dataVersion()
        try await store.apply(merged: remote)
        let after = await store.dataVersion()
        XCTAssertEqual(after, before, "an unchanged merge does not bump the version")
    }

    func testApplyMergedOfAProjectMarksItKnown() async throws {
        let store = try makeStore()
        let project = SyncRecord(
            table: .projects, id: "p1", projectId: "p1", sortKey: 0,
            fields: ["id": .string("p1")], stamps: [:], deleted: false
        )
        try await store.apply(merged: project)
        try await store.enqueueUpsert(table: .projects, rowId: "p1", projectId: "p1")
        let opHead = try await store.head()
        let op = try XCTUnwrap(opHead)
        try await store.apply(merged: project, completing: op)
        let known = await store.state("known:p1")
        XCTAssertNotNil(known)
        let ids = try await store.localProjectIds()
        XCTAssertEqual(ids, ["p1"])
    }

    func testApplyPulledStoresRowsMaxSeenAndCursorTogether() async throws {
        let store = try makeStore()
        let rows = [
            trade("t1", name: "one", stamp: FieldStamp(at: 40, by: "b")),
            trade("t2", name: "two", stamp: FieldStamp(at: 70, by: "b")),
        ]
        let changed = try await store.applyPulled(
            page: rows,
            cursor: CursorUpdate(key: LocalStore.cursorKey(projectId: "p1", table: .trades), value: "c1")
        )
        XCTAssertEqual(changed, 2)
        let maxSeen = await store.state("maxSeenAt")
        let cursor = await store.state("cursor:p1:trades")
        XCTAssertEqual(maxSeen, "70")
        XCTAssertEqual(cursor, "c1")
        let again = try await store.applyPulled(page: rows, cursor: nil)
        XCTAssertEqual(again, 0)
        let listed = try await store.records(projectId: "p1", table: .trades)
        XCTAssertEqual(listed.map(\.id), ["t1", "t2"])
    }

    func testRecordsOrderBySortKeyThenIdAndKeepTombstones() async throws {
        let store = try makeStore()
        for (id, sort) in [("b", 2), ("a", 2), ("c", 1)] as [(String, Int64)] {
            let r = SyncRecord(table: .defects, id: id, projectId: "p1", sortKey: sort, fields: [:], stamps: [:], deleted: id == "c")
            try await store.apply(merged: r)
        }
        let listed = try await store.records(projectId: "p1", table: .defects)
        XCTAssertEqual(listed.map(\.id), ["c", "a", "b"])
        XCTAssertEqual(listed.first?.deleted, true)
        let other = try await store.records(projectId: "p2", table: .defects)
        XCTAssertTrue(other.isEmpty)
    }

    func testPurgeRemovesRecordsOpsAndSyncStateOfOneProject() async throws {
        let store = try makeStore()
        try await store.apply(merged: trade("t1", projectId: "p1"))
        try await store.apply(merged: trade("t9", projectId: "p2"))
        try await store.enqueueUpsert(table: .trades, rowId: "t1", projectId: "p1")
        try await store.enqueueUpsert(table: .trades, rowId: "t9", projectId: "p2")
        try await store.setState("known:p1", "1")
        try await store.setState("cursor:p1:trades", "c")
        try await store.setState("known:p2", "1")

        try await store.purge(projectId: "p1")
        let gone = try await store.records(projectId: "p1", table: .trades)
        let kept = try await store.records(projectId: "p2", table: .trades)
        let ops = try await store.outbox()
        let known1 = await store.state("known:p1")
        let cursor1 = await store.state("cursor:p1:trades")
        let known2 = await store.state("known:p2")
        XCTAssertTrue(gone.isEmpty)
        XCTAssertEqual(kept.count, 1)
        XCTAssertEqual(ops.map(\.projectId), ["p2"])
        XCTAssertNil(known1)
        XCTAssertNil(cursor1)
        XCTAssertNotNil(known2)
    }

    func testStateRoundTripAndRemoval() async throws {
        let store = try makeStore()
        let missing = await store.state("deviceId")
        XCTAssertNil(missing)
        try await store.setState("deviceId", "d1")
        try await store.setState("deviceId", "d2")
        let value = await store.state("deviceId")
        XCTAssertEqual(value, "d2")
        try await store.setState("deviceId", nil)
        let removed = await store.state("deviceId")
        XCTAssertNil(removed)
    }
}
