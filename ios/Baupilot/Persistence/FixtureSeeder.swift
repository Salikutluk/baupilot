import Foundation

/// Turns the bundled fixture into the D3 records: project, trades, offers, documents, overview rows,
/// defects and notifications. Everything else of the fixture stays static content.
enum FixtureSeeder {
    /// The demo project's budget row; a created project's is `<projectId>.budget`.
    static let budgetRow = "budget"

    static func records(from fixture: Data) throws -> [SyncRecord] {
        guard case let .object(root)? = try? WireJSON(data: fixture) else {
            throw RepositoryError.decoding("fixture")
        }
        guard case let .object(project)? = root["project"], case let .string(projectId)? = project["id"] else {
            throw RepositoryError.decoding("project.id")
        }
        var out: [SyncRecord] = []

        func add(_ table: SyncSchema.Table, _ id: String, _ sortKey: Int, _ fields: [String: WireJSON]) {
            out.append(SyncRecord(
                table: table, id: id, projectId: projectId, sortKey: Int64(sortKey),
                fields: fields, stamps: [:], deleted: false
            ))
        }

        func rows(_ element: WireJSON?, _ table: SyncSchema.Table, idKey: String, path: String) throws {
            guard case let .array(items)? = element else { return }
            for (index, item) in items.enumerated() {
                guard case let .object(fields) = item, case let .string(id)? = fields[idKey] else {
                    throw RepositoryError.decoding("\(path)[\(index)].\(idKey)")
                }
                add(table, id, index, fields)
            }
        }

        add(.projects, projectId, 0, project)
        // docs/kosten-endpreis.md (KO-A1): the demo's final prices and awarded offers go onto the fixture rows.
        var finals: [String: Int64] = [:]
        var awarded: Set<String> = []
        var selfTrades: [String: Int64?] = [:]
        if case let .object(costs)? = root["costs"] {
            if case let .array(prices)? = costs["finalPrices"] {
                for case let .object(price) in prices {
                    if case let .string(tradeId)? = price["tradeId"], case let .int(cents)? = price["cents"] { finals[tradeId] = cents }
                }
            }
            if case let .array(ids)? = costs["awardedOfferIds"] {
                for case let .string(id) in ids { awarded.insert(id) }
            }
            if case let .array(trades)? = costs["selfPerformed"] {
                for case let .object(trade) in trades {
                    guard case let .string(tradeId)? = trade["tradeId"] else { continue }
                    if case let .int(cents)? = trade["estimateCents"] { selfTrades[tradeId] = cents } else { selfTrades[tradeId] = .some(nil) }
                }
            }
        }
        try rows(root["trades"], .trades, idKey: "id", path: "trades")
        try rows(root["offers"], .offers, idKey: "id", path: "offers")
        try rows(root["expenses"], .expenses, idKey: "id", path: "expenses")
        if case let .object(budget)? = root["budget"] { add(.budget, budgetRow, 0, budget) }
        if case let .object(costs)? = root["costs"] {
            try rows(costs["payments"], .payments, idKey: "id", path: "costs.payments")
            try rows(costs["funding"], .funding, idKey: "id", path: "costs.funding")
        }
        out = out.map { record in
            var fields = record.fields
            if record.table == .trades, case let .string(id)? = fields["id"], let cents = finals[id] { fields["finalPriceCents"] = .int(cents) }
            if record.table == .trades, case let .string(id)? = fields["id"], let estimate = selfTrades[id] {
                fields["selfPerformed"] = .bool(true)
                if let estimate { fields["materialEstimateCents"] = .int(estimate) }
            }
            if record.table == .offers, awarded.contains(record.id) { fields["state"] = .string("awarded") }
            return SyncRecord(
                table: record.table, id: record.id, projectId: record.projectId, sortKey: record.sortKey, fields: fields,
                stamps: record.stamps, deleted: record.deleted)
        }
        try rows(root["firms"], .firms, idKey: "id", path: "firms")
        guard case let .object(documents)? = root["documents"] else { throw RepositoryError.decoding("documents") }
        try rows(documents["items"], .documents, idKey: "id", path: "documents.items")
        guard case let .object(inspections)? = root["inspections"], case let .object(overview)? = inspections["overview"] else {
            throw RepositoryError.decoding("inspections.overview")
        }
        try rows(overview["rows"], .inspections, idKey: "tradeId", path: "inspections.overview.rows")
        try rows(root["defects"], .defects, idKey: "id", path: "defects")
        // docs/eigene-pruefpunkte.md: the demo's own points, each a step with its photos (no files on the device).
        var photoIndex = 0
        for (index, point) in OwnPoint.fixtureEntries(fixture).enumerated() {
            let stepKey = OwnPoint.stepKey(tradeId: point.tradeId, pointId: point.id)
            let stepId = StepKeys.recordId(projectId: projectId, stepKey: stepKey)
            add(.steps, stepId, index, [
                "stepKey": .string(stepKey), "tradeId": .string(point.tradeId), "status": .string(point.status.rawValue),
                "values": .object(["title": .string(point.title), "text": .string(point.text)]),
            ])
            for n in 0..<point.photos {
                let photoId = "\(point.id)_\(n + 1)"
                add(.photos, photoId, photoIndex, [
                    "ownerTable": .string(SyncSchema.Table.steps.rawValue), "ownerId": .string(stepId), "fileId": .string(photoId),
                ])
                photoIndex += 1
            }
        }

        guard case let .array(groups)? = root["notifications"] else { throw RepositoryError.decoding("notifications") }
        var position = 0
        for (groupIndex, group) in groups.enumerated() {
            guard case let .object(members) = group, let title = members["title"], case let .array(items)? = members["items"] else {
                throw RepositoryError.decoding("notifications[\(groupIndex)]")
            }
            for (itemIndex, item) in items.enumerated() {
                guard case var .object(fields) = item, case let .string(id)? = fields["id"] else {
                    throw RepositoryError.decoding("notifications[\(groupIndex)].items[\(itemIndex)].id")
                }
                fields["group"] = title
                add(.notifications, id, position, fields)
                position += 1
            }
        }
        return out
    }
}
