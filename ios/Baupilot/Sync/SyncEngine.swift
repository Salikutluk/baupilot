import Foundation
import OSLog

enum DrainOutcome: Equatable, Sendable {
    case done(pushed: Int, pulled: Int, failed: Int, parked: Int)
    case retry
    case authRequired
    case notConfigured
    case notLoggedIn
}

/// A value pair of `$updatedAt` and `$id`, never a document cursor: it stays valid when its row moves or vanishes.
struct PullCursor: Equatable, Sendable {
    let updatedAt: String
    let id: String
}

/// Builds the `listRows` queries of one pull page. The real builder lives with the Appwrite client.
protocol PullQueryBuilder: Sendable {
    func page(projectId: String, cursor: PullCursor?, limit: Int) -> [String]
    /// M10 S1: every readable projects row.
    func projects(limit: Int) -> [String]
}

/// Pushes the outbox and pulls the remote state. One drain at a time; the whole outbox and every local project are
/// covered by a drain. Ported from Android's `sync/SyncEngine.kt`.
actor SyncEngine {
    private static let log = Logger(subsystem: "de.baupilot", category: "sync")

    /// Raised inside a drain to end it with `outcome`.
    private struct Stop: Error {
        let outcome: DrainOutcome
    }

    /// Raised by `guarded` for a failure that skips one project or table without ending the drain.
    private struct Skip: Error {}

    /// An op whose data cannot be sent; it goes to the dead letter.
    private struct BadData: Error {
        let reason: String
    }

    private struct Counts {
        var pushed = 0
        var pulled = 0
        var failed = 0
        var parked = 0
    }

    private static let bootstrapRoles: Set<String> = ["bauherr", "architekt"]
    private static let maxRounds = 3
    private static let overlapMillis: Int64 = 5_000
    private static let knownFlag = "1"

    private let store: LocalStore
    private let gateway: RemoteGateway?
    private let session: SessionState
    private let clock: StampClock
    private let files: FileStore
    private let queries: PullQueryBuilder
    private let pageSize: Int
    /// docs/ux-review-feedback.md FB-17a: the time of a completed drain, kept as `StateKey.lastSyncAt`.
    private let now: @Sendable () -> Date
    private var busy = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    init(
        store: LocalStore,
        gateway: RemoteGateway?,
        session: SessionState,
        clock: StampClock,
        files: FileStore,
        queries: PullQueryBuilder,
        pageSize: Int = 100,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.store = store
        self.gateway = gateway
        self.session = session
        self.clock = clock
        self.files = files
        self.queries = queries
        self.pageSize = pageSize
        self.now = now
    }

    func drain() async -> DrainOutcome {
        await acquire()
        defer { release() }
        guard let gateway else { return .notConfigured }
        guard session.userId != nil else { return .notLoggedIn }
        var counts = Counts()
        do {
            // Rows whose id the server refuses (longer than 36 characters) are renamed before anything is sent.
            if try await store.hasLongIds() {
                let renamed = try await store.repairLongIds(stamp: await clock.next())
                Self.log.notice("Renamed \(renamed, privacy: .public) rows with too long ids")
            }
            let purged = try await checkProjects(gateway)
            for round in 1...Self.maxRounds {
                try await pushAll(gateway, &counts)
                try await pullAll(gateway, &counts, purged: purged)
                if round == Self.maxRounds { break }
                if try await store.head() == nil { break }
            }
            try? await store.setState(StateKey.lastSyncAt, String(Int64(now().timeIntervalSince1970 * 1000)))
            return .done(pushed: counts.pushed, pulled: counts.pulled, failed: counts.failed, parked: counts.parked)
        } catch let stop as Stop {
            return stop.outcome
        } catch {
            Self.log.warning("Drain stopped by a local failure: \(String(describing: error), privacy: .public)")
            return .retry
        }
    }

    private func acquire() async {
        if !busy {
            busy = true
            return
        }
        await withCheckedContinuation { waiters.append($0) }
    }

    private func release() {
        if waiters.isEmpty {
            busy = false
        } else {
            waiters.removeFirst().resume()
        }
    }

    // MARK: - project check

    /// Sets, bootstraps or purges per project; returns the ids purged during this drain.
    private func checkProjects(_ gateway: RemoteGateway) async throws -> Set<String> {
        try await discoverProjects(gateway)
        var purged: Set<String> = []
        for id in try await store.localProjectIds() {
            let row: [String: WireJSON]?
            do {
                row = try await guarded { try await gateway.getRow(table: .projects, id: id) }
            } catch is Skip {
                continue
            }
            let known = await store.state(LocalStore.knownKey(id)) != nil
            if row != nil {
                if !known { try await store.setState(LocalStore.knownKey(id), Self.knownFlag) }
            } else if known {
                if try await stillMember(gateway, projectId: id) {
                    try await store.purge(projectId: id, files: files)
                    purged.insert(id)
                }
            } else if let role = session.role, Self.bootstrapRoles.contains(role) {
                try await store.enqueueBootstrap(projectId: id)
            }
        }
        return purged
    }

    /// M10 S1: a project the user joined elsewhere (invitation, another device) arrives as its readable projects row
    /// (row security); it is stored and marked known, so this drain pulls it. A project deleted on this device (its
    /// delete still queued) is not brought back. Offline the discovery is skipped and the drain goes on.
    private func discoverProjects(_ gateway: RemoteGateway) async throws {
        let rows: [[String: WireJSON]]
        do {
            rows = try await guarded { try await gateway.listRows(table: .projects, queries: queries.projects(limit: pageSize)) }
        } catch is Skip {
            return
        } catch let stop as Stop where stop.outcome == .retry {
            return
        }
        let local = Set(try await store.localProjectIds())
        let deleting = Set(try await store.outbox().filter { $0.kind == .deleteProject }.map(\.rowId))
        for raw in rows {
            guard let decoded = Self.restricted(RowCodec.decode(table: .projects, row: raw), table: .projects),
                  !local.contains(decoded.id), !deleting.contains(decoded.id),
                  try await store.record(table: .projects, id: decoded.id) == nil else { continue }
            let record = SyncRecord(
                table: .projects, id: decoded.id, projectId: decoded.id, sortKey: decoded.sortKey,
                fields: decoded.fields, stamps: decoded.stamps, deleted: false)
            try await store.apply(merged: record)
            try await store.setState(LocalStore.knownKey(decoded.id), Self.knownFlag)
        }
    }

    /// A `row_not_found` for the projects row proves deletion only for a caller who can read the project: a removed
    /// member or an expired session gets the same 404. So the purge needs a live session and the user's own member
    /// row; a failed proof keeps the project and its unsynced captures.
    private func stillMember(_ gateway: RemoteGateway, projectId: String) async throws -> Bool {
        guard let userId = session.userId else { return false }
        do {
            return try await guarded { try await gateway.hasLiveMembership(projectId: projectId, userId: userId) }
        } catch is Skip {
            return false
        }
    }

    // MARK: - push

    /// Sends the ops queued when the round starts; ops written meanwhile (also re-queued edits) wait for the next round.
    private func pushAll(_ gateway: RemoteGateway, _ counts: inout Counts) async throws {
        guard let last = try await store.outbox().map(\.seq).max() else { return }
        // The store hands out `last + 1` and so reuses a seq once its op is gone. An op whose seq was already pushed
        // in this round is therefore a re-queued edit, and it waits for the next round.
        var handled: Set<Int64> = []
        while let op = try await store.head(), op.seq <= last, handled.insert(op.seq).inserted {
            do {
                try await push(gateway, op)
                counts.pushed += 1
            } catch let error as RemoteError {
                switch error {
                case .offline, .unavailable, .transient:
                    throw Stop(outcome: .retry)
                case .auth:
                    throw await authRequired()
                case .forbidden:
                    try await store.park(op: op)
                    counts.parked += 1
                case .notFound, .conflict, .permanent:
                    try await store.markFailed(op: op, error: error.summary)
                    counts.failed += 1
                }
            } catch is URLError {
                throw Stop(outcome: .retry)
            } catch let bad as BadData {
                try await store.markFailed(op: op, error: bad.reason)
                counts.failed += 1
            } catch let bad as WireJSON.ParseError {
                try await store.markFailed(op: op, error: bad.reason)
                counts.failed += 1
            } catch let bad as FieldMerge.MergeError {
                try await store.markFailed(op: op, error: "\(bad)")
                counts.failed += 1
            }
        }
    }

    private func push(_ gateway: RemoteGateway, _ op: OutboxOp) async throws {
        switch op.kind {
        case .upsert:
            try await pushUpsert(gateway, op)
        case .uploadFile:
            try await pushUpload(gateway, op)
        case .deleteProject:
            do {
                try await gateway.deleteRow(table: .projects, id: op.rowId)
            } catch RemoteError.notFound {
                // Already gone: that is the goal.
            }
            try await store.delete(op: op)
        }
    }

    private func pushUpsert(_ gateway: RemoteGateway, _ op: OutboxOp) async throws {
        guard let table = SyncSchema.Table(rawValue: op.table) else { throw BadData(reason: "Unknown table \(op.table)") }
        guard let local = try await store.record(table: table, id: op.rowId) else {
            try await store.delete(op: op)
            return
        }
        // S2/S1: the server merges and writes (Function `merge-row`); a refusal throws like any remote failure.
        let raw = try await gateway.mergeRow(table: table, id: op.rowId, data: RowCodec.encode(local))
        guard let merged = Self.restricted(RowCodec.decode(table: table, row: raw), table: table) else {
            throw BadData(reason: "merge-row answered an unreadable row")
        }
        await observe(merged)
        try await store.completeUpsert(sent: merged, op: op, basedOn: local)
    }

    private func pushUpload(_ gateway: RemoteGateway, _ op: OutboxOp) async throws {
        guard let payload = op.payload, case let .object(members)? = try? WireJSON(data: payload) else {
            throw BadData(reason: "Unreadable upload payload")
        }
        func text(_ name: String) throws -> String {
            guard case let .string(value)? = members[name] else { throw BadData(reason: "Missing \(name)") }
            return value
        }
        let path = try text("path")
        var isDirectory: ObjCBool = false
        guard let url = try? files.resolve(relative: path),
              FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory), !isDirectory.boolValue
        else {
            Self.log.warning("Dropping upload \(op.rowId, privacy: .public): the file is gone")
            try await store.delete(op: op)
            return
        }
        let bucketName = try text("bucket")
        guard let bucket = SyncSchema.Bucket(rawValue: bucketName) else {
            throw BadData(reason: "Unknown bucket \(bucketName)")
        }
        try await gateway.uploadFile(
            bucket: bucket, fileId: try text("fileId"), name: try text("name"), mime: try text("mime"), url: url
        )
        try await store.delete(op: op)
    }

    // MARK: - pull

    private func pullAll(_ gateway: RemoteGateway, _ counts: inout Counts, purged: Set<String>) async throws {
        for projectId in try await store.localProjectIds() {
            if purged.contains(projectId) { continue }
            if await store.state(LocalStore.knownKey(projectId)) == nil { continue }
            for table in SyncSchema.Table.allCases {
                counts.pulled += try await pullTable(gateway, projectId: projectId, table: table)
            }
        }
    }

    private func pullTable(_ gateway: RemoteGateway, projectId: String, table: SyncSchema.Table) async throws -> Int {
        let key = LocalStore.cursorKey(projectId: projectId, table: table)
        var cursor = await store.state(key).flatMap(Self.decodeCursor).flatMap(Self.withOverlap)
        var pulled = 0
        while true {
            let queries = queries.page(projectId: projectId, cursor: cursor, limit: pageSize)
            let page: [[String: WireJSON]]
            do {
                page = try await guarded { try await gateway.listRows(table: table, queries: queries) }
            } catch is Skip {
                return pulled
            }
            let next = page.last.flatMap(Self.cursor)
            let records = page.compactMap { raw -> SyncRecord? in
                guard let record = Self.restricted(RowCodec.decode(table: table, row: raw), table: table) else { return nil }
                return record.projectId.isBlank
                    ? SyncRecord(
                        table: table, id: record.id, projectId: projectId, sortKey: record.sortKey,
                        fields: record.fields, stamps: record.stamps, deleted: record.deleted)
                    : record
            }
            for record in records { await observe(record) }
            pulled += try await store.applyPulled(
                page: records, cursor: next.map { CursorUpdate(key: key, value: Self.encodeCursor($0)) }
            )
            if page.count < pageSize || next == nil || next == cursor { return pulled }
            cursor = next
        }
    }

    // MARK: - helpers

    /// Runs a remote call of the project check or the pull: transient and auth failures end the drain, any other
    /// failure (a 403 for a project the user is not in a team of, a malformed request) raises `Skip`.
    private func guarded<T>(_ block: () async throws -> T) async throws -> T {
        do {
            return try await block()
        } catch let error as RemoteError {
            switch error {
            case .offline, .unavailable, .transient: throw Stop(outcome: .retry)
            case .auth: throw await authRequired()
            default:
                Self.log.warning("Skipping after \(error.summary, privacy: .public)")
                throw Skip()
            }
        } catch is URLError {
            throw Stop(outcome: .retry)
        }
    }

    private func authRequired() async -> Stop {
        session.clear()
        try? await store.setState(StateKey.cachedUser, nil)
        try? await store.setState(StateKey.cachedRole, nil)
        return Stop(outcome: .authRequired)
    }

    private func observe(_ record: SyncRecord) async {
        if let at = record.stamps.values.map(\.at).max() { await clock.observe(at) }
    }

    /// Remote rows are untrusted: only the columns of the table's schema (and their stamps) survive. A project is
    /// deleted only by a 404 after it was observed, never by a `deleted` flag on its row: such a flag would leave a
    /// project record that no screen can show and that is never checked again, so it is dropped with its stamp.
    private static func restricted(_ record: SyncRecord?, table: SyncSchema.Table) -> SyncRecord? {
        guard let record else { return nil }
        let allowed = Set(RowCodec.columns(table).map(\.name))
        var stamps = record.stamps.filter { allowed.contains($0.key) || $0.key == FieldMerge.deletedKey }
        if table == .projects { stamps[FieldMerge.deletedKey] = nil }
        return SyncRecord(
            table: record.table, id: record.id, projectId: record.projectId, sortKey: record.sortKey,
            fields: record.fields, stamps: stamps, deleted: table == .projects ? false : record.deleted
        )
    }

    private static func cursor(of row: [String: WireJSON]) -> PullCursor? {
        guard case let .string(updatedAt)? = row["$updatedAt"], case let .string(id)? = row["$id"] else { return nil }
        return PullCursor(updatedAt: updatedAt, id: id)
    }

    private static func encodeCursor(_ cursor: PullCursor) -> String {
        String(decoding: WireJSON.object(["updatedAt": .string(cursor.updatedAt), "id": .string(cursor.id)]).data(), as: UTF8.self)
    }

    private static func decodeCursor(_ text: String) -> PullCursor? {
        guard case let .object(members)? = try? WireJSON(data: Data(text.utf8)),
              case let .string(updatedAt)? = members["updatedAt"], case let .string(id)? = members["id"]
        else { return nil }
        return PullCursor(updatedAt: updatedAt, id: id)
    }

    /// The stored cursor moved back by the overlap, so rows committed late with an earlier `$updatedAt` are re-read.
    /// The id is dropped and the time is written as UTC `yyyy-MM-dd'T'HH:mm:ss.SSS+00:00`, with integer millisecond
    /// arithmetic (a `Date` would lose a millisecond to rounding).
    static func withOverlap(_ cursor: PullCursor) -> PullCursor? {
        let pattern = #"^(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2})(?:\.(\d+))?(Z|[+-]\d{2}:\d{2})$"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: cursor.updatedAt, range: NSRange(cursor.updatedAt.startIndex..., in: cursor.updatedAt))
        else { return nil }
        func group(_ index: Int) -> String? {
            Range(match.range(at: index), in: cursor.updatedAt).map { String(cursor.updatedAt[$0]) }
        }
        let parser = ISO8601DateFormatter()
        parser.formatOptions = [.withInternetDateTime]
        guard let seconds = group(1), let zone = group(3), let base = parser.date(from: seconds + zone) else { return nil }
        let fraction = String((group(2) ?? "").prefix(3)).padding(toLength: 3, withPad: "0", startingAt: 0)
        let millis = Int64((base.timeIntervalSince1970).rounded()) * 1000 + (Int64(fraction) ?? 0) - overlapMillis
        let wholeSeconds = Int64((Double(millis) / 1000).rounded(.down))
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        let head = formatter.string(from: Date(timeIntervalSince1970: Double(wholeSeconds)))
        return PullCursor(updatedAt: head + String(format: ".%03d+00:00", Int(millis - wholeSeconds * 1000)), id: "")
    }
}

