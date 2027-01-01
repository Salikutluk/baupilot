import CryptoKit
import Foundation

extension StateKey {
    /// M10 N3: the project the screens show; while it is missing (removed, not yet synced) the first project.
    static let activeProject = "activeProject"
}

/// M10 N3: one row of „Bauvorhaben wechseln“. `role` is the user's member role id in that project, if known.
struct ProjectSummary: Equatable, Sendable {
    let id: String
    let title: String
    let constructionStart: String
    let role: String?
    let active: Bool
}

/// M10 N3: the fields of „Bauvorhaben anlegen“. `construction` is one of „Massiv“, „Holz“, „Fertighaus“.
struct NewProject: Equatable, Sendable {
    let name: String
    let address: String
    let constructionStart: String
    let construction: String
}

/// M10 N3/S1: the device side of creating, listing and switching projects. Android: `LocalRepository` (M10A-D17…D20).
protocol ProjectStoring: Sendable {
    func summaries(userId: String?) async throws -> [ProjectSummary]
    func setActive(_ projectId: String) async throws
    /// An accepted invitation names the project before the sync brings it; it becomes active once it is here.
    func preselect(_ projectId: String) async throws
    /// After the server created the project: the project record, the 11 standard trades as a plan and the user's
    /// member row, all queued; the new project becomes the active one.
    /// `owner`: the signed-in account (M10 A-P8); without one the active project's owner, then the fixture's.
    func create(projectId: String, project: NewProject, userId: String?, role: String?, owner: AccountInfo?) async throws
    func setAppearance(_ value: String) async throws
    /// M10 N6: the defects of `projectId` resolved in the app, newest first (title, „Gewerk · zuständig“, resolvedAt,
    /// and FE-8 the `resolvedPhotoId`; UX3-2 the trade and when the defect was captured).
    func resolvedDefects(projectId: String) async throws -> [ResolvedDefectRow]
    /// The fixture's phase trade, which stands in for a missing one (I17); never deleted.
    var fixturePhaseTradeId: String? { get }
    /// M10 A-P2/A-P6 writes (LocalStore+Writes).
    func saveProfile(name: String, phone: String) async throws
    func deleteTrade(projectId: String, tradeId: String) async throws -> Bool
    func addFirm(projectId: String, name: String, email: String, phone: String, contact: String, tradeId: String) async throws
    /// docs/gewerke-verwalten.md: a real project's delete moves the following trades up (`renumber`); the deleted trades
    /// and „Gewerk hinzufügen“ (dates ISO or nil).
    func deleteTrade(projectId: String, tradeId: String, renumber: Bool) async throws -> Bool
    func deletedTrades(projectId: String) async throws -> [(id: String, name: String)]
    /// The suggestions: deleted trades first, then the fixture's standard trades the project lacks, then the extra ones.
    func tradeSuggestions(projectId: String) async throws -> [String]
    func addTrade(projectId: String, name: String, after: String?, start: String?, end: String?) async throws -> LocalStore.AddTradeResult
    /// docs/haus-fragen.md: the plan the answers make of the project's trades, „Zeitplan übernehmen“, the Gewerk-Menü
    /// row „Als optional markieren“ / „Fest einplanen“.
    func hausPlan(projectId: String, answers: HausAnswers) async throws -> HausPlan
    /// OB-36/OB-41a: `nil` when not stored; else the trade „Ihr Plan steht“ offers.
    func applyHausPlan(projectId: String, answers: HausAnswers) async throws -> HausApplied?
    func setTradeOptional(projectId: String, tradeId: String, optional: Bool) async throws -> Bool
    /// docs/ux-review-4.md UX4-A: the Bauweise is „Fertighaus“; the Hausanbieter of a trade and „Sichern“.
    func isPrefab(projectId: String) async throws -> Bool
    func houseProvider(projectId: String, tradeId: String) async throws -> HouseProvider?
    func saveHouseProvider(projectId: String, provider: HouseProvider) async throws -> Bool
    /// M10 data (decision 2): trade dates, own templates (newest last) and the ZIP rows of every table.
    func tradeDates(projectId: String, tradeId: String) async throws -> TradeDates?
    func saveTradeDates(projectId: String, tradeId: String, dates: TradeDates) async throws -> PlanResult
    /// docs/gewerk-erledigt.md: „Als erledigt markieren“, „Wieder öffnen“, „Vorziehen“/„Verschieben“.
    func markTradeDone(projectId: String, tradeId: String, today: Date) async throws -> PlanResult
    func reopenTrade(projectId: String, tradeId: String, today: Date) async throws -> Bool
    func shiftTrades(projectId: String, tradeIds: Set<String>, days: Int) async throws -> Bool
    func templates(projectId: String) async throws -> [(title: String, text: String, tradeId: String)]
    func addTemplate(projectId: String, title: String, text: String) async throws
    func exportTables(projectId: String) async throws -> [String: [[String: WireJSON]]]
    /// docs/kosten-endpreis.md: Endpreis (`nil` clears it), Ausgaben (empty id: a new one; returns its id) and Budget.
    func setFinalPrice(projectId: String, tradeId: String, cents: Int64?, today: String) async throws -> Bool
    /// docs/ux-review-2-scannen.md SC-5: `receipt` (staged by `CaptureRepository.stageReceipt`) is written with it.
    func saveExpense(projectId: String, expense: ExpenseRecord, userId: String?, receipt: DocumentWrite?) async throws -> String?
    func deleteExpense(projectId: String, expenseId: String) async throws -> Bool
    func saveFunding(projectId: String, funding: FundingRecord, userId: String?) async throws -> String?
    func deleteFunding(projectId: String, fundingId: String, userId: String?) async throws -> Bool
    /// docs/abschlagszahlungen.md: an installment (empty id: a new one; returns its id) and its deletion.
    func savePayment(projectId: String, payment: PaymentRecord, userId: String?) async throws -> String?
    func deletePayment(projectId: String, paymentId: String) async throws -> Bool
    /// docs/rechnungen.md: an invoice assigned to an installment (empty id: a new one; returns its id), and the paid
    /// date and split of an installment (`paidAt` `nil`: open again).
    func saveInvoice(
        projectId: String, documentId: String, payment: PaymentRecord, status: String, read: DocumentSuggestion?,
        finalPriceCents: Int64?, today: String, userId: String?
    ) async throws -> String?
    func setPaymentSplit(projectId: String, paymentId: String, paidAt: String?, splits: [PaymentSplit]?) async throws -> Bool
    /// docs/eigenleistung.md: the trade as Eigenleistung with its optional material estimate, or back to normal.
    func setSelfPerformed(projectId: String, tradeId: String, selfPerformed: Bool, estimateCents: Int64?) async throws -> Bool
    /// The screens reload (a new profile photo).
    func touch() async throws
}

