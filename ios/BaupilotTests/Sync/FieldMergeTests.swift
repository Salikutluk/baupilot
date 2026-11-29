import XCTest
@testable import Baupilot

final class FieldMergeTests: XCTestCase {
    private let d1 = "device-1"
    private let d2 = "device-2"

    private func record(
        fields: [String: WireJSON] = [:],
        stamps: [String: FieldStamp] = [:],
        deleted: Bool = false,
        table: SyncSchema.Table = .trades,
        id: String = "t1",
        projectId: String = "p1",
        sortKey: Int64 = 1
    ) -> SyncRecord {
        SyncRecord(table: table, id: id, projectId: projectId, sortKey: sortKey, fields: fields, stamps: stamps, deleted: deleted)
    }

    private func str(_ s: String) -> WireJSON { .string(s) }

    func testNewerStampWinsPerField() throws {
        let base = record(
            fields: ["name": str("Rohbau"), "status": str("open")],
            stamps: ["name": FieldStamp(at: 1, by: d1), "status": FieldStamp(at: 1, by: d1)]
        )
        let a = FieldMerge.touch(base, changes: ["name": str("Rohbau neu")], stamp: FieldStamp(at: 5, by: d1))
        let b = FieldMerge.touch(base, changes: ["status": str("done")], stamp: FieldStamp(at: 6, by: d2))
        let merged = try FieldMerge.merge(a, b)
        XCTAssertEqual(merged.fields["name"], str("Rohbau neu"))
        XCTAssertEqual(merged.fields["status"], str("done"))
        XCTAssertEqual(merged.stamps["name"], FieldStamp(at: 5, by: d1))
        XCTAssertEqual(merged.stamps["status"], FieldStamp(at: 6, by: d2))
        XCTAssertEqual(merged, try FieldMerge.merge(b, a))
    }

    func testSameFieldLaterWins() throws {
        let base = record(fields: ["name": str("x")], stamps: ["name": FieldStamp(at: 1, by: d1)])
        let early = FieldMerge.touch(base, changes: ["name": str("early")], stamp: FieldStamp(at: 5, by: d1))
        let late = FieldMerge.touch(base, changes: ["name": str("late")], stamp: FieldStamp(at: 9, by: d2))
        XCTAssertEqual(try FieldMerge.merge(early, late).fields["name"], str("late"))
        XCTAssertEqual(try FieldMerge.merge(late, early).fields["name"], str("late"))
        // the device id breaks an equal `at`
        let sameAt = FieldMerge.touch(base, changes: ["name": str("second")], stamp: FieldStamp(at: 5, by: d2))
        XCTAssertEqual(try FieldMerge.merge(early, sameAt).fields["name"], str("second"))
    }

    func testEqualStampsResolveDeterministically() throws {
        let stamp = FieldStamp(at: 7, by: d1)
        let a = record(fields: ["name": str("alpha")], stamps: ["name": stamp])
        let b = record(fields: ["name": str("beta")], stamps: ["name": stamp])
        XCTAssertEqual(try FieldMerge.merge(a, b).fields["name"], str("beta"))
        XCTAssertEqual(try FieldMerge.merge(b, a).fields["name"], str("beta"))
        // a value beats an absent key on an equal stamp
        let absent = record(stamps: ["name": stamp])
        XCTAssertEqual(try FieldMerge.merge(a, absent).fields["name"], str("alpha"))
        XCTAssertEqual(try FieldMerge.merge(absent, a).fields["name"], str("alpha"))
    }

    func testEqualStampValueTieBreakUsesUTF16Order() throws {
        // U+FF61 is one UTF-16 unit (0xFF61), U+1F600 starts with a surrogate (0xD83D):
        // UTF-16 order puts U+1F600 first, scalar order puts U+FF61 first.
        let stamp = FieldStamp(at: 3, by: d1)
        let a = record(fields: ["name": str("\u{FF61}")], stamps: ["name": stamp])
        let b = record(fields: ["name": str("\u{1F600}")], stamps: ["name": stamp])
        XCTAssertEqual(try FieldMerge.merge(a, b).fields["name"], str("\u{FF61}"))
        XCTAssertEqual(try FieldMerge.merge(b, a).fields["name"], str("\u{FF61}"))
    }

    func testAbsentValueWithWinningStampRemovesKey() throws {
        let a = record(fields: ["note": str("x")], stamps: ["note": FieldStamp(at: 1, by: d1)])
        let b = record(stamps: ["note": FieldStamp(at: 2, by: d2)])
        let merged = try FieldMerge.merge(a, b)
        XCTAssertNil(merged.fields["note"])
        XCTAssertEqual(merged.stamps["note"], FieldStamp(at: 2, by: d2))
    }

