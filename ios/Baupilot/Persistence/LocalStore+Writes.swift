import Foundation

/// M10 A-P2/A-P6: the writes of the M10 screens (Android: `LocalRepository` M10A-D25…D28).
extension LocalStore {
    /// „Sichern“ in „Profil bearbeiten“: kept on the device (not synced); the screens reload.
    func saveProfile(name: String, phone: String) throws {
        try write {
            try putStateInTransaction("profile:name", name)
            try putStateInTransaction("profile:phone", phone)
            try bumpDataVersionInTransaction()
        }
    }

    /// M10 A-P3: the appearance chosen under Profil → Darstellung (device only); the screens reload.
    func setAppearance(_ value: String) throws {
        try write {
            try putStateInTransaction("appearance", value)
            try bumpDataVersionInTransaction()
        }
    }

    /// „Gewerk löschen“: the trade's record of `projectId` becomes a tombstone and is queued. Its row id is the trade id
    /// (fixture) or `<projectId>.<tradeId>` (a created project). Returns `false` for an unknown trade.
    @discardableResult
    func deleteTrade(projectId: String, tradeId: String, stamp: FieldStamp) throws -> Bool {
        try write {
            try requireProjectInTransaction(projectId)
            guard let record = try records(projectId: projectId, table: .trades).first(where: { record in
                guard !record.deleted, case let .string(id)? = record.fields["id"] else { return false }
                return id == tradeId
            }) else { return false }
            let entity = try recordEntity(table: .trades, id: record.id)
            entity?.replace(with: FieldMerge.touch(record, changes: [:], stamp: stamp, deleted: true))
            try enqueueUpsertInTransaction(table: .trades, rowId: record.id, projectId: projectId)
            try bumpDataVersionInTransaction()
            return true
        }
    }

    /// „Sichern“ in „Firma hinzufügen“: a new `firms` record of `projectId` (name, e-mail, phone), queued.
    func addFirm(projectId: String, id: String, name: String, email: String, phone: String, stamp: FieldStamp) throws {
        try write {
            try requireProjectInTransaction(projectId)
            var fields: [String: WireJSON] = ["id": .string(id), "name": .string(name)]
            if !email.isEmpty { fields["email"] = .string(email) }
            if !phone.isEmpty { fields["phone"] = .string(phone) }
            let next = (try records(projectId: projectId, table: .firms).map(\.sortKey).max() ?? -1) + 1
            try putInTransaction(table: .firms, id: id, projectId: projectId, changes: fields, stamp: stamp, sortKey: next)
            try enqueueUpsertInTransaction(table: .firms, rowId: id, projectId: projectId)
            try bumpDataVersionInTransaction()
        }
    }
}
