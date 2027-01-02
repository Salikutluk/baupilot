import AuthenticationServices
import Foundation

/// Email and Apple login against Appwrite 1.8. Ported from Android's `AppwriteAuth.kt`. It has its own small
/// transport because `AppwriteHTTP` folds a failure into a `RemoteError` and drops what the login mapping needs:
/// that a `URLError` is "offline", the status, and the body's `type` of a stale session.
final class AppwriteAuth: AuthGateway {
    private static let staleSessionType = "user_session_already_exists"

    private let projectId: String?
    private let baseURL: URL
    private let session: URLSession
    private let cookies: SessionCookieStore
    private let state: AuthStateStore

    init(
        config: BackendConfig,
        session: URLSession,
        cookies: SessionCookieStore,
        state: AuthStateStore,
        baseURL: URL = BackendConfig.endpoint
    ) {
        self.projectId = config.projectId
        self.baseURL = baseURL
        self.session = session
        self.cookies = cookies
        self.state = state
    }

    // MARK: - AuthGateway

    func logIn(email: String, password: String) async throws -> AuthUser {
        let userId = try await createSession(
            path: "/account/sessions/email",
            body: .object(["email": .string(email), "password": .string(password)])
        )
        return await finishLogin(userId: userId)
    }

    func register(email: String, password: String, name: String) async throws -> AuthUser {
        do {
            _ = try await request(
                "POST", "/account",
                json: .object([
                    "userId": .string("unique()"), "email": .string(email), "password": .string(password), "name": .string(name),
                ]))
        } catch let failure as Failure {
            if failure.offline { throw AuthError.offline }
            switch failure.status {
            case 409: throw AuthError.emailTaken
            case 400: throw AuthError.invalidRegistration
            default: throw AuthError.from(status: failure.status)
            }
        }
        return try await logIn(email: email, password: password)
    }

    func adoptSession() async throws -> AuthUser {
        let data: Data
        do {
            data = try await request("GET", "/account")
        } catch let failure as Failure {
            throw failure.offline ? AuthError.offline : AuthError.from(status: failure.status)
        }
        guard let parsed = try? WireJSON(data: data), case let .object(members) = parsed,
              case let .string(userId)? = members["$id"], !userId.isEmpty else { throw AuthError.unknown }
        return await finishLogin(userId: userId)
    }

    func account() async -> AccountInfo? {
        guard let data = try? await request("GET", "/account"), case let .object(members)? = try? WireJSON(data: data),
              case let .string(email)? = members["email"] else { return nil }
        var name = ""
        if case let .string(text)? = members["name"] { name = text }
        return AccountInfo(name: name, email: email)
    }

    /// WB-3: `GET /account` `emailVerification`; `nil` when the request fails or the field is missing.
    func emailVerified() async -> Bool? {
        guard let data = try? await request("GET", "/account"), case let .object(members)? = try? WireJSON(data: data),
              case let .bool(verified)? = members["emailVerification"] else { return nil }
        return verified
    }

