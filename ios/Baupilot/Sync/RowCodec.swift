import Foundation

/// Maps a `SyncRecord` to the flat column map of a remote row and back. Json and long-text columns hold their
/// value as JSON text, so a string, an object and an array all round-trip. Remote data is untrusted: unknown
/// columns, null values and values of the wrong type are dropped on the way in. Ported from Android's
/// `sync/RowCodec.kt`.
enum RowCodec {
    static func columns(_ table: SyncSchema.Table) -> [SyncSchema.Column] {
        SyncSchema.fixtureColumns(table) + SyncSchema.extraColumns(table)
    }

    /// The request body. A column without a value is left out: a `null` would clear what another device wrote.
    static func encode(_ r: SyncRecord) -> [String: WireJSON] {
        var data: [String: WireJSON] = [
            "projectId": .string(r.projectId),
            "sortKey": .int(r.sortKey),
            "stamps": .string(String(decoding: StampCodec.encode(r.stamps), as: UTF8.self)),
            "deleted": .bool(r.deleted),
        ]
        for column in columns(r.table) {
            guard let value = r.fields[column.name], let encoded = encode(value, column.kind) else { continue }
            data[column.name] = encoded
        }
        return data
    }

    /// The record of one remote row, or `nil` when the row has no `$id`. Only schema columns are read, so
    /// `$`-attributes never become fields.
    static func decode(table: SyncSchema.Table, row: [String: WireJSON]) -> SyncRecord? {
        guard case let .string(id)? = row["$id"] else { return nil }
        var fields: [String: WireJSON] = [:]
        for column in columns(table) {
            if let raw = row[column.name], let value = decode(raw, column.kind) { fields[column.name] = value }
        }
        var projectId = ""
        if case let .string(value)? = row["projectId"] { projectId = value }
        var deleted = false
        if case let .bool(value)? = row["deleted"] { deleted = value }
        return SyncRecord(
            table: table, id: id, projectId: projectId, sortKey: sortKey(row["sortKey"]),
            fields: fields, stamps: stamps(row["stamps"]), deleted: deleted
        )
    }

    // MARK: - columns

    private static func encode(_ value: WireJSON, _ kind: SyncSchema.Kind) -> WireJSON? {
        if value == .null { return nil }
        switch kind {
        case .text:
            if case .string = value { return value }
            return .string(CanonicalJSON.encode(value))
        case .long:
            switch value {
            case .int: return value
            case .double(let d): return integral(d).map(WireJSON.int)
            case .string(let s): return Int64(s).map(WireJSON.int)
            default: return nil
            }
        case .bool:
            switch value {
            case .bool: return value
            case .string("true"): return .bool(true)
            case .string("false"): return .bool(false)
            default: return nil
            }
        case .json, .longText:
            return .string(CanonicalJSON.encode(value))
        }
    }

    private static func decode(_ raw: WireJSON, _ kind: SyncSchema.Kind) -> WireJSON? {
        switch kind {
        case .text:
            if case .string = raw { return raw }
            return nil
        case .long:
            switch raw {
            case .int: return raw
            case .double(let d): return integral(d).map(WireJSON.int)
            default: return nil
            }
        case .bool:
            if case .bool = raw { return raw }
            return nil
        case .json, .longText:
            guard case let .string(text) = raw, let parsed = try? WireJSON(data: Data(text.utf8)), parsed != .null
            else { return nil }
            return parsed
        }
    }

    /// The value as an `Int64` when it is a whole number in range.
    private static func integral(_ d: Double) -> Int64? {
        guard d.isFinite, d == d.rounded(.towardZero), abs(d) < 9.2e18 else { return nil }
        return Int64(d)
    }

    private static func sortKey(_ raw: WireJSON?) -> Int64 {
        switch raw {
        case .int(let v)?: return v
        case .double(let d)?: return d.isFinite && abs(d) < 9.2e18 ? Int64(d) : 0
        default: return 0
        }
    }

    private static func stamps(_ raw: WireJSON?) -> [String: FieldStamp] {
        guard case let .string(text)? = raw, let data = text.data(using: .utf8),
              let decoded = try? StampCodec.decode(data)
        else { return [:] }
        return decoded
    }
}