extension ProjectStoring {
    func saveExpense(projectId: String, expense: ExpenseRecord, userId: String?) async throws -> String? {
        try await saveExpense(projectId: projectId, expense: expense, userId: userId, receipt: nil)
    }
}

struct LocalProjects: ProjectStoring {
    let store: LocalStore
    let stamps: StampClock
    let fixture: Data

    func summaries(userId: String?) async throws -> [ProjectSummary] { try await store.projectSummaries(userId: userId) }
    func setActive(_ projectId: String) async throws { try await store.setActiveProject(projectId) }
    func preselect(_ projectId: String) async throws { try await store.setState(StateKey.activeProject, projectId) }

    func create(projectId: String, project: NewProject, userId: String?, role: String?, owner: AccountInfo? = nil) async throws {
        guard case let .object(root)? = try? WireJSON(data: fixture), case let .array(trades)? = root["trades"],
              case let .object(fixtureProject)? = root["project"] else { throw RepositoryError.decoding("fixture") }
        let plan: [[String: WireJSON]] = trades.compactMap { trade -> [String: WireJSON]? in
            guard case var .object(fields) = trade else { return nil }
            fields["scheduleState"] = .string("planned")
            fields["askNow"] = .bool(false)
            for key in ["weekLabel", "statusLabel", "detail"] { fields[key] = nil }
            return fields
        }.sorted { Self.int($0["phase"]) < Self.int($1["phase"]) }
        let stamp = await stamps.next()
        try await store.createProject(
            projectId: projectId, project: project, trades: plan, fallbackOwner: fixtureProject["owner"],
            account: owner.map { account in
                let name = account.name.isEmpty ? account.email : account.name
                return .object([
                    "name": .string(name), "initials": .string(SavedProfile.initials(name)), "email": .string(account.email),
                    "role": .string(ProjectRole.bauherr.label),
                ])
            },
            member: userId.flatMap { user in role.map { (user, $0) } }, stamp: stamp)
    }