    func testMergeRejectsDifferentTableOrId() {
        let a = record()
        XCTAssertThrowsError(try FieldMerge.merge(a, record(id: "other"))) {
            XCTAssertEqual($0 as? FieldMerge.MergeError, .mismatch)
        }
        XCTAssertThrowsError(try FieldMerge.merge(a, record(table: .offers))) {
            XCTAssertEqual($0 as? FieldMerge.MergeError, .mismatch)
        }
    }

    func testProjectIdAndSortKeyTakeNonBlankAndSmallestNonZero() throws {
        let a = record(projectId: "", sortKey: 0)
        let b = record(projectId: "p9", sortKey: 7)
        let c = record(projectId: "p9", sortKey: 3)
        XCTAssertEqual(try FieldMerge.merge(a, b).projectId, "p9")
        XCTAssertEqual(try FieldMerge.merge(a, b).sortKey, 7)
        XCTAssertEqual(try FieldMerge.merge(b, c).sortKey, 3)
        XCTAssertEqual(try FieldMerge.merge(a, a).sortKey, 0)
    }

    func testWhitespaceOnlyProjectIdLosesAndNegativeSortKeyCounts() throws {
        let blank = record(projectId: " \t\n", sortKey: -2)
        let real = record(projectId: "p9", sortKey: 5)
        XCTAssertEqual(try FieldMerge.merge(blank, real).projectId, "p9")
        XCTAssertEqual(try FieldMerge.merge(real, blank).projectId, "p9")
        XCTAssertEqual(try FieldMerge.merge(blank, real).sortKey, -2)
        XCTAssertEqual(try FieldMerge.merge(blank, blank).projectId, "")
    }

    func testTouchChangesOnlyTheNamedKeys() {
        let base = record(
            fields: ["name": str("x"), "status": str("open")],
            stamps: ["name": FieldStamp(at: 1, by: d1), "status": FieldStamp(at: 1, by: d1)]
        )
        let touched = FieldMerge.touch(base, changes: ["name": str("y")], stamp: FieldStamp(at: 4, by: d2))
        XCTAssertEqual(touched.fields["name"], str("y"))
        XCTAssertEqual(touched.stamps["name"], FieldStamp(at: 4, by: d2))
        XCTAssertEqual(touched.fields["status"], base.fields["status"])
        XCTAssertEqual(touched.stamps["status"], FieldStamp(at: 1, by: d1))
        XCTAssertNil(touched.stamps["deleted"])
    }

    func testTouchWithNilRemovesTheFieldAndStampsIt() {
        let base = record(fields: ["note": str("x")], stamps: ["note": FieldStamp(at: 1, by: d1)])
        let touched = FieldMerge.touch(base, changes: ["note": nil], stamp: FieldStamp(at: 4, by: d2))
        XCTAssertNil(touched.fields["note"])
        XCTAssertEqual(touched.stamps["note"], FieldStamp(at: 4, by: d2))
    }

    func testDeleteIsAFieldTombstone() throws {
        let base = record(fields: ["name": str("x")], stamps: ["name": FieldStamp(at: 1, by: d1)])
        let deleted = FieldMerge.touch(base, changes: [:], stamp: FieldStamp(at: 5, by: d1), deleted: true)
        XCTAssertTrue(deleted.deleted)
        let undeleted = FieldMerge.touch(deleted, changes: [:], stamp: FieldStamp(at: 9, by: d2), deleted: false)
        XCTAssertFalse(try FieldMerge.merge(deleted, undeleted).deleted)
        XCTAssertFalse(try FieldMerge.merge(undeleted, deleted).deleted)
        // an earlier undelete loses against a later delete
        let laterDelete = FieldMerge.touch(undeleted, changes: [:], stamp: FieldStamp(at: 12, by: d1), deleted: true)
        XCTAssertTrue(try FieldMerge.merge(undeleted, laterDelete).deleted)
        XCTAssertEqual(try FieldMerge.merge(undeleted, laterDelete).stamps["deleted"], FieldStamp(at: 12, by: d1))
    }

    func testZeroStampsAreNotStored() throws {
        let merged = try FieldMerge.merge(record(fields: ["name": str("x")]), record())
        XCTAssertTrue(merged.stamps.isEmpty)
        XCTAssertEqual(merged.fields["name"], str("x"))
    }

    func testStampOrderingUsesUTF16ForTheDeviceId() {
        let low = FieldStamp(at: 4, by: "\u{FF61}")
        let high = FieldStamp(at: 4, by: "\u{1F600}")
        // Swift `<` on String would say low < high (scalar order); UTF-16 order says the opposite.
        XCTAssertTrue(high < low)
        XCTAssertFalse(low < high)
        XCTAssertTrue(FieldStamp(at: 3, by: "z") < FieldStamp(at: 4, by: "a"))
        XCTAssertTrue(FieldStamp.zero < FieldStamp(at: 1, by: ""))
    }

