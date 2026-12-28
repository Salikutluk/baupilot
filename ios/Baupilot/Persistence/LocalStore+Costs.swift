import Foundation

/// docs/kosten-endpreis.md: Endpreis, Ausgaben and Budget, written locally and queued (Android `LocalRepository`).
extension LocalStore {
    /// „Endpreis eintragen“: the trade's final price in cents (`nil` clears it) and `today` (ISO) as `finalPriceAt`.
    /// `false` for an unknown trade.
    func setFinalPrice(projectId: String, tradeId: String, cents: Int64?, today: String, stamp: FieldStamp) throws -> Bool {
        try write {
            try requireProjectInTransaction(projectId)
            guard let record = try tradeRecord(projectId: projectId, tradeId: tradeId) else { return false }
            try putInTransaction(
                table: .trades, id: record.id, projectId: projectId,
                changes: ["finalPriceCents": cents.map(WireJSON.int) ?? .null, "finalPriceAt": cents == nil ? .null : .string(today)],
                stamp: stamp)
            try enqueueUpsertInTransaction(table: .trades, rowId: record.id, projectId: projectId)
            try bumpDataVersionInTransaction()
            return true
        }
    }

    /// docs/eigenleistung.md „Eigenleistung“: marks the trade as done by the owners with an optional material estimate,
    /// or back to a normal trade (the estimate is cleared). Offers stay (EL-D2). `false` for an unknown trade.
    func setSelfPerformed(projectId: String, tradeId: String, selfPerformed: Bool, estimateCents: Int64?, stamp: FieldStamp) throws -> Bool {
        try write {
            try requireProjectInTransaction(projectId)
            guard let record = try tradeRecord(projectId: projectId, tradeId: tradeId) else { return false }
            let estimate = selfPerformed ? estimateCents : nil
            try putInTransaction(
                table: .trades, id: record.id, projectId: projectId,
                changes: ["selfPerformed": .bool(selfPerformed), "materialEstimateCents": estimate.map(WireJSON.int) ?? .null],
                stamp: stamp)
            try enqueueUpsertInTransaction(table: .trades, rowId: record.id, projectId: projectId)
            try bumpDataVersionInTransaction()
            return true
        }
    }

    /// „Ausgabe hinzufügen“ (a new `id`) or its edit; a cleared optional field is written as null. `createdBy` only on
    /// a new one. `false` when an edited expense is gone.
    /// docs/ux-review-2-scannen.md SC-5: with `receipt` its document row and upload go into the same transaction;
    /// `documentId` is written when set ("" unlinks a receipt, SC-D1).
    func saveExpense(
        projectId: String, expense: ExpenseRecord, isNew: Bool, userId: String?, stamp: FieldStamp, receipt: DocumentWrite? = nil
    ) throws -> Bool {
        try write {
            try requireProjectInTransaction(projectId)
            let existing = try expenseRecord(projectId: projectId, expenseId: expense.id)
            if !isNew, existing == nil { return false }
            var changes: [String: WireJSON] = [
                "id": .string(expense.id), "title": .string(expense.title), "vendor": expense.vendor.map(WireJSON.string) ?? .null,
                "amountCents": .int(expense.amountCents), "date": .string(expense.date),
                "tradeId": expense.tradeId.map(WireJSON.string) ?? .null,
            ]
            if isNew, let userId { changes["createdBy"] = .string(userId) }
            if let documentId = expense.documentId { changes["documentId"] = .string(documentId) }
            if let receipt { try putDocumentInTransaction(receipt) }
            let rowId = existing?.id ?? expense.id
            let next = (try records(projectId: projectId, table: .expenses).map(\.sortKey).max() ?? -1) + 1
            try putInTransaction(table: .expenses, id: rowId, projectId: projectId, changes: changes, stamp: stamp, sortKey: next)
            try enqueueUpsertInTransaction(table: .expenses, rowId: rowId, projectId: projectId)
            try bumpDataVersionInTransaction()
            return true
        }
    }

    /// „Löschen“: the expense becomes a tombstone and is queued.
    func deleteExpense(projectId: String, expenseId: String, stamp: FieldStamp) throws -> Bool {
        try write {
            try requireProjectInTransaction(projectId)
            guard let record = try expenseRecord(projectId: projectId, expenseId: expenseId) else { return false }
            try recordEntity(table: .expenses, id: record.id)?.replace(with: FieldMerge.touch(record, changes: [:], stamp: stamp, deleted: true))
            try enqueueUpsertInTransaction(table: .expenses, rowId: record.id, projectId: projectId)
            try bumpDataVersionInTransaction()
            return true
        }
    }