    var fixturePhaseTradeId: String? {
        guard case let .object(root)? = try? WireJSON(data: fixture), case let .object(project)? = root["project"],
              case let .object(phase)? = project["phase"], case let .string(id)? = phase["tradeId"] else { return nil }
        return id
    }

    func saveProfile(name: String, phone: String) async throws { try await store.saveProfile(name: name, phone: phone) }
    func setAppearance(_ value: String) async throws { try await store.setAppearance(value) }

    func resolvedDefects(projectId: String) async throws -> [ResolvedDefectRow] {
        let parser = ISO8601DateFormatter()
        parser.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        func text(_ value: WireJSON?) -> String? {
            switch value {
            case let .string(v)?: v
            case let .object(o)?: if case let .string(v)? = o["ios"] { v } else if case let .string(v)? = o["android"] { v } else { nil }
            default: nil
            }
        }
        return try await store.records(projectId: projectId, table: .defects)
            .filter { !$0.deleted && text($0.fields["status"]) == "resolved" }
            .map { record in
                let at = text(record.fields["resolvedAt"]).flatMap { parser.date(from: $0) ?? ISO8601DateFormatter().date(from: $0) }
                let meta = [text(record.fields["trade"]), text(record.fields["responsible"])].compactMap { $0 }.filter { !$0.isEmpty }
                    .joined(separator: " · ")
                let photoId = text(record.fields["resolvedPhotoId"]).flatMap { $0.isEmpty ? nil : $0 }
                // docs/ux-review-3.md UX3-2: the `id` field is written once, when the defect is captured; its stamp is
                // that moment (the hybrid clock's milliseconds). Fixture rows carry no stamps.
                let reported = record.stamps["id"].flatMap { $0.at > 0 ? Date(timeIntervalSince1970: Double($0.at) / 1000) : nil }
                return ResolvedDefectRow(
                    title: text(record.fields["title"]) ?? "", meta: meta, resolvedAt: at, photoId: photoId,
                    tradeId: text(record.fields["tradeId"]) ?? "", reportedAt: reported)
            }
            .sorted { ($0.resolvedAt ?? .distantPast) > ($1.resolvedAt ?? .distantPast) }
    }

    func deleteTrade(projectId: String, tradeId: String) async throws -> Bool {
        try await deleteTrade(projectId: projectId, tradeId: tradeId, renumber: false)
    }

    func deleteTrade(projectId: String, tradeId: String, renumber: Bool) async throws -> Bool {
        try await store.deleteTrade(projectId: projectId, tradeId: tradeId, renumber: renumber, stamp: await stamps.next())
    }

    func deletedTrades(projectId: String) async throws -> [(id: String, name: String)] {
        try await store.deletedTrades(projectId: projectId)
    }

    func tradeSuggestions(projectId: String) async throws -> [String] {
        let live = Set(try await store.records(projectId: projectId, table: .trades).filter { !$0.deleted }.compactMap { record in
            if case let .string(name)? = record.fields["name"] { name.lowercased() } else { nil }
        })
        var standard: [String] = []
        if case let .object(root)? = try? WireJSON(data: fixture), case let .array(trades)? = root["trades"] {
            standard = trades.compactMap { trade -> (Int64, String)? in
                guard case let .object(f) = trade, case let .string(name)? = f["name"] else { return nil }
                return (Self.int(f["phase"]), name)
            }.sorted { $0.0 < $1.0 }.map(\.1)
        }
        var seen: Set<String> = []
        return (try await store.deletedTrades(projectId: projectId).map(\.name) + standard + TradeNewCopy.extra).filter { name in
            !live.contains(name.lowercased()) && seen.insert(name.lowercased()).inserted
        }
    }

