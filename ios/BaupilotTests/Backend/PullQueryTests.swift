import XCTest
@testable import Baupilot

/// The strings are the ones Android's `PullQueriesTest` pins: key order `method`, `attribute`, `values`.
final class PullQueryTests: XCTestCase {
    private let stamp = "2026-01-01T00:00:00.000+00:00"

    func testWithoutCursorItFiltersOrdersAndLimits() {
        XCTAssertEqual(PullQuery().page(projectId: "p1", cursor: nil, limit: 100), [
            #"{"method":"equal","attribute":"projectId","values":["p1"]}"#,
            #"{"method":"orderAsc","attribute":"$updatedAt"}"#,
            #"{"method":"orderAsc","attribute":"$id"}"#,
            #"{"method":"limit","values":[100]}"#,
        ])
    }

    func testWithCursorItAddsTheValueKeyset() {
        let queries = PullQuery().page(projectId: "p1", cursor: PullCursor(updatedAt: stamp, id: "row-9"), limit: 25)
        XCTAssertEqual(queries, [
            #"{"method":"equal","attribute":"projectId","values":["p1"]}"#,
            #"{"method":"or","values":[{"method":"greaterThan","attribute":"$updatedAt","values":["2026-01-01T00:00:00.000+00:00"]},{"method":"and","values":[{"method":"equal","attribute":"$updatedAt","values":["2026-01-01T00:00:00.000+00:00"]},{"method":"greaterThan","attribute":"$id","values":["row-9"]}]}]}"#,
            #"{"method":"orderAsc","attribute":"$updatedAt"}"#,
            #"{"method":"orderAsc","attribute":"$id"}"#,
            #"{"method":"limit","values":[25]}"#,
        ])
    }

    func testNeverUsesADocumentCursor() {
        let queries = PullQuery().page(projectId: "p1", cursor: PullCursor(updatedAt: stamp, id: "row-9"), limit: 100)
        XCTAssertFalse(queries.contains { $0.contains("cursorAfter") || $0.contains("cursorBefore") })
    }

    func testMemberQuery() {
        XCTAssertEqual(PullQuery.member(projectId: "p1", userId: "u1"), [
            #"{"method":"equal","attribute":"projectId","values":["p1"]}"#,
            #"{"method":"equal","attribute":"userId","values":["u1"]}"#,
            #"{"method":"limit","values":[1]}"#,
        ])
    }

    func testValuesAreEscapedAsJSON() {
        XCTAssertEqual(AppwriteQuery.equal("a", "x\"y\\z"), #"{"method":"equal","attribute":"a","values":["x\"y\\z"]}"#)
    }
}
