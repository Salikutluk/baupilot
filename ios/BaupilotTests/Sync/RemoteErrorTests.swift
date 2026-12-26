import XCTest
@testable import Baupilot

final class RemoteErrorTests: XCTestCase {
    func testStatusTable() {
        let table: [(Int?, RemoteError)] = [
            (nil, .offline),
            (401, .auth),
            (403, .forbidden),
            (404, .permanent("HTTP 404")),
            (409, .conflict),
            (408, .unavailable),
            (429, .transient),
            (500, .unavailable),
            (503, .unavailable),
            (400, .permanent("HTTP 400")),
            (413, .permanent("HTTP 413")),
            (422, .permanent("HTTP 422")),
        ]
        for (status, expected) in table {
            XCTAssertEqual(RemoteError.classify(status: status, type: nil), expected, "status \(String(describing: status))")
        }
    }

    func testOnlyRowNotFoundIsGone() {
        XCTAssertEqual(RemoteError.classify(status: 404, type: "row_not_found"), .notFound)
        for type in [
            "database_not_found", "table_not_found", "collection_not_found", "project_not_found",
            "storage_bucket_not_found", "bucket_not_found",
        ] {
            XCTAssertEqual(RemoteError.classify(status: 404, type: type), .transient, type)
        }
        XCTAssertEqual(RemoteError.classify(status: 404, type: "general_route_not_found"), .permanent("general_route_not_found"))
    }

    func testMissingPermissionIsNotAnExpiredSession() {
        XCTAssertEqual(RemoteError.classify(status: 401, type: "user_unauthorized"), .forbidden)
        for type in ["user_session_not_found", "general_unauthorized_scope", "user_jwt_invalid", nil] {
            XCTAssertEqual(RemoteError.classify(status: 401, type: type), .auth, type ?? "nil")
        }
    }

    func testPermanentKeepsTheServerMessage() {
        XCTAssertEqual(RemoteError.classify(status: 400, type: "general_argument_invalid", message: "bad"), .permanent("bad"))
    }
}