    /// docs/abschlagszahlungen.md „Abschlag“: a new installment or its edit; cleared fields are written as null,
    /// `createdBy` only on a new one. `false` when an edited installment is gone.
    func savePayment(projectId: String, payment: PaymentRecord, isNew: Bool, userId: String?, stamp: FieldStamp) throws -> Bool {
        try write {
            try requireProjectInTransaction(projectId)
            let existing = try paymentRecord(projectId: projectId, paymentId: payment.id)
            if !isNew, existing == nil { return false }
            var changes: [String: WireJSON] = [
                "id": .string(payment.id), "tradeId": .string(payment.tradeId), "title": .string(payment.title),
                "percentBp": payment.percentBp.map(WireJSON.int) ?? .null, "amountCents": payment.amountCents.map(WireJSON.int) ?? .null,
                "paidAt": payment.paidAt.map(WireJSON.string) ?? .null,
                "dueDate": payment.dueDate.map(WireJSON.string) ?? .null,
            ]
            if isNew, let userId { changes["createdBy"] = .string(userId) }
            let rowId = existing?.id ?? payment.id
            let next = (try records(projectId: projectId, table: .payments).map(\.sortKey).max() ?? -1) + 1
            try putInTransaction(table: .payments, id: rowId, projectId: projectId, changes: changes, stamp: stamp, sortKey: existing?.sortKey ?? next)
            try enqueueUpsertInTransaction(table: .payments, rowId: rowId, projectId: projectId)
            try bumpDataVersionInTransaction()
            return true
        }
    }

    /// docs/rechnungen.md screen 71/71: assigns the invoice `documentId` to `payment` (written whole: invoice, paid,
    /// split; a new one gets `createdBy`) and takes it off any other installment; writes the document's status and
    /// what was read from its PDF; with `finalPriceCents` (Schlussrechnung) also the trade's final price. Everything
    /// touched is queued. `false` when an edited installment or the trade is gone.
    func saveInvoice(
        projectId: String, documentId: String, payment: PaymentRecord, isNew: Bool, status: String, read: DocumentSuggestion?,
        finalPriceCents: Int64?, today: String, userId: String?, stamp: FieldStamp
    ) throws -> Bool {
        try write {
            try requireProjectInTransaction(projectId)
            let existing = try paymentRecord(projectId: projectId, paymentId: payment.id)
            if !isNew, existing == nil { return false }
            for other in try records(projectId: projectId, table: .payments)
            where !other.deleted && other.id != existing?.id && other.fields["documentId"] == .string(documentId) {
                // RE-I14: the installment it leaves was paid through this invoice, so it is open again, without a split.
                try putInTransaction(
                    table: .payments, id: other.id, projectId: projectId,
                    changes: ["documentId": .null, "invoiceCents": .null, "splits": .null, "paidAt": .null], stamp: stamp)
                try enqueueUpsertInTransaction(table: .payments, rowId: other.id, projectId: projectId)
            }
            var changes = Self.paymentChanges(payment)
            if isNew, let userId { changes["createdBy"] = .string(userId) }
            let rowId = existing?.id ?? payment.id
            let next = (try records(projectId: projectId, table: .payments).map(\.sortKey).max() ?? -1) + 1
            try putInTransaction(table: .payments, id: rowId, projectId: projectId, changes: changes, stamp: stamp, sortKey: existing?.sortKey ?? next)
            try enqueueUpsertInTransaction(table: .payments, rowId: rowId, projectId: projectId)
            if let document = try records(projectId: projectId, table: .documents).first(where: { !$0.deleted && Self.string($0.fields["id"]) == documentId }) {
                var fields: [String: WireJSON] = ["statusLabel": .string(status)]
                if let read {
                    if let number = read.invoiceNumber { fields["invoiceNumber"] = .string(number) }
                    if let date = read.invoiceDate { fields["invoiceDate"] = .string(date) }
                    if read.invoiceFinal { fields["invoiceFinal"] = .bool(true) }
                }
                try putInTransaction(table: .documents, id: document.id, projectId: projectId, changes: fields, stamp: stamp)
                try enqueueUpsertInTransaction(table: .documents, rowId: document.id, projectId: projectId)
            }
            if let finalPriceCents {
                guard let trade = try tradeRecord(projectId: projectId, tradeId: payment.tradeId) else { return false }
                try putInTransaction(
                    table: .trades, id: trade.id, projectId: projectId,
                    changes: ["finalPriceCents": .int(finalPriceCents), "finalPriceAt": .string(today)], stamp: stamp)
                try enqueueUpsertInTransaction(table: .trades, rowId: trade.id, projectId: projectId)
            }
            try bumpDataVersionInTransaction()
            return true
        }
    }

