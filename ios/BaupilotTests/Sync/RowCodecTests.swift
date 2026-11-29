import XCTest
@testable import Baupilot

final class RowCodecTests: XCTestCase {
    private func defect(
        fields: [String: WireJSON] = [:], stamps: [String: FieldStamp] = [:], deleted: Bool = false
    ) -> SyncRecord {
        SyncRecord(table: .defects, id: "d1", projectId: "p1", sortKey: 7, fields: fields, stamps: stamps, deleted: deleted)
    }

    /// The server's answer to a stored body.
    private func row(_ data: [String: WireJSON], id: String = "d1") -> [String: WireJSON] {
        data.merging(["$id": .string(id), "$updatedAt": .string("2026-01-01T00:00:00.000+00:00")]) { $1 }
    }

    func testRoundTripsEveryColumnKind() throws {
        let record = defect(
            fields: [
                "id": .string("d1"),
                "title": .string("Riss"),
                "photos": .int(2),
                "notifyByEmail": .bool(true),
                "trade": .object(["de": .string("Maurer"), "en": .string("Mason")]),
                "description": .string("a\"b"),
                "stepKey": .string("shell/element/W1/step/2"),
            ],
            stamps: ["title": FieldStamp(at: 5, by: "devA"), "deleted": FieldStamp(at: 6, by: "devB")],
            deleted: true
        )
        let data = RowCodec.encode(record)

        XCTAssertEqual(data["projectId"], .string("p1"))
        XCTAssertEqual(data["sortKey"], .int(7))
        XCTAssertEqual(data["deleted"], .bool(true))
        XCTAssertEqual(data["trade"], .string(#"{"de":"Maurer","en":"Mason"}"#))
        XCTAssertEqual(data["stamps"], .string(#"{"deleted":{"at":6,"by":"devB"},"title":{"at":5,"by":"devA"}}"#))
        XCTAssertEqual(RowCodec.decode(table: .defects, row: row(data)), record)
    }

    func testJsonColumnHoldsAStringQuoted() throws {
        let record = SyncRecord(
            table: .documents, id: "doc1", projectId: "p1", sortKey: 0,
            fields: ["viewer": .object(["pages": .string("a\"b")]), "meta": .string("x · y")], stamps: [:], deleted: false
        )
        let data = RowCodec.encode(record)
        XCTAssertEqual(data["meta"], .string(#""x · y""#))
        XCTAssertEqual(RowCodec.decode(table: .documents, row: row(data, id: "doc1"))?.fields, record.fields)
    }

    func testAbsentAndNullFieldsAreOmittedFromTheBody() {
        let data = RowCodec.encode(defect(fields: ["title": .string("Riss"), "description": .null]))
        XCTAssertEqual(Set(data.keys), ["projectId", "sortKey", "stamps", "deleted", "title"])
    }

    func testEncodeCoercesToTheColumnKind() {
        let data = RowCodec.encode(defect(fields: [
            "photos": .double(3.0),
            "severity": .int(2),
            "notifyByEmail": .string("false"),
            "deadline": .bool(true),
        ]))
        XCTAssertEqual(data["photos"], .int(3))
        XCTAssertEqual(data["severity"], .string("2"))
        XCTAssertEqual(data["notifyByEmail"], .bool(false))
        XCTAssertEqual(data["deadline"], .string("true"))
        XCTAssertNil(RowCodec.encode(defect(fields: ["photos": .double(2.5)]))["photos"])
        XCTAssertNil(RowCodec.encode(defect(fields: ["notifyByEmail": .int(1)]))["notifyByEmail"])
    }

    func testDecodeDropsWrongTypesUnknownColumnsAndDollarAttributes() {
        let hostile = row(RowCodec.encode(defect(fields: ["title": .string("Riss"), "photos": .int(2)])))
            .merging([
                "photos": .string("many"),
                "bogus": .int(1),
                "title": .null,
                "$createdAt": .string("x"),
                "severity": .int(3),
                "notifyByEmail": .string("true"),
                "trade": .string("{not json"),
                "meta": .int(5),
            ]) { $1 }
        let decoded = RowCodec.decode(table: .defects, row: hostile)
        XCTAssertEqual(decoded?.fields, [:])
        XCTAssertEqual(decoded?.id, "d1")
    }

    func testJsonColumnsNeedTextThatParsesToANonNullValue() {
        let data = row([
            "trade": .string("null"), "photos": .double(2.0), "meta": .string("5"), "description": .string("{}"),
        ])
        let fields = RowCodec.decode(table: .defects, row: data)?.fields
        XCTAssertNil(fields?["trade"])
        XCTAssertEqual(fields?["photos"], .int(2), "2.0 is accepted for a long column")
        XCTAssertEqual(fields?["description"], .string("{}"))
        XCTAssertEqual(fields?["meta"], .string("5"), "a text column keeps a string as is")
        XCTAssertEqual(RowCodec.decode(table: .inspections, row: row(["sub": .string("5")], id: "i"))?.fields["sub"], .int(5))
    }

    func testCommonColumnsFallBackToDefaults() {
        let decoded = RowCodec.decode(table: .defects, row: row([
            "projectId": .int(4), "sortKey": .double(9.9), "deleted": .string("true"), "stamps": .string("{broken"),
        ]))
        XCTAssertEqual(decoded?.projectId, "")
        XCTAssertEqual(decoded?.sortKey, 9)
        XCTAssertEqual(decoded?.deleted, false)
        XCTAssertEqual(decoded?.stamps, [:])
    }

    func testARowWithoutAnIdIsNoRecord() {
        XCTAssertNil(RowCodec.decode(table: .defects, row: ["projectId": .string("p1")]))
    }
}
