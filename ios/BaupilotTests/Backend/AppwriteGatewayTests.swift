import XCTest
import os
@testable import Baupilot

/// In-memory cookie store for tests; the Keychain one needs a host app keychain.
final class InMemoryCookieStore: SessionCookieStore {
    private let value = OSAllocatedUnfairLock<String?>(initialState: nil)
    init(_ initial: String? = nil) { value.withLock { $0 = initial } }
    func load() -> String? { value.withLock { $0 } }
    func save(_ cookie: String) { value.withLock { $0 = cookie } }
    func clear() { value.withLock { $0 = nil } }
}

final class AppwriteGatewayTests: XCTestCase {
    private let config = BackendConfig(projectId: "proj1", apnsProviderId: "apns")
    private let base = "https://api.mybaupilot.app/v1"
    private let cookie = #"{"a_session_proj1":"s3cret"}"#

    private func make(
        cookie initial: String? = nil,
        _ handler: @escaping StubURLProtocol.Handler
    ) -> (AppwriteHTTP, AppwriteGateway, InMemoryCookieStore) {
        let store = InMemoryCookieStore(initial)
        let http = AppwriteHTTP(config: config, session: StubURLProtocol.session(handler), cookies: store)
        return (http, AppwriteGateway(http: http), store)
    }

    private func bodyJSON(_ request: CapturedRequest) throws -> WireJSON {
        try WireJSON(data: request.body)
    }

    // MARK: - rows