    func addTrade(projectId: String, name: String, after: String?, start: String?, end: String?) async throws -> LocalStore.AddTradeResult {
        let id = "t_" + UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: "")
        return try await store.addTrade(
            projectId: projectId, newId: id, name: name, after: after, start: start, end: end, stamp: await stamps.next())
    }

    /// FE-1/FE-2: an answered Baubeginn/Einzug beats the stored one ("" = none); untouched (`nil`) the stored one stands.
    func hausPlan(projectId: String, answers: HausAnswers) async throws -> HausPlan {
        // UX4-A: the project's Bauweise, not the draft's, decides the Fertighaus rules.
        var answers = answers
        answers.prefab = try await isPrefab(projectId: projectId)
        let storedStart = try await store.projectText(projectId: projectId, key: "constructionStart")
        let storedMoveIn = try await store.projectText(projectId: projectId, key: "moveIn")
        return HausPlan.make(
            answers, trades: try await store.planTrades(projectId: projectId),
            protected: try await store.protectedTrades(projectId: projectId),
            startMonth: RealProject.month(answers.start ?? storedStart),
            moveInMonth: RealProject.month(answers.moveIn ?? storedMoveIn))
    }

    func applyHausPlan(projectId: String, answers: HausAnswers) async throws -> HausApplied? {
        let plan = try await hausPlan(projectId: projectId, answers: answers)
        var fields: [String: String] = [:]
        for (key, answer) in [("constructionStart", answers.start), ("moveIn", answers.moveIn)] {
            guard let answer else { continue }
            let stored = try await store.projectText(projectId: projectId, key: key)
            if HausAnswers.changes(answer, stored) { fields[key] = answer }
        }
        return try await store.applyHausPlan(
            projectId: projectId, plan: plan, basement: answers.basementValue, running: plan.running(answers), fields: fields,
            stamp: await stamps.next())
    }

    func isPrefab(projectId: String) async throws -> Bool {
        try await store.projectText(projectId: projectId, key: "construction") == HausPlan.prefabConstruction
    }

    func houseProvider(projectId: String, tradeId: String) async throws -> HouseProvider? {
        try await store.houseProvider(projectId: projectId, tradeId: tradeId)
    }

    func saveHouseProvider(projectId: String, provider: HouseProvider) async throws -> Bool {
        try await store.saveHouseProvider(projectId: projectId, provider: provider, stamp: await stamps.next())
    }

    func setTradeOptional(projectId: String, tradeId: String, optional: Bool) async throws -> Bool {
        try await store.setTradeOptional(projectId: projectId, tradeId: tradeId, optional: optional, stamp: await stamps.next())
    }

    func addFirm(projectId: String, name: String, email: String, phone: String, contact: String, tradeId: String) async throws {
        let id = RemoteIds.firm + UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: "")
        try await store.addFirm(
            projectId: projectId, id: id, name: name, email: email, phone: phone, contact: contact, tradeId: tradeId,
            stamp: await stamps.next())
    }

    func tradeDates(projectId: String, tradeId: String) async throws -> TradeDates? {
        guard let fields = try await store.tradeRecord(projectId: projectId, tradeId: tradeId)?.fields else { return nil }
        func text(_ key: String) -> String? { if case let .string(v)? = fields[key], !v.isEmpty { v } else { nil } }
        func flag(_ key: String) -> Bool { if case let .bool(v)? = fields[key] { v } else { true } }
        return TradeDates(
            start: text("startDate"), end: text("endDate"), acceptance: text("acceptanceDate"),
            showInSchedule: flag("showInSchedule"), remind: flag("remind"))
    }

    func saveTradeDates(projectId: String, tradeId: String, dates: TradeDates) async throws -> PlanResult {
        try await store.saveTradeDates(projectId: projectId, tradeId: tradeId, dates: dates, stamp: await stamps.next())
    }

    func markTradeDone(projectId: String, tradeId: String, today: Date) async throws -> PlanResult {
        try await store.markTradeDone(projectId: projectId, tradeId: tradeId, today: today, stamp: await stamps.next())
    }

    func reopenTrade(projectId: String, tradeId: String, today: Date) async throws -> Bool {
        try await store.reopenTrade(projectId: projectId, tradeId: tradeId, today: today, stamp: await stamps.next())
    }

    func shiftTrades(projectId: String, tradeIds: Set<String>, days: Int) async throws -> Bool {
        try await store.shiftTrades(projectId: projectId, tradeIds: tradeIds, days: days, stamp: await stamps.next())
    }

    func templates(projectId: String) async throws -> [(title: String, text: String, tradeId: String)] {
        try await store.records(projectId: projectId, table: .templates).filter { !$0.deleted }.sorted { $0.sortKey < $1.sortKey }
            .compactMap { record in
                guard case let .string(title)? = record.fields["title"], case let .string(text)? = record.fields["text"] else { return nil }
                guard case let .string(tradeId)? = record.fields["tradeId"] else { return (title, text, "") }
                return (title, text, tradeId)
            }
    }

    func addTemplate(projectId: String, title: String, text: String) async throws {
        let id = "tpl_" + UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: "")
        try await store.addTemplate(projectId: projectId, id: id, title: title, text: text, stamp: await stamps.next())
    }

    func touch() async throws { try await store.touchDataVersion() }

    func setFinalPrice(projectId: String, tradeId: String, cents: Int64?, today: String) async throws -> Bool {
        try await store.setFinalPrice(projectId: projectId, tradeId: tradeId, cents: cents, today: today, stamp: await stamps.next())
    }

    func saveExpense(projectId: String, expense: ExpenseRecord, userId: String?, receipt: DocumentWrite?) async throws -> String? {
        let isNew = expense.id.isEmpty
        let id = isNew ? RemoteIds.expense + UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: "") : expense.id
        let record = ExpenseRecord(
            id: id, title: expense.title, vendor: expense.vendor, amountCents: expense.amountCents, date: expense.date,
            tradeId: expense.tradeId, documentId: receipt?.id ?? expense.documentId)
        let stored = try await store.saveExpense(
            projectId: projectId, expense: record, isNew: isNew, userId: userId, stamp: await stamps.next(), receipt: receipt)
        return stored ? id : nil
    }

    func deleteExpense(projectId: String, expenseId: String) async throws -> Bool {
        try await store.deleteExpense(projectId: projectId, expenseId: expenseId, stamp: await stamps.next())
    }

    func savePayment(projectId: String, payment: PaymentRecord, userId: String?) async throws -> String? {
        let isNew = payment.id.isEmpty
        var record = payment
        if isNew { record.id = RemoteIds.payment + UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: "") }
        let stored = try await store.savePayment(projectId: projectId, payment: record, isNew: isNew, userId: userId, stamp: await stamps.next())
        return stored ? record.id : nil
    }

    func deletePayment(projectId: String, paymentId: String) async throws -> Bool {
        try await store.deletePayment(projectId: projectId, paymentId: paymentId, stamp: await stamps.next())
    }

    func saveInvoice(
        projectId: String, documentId: String, payment: PaymentRecord, status: String, read: DocumentSuggestion?,
        finalPriceCents: Int64?, today: String, userId: String?
    ) async throws -> String? {
        let isNew = payment.id.isEmpty
        var record = payment
        if isNew { record.id = RemoteIds.payment + UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: "") }
        let stored = try await store.saveInvoice(
            projectId: projectId, documentId: documentId, payment: record, isNew: isNew, status: status, read: read,
            finalPriceCents: finalPriceCents, today: today, userId: userId, stamp: await stamps.next())
        return stored ? record.id : nil
    }

    func setPaymentSplit(projectId: String, paymentId: String, paidAt: String?, splits: [PaymentSplit]?) async throws -> Bool {
        try await store.setPaymentSplit(projectId: projectId, paymentId: paymentId, paidAt: paidAt, splits: splits, stamp: await stamps.next())
    }

    /// docs/finanzierung.md: a new source gets `fu_<uuid>`; returns the id, `nil` when an edited one is gone.
    func saveFunding(projectId: String, funding: FundingRecord, userId: String?) async throws -> String? {
        let isNew = funding.id.isEmpty
        var record = funding
        if isNew { record.id = RemoteIds.funding + UUID().uuidString.lowercased().replacingOccurrences(of: "-", with: "") }
        let stored = try await store.saveFunding(projectId: projectId, funding: record, isNew: isNew, userId: userId, stamp: await stamps.next())
        return stored ? record.id : nil
    }

    func deleteFunding(projectId: String, fundingId: String, userId: String?) async throws -> Bool {
        try await store.deleteFunding(projectId: projectId, fundingId: fundingId, userId: userId, stamp: await stamps.next())
    }

    func setSelfPerformed(projectId: String, tradeId: String, selfPerformed: Bool, estimateCents: Int64?) async throws -> Bool {
        try await store.setSelfPerformed(
            projectId: projectId, tradeId: tradeId, selfPerformed: selfPerformed, estimateCents: estimateCents, stamp: await stamps.next())
    }

    func exportTables(projectId: String) async throws -> [String: [[String: WireJSON]]] {
        var tables: [String: [[String: WireJSON]]] = [:]
        for table in SyncSchema.Table.allCases {
            tables[table.rawValue] = try await store.records(projectId: projectId, table: table).filter { !$0.deleted }.map(\.fields)
        }
        return tables
    }

    private static func int(_ value: WireJSON?) -> Int64 { if case let .int(v)? = value { v } else { 0 } }
}

