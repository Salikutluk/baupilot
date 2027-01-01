import CryptoKit
import Foundation
import SwiftData

/// Row ids the server accepts: Appwrite ids and the `merge-row` function both allow at most 36 characters. Firms,
/// expenses, payments and Geldquellen used to get a long prefix plus 32 hex digits (37–40 characters), and an added
/// trade (and the inspection of a created project) the row id `<projectId>.t_<32 hex>` (52 characters); every push of
/// such a row was refused for good ("Änderungen konnten nicht gesendet werden"). New ids fit, and `repairLongIds`
/// renames the rows already made, which never reached the server.
enum RemoteIds {
    static let maxLength = 36

    /// The long prefix of the old ids and its short replacement. The 32 hex digits stay, so a rename is deterministic
    /// and every device renames a reference the same way.
    static let shortened: [(long: String, short: String)] = [
        ("firm_", "fm_"), ("expense_", "ex_"), ("payment_", "pm_"), ("funding_", "fu_"),
    ]

    static let firm = "fm_"
    static let expense = "ex_"
    static let payment = "pm_"
    static let funding = "fu_"

    /// The row id of a project's trade (and of a created project's inspection): `<projectId>.<tradeId>` when that
    /// fits, else `r_` and 32 hex digits of its SHA-256.
    static func composite(projectId: String, _ suffix: String) -> String {
        let id = "\(projectId).\(suffix)"
        return id.count <= maxLength ? id : hashed(id)
    }

    private static func hashed(_ id: String) -> String {
        "r_" + String(SHA256.hash(data: Data(id.utf8)).map { String(format: "%02x", $0) }.joined().prefix(32))
    }

    /// The repaired id of a row, or `nil` when it is short enough or of no kind this repair knows.
    static func repaired(_ id: String, projectId: String) -> String? {
        guard id.count > maxLength else { return nil }
        for pair in shortened where id.hasPrefix(pair.long) {
            let short = pair.short + id.dropFirst(pair.long.count)
            return short.count <= maxLength ? short : nil
        }
        if !projectId.isEmpty, id.hasPrefix("\(projectId).") { return hashed(id) }
        return nil
    }

    /// `value` with every string equal to an old id replaced by its new id, at any depth.
    static func renamed(_ value: WireJSON, _ renames: [String: String]) -> WireJSON {
        switch value {
        case .string(let text): .string(renames[text] ?? text)
        case .array(let items): .array(items.map { renamed($0, renames) })
        case .object(let members): .object(members.mapValues { renamed($0, renames) })
        default: value
        }
    }
}

extension LocalStore {
    /// Whether an outbox entry still names a row id the server refuses. Every row made on this device has an entry
    /// until it is sent, so the outbox is enough to look at.
    func hasLongIds() throws -> Bool {
        try modelContext.fetch(FetchDescriptor<OutboxEntity>()).contains { $0.rowId.count > RemoteIds.maxLength }
    }

    /// Renames every row with a refused id, rewrites the references to it (offers.firmId, outgoing.firmId, the
    /// Geldquellen of payments.splits, …) with `stamp`, and queues a fresh upsert for each changed row; the old,
    /// failed outbox entries of a renamed row are dropped. One transaction. Returns the number of renamed rows.
    @discardableResult
    func repairLongIds(stamp: FieldStamp) throws -> Int {
        let all = try modelContext.fetch(FetchDescriptor<RecordEntity>())
        var renames: [String: String] = [:]
        for row in all {
            if let short = RemoteIds.repaired(row.id, projectId: row.projectId) { renames[row.id] = short }
        }
        guard !renames.isEmpty else { return 0 }
        let taken = Set(all.map(\.key))
        try write {
            for row in all {
                let oldId = row.id
                if let newId = renames[oldId] {
                    let newKey = "\(row.table)/\(newId)"
                    // A row with the new id already exists (never expected): keep both rather than overwrite.
                    if taken.contains(newKey) { continue }
                    row.id = newId
                    row.key = newKey
                    let table = row.table
                    for op in try modelContext.fetch(FetchDescriptor<OutboxEntity>(
                        predicate: #Predicate { $0.rowId == oldId && $0.table == table })) {
                        modelContext.delete(op)
                    }
                }
                guard case let .object(fields) = (try? WireJSON(data: row.fields)) ?? .null,
                      var stamps = try? StampCodec.decode(row.stamps) else { continue }
                var changed = row.id != oldId
                var updated = fields
                for (name, value) in fields {
                    let next = RemoteIds.renamed(value, renames)
                    if next != value {
                        updated[name] = next
                        stamps[name] = stamp
                        changed = true
                    }
                }
                guard changed else { continue }
                row.fields = WireJSON.object(updated).data()
                row.stamps = StampCodec.encode(stamps)
                if let table = SyncSchema.Table(rawValue: row.table) {
                    try enqueueUpsertInTransaction(table: table, rowId: row.id, projectId: row.projectId)
                }
            }
            try bumpDataVersionInTransaction()
        }
        return renames.count
    }
}