    /// docs/rechnungen.md screen 72 from „Abschlag“: the installment's paid date and split (`paidAt` `nil`: open
    /// again, split cleared); an assigned invoice document gets the matching status. `false` when it is gone.
    func setPaymentSplit(projectId: String, paymentId: String, paidAt: String?, splits: [PaymentSplit]?, stamp: FieldStamp) throws -> Bool {
        try write {
            try requireProjectInTransaction(projectId)
            guard let record = try paymentRecord(projectId: projectId, paymentId: paymentId) else { return false }
            try putInTransaction(
                table: .payments, id: record.id, projectId: projectId,
                changes: ["paidAt": paidAt.map(WireJSON.string) ?? .null, "splits": Self.splitsJSON(paidAt == nil ? nil : splits)], stamp: stamp)
            try enqueueUpsertInTransaction(table: .payments, rowId: record.id, projectId: projectId)
            if case let .string(documentId)? = record.fields["documentId"],
               let document = try records(projectId: projectId, table: .documents).first(where: { !$0.deleted && Self.string($0.fields["id"]) == documentId }) {
                try putInTransaction(
                    table: .documents, id: document.id, projectId: projectId,
                    changes: ["statusLabel": .string(paidAt == nil ? CostCopy.statusOpen : CostCopy.statusPaid)], stamp: stamp)
                try enqueueUpsertInTransaction(table: .documents, rowId: document.id, projectId: projectId)
            }
            try bumpDataVersionInTransaction()
            return true
        }
    }

    private static func paymentChanges(_ payment: PaymentRecord) -> [String: WireJSON] {
        [
            "id": .string(payment.id), "tradeId": .string(payment.tradeId), "title": .string(payment.title),
            "percentBp": payment.percentBp.map(WireJSON.int) ?? .null, "amountCents": payment.amountCents.map(WireJSON.int) ?? .null,
            "paidAt": payment.paidAt.map(WireJSON.string) ?? .null,
            "dueDate": payment.dueDate.map(WireJSON.string) ?? .null,
            "documentId": payment.documentId.map(WireJSON.string) ?? .null,
            "invoiceCents": payment.invoiceCents.map(WireJSON.int) ?? .null,
            "splits": splitsJSON(payment.paid ? payment.splits : nil),
        ]
    }

    /// „Abschlag löschen“: the installment becomes a tombstone and is queued.
    func deletePayment(projectId: String, paymentId: String, stamp: FieldStamp) throws -> Bool {
        try write {
            try requireProjectInTransaction(projectId)
            guard let record = try paymentRecord(projectId: projectId, paymentId: paymentId) else { return false }
            try recordEntity(table: .payments, id: record.id)?.replace(with: FieldMerge.touch(record, changes: [:], stamp: stamp, deleted: true))
            try enqueueUpsertInTransaction(table: .payments, rowId: record.id, projectId: projectId)
            try bumpDataVersionInTransaction()
            return true
        }
    }

    /// „Budget → Sichern“: the project's one budget row (`<projectId>.budget` when there is none yet), queued.
    func saveBudget(projectId: String, budget: BudgetRecord, stamp: FieldStamp) throws {
        try write {
            try requireProjectInTransaction(projectId)
            let rowId = try records(projectId: projectId, table: .budget).first { !$0.deleted }?.id ?? "\(projectId).budget"
            try putInTransaction(
                table: .budget, id: rowId, projectId: projectId,
                changes: ["ownCents": .int(budget.ownCents), "loanCents": .int(budget.loanCents), "otherCents": .int(budget.otherCents)],
                stamp: stamp)
            try enqueueUpsertInTransaction(table: .budget, rowId: rowId, projectId: projectId)
            try bumpDataVersionInTransaction()
        }
    }

    /// docs/finanzierung.md „Geldquelle → Sichern“: a new source (`isNew`) or its edit. While the project has no source
    /// yet, the budget row's values first become real rows (legacy); the budget row stays as it is. Every source of the
    /// project is queued again. `false` when an edited source is gone.
    func saveFunding(projectId: String, funding: FundingRecord, isNew: Bool, userId: String?, stamp: FieldStamp) throws -> Bool {
        try write {
            try requireProjectInTransaction(projectId)
            try materializeLegacyFundingInTransaction(projectId: projectId, userId: userId, stamp: stamp)
            let existing = try fundingRecord(projectId: projectId, fundingId: funding.id)
            if !isNew, existing == nil { return false }
            var changes = Self.fundingChanges(funding)
            if isNew, let userId { changes["createdBy"] = .string(userId) }
            let next = (try records(projectId: projectId, table: .funding).map(\.sortKey).max() ?? -1) + 1
            try putInTransaction(
                table: .funding, id: existing?.id ?? funding.id, projectId: projectId, changes: changes, stamp: stamp,
                sortKey: existing?.sortKey ?? next)
            try enqueueAllFundingInTransaction(projectId: projectId)
            try bumpDataVersionInTransaction()
            return true
        }
    }