extension LocalStore {
    func activeProjectId() throws -> String? {
        let ids = try localProjectIds()
        if let chosen = state(StateKey.activeProject), ids.contains(chosen) { return chosen }
        return ids.first
    }

    func setActiveProject(_ projectId: String) throws {
        guard try localProjectIds().contains(projectId) else { return }
        try write {
            try putStateInTransaction(StateKey.activeProject, projectId)
            try bumpDataVersionInTransaction()
        }
    }

    func projectSummaries(userId: String?) throws -> [ProjectSummary] {
        let active = try activeProjectId()
        return try localProjectIds().map { id in
            let fields = try record(table: .projects, id: id)?.fields ?? [:]
            func text(_ key: String) -> String? { if case let .string(v)? = fields[key], !v.isEmpty { v } else { nil } }
            let title = text("name") ?? [text("buildingType"), text("address")].compactMap { $0 }.joined(separator: " ")
            let role = try records(projectId: id, table: .members).first { member in
                guard let userId, !member.deleted, case let .string(u)? = member.fields["userId"] else { return false }
                return u == userId
            }.flatMap { if case let .string(r)? = $0.fields["role"] { r } else { nil } }
            return ProjectSummary(
                id: id, title: title.isEmpty ? id : title, constructionStart: text("constructionStart") ?? "",
                role: role, active: id == active)
        }
    }

