import CryptoKit
import Foundation
import OSLog
import SwiftData

/// A pull cursor to store together with the page it belongs to.
struct CursorUpdate: Sendable, Equatable {
    let key: String
    let value: String
}

/// The SwiftData store: synced records, the outbox and the key/value sync state.
///
/// Every write goes through `write`, one transaction and one `save()`; a throwing body rolls everything back.
/// The members that start a transaction themselves are the public surface. The `…InTransaction` helpers and the
/// small fetch helpers are for extensions in other files (the capture writes) that compose several steps into a
/// single `write`.
@ModelActor
actor LocalStore {
    private static let log = Logger(subsystem: "de.baupilot", category: "sync")

    private struct Snapshot {
        let version: Int64
        let fixtureSha: String
        let data: Data
        let repository: MockRepository
    }

    private var snapshot: Snapshot?
    private var skipped: [String: String] = [:]

    static func make(inMemory: Bool, url: URL?) throws -> LocalStore {
        let schema = Schema([RecordEntity.self, OutboxEntity.self, StateEntity.self])
        let configuration: ModelConfiguration
        if inMemory {
            configuration = ModelConfiguration(UUID().uuidString, schema: schema, isStoredInMemoryOnly: true)
        } else if let url {
            configuration = ModelConfiguration(schema: schema, url: url)
        } else {
            configuration = ModelConfiguration(schema: schema)
        }
        return LocalStore(modelContainer: try ModelContainer(for: schema, configurations: configuration))
    }

    static func cursorKey(projectId: String, table: SyncSchema.Table) -> String {
        StateKey.cursor(projectId: projectId, table: table)
    }

    static func knownKey(_ projectId: String) -> String { StateKey.known(projectId) }

    // MARK: - transactions

    /// Runs `body` as one transaction followed by one `save()`. A throw rolls the context back.
    func write<T>(_ body: () throws -> T) throws -> T {
        modelContext.autosaveEnabled = false
        var result: T?
        do {
            try modelContext.transaction { result = try body() }
            try modelContext.save()
        } catch {
            modelContext.rollback()
            snapshot = nil
            throw error
        }
        snapshot = nil
        guard let result else { throw LocalStoreError.corrupt("transaction produced no result") }
        return result
    }

    // MARK: - records

    func records(projectId: String, table: SyncSchema.Table) throws -> [SyncRecord] {
        let name = table.rawValue
        let rows = try modelContext.fetch(FetchDescriptor<RecordEntity>(
            predicate: #Predicate { $0.table == name && $0.projectId == projectId }
        ))
        return try rows.sorted(by: Self.orderedBySortKey).map { try $0.syncRecord() }
    }

    func record(table: SyncSchema.Table, id: String) throws -> SyncRecord? {
        try recordEntity(table: table, id: id)?.syncRecord()
    }

    /// M9 F2: the live step records of the active project, with the number of photos each owns.
    func liveSteps() throws -> [LiveStep] {
        guard let projectId = try activeProjectId() else { return [] }
        var photos: [String: [String]] = [:]
        for photo in try records(projectId: projectId, table: .photos) where !photo.deleted {
            if case .string("steps")? = photo.fields["ownerTable"], case let .string(owner)? = photo.fields["ownerId"] {
                photos[owner, default: []].append(Self.string(photo.fields["fileId"]) ?? photo.id)
            }
        }
        var berlin = Calendar(identifier: .gregorian)
        berlin.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .gmt
        return try records(projectId: projectId, table: .steps).compactMap { record in
            guard !record.deleted, case let .string(key)? = record.fields["stepKey"],
                  case let .string(tradeId)? = record.fields["tradeId"] else { return nil }
            var status: StepStatus?
            if case let .string(raw)? = record.fields["status"] { status = StepStatus(rawValue: raw) }
            var day: CalendarDay?
            if case let .string(at)? = record.fields["capturedAt"], let date = ISO8601DateFormatter().date(from: at) {
                day = CalendarDay.from(date, timeZone: berlin.timeZone)
            }
            var values: [String: WireJSON] = [:]
            if case let .object(stored)? = record.fields["values"] { values = stored }
            let ids = photos[record.id] ?? []
            return LiveStep(
                key: key, tradeId: tradeId, status: status, capturedOn: day, photos: ids.count, values: values, photoIds: ids)
        }
    }

    /// Projects with a non-deleted `projects` record, in `(sortKey, id)` order.
    func localProjectIds() throws -> [String] {
        let name = SyncSchema.Table.projects.rawValue
        let rows = try modelContext.fetch(FetchDescriptor<RecordEntity>(
            predicate: #Predicate { $0.table == name && $0.tombstone == false }
        ))
        return rows.sorted(by: Self.orderedBySortKey).map(\.id)
    }

    /// Merges `merged` into the stored record (per-field last write wins) and, when it completes an outbox op, deletes
    /// that op in the same transaction. The `known:<project>` flag is set when a project upsert completes.
    /// Returns whether the stored record changed.
    @discardableResult
    func apply(merged: SyncRecord, completing op: OutboxOp? = nil) throws -> Bool {
        try write {
            let changed = try mergeInTransaction(merged)
            if let op {
                try removeOpInTransaction(seq: op.seq)
                if merged.table == .projects, op.kind == .upsert {
                    try putStateInTransaction(StateKey.known(op.rowId), "1")
                }
            }
            if changed { try bumpDataVersionInTransaction() }
            return changed
        }
    }

    /// Merges one pulled page, records the largest stamp seen and stores the cursor, in one transaction.
    /// Returns the number of records that changed.
    @discardableResult
    func applyPulled(page: [SyncRecord], cursor: CursorUpdate?) throws -> Int {
        try write {
            var changed = 0
            var maxSeen = Int64(try stateValueInTransaction(StateKey.maxSeenAt) ?? "") ?? 0
            for incoming in page {
                maxSeen = max(maxSeen, incoming.stamps.values.map(\.at).max() ?? 0)
                if try mergeInTransaction(incoming) { changed += 1 }
            }
            try putStateInTransaction(StateKey.maxSeenAt, String(maxSeen))
            if let cursor { try putStateInTransaction(cursor.key, cursor.value) }
            if changed > 0 { try bumpDataVersionInTransaction() }
            return changed
        }
    }

    /// Removes every record, outbox op and sync-state flag of one project, and its files when given.
    func purge(projectId: String, files: FileStore? = nil) throws {
        try write {
            for row in try modelContext.fetch(FetchDescriptor<RecordEntity>(predicate: #Predicate { $0.projectId == projectId })) {
                modelContext.delete(row)
            }
            for op in try modelContext.fetch(FetchDescriptor<OutboxEntity>(predicate: #Predicate { $0.projectId == projectId })) {
                modelContext.delete(op)
            }
            let cursorPrefix = "cursor:\(projectId):"
            for entry in try modelContext.fetch(FetchDescriptor<StateEntity>())
            where entry.key == StateKey.known(projectId) || entry.key.hasPrefix(cursorPrefix) {
                modelContext.delete(entry)
            }
            try bumpDataVersionInTransaction()
        }
        files?.deleteProject(projectId)
    }

    /// M9 S3 (R25): every record, the outbox and the sync state go, then the bundled fixture is seeded again, as on a
    /// new install. Kept: the device id, the stamp clock, the outbox sequence and the data version, which moves on so
    /// the UI reloads.
    /// M10: `nil` leaves the store without a project (a backend build seeds no demo project).
    func wipe(fixture: Data?) throws {
        let kept: Set<String> = [
            StateKey.deviceId, StateKey.maxSeenAt, StateKey.lastStamp, StateKey.outboxSeq, StateKey.dataVersion,
        ]
        try write {
            for row in try modelContext.fetch(FetchDescriptor<RecordEntity>()) { modelContext.delete(row) }
            for op in try modelContext.fetch(FetchDescriptor<OutboxEntity>()) { modelContext.delete(op) }
            for entry in try modelContext.fetch(FetchDescriptor<StateEntity>()) where !kept.contains(entry.key) {
                modelContext.delete(entry)
            }
            try bumpDataVersionInTransaction()
        }
        if let fixture { try seedIfNeeded(fixture: fixture) }
        try write { try bumpDataVersionInTransaction() }
    }

    // MARK: - state

    func state(_ key: String) -> String? {
        (try? stateValueInTransaction(key)) ?? nil
    }

    /// Stores `value` under `key`; `nil` removes the key.
    func setState(_ key: String, _ value: String?) throws {
        try write { try putStateInTransaction(key, value) }
    }

    func dataVersion() -> Int64 {
        Int64(state(StateKey.dataVersion) ?? "") ?? 0
    }

    // MARK: - outbox

    func outbox() throws -> [OutboxOp] {
        try modelContext.fetch(FetchDescriptor<OutboxEntity>(sortBy: [SortDescriptor(\.seq)])).map { $0.op() }
    }

    /// The lowest-`seq` pending op across all projects.
    func head() throws -> OutboxOp? {
        let pending = OutboxState.pending.rawValue
        var descriptor = FetchDescriptor<OutboxEntity>(
            predicate: #Predicate { $0.state == pending },
            sortBy: [SortDescriptor(\.seq)]
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first?.op()
    }

    /// FB-17b: the ops waiting to be sent; failed and parked ones are not counted.
    func pendingCount() throws -> Int {
        let pending = OutboxState.pending.rawValue
        return try modelContext.fetchCount(FetchDescriptor<OutboxEntity>(predicate: #Predicate { $0.state == pending }))
    }

    /// docs/ux-review-2-erster-start.md ES-8: entries that failed for good (parked ones wait for the next sign-in).
    func failedCount() throws -> Int {
        let failed = OutboxState.failed.rawValue
        return try modelContext.fetchCount(FetchDescriptor<OutboxEntity>(predicate: #Predicate { $0.state == failed }))
    }

    /// ES-9 „Erneut senden“: every failed entry waits again (attempts and last error stay, like `requeueParked`).
    func requeueFailed() throws {
        let failed = OutboxState.failed.rawValue
        try write {
            for entity in try modelContext.fetch(FetchDescriptor<OutboxEntity>(predicate: #Predicate { $0.state == failed })) {
                entity.state = OutboxState.pending.rawValue
            }
        }
    }

    /// FB-17a: the time of the last completed drain.
    func lastSyncAt() -> Date? {
        state(StateKey.lastSyncAt).flatMap(Int64.init).map { Date(timeIntervalSince1970: Double($0) / 1000) }
    }

    func lastSeq() throws -> Int64 {
        try lastSeqInTransaction()
    }

    /// Queues an upsert of one row. An open (pending or parked) upsert of the same row is replaced by the new
    /// pending op at the tail; a failed one stays.
    func enqueueUpsert(table: SyncSchema.Table, rowId: String, projectId: String) throws {
        try write { try enqueueUpsertInTransaction(table: table, rowId: rowId, projectId: projectId) }
    }

    func delete(op: OutboxOp) throws {
        try write { try removeOpInTransaction(seq: op.seq) }
    }

    func markFailed(op: OutboxOp, error: String) throws {
        try write {
            guard let entity = try outboxEntity(seq: op.seq) else { return }
            entity.state = OutboxState.failed.rawValue
            entity.attempts += 1
            entity.lastError = error
        }
    }

    func park(op: OutboxOp) throws {
        try write { try outboxEntity(seq: op.seq)?.state = OutboxState.parked.rawValue }
    }

    func requeueParked() throws {
        let parked = OutboxState.parked.rawValue
        try write {
            for entity in try modelContext.fetch(FetchDescriptor<OutboxEntity>(predicate: #Predicate { $0.state == parked })) {
                entity.state = OutboxState.pending.rawValue
            }
        }
    }

    // MARK: - seeding

    /// Seeds the D3 records from the bundled fixture. Skipped when this fixture was seeded before; otherwise it
    /// inserts missing records and replaces only records whose stamps are all zero or empty (a touched or pulled
    /// record is kept, and so is one whose stamps cannot be read).
    func seedIfNeeded(fixture: Data) throws {
        let sha = Self.sha256(fixture)
        if state(StateKey.seededFixtureSha) == sha { return }
        let seeded = try FixtureSeeder.records(from: fixture)
        try write {
            if try stateValueInTransaction(StateKey.seededFixtureSha) == sha { return }
            let existing = Dictionary(
                try modelContext.fetch(FetchDescriptor<RecordEntity>()).map { ($0.key, $0) },
                uniquingKeysWith: { first, _ in first }
            )
            for record in seeded {
                if let current = existing[RecordEntity.key(table: record.table, id: record.id)] {
                    if current.isUntouched { current.replace(with: record) }
                } else {
                    modelContext.insert(RecordEntity(record: record))
                }
            }
            try putStateInTransaction(StateKey.seededFixtureSha, sha)
        }
    }

    // MARK: - snapshot

    /// The fixture-shaped document: the static fixture content plus the live records. Cached per `dataVersion`.
    func snapshotData(fixture: Data) throws -> Data {
        try currentSnapshot(fixture: fixture).data
    }

    func snapshotRepository(fixture: Data) throws -> MockRepository {
        try currentSnapshot(fixture: fixture).repository
    }

    /// Records the last snapshot left out because they failed strict decoding (D23).
    func skippedRecords() -> Int {
        skipped.count
    }

    private func currentSnapshot(fixture: Data) throws -> Snapshot {
        let sha = Self.sha256(fixture)
        let version = dataVersion()
        if let snapshot, snapshot.fixtureSha == sha, snapshot.version == version { return snapshot }
        let rows = try modelContext.fetch(FetchDescriptor<RecordEntity>()).compactMap { entity -> SnapshotAssembler.Row? in
            guard let table = SyncSchema.Table(rawValue: entity.table) else { return nil }
            return SnapshotAssembler.Row(
                table: table, id: entity.id, projectId: entity.projectId, sortKey: entity.sortKey,
                fields: entity.fields, deleted: entity.tombstone
            )
        }
        let result = try SnapshotAssembler.assemble(fixture: fixture, rows: rows, active: state(StateKey.activeProject))
        let repository = try MockRepository(data: result.document)
        for (key, reason) in result.skipped where skipped[key] == nil {
            Self.log.warning("Skipping undecodable record \(key, privacy: .public): \(reason, privacy: .public)")
        }
        skipped = result.skipped
        let fresh = Snapshot(version: version, fixtureSha: sha, data: result.document, repository: repository)
        snapshot = fresh
        return fresh
    }

    // MARK: - building blocks for one `write`

    func recordEntity(table: SyncSchema.Table, id: String) throws -> RecordEntity? {
        let key = RecordEntity.key(table: table, id: id)
        var descriptor = FetchDescriptor<RecordEntity>(predicate: #Predicate { $0.key == key })
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    /// Stores `incoming` merged with the record already there. Returns whether the stored record changed.
    func mergeInTransaction(_ incoming: SyncRecord) throws -> Bool {
        guard let entity = try recordEntity(table: incoming.table, id: incoming.id) else {
            modelContext.insert(RecordEntity(record: incoming))
            return true
        }
        let current = try entity.syncRecord()
        let merged = try FieldMerge.merge(current, incoming)
        guard merged != current else { return false }
        entity.replace(with: merged)
        return true
    }

    func stateValueInTransaction(_ key: String) throws -> String? {
        var descriptor = FetchDescriptor<StateEntity>(predicate: #Predicate { $0.key == key })
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first?.value
    }

    func putStateInTransaction(_ key: String, _ value: String?) throws {
        var descriptor = FetchDescriptor<StateEntity>(predicate: #Predicate { $0.key == key })
        descriptor.fetchLimit = 1
        let existing = try modelContext.fetch(descriptor).first
        switch (existing, value) {
        case let (entity?, value?): entity.value = value
        case let (entity?, nil): modelContext.delete(entity)
        case let (nil, value?): modelContext.insert(StateEntity(key: key, value: value))
        case (nil, nil): break
        }
    }

    func bumpDataVersionInTransaction() throws {
        let current = Int64(try stateValueInTransaction(StateKey.dataVersion) ?? "") ?? 0
        try putStateInTransaction(StateKey.dataVersion, String(current + 1))
    }

    func outboxEntity(seq: Int64) throws -> OutboxEntity? {
        var descriptor = FetchDescriptor<OutboxEntity>(predicate: #Predicate { $0.seq == seq })
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    func lastSeqInTransaction() throws -> Int64 {
        var descriptor = FetchDescriptor<OutboxEntity>(sortBy: [SortDescriptor(\.seq, order: .reverse)])
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first?.seq ?? 0
    }

    func removeOpInTransaction(seq: Int64) throws {
        if let entity = try outboxEntity(seq: seq) { modelContext.delete(entity) }
    }

    /// The next outbox `seq`: one above the largest ever handed out. A pending delete is not visible to a fetch with a
    /// limit, so the stored counter, not the last row, is the source; a seq is never reused.
    func nextSeqInTransaction() throws -> Int64 {
        let stored = Int64(try stateValueInTransaction(StateKey.outboxSeq) ?? "") ?? 0
        let next = max(stored, try lastSeqInTransaction()) + 1
        try putStateInTransaction(StateKey.outboxSeq, String(next))
        return next
    }

    /// Appends a pending op at the tail of the outbox; its `seq` is above every seq used before.
    @discardableResult
    func appendOpInTransaction(
        kind: OutboxKind,
        table: String,
        rowId: String,
        projectId: String,
        payload: Data?
    ) throws -> OutboxOp {
        let entity = OutboxEntity(
            seq: try nextSeqInTransaction(),
            kind: kind.rawValue,
            table: table,
            rowId: rowId,
            projectId: projectId,
            payload: payload,
            state: OutboxState.pending.rawValue,
            attempts: 0,
            lastError: nil
        )
        modelContext.insert(entity)
        return entity.op()
    }

    func enqueueUpsertInTransaction(table: SyncSchema.Table, rowId: String, projectId: String) throws {
        let kind = OutboxKind.upsert.rawValue
        let name = table.rawValue
        let open = try modelContext.fetch(FetchDescriptor<OutboxEntity>(
            predicate: #Predicate { $0.kind == kind && $0.table == name && $0.rowId == rowId }
        ))
        for entity in open where entity.state != OutboxState.failed.rawValue {
            modelContext.delete(entity)
        }
        try appendOpInTransaction(kind: .upsert, table: name, rowId: rowId, projectId: projectId, payload: nil)
    }

    // MARK: - helpers

    private static func orderedBySortKey(_ l: RecordEntity, _ r: RecordEntity) -> Bool {
        if l.sortKey != r.sortKey { return l.sortKey < r.sortKey }
        return l.id.utf16.lexicographicallyPrecedes(r.id.utf16)
    }

    private static func sha256(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}
