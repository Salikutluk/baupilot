import Foundation
@testable import Baupilot

/// Pull queries the fake gateway can read back: `projectId=<id>`, `after=<updatedAt>|<id>` and `limit=<n>`.
struct FakePullQueries: PullQueryBuilder {
    func page(projectId: String, cursor: PullCursor?, limit: Int) -> [String] {
        var queries = ["projectId=\(projectId)"]
        if let cursor { queries.append("after=\(cursor.updatedAt)|\(cursor.id)") }
        queries.append("limit=\(limit)")
        return queries
    }

    func projects(limit: Int) -> [String] { ["projects", "limit=\(limit)"] }
}

/// In-memory remote tables and buckets. `$updatedAt` is a fake clock that ticks one second per write; listing keys
/// on the VALUES of `($updatedAt, $id)`, so it follows a row's value, not its position.
final class FakeGateway: RemoteGateway, @unchecked Sendable {
    typealias Failure = @Sendable (_ operation: String, _ table: SyncSchema.Table?, _ id: String) -> RemoteError?
    typealias BeforeUpsert = @Sendable (_ table: SyncSchema.Table, _ id: String) async -> Void

    private let lock = NSLock()
    private var online = true
    private var access = true
    private var failure: Failure?
    private var beforeUpsert: BeforeUpsert?
    private var now = Date(timeIntervalSince1970: 1_767_225_600)
    private var callLog: [String] = []
    private var cursorLog: [(table: SyncSchema.Table, cursor: PullCursor?)] = []
    private var uploadLog: [String: String] = [:]
    private var tables: [SyncSchema.Table: [String: [String: WireJSON]]] = [:]

    // MARK: - test controls

    func setOnline(_ value: Bool) { locked { online = value } }
    func setAccess(_ value: Bool) { locked { access = value } }
    func setFailure(_ value: Failure?) { locked { failure = value } }
    func setBeforeUpsert(_ value: BeforeUpsert?) { locked { beforeUpsert = value } }

    var calls: [String] { locked { callLog } }
    var upserts: [String] { calls.filter { $0.hasPrefix("upsertRow:") } }
    var listCursors: [(table: SyncSchema.Table, cursor: PullCursor?)] { locked { cursorLog } }
    var uploads: [String: String] { locked { uploadLog } }

    func clearListCursors() { locked { cursorLog.removeAll() } }

    /// The server's view of one row.
    func record(_ table: SyncSchema.Table, _ id: String) -> SyncRecord? {
        locked { tables[table]?[id] }.flatMap { RowCodec.decode(table: table, row: $0) }
    }

    func rowCount(_ table: SyncSchema.Table) -> Int { locked { tables[table]?.count ?? 0 } }

    /// Stores `record` as if it had been written at `at` (default: one tick after the previous write).
    func put(_ record: SyncRecord, at: Date? = nil) {
        store(table: record.table, id: record.id, data: RowCodec.encode(record), at: at)
    }

    /// Stores a raw column map, for rows a real client would never write.
    func putRaw(_ table: SyncSchema.Table, id: String, data: [String: WireJSON], at: Date? = nil) {
        store(table: table, id: id, data: data, at: at)
    }

    func remove(_ table: SyncSchema.Table, _ id: String) {
        locked { _ = tables[table]?.removeValue(forKey: id) }
    }

    static func format(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSxxx"
        return formatter.string(from: date)
    }