    func logInWithApple(presenter: OAuthPresenter) async throws -> AuthUser {
        guard let projectId else { throw AuthError.notConfigured }
        // A provider switched off on the server answers the browser with a JSON error page; ask first and say so.
        if await providerDisabled(AppleOAuth.tokenURL(projectId: projectId, baseURL: baseURL)) {
            throw AuthError.providerDisabled
        }
        let callback: URL
        do {
            callback = try await presenter.authenticate(
                url: AppleOAuth.tokenURL(projectId: projectId, baseURL: baseURL),
                callbackScheme: AppleOAuth.callbackScheme(projectId: projectId)
            )
        } catch let error as AuthError {
            throw error
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as ASWebAuthenticationSessionError where error.code == .canceledLogin {
            throw AuthError.cancelled
        } catch {
            throw AuthError.unknown
        }
        let token = try AppleOAuth.credentials(from: callback)
        let userId = try await createSession(
            path: "/account/sessions/token",
            body: .object(["userId": .string(token.userId), "secret": .string(token.secret)])
        )
        return await finishLogin(userId: userId)
    }

    /// The OAuth start URL without following its redirect: 412 (`project_provider_disabled`) means the provider is off.
    /// Any other answer (the redirect to the provider, or no network) lets the browser flow go ahead and report itself.
    private func providerDisabled(_ url: URL) async -> Bool {
        guard let (_, response) = try? await session.data(for: URLRequest(url: url), delegate: NoRedirect()) else { return false }
        return (response as? HTTPURLResponse)?.statusCode == 412
    }

    private final class NoRedirect: NSObject, URLSessionTaskDelegate {
        func urlSession(
            _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
            newRequest request: URLRequest
        ) async -> URLRequest? { nil }
    }

    func logOut() async {
        _ = try? await request("DELETE", "/account/sessions/current")
        cookies.clear()
        try? await state.setState(StateKey.cachedUser, nil)
        try? await state.setState(StateKey.cachedRole, nil)
    }

    /// M9 W2: read-modify-write of `/account/prefs`; other keys stay. Throws on a network or server error.
    func updatePrefs(_ prefs: [String: Bool]) async throws {
        let data = try await request("GET", "/account/prefs")
        var current: [String: WireJSON] = [:]
        if case let .object(stored) = try WireJSON(data: data) { current = stored }
        for (key, on) in prefs { current[key] = .bool(on) }
        _ = try await request("PATCH", "/account/prefs", json: .object(["prefs": .object(current)]))
    }

    func updatePassword(_ password: String, old: String) async throws {
        _ = try await request("PATCH", "/account/password", json: .object(["password": .string(password), "oldPassword": .string(old)]))
    }

    func updateProfile(name: String, phone: String) async throws {
        _ = try await request("PATCH", "/account/name", json: .object(["name": .string(name)]))
        let data = try await request("GET", "/account/prefs")
        var current: [String: WireJSON] = [:]
        if case let .object(stored) = try WireJSON(data: data) { current = stored }
        current["phone"] = .string(phone)
        _ = try await request("PATCH", "/account/prefs", json: .object(["prefs": .object(current)]))
    }

    func createRecovery(email: String, url: URL) async throws {
        _ = try await request(
            "POST", "/account/recovery", json: .object(["email": .string(email), "url": .string(url.absoluteString)]))
    }

    /// `POST /account/verification` (alias of `/account/verifications/email`, served by old and new servers).
    func createVerification(url: URL) async throws {
        _ = try await request("POST", "/account/verification", json: .object(["url": .string(url.absoluteString)]))
    }

    func cachedUser() async -> AuthUser? {
        guard let id = await state.state(StateKey.cachedUser) else { return nil }
        let role = await state.state(StateKey.cachedRole).flatMap(Role.init(rawValue:))
        return AuthUser(id: id, role: role)
    }

    // MARK: - login steps

    /// Creates a session and returns the user id. Appwrite refuses with `user_session_already_exists` while an old
    /// session is still held (after an offline sign-out): that one is deleted (its failure does not matter) and the
    /// request is repeated exactly once.
    private func createSession(path: String, body: WireJSON) async throws -> String {
        do {
            do {
                return try await sessionUserId(path: path, body: body)
            } catch let failure as Failure where failure.type == Self.staleSessionType {
                _ = try? await request("DELETE", "/account/sessions/current")
                return try await sessionUserId(path: path, body: body)
            }
        } catch let failure as Failure {
            throw failure.offline ? AuthError.offline : AuthError.from(status: failure.status)
        }
    }

    private func sessionUserId(path: String, body: WireJSON) async throws -> String {
        let data = try await request("POST", path, json: body)
        guard let parsed = try? WireJSON(data: data), case let .object(members) = parsed,
              case let .string(userId)? = members["userId"], !userId.isEmpty else {
            throw Failure(status: nil, type: nil, offline: false)
        }
        return userId
    }

    /// The role comes from the team ids; a failed lookup clears it and the login still succeeds.
    private func finishLogin(userId: String) async -> AuthUser {
        let role = (try? await teamIds()).flatMap(RoleResolution.resolve(teamIds:))
        try? await state.setState(StateKey.cachedUser, userId)
        try? await state.setState(StateKey.cachedRole, role?.rawValue)
        return AuthUser(id: userId, role: role)
    }

    private func teamIds() async throws -> [String] {
        let data = try await request("GET", "/teams")
        guard let parsed = try? WireJSON(data: data), case let .object(members) = parsed,
              case let .array(items)? = members["teams"] else { throw Failure(status: nil, type: nil, offline: false) }
        return items.compactMap {
            if case let .object(team) = $0, case let .string(id)? = team["$id"] { id } else { nil }
        }
    }

    // MARK: - transport

    /// Internal for `FailureTexts` (FB-18d): the status and type of a refused account request.
    struct Failure: Error {
        let status: Int?
        let type: String?
        let offline: Bool
    }

    private func request(_ method: String, _ path: String, json: WireJSON? = nil) async throws -> Data {
        guard let projectId else { throw AuthError.notConfigured }
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)!
        components.path += path
        var request = URLRequest(url: components.url!)
        request.httpMethod = method
        request.setValue(projectId, forHTTPHeaderField: "X-Appwrite-Project")
        request.setValue(AppwriteHTTP.mailLocale, forHTTPHeaderField: "X-Appwrite-Locale")
        request.setValue(AppwriteHTTP.responseFormat, forHTTPHeaderField: "X-Appwrite-Response-Format")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let cookie = cookies.load() { request.setValue(cookie, forHTTPHeaderField: "X-Fallback-Cookies") }
        if let json {
            request.httpBody = json.data()
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError {
            if error.code == .cancelled, Task.isCancelled { throw CancellationError() }
            throw Failure(status: nil, type: nil, offline: true)
        }
        guard let http = response as? HTTPURLResponse else { throw Failure(status: nil, type: nil, offline: false) }
        captureCookie(http)
        guard (200..<300).contains(http.statusCode) else {
            var type: String?
            if let parsed = try? WireJSON(data: data), case let .object(members) = parsed, case let .string(value)? = members["type"] {
                type = value
            }
            throw Failure(status: http.statusCode, type: type, offline: false)
        }
        return data
    }

    /// The response's `X-Fallback-Cookies` replaces the stored one; an empty value ends the session.
    private func captureCookie(_ response: HTTPURLResponse) {
        guard let header = response.value(forHTTPHeaderField: "X-Fallback-Cookies") else { return }
        if let parsed = try? WireJSON(data: Data(header.utf8)), case let .object(members) = parsed, !members.isEmpty {
            cookies.save(header)
        } else {
            cookies.clear()
        }
    }
}