    func testStampWireForm() throws {
        let data = try JSONEncoder().encode(FieldStamp(at: 12, by: d1))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        XCTAssertEqual(object?["at"] as? Int, 12)
        XCTAssertEqual(object?["by"] as? String, d1)
        XCTAssertEqual(try JSONDecoder().decode(FieldStamp.self, from: data), FieldStamp(at: 12, by: d1))
    }

    func testMergeIsCommutativeIdempotentAssociative() throws {
        var rng = SplitMix64(seed: 20260611)
        for caseNo in 0..<500 {
            let a = randomRecord(&rng)
            let b = randomRecord(&rng)
            let c = randomRecord(&rng)
            XCTAssertEqual(try FieldMerge.merge(a, b), try FieldMerge.merge(b, a), "commutative #\(caseNo)")
            XCTAssertEqual(
                try FieldMerge.merge(FieldMerge.merge(a, b), c),
                try FieldMerge.merge(a, FieldMerge.merge(b, c)),
                "associative #\(caseNo)"
            )
            let ab = try FieldMerge.merge(a, b)
            XCTAssertEqual(ab, try FieldMerge.merge(ab, ab), "idempotent #\(caseNo)")
            XCTAssertEqual(ab, try FieldMerge.merge(ab, a), "idempotent with input #\(caseNo)")
        }
    }

    // Small domains force equal stamps, equal keys and absent values.
    private func randomRecord(_ rng: inout SplitMix64) -> SyncRecord {
        let devices = [d1, d2, "\u{FF61}", "\u{1F600}"]
        var fields: [String: WireJSON] = [:]
        var stamps: [String: FieldStamp] = [:]
        for key in ["name", "status", "note", "detail"] {
            if rng.next(4) != 0 { stamps[key] = FieldStamp(at: 1 + Int64(rng.next(3)), by: devices[rng.next(4)]) }
            switch rng.next(4) {
            case 0: break
            case 1: fields[key] = str("v1")
            case 2: fields[key] = str("v2")
            default: fields[key] = .object(["k": .int(Int64(rng.next(2))), "a": str("z")])
            }
        }
        if rng.next(4) != 0 { stamps["deleted"] = FieldStamp(at: 1 + Int64(rng.next(3)), by: devices[rng.next(4)]) }
        return SyncRecord(
            table: .trades,
            id: "t1",
            projectId: ["", "p1", "p2"][rng.next(3)],
            sortKey: Int64(rng.next(3)),
            fields: fields,
            stamps: stamps,
            deleted: rng.next(2) == 0
        )
    }
}

/// Deterministic generator so the generated cases are the same on every run.
private struct SplitMix64 {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next(_ bound: Int) -> Int {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return Int((z ^ (z >> 31)) % UInt64(bound))
    }
}

final class StampClockTests: XCTestCase {
    func testStrictlyIncreasesUnderFrozenClock() async {
        let wall = FakeWallClock(millis: 1_000)
        let clock = StampClock(deviceId: "device-1", now: wall.wallClock, maxSeen: 0, last: 0)
        let first = await clock.next()
        XCTAssertEqual(first, FieldStamp(at: 1_000, by: "device-1"))
        var previous = first
        for _ in 0..<100 {
            let next = await clock.next()
            XCTAssertGreaterThan(next.at, previous.at)
            XCTAssertEqual(next.by, "device-1")
            previous = next
        }
    }

    func testJumpsPastObservedMaxSeen() async {
        let wall = FakeWallClock(millis: 1_000)
        let clock = StampClock(deviceId: "device-1", now: wall.wallClock, maxSeen: 0, last: 0)
        let first = await clock.next()
        XCTAssertEqual(first.at, 1_000)
        await clock.observe(50_000)
        let second = await clock.next()
        let third = await clock.next()
        XCTAssertEqual(second.at, 50_001)
        XCTAssertEqual(third.at, 50_002)
        await clock.observe(10)
        let fourth = await clock.next()
        XCTAssertEqual(fourth.at, 50_003)
    }

    func testStartsPastPersistedMaxSeenAndLast() async {
        let wall = FakeWallClock(millis: 1_000)
        let clock = StampClock(deviceId: "device-1", now: wall.wallClock, maxSeen: 7_000, last: 9_000)
        let stamp = await clock.next()
        XCTAssertEqual(stamp.at, 9_001)
    }

    func testFollowsTheWallClockWhenItIsAhead() async {
        let wall = FakeWallClock(millis: 1_000)
        let clock = StampClock(deviceId: "device-1", now: wall.wallClock, maxSeen: 0, last: 0)
        _ = await clock.next()
        wall.advance(by: 5_000)
        let stamp = await clock.next()
        XCTAssertEqual(stamp.at, 6_000)
    }
}
