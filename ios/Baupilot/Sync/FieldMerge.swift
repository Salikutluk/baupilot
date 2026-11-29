import Foundation

/// Per-field last-write-wins merge, identical to Android's `sync/FieldMerge.kt`.
enum FieldMerge {
    static let deletedKey = "deleted"

    enum MergeError: Error, Equatable {
        case mismatch
    }

    static func merge(_ a: SyncRecord, _ b: SyncRecord) throws -> SyncRecord {
        guard a.table == b.table, a.id == b.id else { throw MergeError.mismatch }

        var keys = Set(a.fields.keys)
        keys.formUnion(b.fields.keys)
        keys.formUnion(a.stamps.keys)
        keys.formUnion(b.stamps.keys)
        keys.insert(deletedKey)

        var fields: [String: WireJSON] = [:]
        var stamps: [String: FieldStamp] = [:]
        var deleted = false
        for key in keys.sorted(by: utf16Less) {
            let winner = pick(
                Candidate(stamp: a.stamps[key] ?? .zero, value: value(of: a, key)),
                Candidate(stamp: b.stamps[key] ?? .zero, value: value(of: b, key))
            )
            if winner.stamp != .zero { stamps[key] = winner.stamp }
            if key == deletedKey {
                deleted = winner.value == .bool(true)
            } else if let value = winner.value {
                fields[key] = value
            }
        }
        return SyncRecord(
            table: a.table,
            id: a.id,
            projectId: [a.projectId, b.projectId].filter { !isBlank($0) }.min(by: utf16Less) ?? "",
            sortKey: [a.sortKey, b.sortKey].filter { $0 != 0 }.min() ?? 0,
            fields: fields,
            stamps: stamps,
            deleted: deleted
        )
    }

    /// Changes only the named keys. A `nil` value removes the field. `deleted` is
    /// stamped only when given.
    static func touch(
        _ r: SyncRecord,
        changes: [String: WireJSON?],
        stamp: FieldStamp,
        deleted: Bool? = nil
    ) -> SyncRecord {
        var fields = r.fields
        var stamps = r.stamps
        for (key, change) in changes {
            fields[key] = change
            stamps[key] = stamp
        }
        if deleted != nil { stamps[deletedKey] = stamp }
        return SyncRecord(
            table: r.table,
            id: r.id,
            projectId: r.projectId,
            sortKey: r.sortKey,
            fields: fields,
            stamps: stamps,
            deleted: deleted ?? r.deleted
        )
    }

    private struct Candidate {
        let stamp: FieldStamp
        let value: WireJSON?
    }

    private static func value(of r: SyncRecord, _ key: String) -> WireJSON? {
        key == deletedKey ? .bool(r.deleted) : r.fields[key]
    }

    /// Greater stamp wins; on an equal stamp the greater canonical JSON (UTF-16 order, absent first) wins.
    private static func pick(_ x: Candidate, _ y: Candidate) -> Candidate {
        if x.stamp != y.stamp { return x.stamp > y.stamp ? x : y }
        return utf16Less(canonical(x.value), canonical(y.value)) ? y : x
    }

    private static func canonical(_ value: WireJSON?) -> String {
        value.map(CanonicalJSON.encode) ?? ""
    }

    private static func utf16Less(_ l: String, _ r: String) -> Bool {
        l.utf16.lexicographicallyPrecedes(r.utf16)
    }

    private static func isBlank(_ s: String) -> Bool {
        s.unicodeScalars.allSatisfy { CharacterSet.whitespacesAndNewlines.contains($0) }
    }
}
