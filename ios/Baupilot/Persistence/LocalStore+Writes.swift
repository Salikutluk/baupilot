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

    /// „Sichern“ in „Firma hinzufügen“: a new `firms` record of `projectId` (name, e-mail, phone, contact, trade), queued.
    func addFirm(
        projectId: String, id: String, name: String, email: String, phone: String, contact: String = "", tradeId: String = "",
        stamp: FieldStamp
    ) throws {
        try write {
            try requireProjectInTransaction(projectId)
            var fields: [String: WireJSON] = ["id": .string(id), "name": .string(name)]
            if !email.isEmpty { fields["email"] = .string(email) }
            if !phone.isEmpty { fields["phone"] = .string(phone) }
            if !contact.isEmpty { fields["contact"] = .string(contact) }
            if !tradeId.isEmpty { fields["tradeId"] = .string(tradeId) }
            let next = (try records(projectId: projectId, table: .firms).map(\.sortKey).max() ?? -1) + 1
            try putInTransaction(table: .firms, id: id, projectId: projectId, changes: fields, stamp: stamp, sortKey: next)
            try enqueueUpsertInTransaction(table: .firms, rowId: id, projectId: projectId)
            try bumpDataVersionInTransaction()
        }
    }

    /// Only the data version moves on, so the screens reload (a new profile photo).
    func touchDataVersion() throws {
        try write { try bumpDataVersionInTransaction() }
    }

    /// M10 „Termine“: the trade record of `projectId` whose `id` field is `tradeId` (fixture or created project).
    func tradeRecord(projectId: String, tradeId: String) throws -> SyncRecord? {
        try records(projectId: projectId, table: .trades).first { record in
            guard !record.deleted, case let .string(id)? = record.fields["id"] else { return false }
            return id == tradeId
        }
    }

    /// M10 „Termine“ → „Sichern“: ISO dates (`nil` clears one) and the two switches, queued. `false` for an unknown trade.
    @discardableResult
    func saveTradeDates(projectId: String, tradeId: String, dates: TradeDates, stamp: FieldStamp) throws -> Bool {
        try write {
            try requireProjectInTransaction(projectId)
            guard let record = try tradeRecord(projectId: projectId, tradeId: tradeId) else { return false }
            func date(_ value: String?) -> WireJSON { value.map(WireJSON.string) ?? .null }
            let changes: [String: WireJSON] = [
                "startDate": date(dates.start), "endDate": date(dates.end), "acceptanceDate": date(dates.acceptance),
                "showInSchedule": .bool(dates.showInSchedule), "remind": .bool(dates.remind),
            ]
            try putInTransaction(table: .trades, id: record.id, projectId: projectId, changes: changes, stamp: stamp)
            try enqueueUpsertInTransaction(table: .trades, rowId: record.id, projectId: projectId)
            try bumpDataVersionInTransaction()
            return true
        }
    }

    /// M10 „Vorlage anlegen“: a new `templates` record of `projectId`, queued.
    func addTemplate(projectId: String, id: String, title: String, text: String, stamp: FieldStamp) throws {
        try write {
            try requireProjectInTransaction(projectId)
            let next = (try records(projectId: projectId, table: .templates).map(\.sortKey).max() ?? -1) + 1
            try putInTransaction(
                table: .templates, id: id, projectId: projectId,
                changes: ["id": .string(id), "title": .string(title), "text": .string(text)], stamp: stamp, sortKey: next)
            try enqueueUpsertInTransaction(table: .templates, rowId: id, projectId: projectId)
            try bumpDataVersionInTransaction()
        }
    }
}

/// M10 „Termine“: ISO dates (`yyyy-MM-dd`) of a trade and its two switches.
struct TradeDates: Equatable, Sendable {
    var start: String?
    var end: String?
    var acceptance: String?
    var showInSchedule = true
    var remind = true
}
