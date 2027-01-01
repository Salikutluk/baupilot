import XCTest
@testable import Baupilot

/// Rows whose id the server refuses (longer than 36 characters) are renamed, with their references.
final class IdRepairTests: XCTestCase {
    private let pid = "p0123456789abcdef"
    private let hex = "0123456789abcdef0123456789abcdef"
    private let old = FieldStamp(at: 10, by: "dev")
    private let repair = FieldStamp(at: 99, by: "dev")

    private func record(_ table: SyncSchema.Table, _ id: String, _ fields: [String: WireJSON]) -> SyncRecord {
        SyncRecord(
            table: table, id: id, projectId: pid, sortKey: 1, fields: fields,
            stamps: Dictionary(uniqueKeysWithValues: fields.keys.map { ($0, old) }), deleted: false)
    }

    func testRepairedIdsFitAndAreDeterministic() {
        XCTAssertEqual(RemoteIds.repaired("firm_\(hex)", projectId: pid), "fm_\(hex)")
        XCTAssertEqual(RemoteIds.repaired("expense_\(hex)", projectId: pid), "ex_\(hex)")
        XCTAssertEqual(RemoteIds.repaired("payment_\(hex)", projectId: pid), "pm_\(hex)")
        XCTAssertEqual(RemoteIds.repaired("funding_\(hex)", projectId: pid), "fu_\(hex)")
        XCTAssertNil(RemoteIds.repaired("of_\(hex)", projectId: pid))
        let trade = RemoteIds.composite(projectId: pid, "t_\(hex)")
        XCTAssertEqual(trade.count, 34)
        XCTAssertEqual(RemoteIds.repaired("\(pid).t_\(hex)", projectId: pid), trade)
        XCTAssertEqual(RemoteIds.composite(projectId: pid, "rohbau"), "\(pid).rohbau")
    }

    func testRenamesLongRowsRewritesReferencesAndRequeues() async throws {
        let store = try LocalStore.make(inMemory: true, url: nil)
        let firm = "firm_\(hex)"
        let funding = "funding_\(hex)"
        let tradeRow = "\(pid).t_\(hex)"
        try await store.apply(merged: record(.firms, firm, ["id": .string(firm), "name": .string("Hausbau GmbH")]))
        try await store.apply(merged: record(.offers, "of_1", ["id": .string("of_1"), "firmId": .string(firm)]))
        try await store.apply(merged: record(.funding, funding, ["id": .string(funding), "kind": .string("own")]))
        try await store.apply(merged: record(.payments, "pm_1", [
            "id": .string("pm_1"), "splits": .array([.object(["fundingId": .string(funding), "cents": .int(5)])]),
        ]))
        try await store.apply(merged: record(.trades, tradeRow, ["id": .string("t_\(hex)"), "name": .string("PV")]))
        try await store.apply(merged: record(.trades, "\(pid).rohbau", ["id": .string("rohbau")]))
        for (table, id) in [(SyncSchema.Table.firms, firm), (.funding, funding), (.trades, tradeRow)] {
            try await store.enqueueUpsert(table: table, rowId: id, projectId: pid)
        }
        for op in try await store.outbox() { try await store.markFailed(op: op, error: "merge-row answered 400") }
        let hasLong = try await store.hasLongIds()
        XCTAssertTrue(hasLong)

        let renamed = try await store.repairLongIds(stamp: repair)
        XCTAssertEqual(renamed, 3)

        let gone = try await store.record(table: .firms, id: firm)
        XCTAssertNil(gone)
        let newFirm = try await store.record(table: .firms, id: "fm_\(hex)")
        XCTAssertEqual(newFirm?.fields["id"], .string("fm_\(hex)"))
        XCTAssertEqual(newFirm?.fields["name"], .string("Hausbau GmbH"))
        let offer = try await store.record(table: .offers, id: "of_1")
        XCTAssertEqual(offer?.fields["firmId"], .string("fm_\(hex)"))
        XCTAssertEqual(offer?.stamps["firmId"], repair)
        let payment = try await store.record(table: .payments, id: "pm_1")
        XCTAssertEqual(payment?.fields["splits"], .array([.object(["fundingId": .string("fu_\(hex)"), "cents": .int(5)])]))
        let trade = try await store.record(table: .trades, id: RemoteIds.composite(projectId: pid, "t_\(hex)"))
        XCTAssertEqual(trade?.fields["id"], .string("t_\(hex)"))
        let untouched = try await store.record(table: .trades, id: "\(pid).rohbau")
        XCTAssertEqual(untouched?.stamps["id"], old)

        let ops = try await store.outbox()
        XCTAssertTrue(ops.allSatisfy { $0.state == .pending && $0.rowId.count <= 36 })
        XCTAssertEqual(Set(ops.map(\.rowId)), [
            "fm_\(hex)", "fu_\(hex)", RemoteIds.composite(projectId: pid, "t_\(hex)"), "of_1", "pm_1",
        ])
        let stillLong = try await store.hasLongIds()
        XCTAssertFalse(stillLong)
        let again = try await store.repairLongIds(stamp: repair)
        XCTAssertEqual(again, 0)
    }
}
