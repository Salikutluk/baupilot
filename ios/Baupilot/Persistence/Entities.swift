import Foundation
import SwiftData

/// One synced row. `fields` is canonical JSON of the fixture object plus the table's extra columns,
/// `stamps` canonical JSON of `{field: {"at", "by"}}`.
@Model
final class RecordEntity {
    @Attribute(.unique) var key: String
    var table: String
    var id: String
    var projectId: String
    var sortKey: Int64
    var fields: Data
    var stamps: Data
    /// The tombstone flag (`deleted` on the wire). A SwiftData property named `deleted` reads back `false`
    /// after a save, so the stored name differs.
    var tombstone: Bool

    init(
        key: String,
        table: String,
        id: String,
        projectId: String,
        sortKey: Int64,
        fields: Data,
        stamps: Data,
        tombstone: Bool
    ) {
        self.key = key
        self.table = table
        self.id = id
        self.projectId = projectId
        self.sortKey = sortKey
        self.fields = fields
        self.stamps = stamps
        self.tombstone = tombstone
    }
}

enum OutboxKind: String, Sendable, Equatable {
    case upsert, uploadFile, deleteProject
}

/// `failed` is a dead letter, `parked` waits for the next login.
enum OutboxState: String, Sendable, Equatable {
    case pending, failed, parked
}

@Model
final class OutboxEntity {
    @Attribute(.unique) var seq: Int64
    var kind: String
    var table: String
    var rowId: String
    var projectId: String
    var payload: Data?
    var state: String
    var attempts: Int
    var lastError: String?

    init(
        seq: Int64,
        kind: String,
        table: String,
        rowId: String,
        projectId: String,
        payload: Data?,
        state: String,
        attempts: Int,
        lastError: String?
    ) {
        self.seq = seq
        self.kind = kind
        self.table = table
        self.rowId = rowId
        self.projectId = projectId
        self.payload = payload
        self.state = state
        self.attempts = attempts
        self.lastError = lastError
    }
}

@Model
final class StateEntity {
    @Attribute(.unique) var key: String
    var value: String

    init(key: String, value: String) {
        self.key = key
        self.value = value
    }
}

/// An outbox row as a value, safe to hand across the store's actor boundary.
struct OutboxOp: Equatable, Sendable {
    let seq: Int64
    let kind: OutboxKind
    let table: String
    let rowId: String
    let projectId: String
    let payload: Data?
    let state: OutboxState
    let attempts: Int
    let lastError: String?
}

enum LocalStoreError: Error, Equatable {
    case corrupt(String)
}

/// Keys of the `StateEntity` table.
enum StateKey {
    static let dataVersion = "dataVersion"
    static let maxSeenAt = "maxSeenAt"
    static let lastStamp = "lastStamp"
    static let seededFixtureSha = "seededFixtureSha"
    static let deviceId = "deviceId"
    static let cachedUser = "cachedUser"
    static let cachedRole = "cachedRole"
    static let pushTargetId = "push.targetId"
    static let pushToken = "push.token"
    /// The largest outbox `seq` ever handed out; it only grows, like SQLite AUTOINCREMENT.
    static let outboxSeq = "outbox.seq"
    /// docs/ux-review-feedback.md FB-17a: epoch milliseconds of the last completed drain; local state only.
    static let lastSyncAt = "lastSyncAt"

    static func known(_ projectId: String) -> String { "known:\(projectId)" }
    static func cursor(projectId: String, table: SyncSchema.Table) -> String { "cursor:\(projectId):\(table.rawValue)" }
    static func discarded(_ draftId: String) -> String { "discarded:\(draftId)" }
}

extension RecordEntity {
    static func key(table: SyncSchema.Table, id: String) -> String { "\(table.rawValue)/\(id)" }

    convenience init(record: SyncRecord) {
        self.init(
            key: Self.key(table: record.table, id: record.id),
            table: record.table.rawValue,
            id: record.id,
            projectId: record.projectId,
            sortKey: record.sortKey,
            fields: WireJSON.object(record.fields).data(),
            stamps: StampCodec.encode(record.stamps),
            tombstone: record.deleted
        )
    }

    func replace(with record: SyncRecord) {
        projectId = record.projectId
        sortKey = record.sortKey
        fields = WireJSON.object(record.fields).data()
        stamps = StampCodec.encode(record.stamps)
        tombstone = record.deleted
    }

    func syncRecord() throws -> SyncRecord {
        guard let table = SyncSchema.Table(rawValue: table),
              case let .object(fields)? = try? WireJSON(data: fields),
              let stamps = try? StampCodec.decode(stamps)
        else { throw LocalStoreError.corrupt(key) }
        return SyncRecord(
            table: table, id: id, projectId: projectId, sortKey: sortKey,
            fields: fields, stamps: stamps, deleted: tombstone
        )
    }

    /// True when no field was ever written or pulled; unparseable stamps count as touched.
    var isUntouched: Bool {
        guard let parsed = try? StampCodec.decode(stamps) else { return false }
        return parsed.values.allSatisfy { $0 == .zero }
    }
}

extension OutboxEntity {
    func op() -> OutboxOp {
        OutboxOp(
            seq: seq,
            kind: OutboxKind(rawValue: kind) ?? .upsert,
            table: table,
            rowId: rowId,
            projectId: projectId,
            payload: payload,
            state: OutboxState(rawValue: state) ?? .failed,
            attempts: attempts,
            lastError: lastError
        )
    }
}

/// Stored form of a record's stamps.
enum StampCodec {
    static func encode(_ stamps: [String: FieldStamp]) -> Data {
        WireJSON.object(stamps.mapValues { .object(["at": .int($0.at), "by": .string($0.by)]) }).data()
    }

    static func decode(_ data: Data) throws -> [String: FieldStamp] {
        guard case let .object(members) = try WireJSON(data: data) else {
            throw LocalStoreError.corrupt("stamps")
        }
        var stamps: [String: FieldStamp] = [:]
        for (key, value) in members {
            guard case let .object(stamp) = value, case let .int(at)? = stamp["at"], case let .string(by)? = stamp["by"] else {
                throw LocalStoreError.corrupt("stamps.\(key)")
            }
            stamps[key] = FieldStamp(at: at, by: by)
        }
        return stamps
    }
}
