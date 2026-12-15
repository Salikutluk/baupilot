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

    /// M10 „Termine“ → „Sichern“: ISO dates (`nil` clears one) and the two switches, queued. Beginn/Ende also move the
    /// `window` (docs/gewerk-erledigt.md GE-D5); the result says how far the effective end moved.
    @discardableResult
    func saveTradeDates(projectId: String, tradeId: String, dates: TradeDates, stamp: FieldStamp) throws -> PlanResult {
        try planWrite(projectId: projectId, tradeId: tradeId, stamp: stamp) { fields, start in
            func date(_ value: String?) -> WireJSON { value.map(WireJSON.string) ?? .null }
            var changes: [String: WireJSON] = [
                "startDate": date(dates.start), "endDate": date(dates.end), "acceptanceDate": date(dates.acceptance),
                "showInSchedule": .bool(dates.showInSchedule), "remind": .bool(dates.remind),
            ]
            if let start, let window = Self.window(fields) {
                let a = dates.start.flatMap(PlanShift.parse).map { max(0, PlanShift.month(start, $0)) } ?? window.startMonth
                let b = dates.end.flatMap(PlanShift.parse).map { max(0, PlanShift.month(start, $0)) } ?? window.endMonth
                changes["window"] = Self.windowJSON(Trade.Window(startMonth: min(a, b), endMonth: b))
            }
            return changes
        }
    }

    /// docs/gewerk-erledigt.md „Als erledigt markieren“: done `today`, the window ends today, a future Beginn becomes today.
    func markTradeDone(projectId: String, tradeId: String, today: Date, stamp: FieldStamp) throws -> PlanResult {
        try planWrite(projectId: projectId, tradeId: tradeId, stamp: stamp) { fields, start in
            let iso = WireJSON.string(PlanShift.iso(today))
            var changes: [String: WireJSON] = ["scheduleState": .string(PlanShift.done), "endDate": iso]
            if let begun = Self.text(fields["startDate"]).flatMap(PlanShift.parse), begun > today { changes["startDate"] = iso }
            if let start, let window = Self.window(fields) {
                let b = max(0, PlanShift.month(start, today))
                changes["window"] = Self.windowJSON(Trade.Window(startMonth: min(window.startMonth, b), endMonth: b))
            }
            return changes
        }
    }

    /// „Wieder öffnen“: planned again (running when it has begun); the dates stay.
    func reopenTrade(projectId: String, tradeId: String, today: Date, stamp: FieldStamp) throws -> Bool {
        try planWrite(projectId: projectId, tradeId: tradeId, stamp: stamp) { fields, start in
            let begun = Self.text(fields["startDate"]).flatMap(PlanShift.parse)
                ?? start.flatMap { s in Self.window(fields).map { PlanShift.date(s, $0.startMonth) } }
            return ["scheduleState": .string(begun.map { $0 <= today } == true ? "running" : "planned")]
        }.stored
    }

    /// „Vorziehen“/„Verschieben“: each of `tradeIds` by `days`, its window and its set dates, queued.
    func shiftTrades(projectId: String, tradeIds: Set<String>, days: Int, stamp: FieldStamp) throws -> Bool {
        try write {
            try requireProjectInTransaction(projectId)
            let start = try constructionStartInTransaction(projectId)
            var moved = false
            for record in try records(projectId: projectId, table: .trades) where !record.deleted {
                guard let id = Self.text(record.fields["id"]), tradeIds.contains(id) else { continue }
                var changes: [String: WireJSON] = [:]
                for key in ["startDate", "endDate", "acceptanceDate"] {
                    if let day = Self.text(record.fields[key]).flatMap(PlanShift.parse) {
                        changes[key] = .string(PlanShift.iso(PlanShift.adding(days, to: day)))
                    }
                }
                if let start, let window = Self.window(record.fields) {
                    changes["window"] = Self.windowJSON(PlanShift.shift(start, window, days))
                }
                guard !changes.isEmpty else { continue }
                try putInTransaction(table: .trades, id: record.id, projectId: projectId, changes: changes, stamp: stamp)
                try enqueueUpsertInTransaction(table: .trades, rowId: record.id, projectId: projectId)
                moved = true
            }
            try bumpDataVersionInTransaction()
            return moved
        }
    }

    /// Writes `change` (from the trade's fields and the Baubeginn month) to the trade, queued, and reports how far its
    /// effective end moved. Unknown trade: not stored.
    private func planWrite(
        projectId: String, tradeId: String, stamp: FieldStamp,
        _ change: ([String: WireJSON], Int?) -> [String: WireJSON]
    ) throws -> PlanResult {
        try write {
            try requireProjectInTransaction(projectId)
            guard let record = try tradeRecord(projectId: projectId, tradeId: tradeId) else { return PlanResult(stored: false) }
            let start = try constructionStartInTransaction(projectId)
            let changes = change(record.fields, start)
            try putInTransaction(table: .trades, id: record.id, projectId: projectId, changes: changes, stamp: stamp)
            try enqueueUpsertInTransaction(table: .trades, rowId: record.id, projectId: projectId)
            try bumpDataVersionInTransaction()
            let after = record.fields.merging(changes) { $1 }
            guard let old = Self.effectiveEnd(record.fields, start), let new = Self.effectiveEnd(after, start) else {
                return PlanResult(stored: true)
            }
            return PlanResult(stored: true, days: PlanShift.days(from: old, to: new), end: PlanShift.iso(new))
        }
    }

    /// The Baubeginn of `projectId` as `year·12 + month−1`, or nil.
    private func constructionStartInTransaction(_ projectId: String) throws -> Int? {
        let project = try records(projectId: projectId, table: .projects).first { $0.id == projectId }
        return Self.text(project?.fields["constructionStart"]).flatMap(RealProject.month)
    }

    private static func text(_ value: WireJSON?) -> String? { if case let .string(v)? = value { v } else { nil } }

    private static func number(_ value: WireJSON?) -> Double? {
        switch value {
        case let .double(v)?: v
        case let .int(v)?: Double(v)
        default: nil
        }
    }

    private static func window(_ fields: [String: WireJSON]) -> Trade.Window? {
        guard case let .object(w)? = fields["window"], let a = number(w["startMonth"]), let b = number(w["endMonth"]) else { return nil }
        return Trade.Window(startMonth: a, endMonth: b)
    }

    private static func windowJSON(_ window: Trade.Window) -> WireJSON {
        .object(["startMonth": .double(window.startMonth), "endMonth": .double(window.endMonth)])
    }

    /// `endDate`, else the window's end (with a readable Baubeginn).
    private static func effectiveEnd(_ fields: [String: WireJSON], _ start: Int?) -> Date? {
        text(fields["endDate"]).flatMap(PlanShift.parse) ?? start.flatMap { s in window(fields).map { PlanShift.date(s, $0.endMonth) } }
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

/// docs/gewerk-erledigt.md: a trade write and how far the trade's effective end moved (`days`, new `end` as ISO date).
struct PlanResult: Equatable, Sendable {
    var stored: Bool
    var days = 0
    var end: String?
}