private extension String {
    var isBlank: Bool {
        unicodeScalars.allSatisfy { CharacterSet.whitespacesAndNewlines.contains($0) }
    }
}

extension LocalStore {
    /// Queues an upsert of every record of the project, tombstones included, in table order, once: any projects upsert
    /// op already in the outbox (pending, parked or dead-lettered) means the bootstrap was done.
    func enqueueBootstrap(projectId: String) throws {
        try write {
            let queued = try outbox().contains {
                $0.kind == .upsert && $0.table == SyncSchema.Table.projects.rawValue && $0.rowId == projectId
            }
            if queued { return }
            for table in SyncSchema.Table.allCases {
                for record in try records(projectId: projectId, table: table) {
                    try enqueueUpsertInTransaction(table: table, rowId: record.id, projectId: projectId)
                }
            }
        }
    }

    /// Stores what a pushed upsert sent, merged into the record as it is now (an edit made while the request was in
    /// flight stays), and completes the op. A record that differs from `local`, the version the push was built from,
    /// was edited meanwhile: its op is queued anew instead of completed, because the edit's op may have taken the
    /// seq of the one being completed. Completing a projects upsert marks the project as known.
    func completeUpsert(sent: SyncRecord, op: OutboxOp, basedOn local: SyncRecord) throws {
        try write {
            var edited = false
            if let entity = try recordEntity(table: sent.table, id: sent.id) {
                edited = try entity.syncRecord() != local
                if try mergeInTransaction(sent) { try bumpDataVersionInTransaction() }
            }
            if edited {
                try enqueueUpsertInTransaction(table: sent.table, rowId: op.rowId, projectId: op.projectId)
            } else {
                try removeOpInTransaction(seq: op.seq)
            }
            if sent.table == .projects { try putStateInTransaction(StateKey.known(op.rowId), "1") }
        }
    }
}
