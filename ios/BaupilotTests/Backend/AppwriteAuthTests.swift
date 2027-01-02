import XCTest
import os
@testable import Baupilot

final class FakeAuthState: AuthStateStore {
    private let values = OSAllocatedUnfairLock<[String: String]>(initialState: [:])
    func state(_ key: String) async -> String? { values.withLock { $0[key] } }
    func setState(_ key: String, _ value: String?) async throws { values.withLock { $0[key] = value } }
    func peek(_ key: String) -> String? { values.withLock { $0[key] } }
}

@MainActor
final class StubPresenter: OAuthPresenter {
    private(set) var opened: [(url: URL, scheme: String)] = []
    private let result: Result<URL, Error>
    init(_ result: Result<URL, Error>) { self.result = result }
    func authenticate(url: URL, callbackScheme: String) async throws -> URL {
        opened.append((url, callbackScheme))
        return try result.get()
    }
}

final class AppwriteAuthTests: XCTestCase {
    private let config = BackendConfig(projectId: "proj1", apnsProviderId: "apns")
    private let base = "https://api.mybaupilot.app/v1"
    private let cookie = #"{"a_session_proj1":"s3cret"}"#

    private func make(
        cookie initial: String? = nil,
        _ handler: @escaping StubURLProtocol.Handler
    ) -> (AppwriteAuth, InMemoryCookieStore, FakeAuthState) {
        let cookies = InMemoryCookieStore(initial)
        let state = FakeAuthState()
        let auth = AppwriteAuth(config: config, session: StubURLProtocol.session(handler), cookies: cookies, state: state)
        return (auth, cookies, state)
    }

    private func logInError(_ response: StubResponse) async -> AuthError? {
        let (auth, _, _) = make { _ in response }
        do {
            _ = try await auth.logIn(email: "a@b.de", password: "pw")
            return nil
        } catch {
            return error as? AuthError
        }
    }

    // MARK: - WB-3