    static func date(_ text: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: text)
    }

    // MARK: - RemoteGateway

    func getRow(table: SyncSchema.Table, id: String) async throws -> [String: WireJSON]? {
        try enter("getRow", table, id)
        return locked { tables[table]?[id] }
    }

    /// S2: when set, `mergeRow` merges on the "server" like the `merge-row` Function; otherwise it is missing (`nil`).
    var mergesOnServer: Bool {
        get { locked { serverMerge } }
        set { locked { serverMerge = newValue } }
    }
    private var serverMerge = false

    func mergeRow(table: SyncSchema.Table, id: String, data: [String: WireJSON]) async throws -> [String: WireJSON]? {
        try enter("mergeRow", table, id)
        guard mergesOnServer else { return nil }
        var row = data
        row["$id"] = .string(id)
        guard let incoming = RowCodec.decode(table: table, row: row) else { return nil }
        var merged = incoming
        if let current = record(table, id) { merged = try FieldMerge.merge(incoming, current) }
        store(table: table, id: id, data: RowCodec.encode(merged), at: nil)
        var out = RowCodec.encode(merged)
        out["$id"] = .string(id)
        return out
    }

    func upsertRow(table: SyncSchema.Table, id: String, data: [String: WireJSON]) async throws {
        try enter("upsertRow", table, id)
        if let hook = locked({ beforeUpsert }) { await hook(table, id) }
        store(table: table, id: id, data: data, at: nil)
    }

    func listRows(table: SyncSchema.Table, queries: [String]) async throws -> [[String: WireJSON]] {
        if queries.contains("projects") {
            // M10 S1: every stored projects row is readable (row security is the server's).
            try enter("listProjects", table, "*")
            return locked { Array((tables[table] ?? [:]).values) }.sorted { Self.key($0) < Self.key($1) }
        }
        var projectId = ""
        var cursor: PullCursor?
        var limit = Int.max
        for query in queries {
            if query.hasPrefix("projectId=") { projectId = String(query.dropFirst(10)) }
            if query.hasPrefix("limit=") { limit = Int(query.dropFirst(6)) ?? limit }
            if query.hasPrefix("after=") {
                let parts = query.dropFirst(6).split(separator: "|", maxSplits: 1, omittingEmptySubsequences: false)
                cursor = PullCursor(updatedAt: String(parts[0]), id: String(parts[1]))
            }
        }
        try enter("listRows", table, projectId)
        locked { cursorLog.append((table, cursor)) }
        let rows: [[String: WireJSON]] = locked { Array((tables[table] ?? [:]).values) }
        return rows
            .filter { Self.string($0["projectId"]) == projectId }
            .filter { row in cursor.map { Self.isAfter(row, $0) } ?? true }
            .sorted { Self.key($0) < Self.key($1) }
            .prefix(limit)
            .map { $0 }
    }

    func deleteRow(table: SyncSchema.Table, id: String) async throws {
        try enter("deleteRow", table, id)
        remove(table, id)
    }

    func uploadFile(bucket: SyncSchema.Bucket, fileId: String, name: String, mime: String, url: URL) async throws {
        try enter("uploadFile", nil, fileId)
        locked { if uploadLog["\(bucket.rawValue)/\(fileId)"] == nil { uploadLog["\(bucket.rawValue)/\(fileId)"] = name } }
    }

    /// Bytes `downloadFile` returns, by `<bucket>/<fileId>`.
    var files: [String: Data] {
        get { locked { fileStore } }
        set { locked { fileStore = newValue } }
    }
    private var fileStore: [String: Data] = [:]

    func downloadFile(bucket: SyncSchema.Bucket, fileId: String) async throws -> Data {
        try enter("downloadFile", nil, fileId)
        guard let data = locked({ fileStore["\(bucket.rawValue)/\(fileId)"] }) else { throw RemoteError.notFound }
        return data
    }

    func currentUserId() async throws -> String {
        try enter("currentUserId", nil, "")
        return "user"
    }

    func hasLiveMembership(projectId: String, userId: String) async throws -> Bool {
        try enter("hasLiveMembership", .members, projectId)
        return locked { access }
    }

    // MARK: - internals

    private func locked<T>(_ body: () -> T) -> T {
        lock.lock()
        defer { lock.unlock() }
        return body()
    }

    private func enter(_ operation: String, _ table: SyncSchema.Table?, _ id: String) throws {
        let (isOnline, hook) = locked { () -> (Bool, Failure?) in
            callLog.append("\(operation):\(table?.rawValue ?? "-")/\(id)")
            return (online, failure)
        }
        if !isOnline { throw RemoteError.transient }
        if let error = hook?(operation, table, id) { throw error }
    }

    private func store(table: SyncSchema.Table, id: String, data: [String: WireJSON], at: Date?) {
        locked {
            let stamp: Date
            if let at {
                stamp = at
            } else {
                now = now.addingTimeInterval(1)
                stamp = now
            }
            var row = data
            row["$id"] = .string(id)
            row["$updatedAt"] = .string(Self.format(stamp))
            tables[table, default: [:]][id] = row
        }
    }

    private static func string(_ value: WireJSON?) -> String {
        if case let .string(text)? = value { return text }
        return ""
    }

    private static func key(_ row: [String: WireJSON]) -> String {
        string(row["$updatedAt"]) + "|" + string(row["$id"])
    }

    private static func isAfter(_ row: [String: WireJSON], _ cursor: PullCursor) -> Bool {
        let at = string(row["$updatedAt"])
        return at > cursor.updatedAt || (at == cursor.updatedAt && string(row["$id"]) > cursor.id)
    }
}
