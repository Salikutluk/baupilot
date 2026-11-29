import XCTest
import os
@testable import Baupilot

final class MemoryPushState: PushStateStore, @unchecked Sendable {
    private let values: OSAllocatedUnfairLock<[String: String]>

    init(_ initial: [String: String] = [:]) {
        values = OSAllocatedUnfairLock(initialState: initial)
    }

    func state(_ key: String) async -> String? { values.withLock { $0[key] } }

    func setState(_ key: String, _ value: String?) async throws {
        values.withLock { $0[key] = value }
    }
}

final class PushRegistrarTests: XCTestCase {
    private let config = BackendConfig(projectId: "proj1", apnsProviderId: "apns")
    private let base = "https://fra.cloud.appwrite.io/v1"

    private func make(
        state: MemoryPushState = MemoryPushState(),
        providerId: String = "apns",
        _ handler: @escaping StubURLProtocol.Handler = { _ in .json("{}") }
    ) -> AppwritePushRegistrar {
        let http = AppwriteHTTP(config: config, session: StubURLProtocol.session(handler), cookies: InMemoryCookieStore())
        return AppwritePushRegistrar(http: http, state: state, providerId: providerId, newTargetId: { "target1" })
    }

    private func json(_ request: CapturedRequest) throws -> [String: WireJSON] {
        guard case let .object(members) = try WireJSON(data: request.body) else { return [:] }
        return members
    }

    func testTokenIsLowercaseHex() {
        XCTAssertEqual(AppwritePushRegistrar.hex(Data([0x0A, 0xFF, 0x00, 0xB7])), "0aff00b7")
    }

    func testFirstRegistrationCreatesTheTarget() async throws {
        let state = MemoryPushState()
        let registrar = make(state: state, providerId: "my-apns")
        await registrar.register(token: Data([0xAB, 0xCD, 0x01]))
        let request = try XCTUnwrap(StubURLProtocol.requests.first)
        XCTAssertEqual(StubURLProtocol.requests.count, 1)
        XCTAssertEqual(request.method, "POST")
        XCTAssertEqual(request.url.absoluteString, "\(base)/account/targets/push")
        let body = try json(request)
        XCTAssertEqual(body["targetId"], .string("target1"))
        XCTAssertEqual(body["identifier"], .string("abcd01"))
        XCTAssertEqual(body["providerId"], .string("my-apns"))
        let targetId = await state.state("push.targetId")
        let token = await state.state("push.token")
        XCTAssertEqual(targetId, "target1")
        XCTAssertEqual(token, "abcd01")
    }

    func testSameTokenAgainSendsNothing() async {
        let state = MemoryPushState(["push.targetId": "t9", "push.token": "abcd01"])
        let registrar = make(state: state)
        await registrar.register(token: Data([0xAB, 0xCD, 0x01]))
        XCTAssertTrue(StubURLProtocol.requests.isEmpty)
    }

    func testChangedTokenUpdatesTheTarget() async throws {
        let state = MemoryPushState(["push.targetId": "t9", "push.token": "abcd01"])
        let registrar = make(state: state)
        await registrar.register(token: Data([0x12, 0x34]))
        let request = try XCTUnwrap(StubURLProtocol.requests.first)
        XCTAssertEqual(StubURLProtocol.requests.count, 1)
        XCTAssertEqual(request.method, "PUT")
        XCTAssertEqual(request.url.absoluteString, "\(base)/account/targets/t9/push")
        XCTAssertEqual(try json(request), ["identifier": .string("1234")])
        let token = await state.state("push.token")
        let targetId = await state.state("push.targetId")
        XCTAssertEqual(token, "1234")
        XCTAssertEqual(targetId, "t9")
    }

    func testFailedRegistrationStoresNothingAndRetriesNextTime() async {
        let state = MemoryPushState()
        let registrar = make(state: state) { _ in .failure(.notConnectedToInternet) }
        await registrar.register(token: Data([0x01]))
        let targetId = await state.state("push.targetId")
        let token = await state.state("push.token")
        XCTAssertNil(targetId)
        XCTAssertNil(token)
    }

    func testUnregisterDeletesTheTargetAndForgetsIt() async throws {
        let state = MemoryPushState(["push.targetId": "t9", "push.token": "abcd01"])
        let registrar = make(state: state)
        await registrar.unregister()
        let request = try XCTUnwrap(StubURLProtocol.requests.first)
        XCTAssertEqual(request.method, "DELETE")
        XCTAssertEqual(request.url.absoluteString, "\(base)/account/targets/t9/push")
        let targetId = await state.state("push.targetId")
        let token = await state.state("push.token")
        XCTAssertNil(targetId)
        XCTAssertNil(token)
    }

    func testUnregisterIgnoresErrorsAndStillForgets() async {
        let state = MemoryPushState(["push.targetId": "t9", "push.token": "abcd01"])
        let registrar = make(state: state) { _ in .json(#"{"type":"user_target_not_found","message":"x"}"#, status: 404) }
        await registrar.unregister()
        let targetId = await state.state("push.targetId")
        XCTAssertNil(targetId)
    }

    func testUnregisterWithoutATargetSendsNothing() async {
        let registrar = make()
        await registrar.unregister()
        XCTAssertTrue(StubURLProtocol.requests.isEmpty)
    }
}