    // swiftlint:disable:next function_parameter_count
    func createProject(
        projectId: String, project: NewProject, trades: [[String: WireJSON]], fallbackOwner: WireJSON?, account: WireJSON? = nil,
        member: (userId: String, role: String)?, stamp: FieldStamp
    ) throws {
        let owner = try account ?? activeProjectId().flatMap { try record(table: .projects, id: $0)?.fields["owner"] } ?? fallbackOwner
        try write {
            var fields: [String: WireJSON] = [
                "id": .string(projectId), "name": .string(project.name), "buildingType": .string(project.name),
                "address": .string(project.address), "constructionStart": .string(project.constructionStart),
                "moveIn": .string(""), "construction": .string(project.construction),
                "phase": .object([
                    "current": .int(1), "total": .int(Int64(trades.count)),
                    "tradeId": trades.first?["id"] ?? .string(""), "progressPercent": .int(0),
                ]),
                "unreadNotifications": .int(0),
            ]
            if let owner { fields["owner"] = owner }
            try putInTransaction(table: .projects, id: projectId, projectId: projectId, changes: fields, stamp: stamp)
            try enqueueUpsertInTransaction(table: .projects, rowId: projectId, projectId: projectId)
            for (index, trade) in trades.enumerated() {
                guard case let .string(tradeId)? = trade["id"] else { continue }
                let rowId = RemoteIds.composite(projectId: projectId, tradeId)
                try putInTransaction(table: .trades, id: rowId, projectId: projectId, changes: trade, stamp: stamp, sortKey: Int64(index))
                try enqueueUpsertInTransaction(table: .trades, rowId: rowId, projectId: projectId)
            }
            if let member {
                let digest = SHA256.hash(data: Data("\(projectId)/\(member.userId)".utf8)).map { String(format: "%02x", $0) }.joined()
                let id = "m_" + String(digest.prefix(32))
                try putInTransaction(
                    table: .members, id: id, projectId: projectId,
                    changes: ["userId": .string(member.userId), "role": .string(member.role)], stamp: stamp)
                try enqueueUpsertInTransaction(table: .members, rowId: id, projectId: projectId)
            }
            try putStateInTransaction(StateKey.known(projectId), "1")
            try putStateInTransaction(StateKey.activeProject, projectId)
            try bumpDataVersionInTransaction()
        }
    }
}
