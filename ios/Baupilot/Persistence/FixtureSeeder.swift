import Foundation

/// Turns the bundled fixture into the D3 records: project, trades, offers, documents, overview rows,
/// defects and notifications. Everything else of the fixture stays static content.
enum FixtureSeeder {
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
        try rows(root["trades"], .trades, idKey: "id", path: "trades")
        try rows(root["offers"], .offers, idKey: "id", path: "offers")
        try rows(root["firms"], .firms, idKey: "id", path: "firms")
        guard case let .object(documents)? = root["documents"] else { throw RepositoryError.decoding("documents") }
        try rows(documents["items"], .documents, idKey: "id", path: "documents.items")
        guard case let .object(inspections)? = root["inspections"], case let .object(overview)? = inspections["overview"] else {
            throw RepositoryError.decoding("inspections.overview")
        }
        try rows(overview["rows"], .inspections, idKey: "tradeId", path: "inspections.overview.rows")
        try rows(root["defects"], .defects, idKey: "id", path: "defects")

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