    /// „Geldquelle → Löschen“: the source becomes a tombstone (a legacy one after it became a real row); all are queued.
    func deleteFunding(projectId: String, fundingId: String, userId: String?, stamp: FieldStamp) throws -> Bool {
        try write {
            try requireProjectInTransaction(projectId)
            try materializeLegacyFundingInTransaction(projectId: projectId, userId: userId, stamp: stamp)
            guard let record = try fundingRecord(projectId: projectId, fundingId: fundingId) else { return false }
            try recordEntity(table: .funding, id: record.id)?.replace(with: FieldMerge.touch(record, changes: [:], stamp: stamp, deleted: true))
            try enqueueAllFundingInTransaction(projectId: projectId)
            try bumpDataVersionInTransaction()
            return true
        }
    }

    /// FI-D3: without any funding row (tombstones included), the budget row's non-zero values become rows
    /// `<projectId>.funding-<kind>`. The budget row is left alone: it stops counting once funding rows exist, and
    /// zeroing it would sync to servers (and old app versions) before they know the funding table.
    private func materializeLegacyFundingInTransaction(projectId: String, userId: String?, stamp: FieldStamp) throws {
        guard try records(projectId: projectId, table: .funding).isEmpty,
              let budgetRow = try records(projectId: projectId, table: .budget).first(where: { !$0.deleted }) else { return }
        let legacy = CostModel.sources(funding: [], budget: Self.budget(budgetRow), projectId: projectId)
        guard !legacy.isEmpty else { return }
        let next = (try records(projectId: projectId, table: .funding).map(\.sortKey).max() ?? -1) + 1
        for (index, source) in legacy.enumerated() {
            var changes = Self.fundingChanges(source)
            if let userId { changes["createdBy"] = .string(userId) }
            try putInTransaction(table: .funding, id: source.id, projectId: projectId, changes: changes, stamp: stamp, sortKey: next + Int64(index))
        }
    }

    /// FI-D6: every save queues all sources, so rows refused before the table existed go up again.
    private func enqueueAllFundingInTransaction(projectId: String) throws {
        for record in try records(projectId: projectId, table: .funding) {
            try enqueueUpsertInTransaction(table: .funding, rowId: record.id, projectId: projectId)
        }
    }

    private static func fundingChanges(_ funding: FundingRecord) -> [String: WireJSON] {
        let loan = funding.isLoan
        return [
            "id": .string(funding.id), "kind": .string(funding.kind), "title": .string(funding.title),
            "amountCents": .int(funding.amountCents), "committed": .bool(funding.committed),
            "interestBp": (loan ? funding.interestBp : nil).map(WireJSON.int) ?? .null,
            "drawnCents": (loan ? funding.drawnCents : nil).map(WireJSON.int) ?? .null,
            "freeUntil": (loan ? funding.freeUntil : nil).map(WireJSON.string) ?? .null,
        ]
    }

    private static func budget(_ record: SyncRecord) -> BudgetRecord {
        func cents(_ key: String) -> Int64 { if case let .int(v)? = record.fields[key] { v } else { 0 } }
        return BudgetRecord(ownCents: cents("ownCents"), loanCents: cents("loanCents"), otherCents: cents("otherCents"))
    }

    private func fundingRecord(projectId: String, fundingId: String) throws -> SyncRecord? {
        try records(projectId: projectId, table: .funding).first { !$0.deleted && Self.string($0.fields["id"]) == fundingId }
    }