    func testGetRowRequestAndResult() async throws {
        let (_, gateway, _) = make { _ in .json(#"{"$id":"r1","$updatedAt":"2026-01-01T00:00:00.000+00:00","name":"x"}"#) }
        let row = try await gateway.getRow(table: .trades, id: "r1")
        XCTAssertEqual(row?["$id"], .string("r1"))
        XCTAssertEqual(row?["name"], .string("x"))
        let request = try XCTUnwrap(StubURLProtocol.requests.first)
        XCTAssertEqual(request.method, "GET")
        XCTAssertEqual(request.url.absoluteString, "\(base)/tablesdb/baupilot/tables/trades/rows/r1")
        XCTAssertEqual(request.header("X-Appwrite-Project"), "proj1")
        XCTAssertEqual(request.header("X-Appwrite-Response-Format"), "1.8.0")
        XCTAssertEqual(request.header("Accept"), "application/json")
        XCTAssertNil(request.header("X-Fallback-Cookies"))
    }

    func testOnlyRowNotFoundMapsToNil() async throws {
        let (_, gateway, _) = make { _ in .json(#"{"type":"row_not_found","message":"gone","code":404}"#, status: 404) }
        let row = try await gateway.getRow(table: .trades, id: "r1")
        XCTAssertNil(row)

        let (_, other, _) = make { _ in .json(#"{"type":"general_route_not_found","message":"no","code":404}"#, status: 404) }
        do {
            _ = try await other.getRow(table: .trades, id: "r1")
            XCTFail("expected a throw")
        } catch {
            XCTAssertEqual(error as? RemoteError, .permanent("no"))
        }

        let (_, deploy, _) = make { _ in .json(#"{"type":"table_not_found","message":"no","code":404}"#, status: 404) }
        do {
            _ = try await deploy.getRow(table: .trades, id: "r1")
            XCTFail("expected a throw")
        } catch {
            XCTAssertEqual(error as? RemoteError, .transient)
        }
    }

    func testUpsertRowSendsOnlyTheGivenData() async throws {
        let (_, gateway, _) = make { _ in .json("{}") }
        let data = SyncRecord.upsertBodyFixture
        try await gateway.upsertRow(table: .defects, id: "d1", data: data)
        let request = try XCTUnwrap(StubURLProtocol.requests.first)
        XCTAssertEqual(request.method, "PUT")
        XCTAssertEqual(request.url.absoluteString, "\(base)/tablesdb/baupilot/tables/defects/rows/d1")
        XCTAssertEqual(request.header("Content-Type"), "application/json")
        XCTAssertEqual(try bodyJSON(request), .object(["data": .object(data)]))
        guard case let .object(body) = try bodyJSON(request) else { return XCTFail("not an object") }
        XCTAssertEqual(Set(body.keys), ["data"], "no permissions key")
        XCTAssertNil(try XCTUnwrap(body["data"]).objectValue?["title"], "an absent field is not in the body")
    }

    func testUpsertOfARecordCarriesNoAbsentField() async throws {
        let (_, gateway, _) = make { _ in .json("{}") }
        let record = SyncRecord(
            table: .defects, id: "d1", projectId: "p1", sortKey: 3,
            fields: ["severity": .string("major")], stamps: [:], deleted: false
        )
        try await gateway.upsertRow(table: .defects, id: "d1", data: RowCodec.encode(record))
        let body = try bodyJSON(try XCTUnwrap(StubURLProtocol.requests.first))
        let data = try XCTUnwrap(body.objectValue?["data"]?.objectValue)
        XCTAssertEqual(data["severity"], .string("major"))
        XCTAssertNil(data["title"])
        XCTAssertNil(data["permissions"])
    }

    func testListRowsRepeatsQueriesAndReadsRows() async throws {
        let (_, gateway, _) = make { _ in .json(#"{"total":2,"rows":[{"$id":"a"},{"$id":"b"}]}"#) }
        let queries = PullQuery().page(projectId: "p1", cursor: PullCursor(updatedAt: "2026-01-01T00:00:00.000+00:00", id: "x"), limit: 10)
        let rows = try await gateway.listRows(table: .members, queries: queries)
        XCTAssertEqual(rows.map { $0["$id"] }, [.string("a"), .string("b")])
        let request = try XCTUnwrap(StubURLProtocol.requests.first)
        XCTAssertEqual(request.method, "GET")
        XCTAssertEqual(request.url.path, "/v1/tablesdb/baupilot/tables/members/rows")
        let items = request.queryItems
        XCTAssertEqual(items.map(\.name), Array(repeating: "queries[]", count: queries.count))
        XCTAssertEqual(items.compactMap(\.value), queries, "the `+` of the time zone survives the round trip")
        XCTAssertTrue(request.url.absoluteString.contains("%2B00%3A00"), "a plus is percent-encoded, not left to read as a space")
    }

    func testDeleteRowAndItsNotFound() async throws {
        let (_, gateway, _) = make { _ in .json("{}", status: 204) }
        try await gateway.deleteRow(table: .photos, id: "ph1")
        let request = try XCTUnwrap(StubURLProtocol.requests.first)
        XCTAssertEqual(request.method, "DELETE")
        XCTAssertEqual(request.url.absoluteString, "\(base)/tablesdb/baupilot/tables/photos/rows/ph1")

        let (_, missing, _) = make { _ in .json(#"{"type":"row_not_found","message":"m","code":404}"#, status: 404) }
        try await missing.deleteRow(table: .photos, id: "ph1")

        let (_, denied, _) = make { _ in .json(#"{"type":"general_unauthorized_scope","message":"m","code":403}"#, status: 403) }
        do {
            try await denied.deleteRow(table: .photos, id: "ph1")
            XCTFail("expected a throw")
        } catch {
            XCTAssertEqual(error as? RemoteError, .forbidden)
        }
    }

    func testNetworkFailureIsTransient() async {
        let (_, gateway, _) = make { _ in .failure(.notConnectedToInternet) }
        do {
            _ = try await gateway.getRow(table: .trades, id: "r1")
            XCTFail("expected a throw")
        } catch {
            XCTAssertEqual(error as? RemoteError, .transient)
        }
    }

    // MARK: - account and membership

    func testCurrentUserId() async throws {
        let (_, gateway, _) = make { _ in .json(#"{"$id":"u1","email":"a@b.c"}"#) }
        let id = try await gateway.currentUserId()
        XCTAssertEqual(id, "u1")
        let request = try XCTUnwrap(StubURLProtocol.requests.first)
        XCTAssertEqual(request.method, "GET")
        XCTAssertEqual(request.url.absoluteString, "\(base)/account")
    }

    func testLiveMembership() async throws {
        let (_, gateway, _) = make { request in
            request.url.path.hasSuffix("/account")
                ? .json(#"{"$id":"u1"}"#)
                : .json(#"{"total":1,"rows":[{"$id":"m1","deleted":false}]}"#)
        }
        let live = try await gateway.hasLiveMembership(projectId: "p1", userId: "u1")
        XCTAssertTrue(live)
        let list = StubURLProtocol.requests[1]
        XCTAssertEqual(list.url.path, "/v1/tablesdb/baupilot/tables/members/rows")
        XCTAssertEqual(list.queryItems.compactMap(\.value), PullQuery.member(projectId: "p1", userId: "u1"))
    }

    func testDeletedMemberRowIsNoMembership() async throws {
        let (_, gateway, _) = make { request in
            request.url.path.hasSuffix("/account")
                ? .json(#"{"$id":"u1"}"#)
                : .json(#"{"total":1,"rows":[{"$id":"m1","deleted":true}]}"#)
        }
        let live = try await gateway.hasLiveMembership(projectId: "p1", userId: "u1")
        XCTAssertFalse(live)
    }

    func testOtherAccountIsNoMembershipAndSkipsTheList() async throws {
        let (_, gateway, _) = make { _ in .json(#"{"$id":"someone-else"}"#) }
        let live = try await gateway.hasLiveMembership(projectId: "p1", userId: "u1")
        XCTAssertFalse(live)
        XCTAssertEqual(StubURLProtocol.requests.count, 1)
    }

    func testEmailLoginCapturesTheSessionCookie() async throws {
        let (http, _, store) = make { _ in .json(#"{"$id":"sess","userId":"u1"}"#, status: 201, headers: ["X-Fallback-Cookies": #"{"a_session_proj1":"s3cret"}"#]) }
        _ = try await http.emailLogin(email: "a@b.c", password: "pw")
        let request = try XCTUnwrap(StubURLProtocol.requests.first)
        XCTAssertEqual(request.method, "POST")
        XCTAssertEqual(request.url.absoluteString, "\(base)/account/sessions/email")
        XCTAssertEqual(try bodyJSON(request), .object(["email": .string("a@b.c"), "password": .string("pw")]))
        XCTAssertEqual(store.load(), cookie)
    }

    func testFallbackCookieIsReplayedAndReplaced() async throws {
        let (_, gateway, store) = make(cookie: cookie) { _ in
            .json(#"{"$id":"u1"}"#, headers: ["X-Fallback-Cookies": #"{"a_session_proj1":"rotated"}"#])
        }
        _ = try await gateway.currentUserId()
        XCTAssertEqual(StubURLProtocol.requests[0].header("X-Fallback-Cookies"), cookie)
        XCTAssertEqual(store.load(), #"{"a_session_proj1":"rotated"}"#)
        _ = try await gateway.currentUserId()
        XCTAssertEqual(StubURLProtocol.requests[1].header("X-Fallback-Cookies"), #"{"a_session_proj1":"rotated"}"#)
    }

    func testLogoutDeletesTheSessionAndForgetsTheCookie() async throws {
        let (http, _, store) = make(cookie: cookie) { _ in .json("{}", status: 204) }
        try await http.logout()
        let request = try XCTUnwrap(StubURLProtocol.requests.first)
        XCTAssertEqual(request.method, "DELETE")
        XCTAssertEqual(request.url.absoluteString, "\(base)/account/sessions/current")
        XCTAssertEqual(request.header("X-Fallback-Cookies"), cookie)
        XCTAssertNil(store.load())
    }

    func testTokenSession() async throws {
        let (http, _, store) = make { _ in .json("{}", status: 201, headers: ["X-Fallback-Cookies": #"{"a_session_proj1":"t"}"#]) }
        try await http.createTokenSession(userId: "u1", secret: "sec")
        let request = try XCTUnwrap(StubURLProtocol.requests.first)
        XCTAssertEqual(request.method, "POST")
        XCTAssertEqual(request.url.absoluteString, "\(base)/account/sessions/token")
        XCTAssertEqual(try bodyJSON(request), .object(["userId": .string("u1"), "secret": .string("sec")]))
        XCTAssertEqual(store.load(), #"{"a_session_proj1":"t"}"#)
    }

    func testAppleTokenURLIsForTheBrowser() throws {
        let (http, _, _) = make { _ in .json("{}") }
        let url = http.oauthTokenURL(provider: "apple", success: "baupilot://auth/ok", failure: "baupilot://auth/fail")
        let parts = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
        XCTAssertEqual(parts.host, "api.mybaupilot.app")
        XCTAssertEqual(parts.path, "/v1/account/tokens/oauth2/apple")
        let items = Dictionary(uniqueKeysWithValues: (parts.queryItems ?? []).map { ($0.name, $0.value ?? "") })
        XCTAssertEqual(items["project"], "proj1")
        XCTAssertEqual(items["success"], "baupilot://auth/ok")
        XCTAssertEqual(items["failure"], "baupilot://auth/fail")
        XCTAssertTrue(StubURLProtocol.requests.isEmpty)
    }

    func testTeams() async throws {
        let (http, _, _) = make { _ in .json(#"{"total":1,"teams":[{"$id":"t1","name":"Bauherr"}]}"#) }
        let teams = try await http.teams()
        XCTAssertEqual(teams.map { $0["name"] }, [.string("Bauherr")])
        let request = try XCTUnwrap(StubURLProtocol.requests.first)
        XCTAssertEqual(request.method, "GET")
        XCTAssertEqual(request.url.absoluteString, "\(base)/teams")
    }

    func testPushTargetEndpoints() async throws {
        let (http, _, _) = make { _ in .json("{}", status: 201) }
        try await http.createPushTarget(targetId: "tg1", identifier: "tok", providerId: "apns")
        try await http.updatePushTarget(targetId: "tg1", identifier: "tok2")
        try await http.deletePushTarget(targetId: "tg1")
        let requests = StubURLProtocol.requests
        XCTAssertEqual(requests.map(\.method), ["POST", "PUT", "DELETE"])
        XCTAssertEqual(requests[0].url.absoluteString, "\(base)/account/targets/push")
        XCTAssertEqual(requests[1].url.absoluteString, "\(base)/account/targets/tg1/push")
        XCTAssertEqual(requests[2].url.absoluteString, "\(base)/account/targets/tg1/push")
        XCTAssertEqual(try bodyJSON(requests[0]), .object(["targetId": .string("tg1"), "identifier": .string("tok"), "providerId": .string("apns")]))
        XCTAssertEqual(try bodyJSON(requests[1]), .object(["identifier": .string("tok2")]))
    }

    // MARK: - uploads

    private func tempFile(bytes: Int) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try Data(repeating: 0x41, count: bytes).write(to: url)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    private func part(named name: String, in request: CapturedRequest) -> String? {
        let text = String(decoding: request.body, as: UTF8.self)
        guard let range = text.range(of: "name=\"\(name)\"") else { return nil }
        let rest = text[range.upperBound...]
        let end = rest.range(of: "\r\n--")?.lowerBound ?? rest.endIndex
        return String(rest[..<end])
    }

    func testSmallUploadIsOneMultipartPost() async throws {
        let (_, gateway, _) = make { _ in .json(#"{"$id":"ph1"}"#, status: 201) }
        let file = try tempFile(bytes: 1000)
        try await gateway.uploadFile(bucket: .photos, fileId: "ph1", name: "p1/photos/ph1.jpg", mime: "image/jpeg", url: file)
        let request = try XCTUnwrap(StubURLProtocol.requests.first)
        XCTAssertEqual(StubURLProtocol.requests.count, 1)
        XCTAssertEqual(request.method, "POST")
        XCTAssertEqual(request.url.absoluteString, "\(base)/storage/buckets/photos/files")
        XCTAssertTrue(try XCTUnwrap(request.header("Content-Type")).hasPrefix("multipart/form-data; boundary="))
        XCTAssertNil(request.header("Content-Range"))
        XCTAssertNil(request.header("x-appwrite-id"))
        XCTAssertTrue(try XCTUnwrap(part(named: "fileId", in: request)).contains("ph1"))
        let filePart = try XCTUnwrap(part(named: "file", in: request))
        XCTAssertTrue(filePart.contains(#"filename="p1/photos/ph1.jpg""#))
        XCTAssertTrue(filePart.contains("Content-Type: image/jpeg"))
        // M10 S1 (fileSecurity): the project team of `p1/…` reads the file.
        XCTAssertTrue(try XCTUnwrap(part(named: "permissions[]", in: request)).contains(#"read("team:p-p1")"#))
    }

    func testLargeUploadGoesInTwoChunks() async throws {
        let total = 5_242_881
        let (_, gateway, _) = make { _ in .json(#"{"$id":"doc1"}"#, status: 201) }
        let file = try tempFile(bytes: total)
        try await gateway.uploadFile(bucket: .pdfs, fileId: "doc1", name: "p1/documents/doc1.pdf", mime: "application/pdf", url: file)
        let requests = StubURLProtocol.requests
        XCTAssertEqual(requests.count, 2)
        XCTAssertEqual(requests[0].header("Content-Range"), "bytes 0-5242879/5242881")
        XCTAssertNil(requests[0].header("x-appwrite-id"))
        XCTAssertEqual(requests[1].header("Content-Range"), "bytes 5242880-5242880/5242881")
        XCTAssertEqual(requests[1].header("x-appwrite-id"), "doc1")
        for request in requests {
            XCTAssertEqual(request.url.absoluteString, "\(base)/storage/buckets/pdfs/files")
            XCTAssertTrue(try XCTUnwrap(part(named: "file", in: request)).contains(#"filename="p1/documents/doc1.pdf""#))
            XCTAssertTrue(try XCTUnwrap(part(named: "fileId", in: request)).contains("doc1"))
        }
        XCTAssertGreaterThan(requests[0].body.count, 5_242_880)
        XCTAssertLessThan(requests[1].body.count, 1000)
    }

    func testUploadConflictIsSuccess() async throws {
        let (_, gateway, _) = make { _ in .json(#"{"type":"storage_file_already_exists","message":"m","code":409}"#, status: 409) }
        let file = try tempFile(bytes: 10)
        try await gateway.uploadFile(bucket: .pdfs, fileId: "x", name: "p1/protocols/x.pdf", mime: "application/pdf", url: file)
    }

    func testUploadOfAMissingFileIsPermanent() async throws {
        let (_, gateway, _) = make { _ in .json("{}") }
        let missing = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        do {
            try await gateway.uploadFile(bucket: .pdfs, fileId: "x", name: "n", mime: "application/pdf", url: missing)
            XCTFail("expected a throw")
        } catch {
            guard case .permanent = error as? RemoteError else { return XCTFail("\(error)") }
        }
        XCTAssertTrue(StubURLProtocol.requests.isEmpty)
    }

    func testUnconfiguredClientNeverSends() async {
        let http = AppwriteHTTP(config: BackendConfig(projectId: nil, apnsProviderId: "apns"), session: StubURLProtocol.session { _ in .json("{}") }, cookies: InMemoryCookieStore())
        do {
            _ = try await AppwriteGateway(http: http).currentUserId()
            XCTFail("expected a throw")
        } catch {
            guard case .permanent = error as? RemoteError else { return XCTFail("\(error)") }
        }
        XCTAssertTrue(StubURLProtocol.requests.isEmpty)
    }
}

private extension SyncRecord {
    static var upsertBodyFixture: [String: WireJSON] {
        ["projectId": .string("p1"), "sortKey": .int(1), "deleted": .bool(false), "severity": .string("major")]
    }
}

private extension WireJSON {
    var objectValue: [String: WireJSON]? {
        if case let .object(members) = self { return members }
        return nil
    }
}
