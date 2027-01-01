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
    /// docs/gewerke-verwalten.md: with `renumber` (a real project) the following trades move up one phase.
    func deleteTrade(projectId: String, tradeId: String, renumber: Bool = false, stamp: FieldStamp) throws -> Bool {
        try write {
            try requireProjectInTransaction(projectId)
            guard let record = try records(projectId: projectId, table: .trades).first(where: { record in
                guard !record.deleted, case let .string(id)? = record.fields["id"] else { return false }
                return id == tradeId
            }) else { return false }
            let entity = try recordEntity(table: .trades, id: record.id)
            entity?.replace(with: FieldMerge.touch(record, changes: [:], stamp: stamp, deleted: true))
            try enqueueUpsertInTransaction(table: .trades, rowId: record.id, projectId: projectId)
            if renumber { try renumberInTransaction(projectId: projectId, order: liveTrades(projectId: projectId), stamp: stamp) }
            try bumpDataVersionInTransaction()
            return true
        }
    }

    /// docs/gewerke-verwalten.md: the deleted trades of `projectId` (id, name), one per name.
    func deletedTrades(projectId: String) throws -> [(id: String, name: String)] {
        let all = try records(projectId: projectId, table: .trades)
        let live = Set(all.filter { !$0.deleted }.compactMap { Self.text($0.fields["id"]) })
        var seen: Set<String> = []
        return all.filter(\.deleted).compactMap { record in
            guard let id = Self.text(record.fields["id"]), !live.contains(id),
                  let name = Self.text(record.fields["name"]), !name.isEmpty,
                  seen.insert(name.lowercased()).inserted else { return nil }
            return (id, name)
        }
    }

    /// The outcome of „Gewerk hinzufügen“.
    enum AddTradeResult: Equatable { case added(String), restored(String), duplicate, unknownProject }

    /// docs/gewerke-verwalten.md „Gewerk hinzufügen“: a new planned trade `newId` (row `<projectId>.<newId>`) in the phase
    /// after `after` (nil: first); the following trades move one phase on. Its window comes from Beginn/Ende (ISO) or
    /// follows the predecessor for a month (GV-A4). The name of a deleted trade brings that record back (same id, GV-A2);
    /// the name of a live one is refused.
    func addTrade(
        projectId: String, newId: String, name: String, after: String?, start: String?, end: String?, stamp: FieldStamp
    ) throws -> AddTradeResult {
        try write {
            try requireProjectInTransaction(projectId)
            let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
            let key = title.lowercased()
            let live = try liveTrades(projectId: projectId)
            if live.contains(where: { Self.text($0.fields["name"])?.trimmingCharacters(in: .whitespaces).lowercased() == key }) {
                return .duplicate
            }
            let tombstone = try records(projectId: projectId, table: .trades).last { record in
                record.deleted && Self.text(record.fields["name"])?.trimmingCharacters(in: .whitespaces).lowercased() == key
            }
            let index = after.map { id in (live.firstIndex { Self.text($0.fields["id"]) == id } ?? -1) + 1 } ?? 0
            let predecessor = index > 0 ? Self.window(live[index - 1].fields) : nil
            let month = try constructionStartInTransaction(projectId)
            var changes: [String: WireJSON] = ["phase": .int(Int64(index + 1))]
            if let start { changes["startDate"] = .string(start) }
            if let end { changes["endDate"] = .string(end) }
            let rowId: String
            let result: AddTradeResult
            if let tombstone, let id = Self.text(tombstone.fields["id"]) {
                rowId = tombstone.id
                result = .restored(id)
                if start != nil || end != nil {
                    changes["window"] = Self.windowJSON(
                        Self.newWindow(month, start, end, base: Self.window(tombstone.fields) ?? predecessor, follow: false))
                }
            } else {
                rowId = RemoteIds.composite(projectId: projectId, newId)
                result = .added(newId)
                changes["id"] = .string(newId)
                changes["name"] = .string(title)
                changes["scheduleState"] = .string("planned")
                changes["askNow"] = .bool(false)
                changes["window"] = Self.windowJSON(Self.newWindow(month, start, end, base: predecessor, follow: true))
            }
            let next = (try records(projectId: projectId, table: .trades).map(\.sortKey).max() ?? -1) + 1
            try putInTransaction(table: .trades, id: rowId, projectId: projectId, changes: changes, stamp: stamp, sortKey: next)
            try enqueueUpsertInTransaction(table: .trades, rowId: rowId, projectId: projectId)
            guard let placed = try record(table: .trades, id: rowId) else { return .unknownProject }
            var order = live
            order.insert(placed, at: index)
            try renumberInTransaction(projectId: projectId, order: order, stamp: stamp)
            try bumpDataVersionInTransaction()
            return result
        }
    }

    /// GV-A4: Beginn/Ende as months from the Baubeginn; one alone spans a month. Without dates the trade follows `base`
    /// (`follow`, a new trade) or keeps it (a restored one); without either it is the project's first month.
    private static func newWindow(_ month: Int?, _ start: String?, _ end: String?, base: Trade.Window?, follow: Bool) -> Trade.Window {
        func at(_ iso: String?) -> Double? {
            guard let month, let day = iso.flatMap(PlanShift.parse) else { return nil }
            return max(0, PlanShift.month(month, day))
        }
        switch (at(start), at(end)) {
        case let (a?, b?): return Trade.Window(startMonth: min(a, b), endMonth: max(a, b))
        case let (a?, nil): return Trade.Window(startMonth: a, endMonth: a + 1)
        case let (nil, b?): return Trade.Window(startMonth: max(0, b - 1), endMonth: b)
        default:
            guard let base else { return Trade.Window(startMonth: 0, endMonth: 1) }
            return follow ? Trade.Window(startMonth: base.endMonth, endMonth: base.endMonth + 1) : base
        }
    }

    /// docs/haus-fragen.md: the trades of `projectId` by phase (id, name, window, optional), the input of `HausPlan`.
    func planTrades(projectId: String) throws -> [PlanTrade] {
        try liveTrades(projectId: projectId).compactMap { record in
            guard let id = Self.text(record.fields["id"]), let name = Self.text(record.fields["name"]),
                  let window = Self.window(record.fields) else { return nil }
            return PlanTrade(id: id, name: name, window: window, optional: record.fields["optional"] == .bool(true))
        }
    }

    /// docs/ux-review-onboarding.md OB-35d: the trades of `projectId` an answer must not change (id → „bleibt, weil …“):
    /// done; a firm (awarded offer or a firm of the trade); offers; payments, expenses or a final price; inspections
    /// (steps, defects, sign-off, protocol); documents.
    func protectedTrades(projectId: String) throws -> [String: String] {
        var reasons: [String: Set<HausProtection>] = [:]
        func live(_ table: SyncSchema.Table) throws -> [SyncRecord] { try records(projectId: projectId, table: table).filter { !$0.deleted } }
        func mark(_ table: SyncSchema.Table, _ field: String, _ reason: HausProtection, _ match: (SyncRecord) -> Bool = { _ in true }) throws {
            for record in try live(table) where match(record) {
                if let id = Self.text(record.fields[field]), !id.isEmpty { reasons[id, default: []].insert(reason) }
            }
        }
        for record in try liveTrades(projectId: projectId) {
            guard let id = Self.text(record.fields["id"]) else { continue }
            if Self.text(record.fields["scheduleState"]) == PlanShift.done { reasons[id, default: []].insert(.done) }
            if case .int? = record.fields["finalPriceCents"] { reasons[id, default: []].insert(.payments) }
        }
        try mark(.offers, "tradeId", .firm) { $0.fields["state"] == .string("awarded") }
        try mark(.firms, "tradeId", .firm)
        try mark(.offers, "tradeId", .offers)
        try mark(.payments, "tradeId", .payments)
        try mark(.expenses, "tradeId", .payments)
        try mark(.steps, "tradeId", .inspections)
        try mark(.defects, "tradeId", .inspections)
        try mark(.signatures, "inspectionId", .inspections)
        try mark(.protocols, "inspectionId", .inspections)
        try mark(.documents, "tradeId", .documents)
        return reasons.compactMapValues(HausProtection.hint)
    }

    /// docs/haus-fragen.md „Zeitplan übernehmen“ in one transaction: removed trades become tombstones (restorable via
    /// „Gewerk hinzufügen“), new ones get `t_<random>` (row `<projectId>.<id>`) or bring back the deleted trade of their
    /// name, phases 1…n, windows and `optional` as planned, `basement` on the project. Only changed records are written.
    /// OB-36: the trades before `running` (an index of the entries) become done like „Als erledigt markieren“ (dates and
    /// windows stay, done ones are never reopened), the running one „running“. `nil` without the project.
    func applyHausPlan(
        projectId: String, plan: HausPlan, basement: String, running: Int? = nil, fields: [String: String] = [:],
        awardedAt: String = ISO8601DateFormatter().string(from: Date()), stamp: FieldStamp
    ) throws -> HausApplied? {
        try write {
            guard let project = try record(table: .projects, id: projectId), !project.deleted else { return nil }
            let live = try liveTrades(projectId: projectId)
            let all = try records(projectId: projectId, table: .trades)
            for gone in plan.removed {
                guard let id = gone.id, let record = live.first(where: { Self.text($0.fields["id"]) == id }) else { continue }
                try recordEntity(table: .trades, id: record.id)?.replace(with: FieldMerge.touch(record, changes: [:], stamp: stamp, deleted: true))
                try enqueueUpsertInTransaction(table: .trades, rowId: record.id, projectId: projectId)
            }
            var next = (all.map(\.sortKey).max() ?? -1) + 1
            var done: Set<String> = Set(live.compactMap { Self.text($0.fields["scheduleState"]) == PlanShift.done ? Self.text($0.fields["id"]) : nil })
            var ids: [String] = []
            for (index, entry) in plan.entries.enumerated() {
                var changes: [String: WireJSON] = [:]
                let rowId: String
                let tradeId: String
                let state: String?
                if let id = entry.id, let record = live.first(where: { Self.text($0.fields["id"]) == id }) {
                    rowId = record.id
                    tradeId = id
                    state = Self.text(record.fields["scheduleState"])
                    if record.fields["phase"] != .int(Int64(index + 1)) { changes["phase"] = .int(Int64(index + 1)) }
                    if Self.window(record.fields) != entry.window { changes["window"] = Self.windowJSON(entry.window) }
                    if (record.fields["optional"] == .bool(true)) != entry.optional { changes["optional"] = .bool(entry.optional) }
                } else if let tombstone = all.last(where: { record in
                    record.deleted && Self.text(record.fields["name"])?.trimmingCharacters(in: .whitespaces).lowercased() == entry.name.lowercased()
                }), let id = Self.text(tombstone.fields["id"]) {
                    // The deleted trade of this name comes back with its data (like „Gewerk hinzufügen“, GV-A2).
                    rowId = tombstone.id
                    tradeId = id
                    state = Self.text(tombstone.fields["scheduleState"])
                    // `putInTransaction` brings the record back.
                    changes = ["phase": .int(Int64(index + 1)), "window": Self.windowJSON(entry.window), "optional": .bool(entry.optional)]
                } else {
                    tradeId = "t_" + UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: "")
                    rowId = RemoteIds.composite(projectId: projectId, tradeId)
                    state = "planned"
                    changes = [
                        "id": .string(tradeId), "name": .string(entry.name), "phase": .int(Int64(index + 1)),
                        "window": Self.windowJSON(entry.window), "scheduleState": .string("planned"), "askNow": .bool(false),
                        "optional": .bool(entry.optional),
                    ]
                }
                ids.append(tradeId)
                if let running, state != PlanShift.done {
                    if index < running {
                        changes["scheduleState"] = .string(PlanShift.done)
                        done.insert(tradeId)
                    } else if index == running, state != "running" {
                        changes["scheduleState"] = .string("running")
                    }
                }
                guard !changes.isEmpty else { continue }
                if all.contains(where: { $0.id == rowId }) {
                    try putInTransaction(table: .trades, id: rowId, projectId: projectId, changes: changes, stamp: stamp)
                } else {
                    try putInTransaction(table: .trades, id: rowId, projectId: projectId, changes: changes, stamp: stamp, sortKey: next)
                    next += 1
                }
                try enqueueUpsertInTransaction(table: .trades, rowId: rowId, projectId: projectId)
            }
            // docs/ux-review-4.md UX4-A: the trades over the Hausanbieter.
            let covered = plan.entries.indices.filter { plan.entries[$0].provider != nil }.map { ids[$0] }
            if !covered.isEmpty { try awardProviderInTransaction(projectId: projectId, tradeIds: covered, at: awardedAt, stamp: stamp) }
            // FE-1/FE-2: `constructionStart`/`moveIn` come in `fields` only when the answer changed them.
            var projectChanges: [String: WireJSON] = ["basement": .string(basement)]
            for (key, value) in fields { projectChanges[key] = .string(value) }
            try putInTransaction(table: .projects, id: projectId, projectId: projectId, changes: projectChanges, stamp: stamp)
            try enqueueUpsertInTransaction(table: .projects, rowId: projectId, projectId: projectId)
            try bumpDataVersionInTransaction()
            // OB-41a: the running trade, else the first fixed trade not done.
            var resolved = plan
            for index in resolved.entries.indices { resolved.entries[index].id = ids[index] }
            let answers = HausAnswers(progress: running.map { plan.entries[$0].name })
            return HausApplied(firstOpen: resolved.firstOpen(answers, done: done).map {
                HausApplied.Open(id: ids[$0], name: plan.entries[$0].name)
            })
        }
    }

    // MARK: - UX4-A, VORLÄUFIG (docs/ux-review-4.md): Hausanbieter

    /// The firm „Hausanbieter“ of `projectId`: the firm of an offer „über Hausanbieter“, else a firm of that name.
    private func providerFirmInTransaction(_ projectId: String) throws -> SyncRecord? {
        let firms = try records(projectId: projectId, table: .firms).filter { !$0.deleted }
        let offers = try records(projectId: projectId, table: .offers).filter { !$0.deleted }
        if let id = offers.first(where: { $0.fields["meta"] == .string(HausPlan.providerMeta) }).flatMap({ Self.text($0.fields["firmId"]) }),
           let firm = firms.first(where: { $0.id == id }) {
            return firm
        }
        return firms.first { Self.text($0.fields["name"]) == HausPlan.providerName }
    }

    /// One `firms` row „Hausanbieter“ (`tradeId` the first trade over it; never a second one) and per trade without an
    /// offer of that firm one awarded offer: no price, no mail, no notification.
    private func awardProviderInTransaction(projectId: String, tradeIds: [String], at: String, stamp: FieldStamp) throws {
        let firmId: String
        let firmName: String
        if let firm = try providerFirmInTransaction(projectId) {
            firmId = firm.id
            firmName = Self.text(firm.fields["name"]) ?? HausPlan.providerName
        } else {
            firmId = RemoteIds.firm + UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: "")
            firmName = HausPlan.providerName
            var fields: [String: WireJSON] = ["id": .string(firmId), "name": .string(firmName)]
            if let first = tradeIds.first { fields["tradeId"] = .string(first) }
            let next = (try records(projectId: projectId, table: .firms).map(\.sortKey).max() ?? -1) + 1
            try putInTransaction(table: .firms, id: firmId, projectId: projectId, changes: fields, stamp: stamp, sortKey: next)
            try enqueueUpsertInTransaction(table: .firms, rowId: firmId, projectId: projectId)
        }
        let offers = try records(projectId: projectId, table: .offers).filter { !$0.deleted }
        var next = (try records(projectId: projectId, table: .offers).map(\.sortKey).max() ?? -1) + 1
        for tradeId in tradeIds where !offers.contains(where: {
            $0.fields["tradeId"] == .string(tradeId) && ($0.fields["firmId"] == .string(firmId) || $0.fields["state"] == .string("awarded"))
        }) {
            let id = "of_" + UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: "")
            try putInTransaction(table: .offers, id: id, projectId: projectId, changes: [
                "id": .string(id), "tradeId": .string(tradeId), "firm": .string(firmName), "firmId": .string(firmId),
                "price": .string(""), "best": .bool(false), "pending": .bool(false), "meta": .string(HausPlan.providerMeta),
                "state": .string("awarded"), "awardedAt": .string(at),
            ], stamp: stamp, sortKey: next)
            try enqueueUpsertInTransaction(table: .offers, rowId: id, projectId: projectId)
            next += 1
        }
    }

    /// „Hausanbieter bearbeiten“: the provider firm if `tradeId` has an awarded offer „über Hausanbieter“.
    func houseProvider(projectId: String, tradeId: String) throws -> HouseProvider? {
        let offer = try records(projectId: projectId, table: .offers).first {
            !$0.deleted && $0.fields["tradeId"] == .string(tradeId) && $0.fields["meta"] == .string(HausPlan.providerMeta)
                && $0.fields["state"] == .string("awarded")
        }
        guard let id = offer.flatMap({ Self.text($0.fields["firmId"]) }),
              let firm = try records(projectId: projectId, table: .firms).first(where: { !$0.deleted && $0.id == id }) else { return nil }
        func text(_ key: String) -> String { Self.text(firm.fields[key]) ?? "" }
        return HouseProvider(firmId: id, name: text("name"), contact: text("contact"), email: text("email"), phone: text("phone"))
    }

    /// „Sichern“: the firm row and the `firm` of every offer with its `firmId`. `false` for an unknown firm.
    func saveHouseProvider(projectId: String, provider: HouseProvider, stamp: FieldStamp) throws -> Bool {
        try write {
            guard let firm = try record(table: .firms, id: provider.firmId), !firm.deleted, firm.projectId == projectId else { return false }
            func value(_ text: String) -> WireJSON { text.isEmpty ? .null : .string(text) }
            let changes: [String: WireJSON] = [
                "name": .string(provider.name), "contact": value(provider.contact), "email": value(provider.email), "phone": value(provider.phone),
            ].filter { firm.fields[$0.key] ?? .null != $0.value }
            if !changes.isEmpty {
                try putInTransaction(table: .firms, id: firm.id, projectId: projectId, changes: changes, stamp: stamp)
                try enqueueUpsertInTransaction(table: .firms, rowId: firm.id, projectId: projectId)
            }
            for offer in try records(projectId: projectId, table: .offers)
            where !offer.deleted && offer.fields["firmId"] == .string(provider.firmId) && offer.fields["firm"] != .string(provider.name) {
                try putInTransaction(table: .offers, id: offer.id, projectId: projectId, changes: ["firm": .string(provider.name)], stamp: stamp)
                try enqueueUpsertInTransaction(table: .offers, rowId: offer.id, projectId: projectId)
            }
            try bumpDataVersionInTransaction()
            return true
        }
    }

    /// docs/haus-fragen.md Gewerk-Menü „Als optional markieren“ / „Fest einplanen“. `false` for an unknown trade.
    func setTradeOptional(projectId: String, tradeId: String, optional: Bool, stamp: FieldStamp) throws -> Bool {
        try write {
            try requireProjectInTransaction(projectId)
            guard let record = try tradeRecord(projectId: projectId, tradeId: tradeId) else { return false }
            try putInTransaction(table: .trades, id: record.id, projectId: projectId, changes: ["optional": .bool(optional)], stamp: stamp)
            try enqueueUpsertInTransaction(table: .trades, rowId: record.id, projectId: projectId)
            try bumpDataVersionInTransaction()
            return true
        }
    }

    /// docs/haus-fragen.md: the optional trades of `projectId` and its `basement` answer („“ when unknown).
    func planFlags(projectId: String) throws -> (optional: Set<String>, basement: String) {
        let optional = Set(try liveTrades(projectId: projectId).compactMap { record in
            record.fields["optional"] == .bool(true) ? Self.text(record.fields["id"]) : nil
        })
        return (optional, Self.text(try record(table: .projects, id: projectId)?.fields["basement"]) ?? "")
    }

    /// The live trade records of `projectId` by phase, then sort key.
    private func liveTrades(projectId: String) throws -> [SyncRecord] {
        func phase(_ record: SyncRecord) -> Int64 { if case let .int(p)? = record.fields["phase"] { p } else { .max } }
        return try records(projectId: projectId, table: .trades).filter { !$0.deleted }
            .sorted { (phase($0), $0.sortKey) < (phase($1), $1.sortKey) }
    }

    /// Phases 1…n in `order`; only the records whose phase changes are written and queued.
    private func renumberInTransaction(projectId: String, order: [SyncRecord], stamp: FieldStamp) throws {
        for (index, record) in order.enumerated() where record.fields["phase"] != .int(Int64(index + 1)) {
            try putInTransaction(
                table: .trades, id: record.id, projectId: projectId, changes: ["phase": .int(Int64(index + 1))], stamp: stamp)
            try enqueueUpsertInTransaction(table: .trades, rowId: record.id, projectId: projectId)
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
    /// OB-38: the Baubeginn of `projectId` as months since year 0, `nil` when it does not read.
    func constructionStartMonth(projectId: String) throws -> Int? { try constructionStartInTransaction(projectId) }

    /// docs/ux-review-2-felder.md FE-1/FE-2: a text column of the project („“ when empty or unknown).
    func projectText(projectId: String, key: String) throws -> String {
        let project = try records(projectId: projectId, table: .projects).first { $0.id == projectId }
        return Self.text(project?.fields[key]) ?? ""
    }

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
