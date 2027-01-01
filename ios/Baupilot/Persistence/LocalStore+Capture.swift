import CryptoKit
import Foundation
import SwiftData

// The capture writes (plan §5.6). The transactional cores are extensions of `LocalStore`; `LocalCaptureRepository`
// does the I/O around them (files, ids, stamps, time) and implements `CaptureRepository`.

private let draftOwnerTable = SyncSchema.Table.defects.rawValue
private let stepOwnerTable = SyncSchema.Table.steps.rawValue

/// Runs once inside a write's transaction after its last change. A throw rolls the whole write back; tests use it
/// to inject a failed save.
typealias CommitHook = @Sendable () throws -> Void

struct StepWrite: Sendable {
    let projectId: String
    let id: String
    let stepKey: String
    let tradeId: String
    let status: StepStatus?
    let values: [String: WireJSON]
    let capturedAt: String
    let stamp: FieldStamp
}

enum PhotoOwner: Sendable {
    case step(id: String, stepKey: String, tradeId: String)
    case draft(id: String)
}

struct PhotoWrite: Sendable {
    let projectId: String
    let photoId: String
    let owner: PhotoOwner
    let sha256: String
    let bytes: Int64
    let takenAt: String
    let path: String
    let stamp: FieldStamp
}

struct DefectWrite: Sendable {
    let projectId: String
    let id: String
    let tradeId: String
    let title: String
    let description: String
    let severity: String
    let deadline: String
    let deadlineLabel: String
    let dueLabel: String
    let urgency: String
    let notify: Bool
    let responsible: String
    let elementId: String?
    let stepKey: String?
    let stamp: FieldStamp
    /// The relative file path of a draft photo, by its file id.
    let photoPath: @Sendable (String) throws -> String
}

struct DocumentWrite: Sendable {
    let projectId: String
    let id: String
    let kind: String
    let tradeId: String?
    let title: String
    let meta: String
    let sha256: String
    let sizeBytes: Int64
    let path: String
    let importedAt: String
    let stamp: FieldStamp
}

struct SignOffWrite: Sendable {
    let projectId: String
    let inspectionId: String
    let signatureId: String
    let signerName: String
    let strokes: StrokesDTO
    let protocolId: String
    let fileSha256: String
    let contentSha256: String
    let contentJson: String
    let createdAt: String
    /// The relative path of the protocol PDF.
    let path: String
    let stamp: FieldStamp
    /// Created project: the inspection record to write when the trade has none yet.
    var newInspection: [String: WireJSON] = [:]
    /// MA-16a: the craftsman's signature row, when one was captured.
    var craftsman: (signatureId: String, name: String, strokes: StrokesDTO)?
}

struct DiscardedPhoto: Sendable, Equatable {
    let projectId: String
    let photoId: String
}

extension LocalStore {
    // MARK: - writes

    func captureStep(_ write: StepWrite, hook: CommitHook?) throws {
        try self.write {
            try requireProjectInTransaction(write.projectId)
            try putStepInTransaction(write)
            try enqueueUpsertInTransaction(table: .steps, rowId: write.id, projectId: write.projectId)
            try bumpDataVersionInTransaction()
            try hook?()
        }
    }

    func capturePhoto(_ photo: PhotoWrite, hook: CommitHook?) throws {
        try write {
            try requireProjectInTransaction(photo.projectId)
            let projectId = photo.projectId
            let ownerTable: String
            let ownerId: String
            var savedDefect: SyncRecord?
            switch photo.owner {
            case let .step(id, stepKey, tradeId):
                if try recordEntity(table: .steps, id: id) == nil {
                    try putInTransaction(
                        table: .steps, id: id, projectId: projectId,
                        changes: [
                            "stepKey": .string(stepKey), "tradeId": .string(tradeId), "capturedAt": .string(photo.takenAt),
                        ],
                        stamp: photo.stamp
                    )
                }
                ownerTable = stepOwnerTable
                ownerId = id
            case let .draft(id):
                // A shot that arrives after Abbrechen belongs to nobody.
                if try stateValueInTransaction(StateKey.discarded(id)) != nil { throw CaptureError.draftDiscarded }
                ownerTable = draftOwnerTable
                ownerId = id
                savedDefect = try recordEntity(table: .defects, id: id)?.syncRecord()
                if savedDefect?.deleted == true { savedDefect = nil }
            }
            try putInTransaction(
                table: .photos, id: photo.photoId, projectId: projectId,
                changes: [
                    "ownerTable": .string(ownerTable),
                    "ownerId": .string(ownerId),
                    "fileId": .string(photo.photoId),
                    "sha256": .string(photo.sha256),
                    "takenAt": .string(photo.takenAt),
                    "bytes": .int(photo.bytes),
                ],
                stamp: photo.stamp,
                sortKey: try nextSortKeyInTransaction(table: .photos, projectId: projectId)
            )
            var isStep = false
            if case .step = photo.owner { isStep = true }
            // A draft that Sichern already saved owns this photo as a defect: it is queued like the others.
            if isStep || savedDefect != nil {
                try appendUploadInTransaction(
                    bucket: .photos, fileId: photo.photoId, projectId: projectId, path: photo.path,
                    name: Self.remoteName(projectId, "photos", photo.photoId, "jpg"), mime: "image/jpeg",
                    sha256: photo.sha256
                )
                try enqueueUpsertInTransaction(table: .photos, rowId: photo.photoId, projectId: projectId)
            }
            if isStep { try enqueueUpsertInTransaction(table: .steps, rowId: ownerId, projectId: projectId) }
            if let savedDefect {
                let label = Self.string(savedDefect.fields["deadlineLabel"]) ?? ""
                let count = try draftPhotosInTransaction(projectId: projectId, draftId: ownerId).count
                try putInTransaction(
                    table: .defects, id: ownerId, projectId: projectId,
                    changes: ["photos": .int(Int64(count)), "meta": .string(Self.defectMeta(label, count))],
                    stamp: photo.stamp
                )
                try enqueueUpsertInTransaction(table: .defects, rowId: ownerId, projectId: projectId)
            }
            try bumpDataVersionInTransaction()
            try hook?()
        }
    }

