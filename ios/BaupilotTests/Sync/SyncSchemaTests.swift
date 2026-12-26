import XCTest
@testable import Baupilot

final class SyncSchemaTests: XCTestCase {
    private struct ConfigColumn {
        let type: String
        let size: Int
    }

    private func configTables() throws -> [String: (databaseId: String, columns: [String: ConfigColumn])] {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let url = root.appendingPathComponent("backend/appwrite/appwrite.config.json")
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let tables = try XCTUnwrap(json["tables"] as? [[String: Any]])
        var result: [String: (databaseId: String, columns: [String: ConfigColumn])] = [:]
        for table in tables {
            let id = try XCTUnwrap(table["$id"] as? String)
            let databaseId = try XCTUnwrap(table["databaseId"] as? String)
            var columns: [String: ConfigColumn] = [:]
            for column in try XCTUnwrap(table["columns"] as? [[String: Any]]) {
                let key = try XCTUnwrap(column["key"] as? String)
                columns[key] = ConfigColumn(
                    type: try XCTUnwrap(column["type"] as? String),
                    size: column["size"] as? Int ?? 0
                )
            }
            result[id] = (databaseId, columns)
        }
        return result
    }

    private func allColumns(_ table: SyncSchema.Table) -> [SyncSchema.Column] {
        SyncSchema.commonColumns + SyncSchema.fixtureColumns(table) + SyncSchema.extraColumns(table)
    }

    func testTablesMatchConfigAndEveryColumnIsCompatible() throws {
        let config = try configTables()
        XCTAssertEqual(SyncSchema.Table.allCases.map(\.rawValue), [
            "projects", "members", "trades", "offers", "documents", "inspections",
            "steps", "defects", "signatures", "notifications", "photos", "protocols", "firms", "outgoing", "templates",
            "expenses", "budget", "payments", "funding",
        ])
        XCTAssertEqual(Set(config.keys), Set(SyncSchema.Table.allCases.map(\.rawValue)))
        for table in SyncSchema.Table.allCases {
            let declared = try XCTUnwrap(config[table.rawValue], "table \(table.rawValue) missing")
            XCTAssertEqual(declared.databaseId, SyncSchema.databaseId)
            let expected = allColumns(table)
            for column in expected {
                let label = "\(table.rawValue).\(column.name)"
                let actual = try XCTUnwrap(declared.columns[column.name], "column \(label) missing")
                switch column.kind {
                case .text(let size), .json(let size):
                    XCTAssertEqual(actual.type, "varchar", "\(label) type")
                    XCTAssertGreaterThanOrEqual(actual.size, size, "\(label) size")
                case .long:
                    XCTAssertEqual(actual.type, "integer", "\(label) type")
                case .bool:
                    XCTAssertEqual(actual.type, "boolean", "\(label) type")
                case .longText:
                    XCTAssertEqual(actual.type, "longtext", "\(label) type")
                }
            }
            XCTAssertEqual(
                Set(declared.columns.keys), Set(expected.map(\.name)),
                "config columns of \(table.rawValue) drifted from the schema"
            )
        }
    }

    func testFixtureColumnsEqualFixtureTypeProperties() async throws {
        let repo = try MockRepository.bundled()
        let project = try await repo.project()
        let trades = try await repo.trades()
        let offers = try await repo.offers(tradeId: nil)
        let documents = try await repo.documents()
        let defects = try await repo.defects()
        let trade = try XCTUnwrap(trades.first)
        let offer = try XCTUnwrap(offers.first)
        let document = try XCTUnwrap(documents.items.first)
        let defect = try XCTUnwrap(defects.first)
        let cases: [(SyncSchema.Table, Any)] = [
            (.projects, project), (.trades, trade), (.offers, offer),
            (.documents, document), (.defects, defect),
        ]
        for (table, instance) in cases {
            let properties = Mirror(reflecting: instance).children.compactMap(\.label)
            XCTAssertEqual(SyncSchema.fixtureColumns(table).map(\.name), properties, table.rawValue)
        }
    }

    func testCommonExtraAndFixtureColumnsAreDisjoint() {
        for table in SyncSchema.Table.allCases {
            let common = Set(SyncSchema.commonColumns.map(\.name))
            let fixture = Set(SyncSchema.fixtureColumns(table).map(\.name))
            let extra = Set(SyncSchema.extraColumns(table).map(\.name))
            XCTAssertTrue(fixture.isDisjoint(with: extra), table.rawValue)
            XCTAssertTrue(common.isDisjoint(with: fixture.union(extra)), table.rawValue)
            XCTAssertEqual(allColumns(table).count, common.count + fixture.count + extra.count, table.rawValue)
        }
    }

    func testBucketsAndCommonColumns() {
        XCTAssertEqual(SyncSchema.databaseId, "baupilot")
        XCTAssertEqual(SyncSchema.Bucket.photos.rawValue, "photos")
        XCTAssertEqual(SyncSchema.Bucket.pdfs.rawValue, "pdfs")
        XCTAssertEqual(SyncSchema.commonColumns.map(\.name), ["projectId", "sortKey", "stamps", "deleted"])
    }
}