    /// docs/willkommen-und-bestaetigung.md WB-3: `GET /account` `emailVerification`; an error or no network is unknown.
    func testEmailVerifiedReadsTheAccount() async {
        let (unconfirmed, _, _) = make { request in
            XCTAssertEqual(request.method, "GET")
            XCTAssertEqual(request.url.path, "/v1/account")
            return .json(#"{"$id":"u1","email":"a@b.de","emailVerification":false}"#)
        }
        let no = await unconfirmed.emailVerified()
        XCTAssertEqual(no, false)
        let (confirmed, _, _) = make { _ in .json(#"{"$id":"u1","email":"a@b.de","emailVerification":true}"#) }
        let yes = await confirmed.emailVerified()
        XCTAssertEqual(yes, true)
        let (signedOut, _, _) = make { _ in .json(#"{"type":"general_unauthorized_scope"}"#, status: 401) }
        let unknown = await signedOut.emailVerified()
        XCTAssertNil(unknown)
        let (offline, _, _) = make { _ in .failure(.notConnectedToInternet) }
        let none = await offline.emailVerified()
        XCTAssertNil(none)
        let (missing, _, _) = make { _ in .json(#"{"$id":"u1"}"#) }
        let absent = await missing.emailVerified()
        XCTAssertNil(absent)
    }

    // MARK: - error mapping

    func testStatusMapping() async {
        let invalid400 = await logInError(.json(#"{"type":"general_argument_invalid"}"#, status: 400))
        XCTAssertEqual(invalid400, .invalidCredentials)
        let invalid401 = await logInError(.json(#"{"type":"user_invalid_credentials"}"#, status: 401))
        XCTAssertEqual(invalid401, .invalidCredentials)
        let limited = await logInError(.json(#"{"type":"general_rate_limit_exceeded"}"#, status: 429))
        XCTAssertEqual(limited, .rateLimited)
        let server = await logInError(.json("{}", status: 500))
        XCTAssertEqual(server, .serverDown, "docs/ux-review-feedback.md FB-18d")
        let missing = await logInError(.json("{}", status: 404))
        XCTAssertEqual(missing, .unknown)
        let forbidden = await logInError(.json("{}", status: 403))
        XCTAssertEqual(forbidden, .unknown)
    }

    func testURLErrorMapsToOfflineAndUnparseableToUnknown() async {
        let offline = await logInError(.failure(.notConnectedToInternet))
        XCTAssertEqual(offline, .offline)
        let timeout = await logInError(.failure(.timedOut))
        XCTAssertEqual(timeout, .offline)
        let garbled = await logInError(.json("not json"))
        XCTAssertEqual(garbled, .unknown)
        let noUserId = await logInError(.json(#"{"$id":"s1"}"#))
        XCTAssertEqual(noUserId, .unknown)
    }

    func testMappingTable() {
        XCTAssertEqual(AuthError.from(status: 400), .invalidCredentials)
        XCTAssertEqual(AuthError.from(status: 401), .invalidCredentials)
        XCTAssertEqual(AuthError.from(status: 429), .rateLimited)
        XCTAssertEqual(AuthError.from(status: 503), .serverDown)
        XCTAssertEqual(AuthError.from(status: 408), .serverDown)
        XCTAssertEqual(AuthError.from(status: 418), .unknown)
        XCTAssertEqual(AuthError.from(status: nil), .unknown)
    }

    // MARK: - email login

    func testLoginSendsCredentialsStoresCookieUserAndRole() async throws {
        let (auth, cookies, state) = make { request in
            switch request.url.path {
            case "/v1/account/sessions/email":
                .json(#"{"$id":"s1","userId":"u1"}"#, headers: ["X-Fallback-Cookies": #"{"a_session_proj1":"s3cret"}"#])
            case "/v1/teams":
                .json(#"{"total":2,"teams":[{"$id":"handwerker"},{"$id":"architekt"}]}"#)
            default:
                .json("{}", status: 404)
            }
        }
        let user = try await auth.logIn(email: "a@b.de", password: "pw")
        XCTAssertEqual(user, AuthUser(id: "u1", role: .architekt))

        let requests = StubURLProtocol.requests
        XCTAssertEqual(requests.map(\.method), ["POST", "GET"])
        XCTAssertEqual(requests[0].url.absoluteString, "\(base)/account/sessions/email")
        XCTAssertEqual(try WireJSON(data: requests[0].body), .object(["email": .string("a@b.de"), "password": .string("pw")]))
        XCTAssertEqual(requests[0].header("X-Appwrite-Project"), "proj1")
        XCTAssertEqual(requests[1].header("X-Fallback-Cookies"), cookie, "the new session authorises the teams call")
        XCTAssertEqual(cookies.load(), cookie)
        XCTAssertEqual(state.peek(StateKey.cachedUser), "u1")
        XCTAssertEqual(state.peek(StateKey.cachedRole), "architekt")
        let cached = await auth.cachedUser()
        XCTAssertEqual(cached, AuthUser(id: "u1", role: .architekt))
    }

    func testFailedTeamLookupClearsRoleAndLoginStillSucceeds() async throws {
        let (auth, _, state) = make { request in
            request.url.path.hasSuffix("/teams") ? .json("{}", status: 500) : .json(#"{"userId":"u1"}"#)
        }
        try await state.setState(StateKey.cachedRole, "bauherr")
        let user = try await auth.logIn(email: "a@b.de", password: "pw")
        XCTAssertEqual(user, AuthUser(id: "u1", role: nil))
        XCTAssertNil(state.peek(StateKey.cachedRole))
        XCTAssertEqual(state.peek(StateKey.cachedUser), "u1")
    }

    func testRefusedLoginStoresNothing() async {
        let (auth, cookies, state) = make { _ in .json("{}", status: 401) }
        _ = try? await auth.logIn(email: "a@b.de", password: "pw")
        XCTAssertNil(cookies.load())
        XCTAssertNil(state.peek(StateKey.cachedUser))
        let cached = await auth.cachedUser()
        XCTAssertNil(cached)
    }

    // MARK: - stale session

    func testStaleSessionIsDroppedAndLoginRetriedExactlyOnce() async throws {
        let attempts = OSAllocatedUnfairLock(initialState: 0)
        let (auth, _, _) = make { request in
            switch (request.method, request.url.path) {
            case ("POST", "/v1/account/sessions/email"):
                if attempts.withLock({ $0 += 1; return $0 }) == 1 {
                    .json(#"{"type":"user_session_already_exists"}"#, status: 401)
                } else {
                    .json(#"{"userId":"u1"}"#)
                }
            case ("DELETE", "/v1/account/sessions/current"):
                .json("{}", status: 204)
            default:
                .json(#"{"teams":[]}"#)
            }
        }
        let user = try await auth.logIn(email: "a@b.de", password: "pw")
        XCTAssertEqual(user.id, "u1")
        XCTAssertEqual(StubURLProtocol.requests.map { "\($0.method) \($0.url.path)" }, [
            "POST /v1/account/sessions/email", "DELETE /v1/account/sessions/current",
            "POST /v1/account/sessions/email", "GET /v1/teams",
        ])
    }

    func testSecondStaleSessionFailureIsNotRetriedAgain() async {
        let (auth, _, _) = make { request in
            request.method == "DELETE" ? .json("{}", status: 500) : .json(#"{"type":"user_session_already_exists"}"#, status: 401)
        }
        do {
            _ = try await auth.logIn(email: "a@b.de", password: "pw")
            XCTFail("expected a refusal")
        } catch {
            XCTAssertEqual(error as? AuthError, .invalidCredentials)
        }
        XCTAssertEqual(StubURLProtocol.requests.map(\.method), ["POST", "DELETE", "POST"])
    }

    func testStaleSessionTypeCountsOnAnyStatus() async throws {
        let attempts = OSAllocatedUnfairLock(initialState: 0)
        let (auth, _, _) = make { request in
            if request.method == "POST", attempts.withLock({ $0 += 1; return $0 }) == 1 {
                return .json(#"{"type":"user_session_already_exists"}"#, status: 409)
            }
            return request.method == "GET" ? .json(#"{"teams":[]}"#) : .json(#"{"userId":"u1"}"#)
        }
        _ = try await auth.logIn(email: "a@b.de", password: "pw")
        XCTAssertEqual(StubURLProtocol.requests.filter { $0.method == "POST" }.count, 2)
    }

    // MARK: - Apple

    func testOAuthURLCarriesProjectSuccessAndFailure() throws {
        let url = AppleOAuth.tokenURL(projectId: "proj1")
        XCTAssertEqual(url.scheme, "https")
        XCTAssertEqual(url.host, "api.mybaupilot.app")
        XCTAssertEqual(url.path, "/v1/account/tokens/oauth2/apple")
        let items = Dictionary(uniqueKeysWithValues: (URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []).map { ($0.name, $0.value ?? "") })
        XCTAssertEqual(items["project"], "proj1")
        XCTAssertEqual(items["success"], "appwrite-callback-proj1://auth")
        XCTAssertEqual(items["failure"], "appwrite-callback-proj1://auth")
        XCTAssertEqual(AppleOAuth.callbackScheme(projectId: "proj1"), "appwrite-callback-proj1")
    }

    func testCallbackParsing() throws {
        let ok = try AppleOAuth.credentials(from: URL(string: "appwrite-callback-proj1://auth?userId=u1&secret=abc")!)
        XCTAssertEqual(ok.userId, "u1")
        XCTAssertEqual(ok.secret, "abc")
        for text in [
            "appwrite-callback-proj1://auth",
            "appwrite-callback-proj1://auth?userId=u1",
            "appwrite-callback-proj1://auth?secret=abc",
            "appwrite-callback-proj1://auth?userId=&secret=abc",
            "appwrite-callback-proj1://auth?error=denied",
        ] {
            XCTAssertThrowsError(try AppleOAuth.credentials(from: URL(string: text)!), text) {
                XCTAssertEqual($0 as? AuthError, .unknown, text)
            }
        }
    }

    func testAppleLoginExchangesTheCallbackTokenForASession() async throws {
        let (auth, cookies, state) = make { request in
            switch request.url.path {
            case "/v1/account/sessions/token":
                .json(#"{"userId":"u9"}"#, headers: ["X-Fallback-Cookies": #"{"a_session_proj1":"s3cret"}"#])
            default:
                .json(#"{"teams":[{"$id":"bauherr"}]}"#)
            }
        }
        let presenter = await StubPresenter(.success(URL(string: "appwrite-callback-proj1://auth?userId=u9&secret=tok")!))
        let user = try await auth.logInWithApple(presenter: presenter)
        XCTAssertEqual(user, AuthUser(id: "u9", role: .bauherr))
        let opened = await presenter.opened
        XCTAssertEqual(opened.count, 1)
        XCTAssertEqual(opened.first?.url, AppleOAuth.tokenURL(projectId: "proj1"))
        XCTAssertEqual(opened.first?.scheme, "appwrite-callback-proj1")
        // The first request is the provider check (GET of the OAuth start URL).
        XCTAssertEqual(StubURLProtocol.requests.first?.url.path, "/v1/account/tokens/oauth2/apple")
        let post = try XCTUnwrap(StubURLProtocol.requests.first { $0.url.path == "/v1/account/sessions/token" })
        XCTAssertEqual(post.url.absoluteString, "\(base)/account/sessions/token")
        XCTAssertEqual(try WireJSON(data: post.body), .object(["userId": .string("u9"), "secret": .string("tok")]))
        XCTAssertEqual(cookies.load(), cookie)
        XCTAssertEqual(state.peek(StateKey.cachedUser), "u9")
    }

    func testAppleCancellationAndFailureCallback() async {
        let (auth, _, _) = make { _ in .json("{}") }
        let cancelled = await StubPresenter(.failure(AuthError.cancelled))
        do {
            _ = try await auth.logInWithApple(presenter: cancelled)
            XCTFail("expected a throw")
        } catch {
            XCTAssertEqual(error as? AuthError, .cancelled)
        }
        let failed = await StubPresenter(.success(URL(string: "appwrite-callback-proj1://auth")!))
        do {
            _ = try await auth.logInWithApple(presenter: failed)
            XCTFail("expected a throw")
        } catch {
            XCTAssertEqual(error as? AuthError, .unknown)
        }
        XCTAssertTrue(
            StubURLProtocol.requests.allSatisfy { $0.url.path == "/v1/account/tokens/oauth2/apple" },
            "no session request without a token")
    }

    /// A provider switched off on the server (412) is reported before any browser opens.
    func testAppleLoginWithTheProviderOffSaysSoWithoutABrowser() async {
        let (auth, _, _) = make { request in
            request.url.path == "/v1/account/tokens/oauth2/apple"
                ? .json(#"{"type":"project_provider_disabled"}"#, status: 412) : .json("{}")
        }
        let presenter = await StubPresenter(.failure(AuthError.cancelled))
        do {
            _ = try await auth.logInWithApple(presenter: presenter)
            XCTFail("expected a throw")
        } catch {
            XCTAssertEqual(error as? AuthError, .providerDisabled)
        }
        let opened = await presenter.opened
        XCTAssertTrue(opened.isEmpty)
        XCTAssertEqual(AppAlert.login(.providerDisabled)?.text,
                       "Diese Anmeldung ist noch nicht eingerichtet. Bitte mit E-Mail und Passwort anmelden oder ein Konto erstellen.")
    }

    // MARK: - logout

    func testLogoutDeletesTheSessionThenClearsCookieUserAndRole() async throws {
        let (auth, cookies, state) = make(cookie: cookie) { _ in .json("{}", status: 204) }
        try await state.setState(StateKey.cachedUser, "u1")
        try await state.setState(StateKey.cachedRole, "bauherr")
        let beforeDelete = OSAllocatedUnfairLock<[String?]>(initialState: [])
        let probe = StubURLProtocol.session { request in
            beforeDelete.withLock { $0 = [cookies.load(), state.peek(StateKey.cachedUser)] }
            return .json("{}", status: 204)
        }
        let probed = AppwriteAuth(config: config, session: probe, cookies: cookies, state: state)
        await probed.logOut()
        XCTAssertEqual(StubURLProtocol.requests.map { "\($0.method) \($0.url.path)" }, ["DELETE /v1/account/sessions/current"])
        XCTAssertEqual(StubURLProtocol.requests.first?.header("X-Fallback-Cookies"), cookie)
        XCTAssertEqual(beforeDelete.withLock { $0 }, [cookie, "u1"], "the server call comes before the local clearing")
        XCTAssertNil(cookies.load())
        XCTAssertNil(state.peek(StateKey.cachedUser))
        XCTAssertNil(state.peek(StateKey.cachedRole))
        let cached = await auth.cachedUser()
        XCTAssertNil(cached)
    }

    func testLogoutIgnoresErrorsAndStillClears() async throws {
        let (auth, cookies, state) = make(cookie: cookie) { _ in .failure(.notConnectedToInternet) }
        try await state.setState(StateKey.cachedUser, "u1")
        await auth.logOut()
        XCTAssertNil(cookies.load())
        XCTAssertNil(state.peek(StateKey.cachedUser))
    }
}