    /// Drops the draft's photo records and remembers the draft as discarded, so a shot that is still being
    /// processed is refused when it arrives. A draft that was saved owns its photos as a defect: nothing happens.
    func captureDiscard(draftId: String, hook: CommitHook?) throws -> [DiscardedPhoto] {
        try write {
            if try recordEntity(table: .defects, id: draftId) != nil { return [] }
            let name = SyncSchema.Table.photos.rawValue
            var removed: [DiscardedPhoto] = []
            for entity in try modelContext.fetch(FetchDescriptor<RecordEntity>(predicate: #Predicate { $0.table == name })) {
                guard let record = try? entity.syncRecord(), Self.isDraftPhoto(record, draftId: draftId) else { continue }
                removed.append(DiscardedPhoto(projectId: record.projectId, photoId: record.id))
                modelContext.delete(entity)
            }
            try putStateInTransaction(StateKey.discarded(draftId), "1")
            if !removed.isEmpty { try bumpDataVersionInTransaction() }
            try hook?()
            return removed
        }
    }

    func captureDefect(_ defect: DefectWrite, hook: CommitHook?) throws {
        try write {
            let projectId = defect.projectId
            try requireProjectInTransaction(projectId)
            let photos = try draftPhotosInTransaction(projectId: projectId, draftId: defect.id)
            let count = photos.count
            var changes: [String: WireJSON] = [
                "id": .string(defect.id),
                "tradeId": .string(defect.tradeId),
                "trade": try tradeTextInTransaction(projectId: projectId, tradeId: defect.tradeId),
                "title": .string(defect.title),
                "deadline": .string(defect.deadline),
                "deadlineLabel": .string(defect.deadlineLabel),
                "dueLabel": .string(defect.dueLabel),
                "urgency": .string(defect.urgency),
                "meta": .string(Self.defectMeta(defect.deadlineLabel, count)),
                "severity": .string(defect.severity),
                "description": .string(defect.description),
                "responsible": .string(defect.responsible),
                "notifyByEmail": .bool(defect.notify),
                "origin": .string("app"),
            ]
            if count > 0 { changes["photos"] = .int(Int64(count)) }
            if let elementId = defect.elementId { changes["elementId"] = .string(elementId) }
            if let stepKey = defect.stepKey { changes["stepKey"] = .string(stepKey) }
            try putInTransaction(
                table: .defects, id: defect.id, projectId: projectId, changes: changes, stamp: defect.stamp,
                sortKey: try nextSortKeyInTransaction(table: .defects, projectId: projectId)
            )
            for photo in photos {
                let fileId = Self.string(photo.fields["fileId"]) ?? photo.id
                try appendUploadInTransaction(
                    bucket: .photos, fileId: fileId, projectId: projectId, path: try defect.photoPath(fileId),
                    name: Self.remoteName(projectId, "photos", fileId, "jpg"), mime: "image/jpeg",
                    sha256: Self.string(photo.fields["sha256"]) ?? ""
                )
                try enqueueUpsertInTransaction(table: .photos, rowId: photo.id, projectId: projectId)
            }
            try enqueueUpsertInTransaction(table: .defects, rowId: defect.id, projectId: projectId)
            try bumpDataVersionInTransaction()
            try hook?()
        }
    }

    func captureDocument(_ document: DocumentWrite, hook: CommitHook?) throws {
        try write {
            try requireProjectInTransaction(document.projectId)
            try putDocumentInTransaction(document)
            try bumpDataVersionInTransaction()
            try hook?()
        }
    }

    /// The `documents` row of an imported PDF, its upload to `pdfs` and its outbox entry.
    func putDocumentInTransaction(_ document: DocumentWrite) throws {
        let projectId = document.projectId
        var changes: [String: WireJSON] = [
            "id": .string(document.id),
            "kind": .string(document.kind),
            "title": .string(document.title),
            "meta": .object(["ios": .string(document.meta), "android": .string(document.meta)]),
            "fileId": .string(document.id),
            "fileSha256": .string(document.sha256),
            "sizeBytes": .int(document.sizeBytes),
            "origin": .string("import"),
            "importedAt": .string(document.importedAt),
        ]
        if let tradeId = document.tradeId { changes["tradeId"] = .string(tradeId) }
        try putInTransaction(
            table: .documents, id: document.id, projectId: projectId, changes: changes, stamp: document.stamp,
            sortKey: try nextSortKeyInTransaction(table: .documents, projectId: projectId)
        )
        try appendUploadInTransaction(
            bucket: .pdfs, fileId: document.id, projectId: projectId, path: document.path,
            name: Self.remoteName(projectId, "documents", document.id, "pdf"), mime: "application/pdf",
            sha256: document.sha256
        )
        try enqueueUpsertInTransaction(table: .documents, rowId: document.id, projectId: projectId)
    }

    /// Writes the signature, the protocol and the inspection's sign-off fields. Returns the protocol id the
    /// inspection carries afterwards: an inspection that is signed already is left alone and its id comes back.
    func captureSignOff(_ sign: SignOffWrite, hook: CommitHook?) throws -> String {
        try write {
            let projectId = sign.projectId
            try requireProjectInTransaction(projectId)
            // A created project's inspection has the id `<projectId>.<tradeId>` (like its trades) and starts with its sign-off.
            let tradeRow = try tradeRecord(projectId: projectId, tradeId: sign.inspectionId)?.id
            let created = tradeRow == RemoteIds.composite(projectId: projectId, sign.inspectionId) ? tradeRow : nil
            let rowId = created ?? sign.inspectionId
            if let created, try recordEntity(table: .inspections, id: created) == nil {
                try putInTransaction(
                    table: .inspections, id: created, projectId: projectId, changes: sign.newInspection, stamp: sign.stamp,
                    sortKey: try nextSortKeyInTransaction(table: .inspections, projectId: projectId))
            }
            guard let inspection = try recordEntity(table: .inspections, id: rowId)?.syncRecord(),
                  !inspection.deleted, inspection.projectId == projectId
            else { throw CaptureError.unknownProject }
            if let signedId = Self.string(inspection.fields["protocolId"]), !signedId.isEmpty,
               let signedAt = Self.string(inspection.fields["signedAt"]), !signedAt.isEmpty {
                return signedId
            }
            try putInTransaction(
                table: .signatures, id: sign.signatureId, projectId: projectId,
                changes: [
                    "inspectionId": .string(sign.inspectionId),
                    "role": .string("owner"),
                    "name": .string(sign.signerName),
                    "strokes": sign.strokes.wire(),
                    "signedAt": .string(sign.createdAt),
                ],
                stamp: sign.stamp,
                sortKey: try nextSortKeyInTransaction(table: .signatures, projectId: projectId)
            )
            if let craftsman = sign.craftsman {
                try putInTransaction(
                    table: .signatures, id: craftsman.signatureId, projectId: projectId,
                    changes: [
                        "inspectionId": .string(sign.inspectionId),
                        "role": .string("craftsman"),
                        "name": .string(craftsman.name),
                        "strokes": craftsman.strokes.wire(),
                        "signedAt": .string(sign.createdAt),
                    ],
                    stamp: sign.stamp,
                    sortKey: try nextSortKeyInTransaction(table: .signatures, projectId: projectId)
                )
                try enqueueUpsertInTransaction(table: .signatures, rowId: craftsman.signatureId, projectId: projectId)
            }
            try putInTransaction(
                table: .protocols, id: sign.protocolId, projectId: projectId,
                changes: [
                    "inspectionId": .string(sign.inspectionId),
                    "fileId": .string(sign.protocolId),
                    "fileSha256": .string(sign.fileSha256),
                    "contentSha256": .string(sign.contentSha256),
                    "contentJson": .string(sign.contentJson),
                    "createdAt": .string(sign.createdAt),
                ],
                stamp: sign.stamp,
                sortKey: try nextSortKeyInTransaction(table: .protocols, projectId: projectId)
            )
            try putInTransaction(
                table: .inspections, id: rowId, projectId: projectId,
                changes: ["signedAt": .string(sign.createdAt), "protocolId": .string(sign.protocolId)],
                stamp: sign.stamp
            )
            try appendUploadInTransaction(
                bucket: .pdfs, fileId: sign.protocolId, projectId: projectId, path: sign.path,
                name: Self.remoteName(projectId, "protocols", sign.protocolId, "pdf"), mime: "application/pdf",
                sha256: sign.fileSha256
            )
            try enqueueUpsertInTransaction(table: .signatures, rowId: sign.signatureId, projectId: projectId)
            try enqueueUpsertInTransaction(table: .protocols, rowId: sign.protocolId, projectId: projectId)
            try enqueueUpsertInTransaction(table: .inspections, rowId: rowId, projectId: projectId)
            try bumpDataVersionInTransaction()
            try hook?()
            return sign.protocolId
        }
    }

    /// Writes the member record only when it is missing, deleted, or differs. Returns whether it wrote.
    @discardableResult
    func captureMember(
        projectId: String, id: String, userId: String, role: String, stamp: FieldStamp, hook: CommitHook?
    ) throws -> Bool {
        try write {
            try requireProjectInTransaction(projectId)
            if let existing = try recordEntity(table: .members, id: id)?.syncRecord(), !existing.deleted,
               Self.string(existing.fields["userId"]) == userId, Self.string(existing.fields["role"]) == role {
                return false
            }
            try putInTransaction(
                table: .members, id: id, projectId: projectId,
                changes: ["userId": .string(userId), "role": .string(role)], stamp: stamp
            )
            try enqueueUpsertInTransaction(table: .members, rowId: id, projectId: projectId)
            try bumpDataVersionInTransaction()
            try hook?()
            return true
        }
    }

    /// M9: field changes to records of `projectId`, each queued, with one data version bump, in one transaction.
    /// `existing` writes refuse (`unknownProject`) when the record is missing, deleted or of another project.
    func captureChanges(
        projectId: String,
        _ writes: [(table: SyncSchema.Table, id: String, changes: [String: WireJSON], existing: Bool)],
        stamp: FieldStamp,
        hook: CommitHook?
    ) throws {
        try write {
            try requireProjectInTransaction(projectId)
            for w in writes {
                if w.existing {
                    guard let row = try recordEntity(table: w.table, id: w.id), !row.tombstone, row.projectId == projectId else {
                        throw CaptureError.unknownProject
                    }
                }
                try putInTransaction(table: w.table, id: w.id, projectId: projectId, changes: w.changes, stamp: stamp)
                try enqueueUpsertInTransaction(table: w.table, rowId: w.id, projectId: projectId)
            }
            if !writes.isEmpty { try bumpDataVersionInTransaction() }
            try hook?()
        }
    }

    /// docs/ux-review-2-felder.md FE-7: the defect's resolution (`changes`, with `resolvedPhotoId`) and its photo row
    /// (`ownerTable = "defects"`, owner the defect), the upload and both records queued, in one transaction.
    func captureResolution(defectId: String, changes: [String: WireJSON], photo: PhotoWrite, hook: CommitHook?) throws {
        try write {
            let projectId = photo.projectId
            try requireProjectInTransaction(projectId)
            guard let row = try recordEntity(table: .defects, id: defectId), !row.tombstone, row.projectId == projectId else {
                throw CaptureError.unknownProject
            }
            try putInTransaction(
                table: .photos, id: photo.photoId, projectId: projectId,
                changes: [
                    "ownerTable": .string(draftOwnerTable), "ownerId": .string(defectId), "fileId": .string(photo.photoId),
                    "sha256": .string(photo.sha256), "takenAt": .string(photo.takenAt), "bytes": .int(photo.bytes),
                ],
                stamp: photo.stamp, sortKey: try nextSortKeyInTransaction(table: .photos, projectId: projectId))
            try appendUploadInTransaction(
                bucket: .photos, fileId: photo.photoId, projectId: projectId, path: photo.path,
                name: Self.remoteName(projectId, "photos", photo.photoId, "jpg"), mime: "image/jpeg", sha256: photo.sha256)
            try enqueueUpsertInTransaction(table: .photos, rowId: photo.photoId, projectId: projectId)
            try putInTransaction(table: .defects, id: defectId, projectId: projectId, changes: changes, stamp: photo.stamp)
            try enqueueUpsertInTransaction(table: .defects, rowId: defectId, projectId: projectId)
            try bumpDataVersionInTransaction()
            try hook?()
        }
    }

    /// docs/eigene-pruefpunkte.md: the own point's step record, and the draft's photos moved onto it and queued.
    func captureOwnPoint(_ step: StepWrite, draftId: String?, photoPath: @Sendable (String) throws -> String, hook: CommitHook?) throws {
        try write {
            let projectId = step.projectId
            try requireProjectInTransaction(projectId)
            var changes: [String: WireJSON] = [
                "stepKey": .string(step.stepKey), "tradeId": .string(step.tradeId), "capturedAt": .string(step.capturedAt),
                "values": .object(step.values),
            ]
            if let status = step.status { changes["status"] = .string(status.rawValue) }
            try putInTransaction(
                table: .steps, id: step.id, projectId: projectId, changes: changes, stamp: step.stamp,
                sortKey: try nextSortKeyInTransaction(table: .steps, projectId: projectId))
            for photo in try draftId.map({ try draftPhotosInTransaction(projectId: projectId, draftId: $0) }) ?? [] {
                let fileId = Self.string(photo.fields["fileId"]) ?? photo.id
                try putInTransaction(
                    table: .photos, id: photo.id, projectId: projectId,
                    changes: ["ownerTable": .string(stepOwnerTable), "ownerId": .string(step.id)], stamp: step.stamp)
                try appendUploadInTransaction(
                    bucket: .photos, fileId: fileId, projectId: projectId, path: try photoPath(fileId),
                    name: Self.remoteName(projectId, "photos", fileId, "jpg"), mime: "image/jpeg",
                    sha256: Self.string(photo.fields["sha256"]) ?? "")
                try enqueueUpsertInTransaction(table: .photos, rowId: photo.id, projectId: projectId)
            }
            try enqueueUpsertInTransaction(table: .steps, rowId: step.id, projectId: projectId)
            try bumpDataVersionInTransaction()
            try hook?()
        }
    }

    /// The own point's step and its photos become tombstones and are queued.
    func captureDeleteOwnPoint(projectId: String, stepId: String, stamp: FieldStamp, hook: CommitHook?) throws {
        try write {
            try requireProjectInTransaction(projectId)
            guard let step = try recordEntity(table: .steps, id: stepId)?.syncRecord(), !step.deleted else { return }
            let photos = try records(projectId: projectId, table: .photos).filter {
                !$0.deleted && Self.string($0.fields["ownerTable"]) == stepOwnerTable && Self.string($0.fields["ownerId"]) == stepId
            }
            for record in [step] + photos {
                try recordEntity(table: record.table, id: record.id)?
                    .replace(with: FieldMerge.touch(record, changes: [:], stamp: stamp, deleted: true))
                try enqueueUpsertInTransaction(table: record.table, rowId: record.id, projectId: projectId)
            }
            try bumpDataVersionInTransaction()
            try hook?()
        }
    }

    /// Deletes the project's records and all its ops, then queues the remote deletion, in one transaction.
    func captureDeleteProject(projectId: String, hook: CommitHook?) throws {
        try write {
            guard let project = try recordEntity(table: .projects, id: projectId), !project.tombstone else {
                throw CaptureError.unknownProject
            }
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
            try appendOpInTransaction(
                kind: .deleteProject, table: SyncSchema.Table.projects.rawValue, rowId: projectId,
                projectId: projectId, payload: nil
            )
            try bumpDataVersionInTransaction()
            try hook?()
        }
    }

    // MARK: - building blocks

    /// A write to a project that was purged or deleted in the meantime is refused.
    func requireProjectInTransaction(_ projectId: String) throws {
        guard let project = try recordEntity(table: .projects, id: projectId), !project.tombstone else {
            throw CaptureError.purged
        }
    }

    /// Writes `changes` with one stamp. A new record gets `sortKey` and `projectId`; a write to a tombstoned record
    /// brings it back.
    func putInTransaction(
        table: SyncSchema.Table,
        id: String,
        projectId: String,
        changes: [String: WireJSON],
        stamp: FieldStamp,
        sortKey: Int64 = 0
    ) throws {
        let entity = try recordEntity(table: table, id: id)
        let base = try entity?.syncRecord() ?? SyncRecord(
            table: table, id: id, projectId: projectId, sortKey: sortKey, fields: [:], stamps: [:], deleted: false
        )
        let touched = FieldMerge.touch(base, changes: changes, stamp: stamp, deleted: base.deleted ? false : nil)
        if let entity {
            entity.replace(with: touched)
        } else {
            modelContext.insert(RecordEntity(record: touched))
        }
    }

    private func putStepInTransaction(_ step: StepWrite) throws {
        var changes: [String: WireJSON] = [
            "stepKey": .string(step.stepKey), "tradeId": .string(step.tradeId), "capturedAt": .string(step.capturedAt),
        ]
        if let status = step.status { changes["status"] = .string(status.rawValue) }
        if !step.values.isEmpty {
            // M9: values are merged key by key, so one input (W12 end reading) keeps the others (start time).
            var merged: [String: WireJSON] = [:]
            if let stored = try recordEntity(table: .steps, id: step.id)?.syncRecord(), !stored.deleted,
               case let .object(values)? = stored.fields["values"] { merged = values }
            merged.merge(step.values) { _, new in new }
            changes["values"] = .object(merged)
        }
        try putInTransaction(table: .steps, id: step.id, projectId: step.projectId, changes: changes, stamp: step.stamp)
    }

    private func nextSortKeyInTransaction(table: SyncSchema.Table, projectId: String) throws -> Int64 {
        let name = table.rawValue
        var descriptor = FetchDescriptor<RecordEntity>(
            predicate: #Predicate { $0.table == name && $0.projectId == projectId },
            sortBy: [SortDescriptor(\.sortKey, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return (try modelContext.fetch(descriptor).first?.sortKey ?? -1) + 1
    }

    private func appendUploadInTransaction(
        bucket: SyncSchema.Bucket, fileId: String, projectId: String, path: String, name: String, mime: String,
        sha256: String
    ) throws {
        let payload = WireJSON.object([
            "bucket": .string(bucket.rawValue),
            "fileId": .string(fileId),
            "path": .string(path),
            "name": .string(name),
            "mime": .string(mime),
            "sha256": .string(sha256),
        ])
        try appendOpInTransaction(
            kind: .uploadFile, table: "", rowId: fileId, projectId: projectId, payload: payload.data()
        )
    }

    /// The live photo records of a defect draft, in `(sortKey, id)` order.
    private func draftPhotosInTransaction(projectId: String, draftId: String) throws -> [SyncRecord] {
        let name = SyncSchema.Table.photos.rawValue
        let rows = try modelContext.fetch(FetchDescriptor<RecordEntity>(
            predicate: #Predicate { $0.table == name && $0.projectId == projectId && $0.tombstone == false }
        ))
        return rows
            .sorted { l, r in
                l.sortKey != r.sortKey ? l.sortKey < r.sortKey : l.id.utf16.lexicographicallyPrecedes(r.id.utf16)
            }
            .compactMap { try? $0.syncRecord() }
            .filter { Self.isDraftPhoto($0, draftId: draftId) }
    }

    /// The `trade` object of an existing defect of that trade, else the fixture convention (`Rohbau` / `ROHBAU`).
    /// Both keys are always written (D22).
    private func tradeTextInTransaction(projectId: String, tradeId: String) throws -> WireJSON {
        for defect in try records(projectId: projectId, table: .defects)
        where !defect.deleted && Self.string(defect.fields["tradeId"]) == tradeId {
            if case let .object(trade)? = defect.fields["trade"] {
                let ios = Self.string(trade["ios"]), android = Self.string(trade["android"])
                if let text = ios ?? android { return .object(["ios": .string(ios ?? text), "android": .string(android ?? text)]) }
            }
        }
        let name = Self.string(try tradeRecord(projectId: projectId, tradeId: tradeId)?.fields["name"]) ?? tradeId
        return .object(["ios": .string(name), "android": .string(name.uppercased(with: Locale(identifier: "de_DE")))])
    }

    private static func isDraftPhoto(_ record: SyncRecord, draftId: String) -> Bool {
        string(record.fields["ownerTable"]) == draftOwnerTable && string(record.fields["ownerId"]) == draftId
    }

    static func string(_ value: WireJSON?) -> String? {
        if case let .string(text)? = value { return text }
        return nil
    }

    /// The stored file name `<projectId>/<kind>/<id>.<ext>`: the project cleanup on the backend matches on the
    /// `<projectId>/` prefix.
    static func remoteName(_ projectId: String, _ kind: String, _ id: String, _ ext: String) -> String {
        "\(projectId)/\(kind)/\(id).\(ext)"
    }

    static func defectMeta(_ deadlineLabel: String, _ photos: Int) -> String {
        switch photos {
        case ...0: return deadlineLabel
        case 1: return "\(deadlineLabel) · 1 Foto"
        default: return "\(deadlineLabel) · \(photos) Fotos"
        }
    }
}

/// `CaptureRepository` on the local store. Files, ids, stamps and time come from the outside so tests can fix them;
/// `fixture` supplies the defect form's static content (finding, responsible, severities).
final class LocalCaptureRepository: CaptureRepository {
    static let maxImportBytes = 52_428_800
    private static let pdfMagic = Data("%PDF-".utf8)
    private static let titleMax = 255
    private static let documentKinds: Set<String> = ["offer", "contract", "invoice", "plan"]

    private let store: LocalStore
    private let files: FileStore
    private let stamps: StampClock
    private let now: WallClock
    private let fixture: Data
    private let makeId: @Sendable (String) -> String
    private let beforeCommit: CommitHook?

    init(
        store: LocalStore,
        files: FileStore,
        stamps: StampClock,
        now: @escaping WallClock,
        fixture: Data,
        makeId: @escaping @Sendable (String) -> String = LocalCaptureRepository.randomId,
        beforeCommit: CommitHook? = nil
    ) {
        self.store = store
        self.files = files
        self.stamps = stamps
        self.now = now
        self.fixture = fixture
        self.makeId = makeId
        self.beforeCommit = beforeCommit
    }

    /// `prefix` + a random UUID without dashes, lowercase (D10).
    static func randomId(_ prefix: String) -> String {
        prefix + UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: "")
    }

    // MARK: - CaptureRepository

    func recordStep(
        projectId: String, route: AppRoute, part: String?, status: StepStatus?, values: [String: WireJSON]
    ) async throws -> String {
        let (stepKey, tradeId) = try step(of: route, part: part)
        let id = StepKeys.recordId(projectId: projectId, stepKey: stepKey)
        let write = StepWrite(
            projectId: projectId, id: id, stepKey: stepKey, tradeId: tradeId, status: status, values: values,
            capturedAt: Self.iso(now()), stamp: await stamps.next()
        )
        try await mapped { try await store.captureStep(write, hook: beforeCommit) }
        return id
    }

    func addStepPhoto(projectId: String, route: AppRoute, part: String?, jpeg: Data) async throws -> String {
        let (stepKey, tradeId) = try step(of: route, part: part)
        let id = StepKeys.recordId(projectId: projectId, stepKey: stepKey)
        return try await storePhoto(
            projectId: projectId, jpeg: jpeg, owner: .step(id: id, stepKey: stepKey, tradeId: tradeId)
        )
    }

    func addDraftPhoto(projectId: String, draftId: String, jpeg: Data) async throws -> String {
        try await storePhoto(projectId: projectId, jpeg: jpeg, owner: .draft(id: draftId))
    }

    func discardDraft(draftId: String) async throws {
        let removed = try await mapped { try await store.captureDiscard(draftId: draftId, hook: beforeCommit) }
        for photo in removed {
            if let url = try? files.url(projectId: photo.projectId, kind: .photos, id: photo.photoId) {
                try? FileManager.default.removeItem(at: url)
            }
        }
    }

    func saveDefect(
        projectId: String, draftId: String, tradeId: String, stepKey: String?, values: DefectFormValues
    ) async throws -> String {
        let form = try DefectForm(fixture: fixture)
        guard form.severities.indices.contains(values.severity) else { throw CaptureError.io("severity") }
        guard let deadline = Self.isoDate(in: values.deadlineText) ?? Self.isoDate(in: form.deadlineText),
              let days = DueLabels.days(until: deadline, from: DueLabels.isoDay(now())),
              let label = DueLabels.deadlineLabel(deadline)
        else { throw CaptureError.io("deadline") }
        let write = DefectWrite(
            projectId: projectId, id: draftId, tradeId: tradeId, title: values.title ?? form.title, description: values.description,
            severity: form.severities[values.severity], deadline: deadline, deadlineLabel: label,
            dueLabel: DueLabels.dueLabel(days: days), urgency: DueLabels.urgency(days: days),
            notify: values.notify, responsible: values.responsible ?? form.responsible, elementId: stepKey.flatMap(Self.elementId),
            stepKey: stepKey, stamp: await stamps.next(),
            photoPath: { [files] fileId in
                try Self.relative(try files.url(projectId: projectId, kind: .photos, id: fileId), to: files.root)
            }
        )
        try await mapped { try await store.captureDefect(write, hook: beforeCommit) }
        return draftId
    }

    func importDocument(
        projectId: String, tradeId: String?, kind: String, fileName: String?, data: Data
    ) async throws -> String {
        let document = try await stage(projectId: projectId, tradeId: tradeId, kind: kind, title: Self.title(of: fileName), data: data)
        do {
            try await mapped { try await store.captureDocument(document, hook: beforeCommit) }
        } catch {
            discardStaged(document)
            throw error
        }
        return document.id
    }

    func stageReceipt(projectId: String, tradeId: String?, title: String, data: Data) async throws -> DocumentWrite {
        try await stage(projectId: projectId, tradeId: tradeId, kind: "invoice", title: Self.title(of: title), data: data)
    }

    func discardStaged(_ document: DocumentWrite) {
        if let url = try? files.url(projectId: document.projectId, kind: .documents, id: document.id) {
            try? FileManager.default.removeItem(at: url)
        }
    }

    /// Checks the PDF (`%PDF-`, at most 50 MiB) and writes it to `documents/<id>.pdf`; no row yet.
    private func stage(projectId: String, tradeId: String?, kind: String, title: String, data: Data) async throws -> DocumentWrite {
        guard data.count >= Self.pdfMagic.count, data.prefix(Self.pdfMagic.count) == Self.pdfMagic else {
            throw CaptureError.notPDF
        }
        guard data.count <= Self.maxImportBytes else { throw CaptureError.tooLarge }
        guard Self.documentKinds.contains(kind) else { throw CaptureError.io("document kind") }
        let id = makeId("dc_")
        let importedAt = now()
        let stamp = await stamps.next()
        return try await mapped {
            let target = try files.url(projectId: projectId, kind: .documents, id: id)
            let temp = target.deletingLastPathComponent().appendingPathComponent("\(id).part")
            do {
                let written = try files.write(data, to: temp)
                try FileManager.default.moveItem(at: temp, to: target)
                return DocumentWrite(
                    projectId: projectId, id: id, kind: kind, tradeId: tradeId, title: title,
                    meta: "PDF · " + Self.berlinDay(importedAt), sha256: written.sha256, sizeBytes: written.bytes,
                    path: try Self.relative(target, to: files.root), importedAt: Self.iso(importedAt), stamp: stamp)
            } catch {
                try? FileManager.default.removeItem(at: temp)
                try? FileManager.default.removeItem(at: target)
                throw error
            }
        }
    }

    func saveSignOff(
        projectId: String, inspectionId: String, strokes: SignatureStrokes, protocol exported: ExportedProtocol
    ) async throws -> String {
        try await saveSignOff(projectId: projectId, inspectionId: inspectionId, strokes: strokes, craftsman: nil, protocol: exported)
    }

    private static func dto(_ strokes: SignatureStrokes) -> StrokesDTO {
        StrokesDTO(
            w: ProtocolExporter.shortDouble(strokes.bounds.width),
            h: ProtocolExporter.shortDouble(strokes.bounds.height),
            strokes: strokes.strokes.map { stroke in
                stroke.flatMap { [ProtocolExporter.shortDouble($0.x), ProtocolExporter.shortDouble($0.y)] }
            })
    }

    func saveSignOff(
        projectId: String, inspectionId: String, strokes: SignatureStrokes, craftsman: SignatureStrokes?,
        protocol exported: ExportedProtocol
    ) async throws -> String {
        let doc = exported.doc
        let stamp = await stamps.next()
        let signatureId = makeId("sg_")
        do {
            guard !strokes.isEmpty else { throw CaptureError.unsigned }
            let signed = try await mapped {
                try await store.captureSignOff(
                    SignOffWrite(
                        projectId: projectId, inspectionId: inspectionId, signatureId: signatureId,
                        signerName: doc.signatures.first { $0.role == "owner" }?.name ?? "",
                        strokes: Self.dto(strokes),
                        protocolId: doc.protocolId, fileSha256: exported.fileSha256,
                        contentSha256: exported.contentSha256, contentJson: exported.contentJson,
                        createdAt: doc.createdAt, path: try Self.relative(exported.fileURL, to: files.root), stamp: stamp,
                        newInspection: [
                            "tradeId": .string(doc.tradeId), "name": .string(doc.tradeName),
                            "sub": .string(
                                "abgenommen \(doc.createdLocal.prefix(10))"
                                    + (doc.defects.isEmpty ? "" : " · \(LiveStatus.defectLabel(doc.defects.count)) offen")),
                            "status": .string(doc.defects.isEmpty ? "accepted" : "reserved"),
                            "route": .string("inspection/\(doc.tradeId)"),
                        ],
                        craftsman: craftsman.flatMap { $0.isEmpty ? nil : $0 }.map {
                            (makeId("sg_"), doc.signatures.first { $0.role == "craftsman" }?.name ?? "", Self.dto($0))
                        }
                    ),
                    hook: beforeCommit
                )
            }
            // A sign-off that finished already keeps its own PDF; this one is not referenced by any record.
            if signed != doc.protocolId { try? FileManager.default.removeItem(at: exported.fileURL) }
            return signed
        } catch {
            try? FileManager.default.removeItem(at: exported.fileURL)
            throw error
        }
    }

    func ensureMember(projectId: String, userId: String, role: String) async throws {
        let digest = SHA256.hash(data: Data("\(projectId)/\(userId)".utf8)).map { String(format: "%02x", $0) }.joined()
        let id = "m_" + String(digest.prefix(32))
        let stamp = await stamps.next()
        try await mapped {
            try await store.captureMember(
                projectId: projectId, id: id, userId: userId, role: role, stamp: stamp, hook: beforeCommit
            )
        }
    }

    func deleteProject(projectId: String) async throws {
        try await mapped { try await store.captureDeleteProject(projectId: projectId, hook: beforeCommit) }
        files.deleteProject(projectId)
    }

    // MARK: - M9 actions

    private static let mailKinds: Set<String> = ["defect-reminder", "offer-reminder", "award"]

    func resolveDefect(projectId: String, defectId: String, userId: String?, at: Date?, photo jpeg: Data?) async throws {
        var changes: [String: WireJSON] = ["status": .string("resolved"), "resolvedAt": .string(Self.iso(at ?? now()))]
        if let userId { changes["resolvedBy"] = .string(userId) }
        let stamp = await stamps.next()
        guard let jpeg else {
            try await mapped {
                try await store.captureChanges(
                    projectId: projectId, [(.defects, defectId, changes, true)], stamp: stamp, hook: beforeCommit)
            }
            return
        }
        // docs/ux-review-2-felder.md FE-7: the file first, then photo row, upload and `resolvedPhotoId` in one transaction;
        // a refusal deletes the file again.
        guard !jpeg.isEmpty else { throw CaptureError.io("empty photo") }
        let photoId = makeId("ph_")
        let takenAt = Self.iso(now())
        changes["resolvedPhotoId"] = .string(photoId)
        try await mapped {
            let url = try files.url(projectId: projectId, kind: .photos, id: photoId)
            let written = try files.write(jpeg, to: url)
            do {
                try await store.captureResolution(
                    defectId: defectId, changes: changes,
                    photo: PhotoWrite(
                        projectId: projectId, photoId: photoId, owner: .draft(id: defectId), sha256: written.sha256,
                        bytes: written.bytes, takenAt: takenAt, path: try Self.relative(url, to: files.root), stamp: stamp),
                    hook: beforeCommit)
            } catch {
                try? FileManager.default.removeItem(at: url)
                throw error
            }
        }
    }

    func queueMail(projectId: String, kind: String, refId: String, firmId: String, userId: String?) async throws -> String {
        guard Self.mailKinds.contains(kind) else { throw CaptureError.io("mail kind") }
        let id = makeId("og_")
        let stamp = await stamps.next()
        try await mapped {
            try await store.captureChanges(
                projectId: projectId, [(.outgoing, id, Self.mail(kind, refId, firmId, userId), false)], stamp: stamp,
                hook: beforeCommit)
        }
        return id
    }

    private static func mail(_ kind: String, _ refId: String, _ firmId: String, _ userId: String?) -> [String: WireJSON] {
        ["kind": .string(kind), "refId": .string(refId), "firmId": .string(firmId), "createdBy": .string(userId ?? "")]
    }

    func markNotificationsRead(projectId: String, ids: [String]) async throws {
        let readAt = Self.iso(now())
        var writes: [(table: SyncSchema.Table, id: String, changes: [String: WireJSON], existing: Bool)] = []
        for id in Set(ids).sorted() {
            guard let row = try await store.record(table: .notifications, id: id), !row.deleted,
                  row.projectId == projectId, row.fields["readAt"] == nil else { continue }
            writes.append((.notifications, id, ["readAt": .string(readAt), "unread": .bool(false)], true))
        }
        guard !writes.isEmpty else { return }
        let stamp = await stamps.next()
        try await mapped { try await store.captureChanges(projectId: projectId, writes, stamp: stamp, hook: beforeCommit) }
    }

    func awardOffer(projectId: String, offerId: String, userId: String?) async throws {
        guard let offer = try await store.record(table: .offers, id: offerId), !offer.deleted,
              case let .string(tradeId)? = offer.fields["tradeId"] else { throw CaptureError.unknownProject }
        let at = Self.iso(now())
        var writes: [(table: SyncSchema.Table, id: String, changes: [String: WireJSON], existing: Bool)] = []
        // The other offers stay as they are (the owner's decision of 15.12.2026); only an earlier award is reopened.
        for other in try await store.records(projectId: projectId, table: .offers)
        where !other.deleted && other.fields["tradeId"] == .string(tradeId) {
            if other.id == offerId {
                writes.append((.offers, other.id, ["state": .string("awarded"), "awardedAt": .string(at)], true))
            } else if other.fields["state"] == .string("awarded") {
                writes.append((.offers, other.id, ["state": .string("open")], true))
            }
        }
        // The row id of a created project's trade is `<projectId>.<tradeId>`.
        if let trade = try await store.tradeRecord(projectId: projectId, tradeId: tradeId) {
            writes.append((.trades, trade.id, ["statusLabel": .string(DocumentDetails.awarded)], true))
        }
        var firm = LocalStore.string(offer.fields["firmId"])
        if firm == nil, let name = LocalStore.string(offer.fields["firm"]) {
            firm = try await firmId(named: name, projectId: projectId)
        }
        if let firmId = firm {
            writes.append((.outgoing, makeId("og_"), Self.mail("award", offerId, firmId, userId), false))
        }
        let stamp = await stamps.next()
        try await mapped { try await store.captureChanges(projectId: projectId, writes, stamp: stamp, hook: beforeCommit) }
    }

    func updateDocument(projectId: String, documentId: String, tradeId: String?, kind: String?) async throws {
        if let kind, !Self.documentKinds.contains(kind) { throw CaptureError.io("document kind") }
        var changes: [String: WireJSON] = [:]
        if let tradeId { changes["tradeId"] = .string(tradeId) }
        if let kind { changes["kind"] = .string(kind) }
        guard !changes.isEmpty else { return }
        let stamp = await stamps.next()
        try await mapped {
            try await store.captureChanges(
                projectId: projectId, [(.documents, documentId, changes, true)], stamp: stamp, hook: beforeCommit)
        }
    }

    func saveDocumentDetails(projectId: String, documentId: String, details: DocumentDetails, withOffer: Bool) async throws {
        guard Self.documentKinds.contains(details.kind) else { throw CaptureError.io("document kind") }
        guard let document = try await store.record(table: .documents, id: documentId), !document.deleted,
              document.projectId == projectId else { throw CaptureError.unknownProject }
        let amount = Money.parse(details.amount).map(Money.format)
        var writes: [(table: SyncSchema.Table, id: String, changes: [String: WireJSON], existing: Bool)] = [(
            .documents, documentId,
            [
                "kind": .string(details.kind), "tradeId": details.tradeId.map(WireJSON.string) ?? .null,
                "amount": amount.map(WireJSON.string) ?? .null,
            ], true
        )]
        if withOffer {
            let offer = try await store.records(projectId: projectId, table: .offers)
                .first { !$0.deleted && $0.fields["documentId"] == .string(documentId) }
            if details.kind == DocumentKind.offer.rawValue, let tradeId = details.tradeId {
                let typed = details.firm.trimmingCharacters(in: .whitespacesAndNewlines)
                let firm = typed.isEmpty ? LocalStore.string(document.fields["title"]) ?? "Angebot" : typed
                var changes: [String: WireJSON] = [
                    "tradeId": .string(tradeId), "firm": .string(String(firm.prefix(128))),
                    "price": .string(amount ?? DocumentDetails.missingPrice),
                    "firmId": try await firmId(named: firm, projectId: projectId).map(WireJSON.string) ?? .null,
                ]
                if offer == nil {
                    let id = "of_" + documentId.replacingOccurrences(of: "dc_", with: "")
                    let received = LocalStore.string(document.fields["importedAt"])
                        .flatMap { try? Date($0, strategy: .iso8601) }.map(Self.berlinDay)
                    changes["id"] = .string(id)
                    changes["documentId"] = .string(documentId)
                    changes["best"] = .bool(false)
                    changes["pending"] = .bool(false)
                    changes["meta"] = .string(received.map { "PDF · eingegangen " + $0 } ?? "PDF")
                    writes.append((.offers, id, changes, false))
                } else if let offer {
                    writes.append((.offers, offer.id, changes, true))
                }
            } else if let offer {
                // No longer an offer of a trade: without a trade no screen lists it.
                writes.append((.offers, offer.id, ["tradeId": .string("")], true))
            }
        }
        let stamp = await stamps.next()
        try await mapped { try await store.captureChanges(projectId: projectId, writes, stamp: stamp, hook: beforeCommit) }
    }

    func saveOwnPoint(
        projectId: String, tradeId: String, pointId: String, draftId: String?, title: String, text: String, status: StepStatus
    ) async throws {
        let stepKey = OwnPoint.stepKey(tradeId: tradeId, pointId: pointId)
        let write = StepWrite(
            projectId: projectId, id: StepKeys.recordId(projectId: projectId, stepKey: stepKey), stepKey: stepKey,
            tradeId: tradeId, status: status,
            values: ["title": .string(String(title.prefix(OwnPoint.maxTitle))), "text": .string(String(text.prefix(OwnPoint.maxText)))],
            capturedAt: Self.iso(now()), stamp: await stamps.next())
        try await mapped {
            try await store.captureOwnPoint(
                write, draftId: draftId,
                photoPath: { [files] fileId in
                    try Self.relative(try files.url(projectId: projectId, kind: .photos, id: fileId), to: files.root)
                },
                hook: beforeCommit)
        }
    }

    func deleteOwnPoint(projectId: String, tradeId: String, pointId: String) async throws {
        let stepId = StepKeys.recordId(projectId: projectId, stepKey: OwnPoint.stepKey(tradeId: tradeId, pointId: pointId))
        let stamp = await stamps.next()
        try await mapped { try await store.captureDeleteOwnPoint(projectId: projectId, stepId: stepId, stamp: stamp, hook: beforeCommit) }
    }

    // MARK: - helpers

    /// The project's firm with this name, ignoring case.
    private func firmId(named name: String, projectId: String) async throws -> String? {
        try await store.records(projectId: projectId, table: .firms).first {
            !$0.deleted && LocalStore.string($0.fields["name"])?.caseInsensitiveCompare(name) == .orderedSame
        }?.id
    }

    /// Writes the photo file, then its records. A refusal or a failure deletes the file again.
    private func storePhoto(
        projectId: String, jpeg: Data, owner: PhotoOwner
    ) async throws -> String {
        guard !jpeg.isEmpty else { throw CaptureError.io("empty photo") }
        let photoId = makeId("ph_")
        let takenAt = Self.iso(now())
        let stamp = await stamps.next()
        return try await mapped {
            let url = try files.url(projectId: projectId, kind: .photos, id: photoId)
            let written = try files.write(jpeg, to: url)
            do {
                try await store.capturePhoto(
                    PhotoWrite(
                        projectId: projectId, photoId: photoId, owner: owner, sha256: written.sha256,
                        bytes: written.bytes, takenAt: takenAt, path: try Self.relative(url, to: files.root), stamp: stamp
                    ),
                    hook: beforeCommit
                )
            } catch {
                try? FileManager.default.removeItem(at: url)
                throw error
            }
            return photoId
        }
    }

    private func step(of route: AppRoute, part: String?) throws -> (stepKey: String, tradeId: String) {
        guard let stepKey = StepKeys.of(route, part: part) else { throw CaptureError.io("route captures nothing") }
        switch route {
        case let .inspectionStep(tradeId, _, _), let .inspectionCheck(tradeId, _), let .inspectionRoom(tradeId, _),
             let .inspectionCheckItem(tradeId, _, _), let .ownPoint(tradeId, _):
            return (stepKey, tradeId)
        default:
            throw CaptureError.io("route captures nothing")
        }
    }

    /// A failure other than a `CaptureError` is an `io` refusal.
    private func mapped<T>(_ body: () async throws -> T) async throws -> T {
        do {
            return try await body()
        } catch let error as CaptureError {
            throw error
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw CaptureError.io(String(describing: error))
        }
    }

    /// The defect form's static content from the fixture (`inspections.byTrade.windows.checks.defectF2`).
    private struct DefectForm {
        let title: String
        let responsible: String
        let severities: [String]
        /// The text of the form's initial deadline, the fallback for a value without a date.
        let deadlineText: String

        init(fixture: Data) throws {
            guard case let .object(root)? = try? WireJSON(data: fixture),
                  case let .object(form) = Self.walk(.object(root), ["inspections", "byTrade", "windows", "checks", "defectF2"]),
                  let title = LocalStore.string(form["title"]),
                  let responsible = LocalStore.string(form["responsible"]),
                  case let .object(severity)? = form["severity"], case let .array(options)? = severity["options"]
            else { throw CaptureError.io("defect form") }
            self.title = title
            self.responsible = responsible
            severities = options.compactMap(LocalStore.string)
            switch form["deadlineLabel"] {
            case let .string(text)?: deadlineText = text
            case let .object(text)?: deadlineText = LocalStore.string(text["ios"]) ?? ""
            default: deadlineText = ""
            }
        }

        private static func walk(_ value: WireJSON, _ path: [String]) -> WireJSON? {
            var current = value
            for key in path {
                guard case let .object(members) = current, let next = members[key] else { return nil }
                current = next
            }
            return current
        }
    }

    /// `yyyy-MM-dd` of the first `dd.MM.yyyy` in `text` ("Fr, 15.01.2027").
    private static func isoDate(in text: String) -> String? {
        guard let range = text.range(of: #"\d{2}\.\d{2}\.\d{4}"#, options: .regularExpression) else { return nil }
        let parts = text[range].split(separator: ".")
        return "\(parts[2])-\(parts[1])-\(parts[0])"
    }

    /// The element of a step key `<trade>/element/<element>/step/<n>`; `nil` for other keys.
    private static func elementId(of stepKey: String) -> String? {
        let parts = stepKey.split(separator: "/", omittingEmptySubsequences: false)
        guard parts.count == 5, parts[1] == "element", parts[3] == "step" else { return nil }
        return String(parts[2])
    }

    private static func title(of fileName: String?) -> String {
        let trimmed = (fileName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let bare = (trimmed.lowercased().hasSuffix(".pdf") ? String(trimmed.dropLast(4)) : trimmed)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let cut = String(String.UnicodeScalarView(bare.unicodeScalars.prefix(titleMax)))
        return cut.isEmpty ? "Dokument" : cut
    }

    /// UTC ISO-8601 with `Z`, to whole seconds.
    private static func iso(_ date: Date) -> String {
        ISO8601DateFormatter().string(from: date)
    }

    /// `dd.MM.yyyy` of the day `date` falls on in Berlin.
    static func berlinDay(_ date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin") ?? .gmt
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%02d.%02d.%04d", c.day ?? 0, c.month ?? 0, c.year ?? 0)
    }

    private static func relative(_ url: URL, to root: URL) throws -> String {
        let base = root.path + "/"
        guard url.path.hasPrefix(base) else { throw FileStoreError.invalidPath }
        return String(url.path.dropFirst(base.count))
    }
}