    /// The cost fields of `projectId`: final prices by trade id, awarded offer ids, expenses and budget.
    func costRecords(projectId: String) throws -> (
        finals: [String: Int64], awarded: Set<String>, expenses: [ExpenseRecord], budget: BudgetRecord?, selfTrades: [String: Int64?],
        payments: [PaymentRecord], funding: [FundingRecord]
    ) {
        var finals: [String: Int64] = [:]
        var selfTrades: [String: Int64?] = [:]
        for record in try records(projectId: projectId, table: .trades) where !record.deleted {
            guard case let .string(id)? = record.fields["id"] else { continue }
            if case let .int(cents)? = record.fields["finalPriceCents"] { finals[id] = cents }
            if record.fields["selfPerformed"] == .bool(true) {
                if case let .int(cents)? = record.fields["materialEstimateCents"] { selfTrades[id] = cents } else { selfTrades[id] = .some(nil) }
            }
        }
        let awarded = Set(try records(projectId: projectId, table: .offers).compactMap { record -> String? in
            guard !record.deleted, record.fields["state"] == .string("awarded"), case let .string(id)? = record.fields["id"] else { return nil }
            return id
        })
        let expenses = try records(projectId: projectId, table: .expenses).filter { !$0.deleted }.compactMap { record -> ExpenseRecord? in
            guard case let .string(id)? = record.fields["id"], case let .string(title)? = record.fields["title"],
                  case let .int(cents)? = record.fields["amountCents"], case let .string(date)? = record.fields["date"] else { return nil }
            return ExpenseRecord(
                id: id, title: title, vendor: Self.string(record.fields["vendor"]), amountCents: cents, date: date,
                tradeId: Self.string(record.fields["tradeId"]),
                documentId: Self.string(record.fields["documentId"]).flatMap { $0.isEmpty ? nil : $0 })
        }
        // FI-D3: once the project has funding rows (deleted ones too), the old budget row no longer counts.
        let budget = try records(projectId: projectId, table: .funding).isEmpty
            ? records(projectId: projectId, table: .budget).first { !$0.deleted }.map(Self.budget) : nil
        let payments = try records(projectId: projectId, table: .payments).filter { !$0.deleted }.compactMap { record -> PaymentRecord? in
            guard case let .string(id)? = record.fields["id"], case let .string(tradeId)? = record.fields["tradeId"],
                  case let .string(title)? = record.fields["title"] else { return nil }
            func long(_ key: String) -> Int64? { if case let .int(v)? = record.fields[key] { v } else { nil } }
            return PaymentRecord(
                id: id, tradeId: tradeId, title: title, percentBp: long("percentBp"), amountCents: long("amountCents"),
                paidAt: Self.string(record.fields["paidAt"]), documentId: Self.string(record.fields["documentId"]),
                invoiceCents: long("invoiceCents"), splits: Self.splits(record.fields["splits"]),
                dueDate: Self.string(record.fields["dueDate"]).flatMap { $0.isEmpty ? nil : $0 })
        }
        let funding = try records(projectId: projectId, table: .funding).filter { !$0.deleted }.sorted { $0.sortKey < $1.sortKey }
            .compactMap { record -> FundingRecord? in
                guard case let .string(id)? = record.fields["id"], case let .string(kind)? = record.fields["kind"],
                      case let .string(title)? = record.fields["title"], case let .int(cents)? = record.fields["amountCents"] else { return nil }
                func long(_ key: String) -> Int64? { if case let .int(v)? = record.fields[key] { v } else { nil } }
                return FundingRecord(
                    id: id, kind: kind, title: title, amountCents: cents, committed: record.fields["committed"] != .bool(false),
                    interestBp: long("interestBp"), drawnCents: long("drawnCents"), freeUntil: Self.string(record.fields["freeUntil"]))
            }
        return (finals, awarded, expenses, budget, selfTrades, payments, funding)
    }

    /// docs/rechnungen.md: `payments.splits` as JSON `[{"fundingId": …, "cents": …}]`; empty or missing → null.
    static func splitsJSON(_ splits: [PaymentSplit]?) -> WireJSON {
        guard let splits, !splits.isEmpty else { return .null }
        return .array(splits.map { .object(["fundingId": .string($0.fundingId), "cents": .int($0.cents)]) })
    }

    static func splits(_ value: WireJSON?) -> [PaymentSplit]? {
        guard case let .array(items)? = value else { return nil }
        let parts = items.compactMap { item -> PaymentSplit? in
            guard case let .object(o) = item, case let .string(id)? = o["fundingId"], case let .int(cents)? = o["cents"] else { return nil }
            return PaymentSplit(fundingId: id, cents: cents)
        }
        return parts.isEmpty ? nil : parts
    }

    private func paymentRecord(projectId: String, paymentId: String) throws -> SyncRecord? {
        try records(projectId: projectId, table: .payments).first { !$0.deleted && Self.string($0.fields["id"]) == paymentId }
    }

    private func expenseRecord(projectId: String, expenseId: String) throws -> SyncRecord? {
        try records(projectId: projectId, table: .expenses).first { !$0.deleted && Self.string($0.fields["id"]) == expenseId }
    }
}
