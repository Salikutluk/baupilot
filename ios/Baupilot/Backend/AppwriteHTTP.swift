import Foundation

/// A small URLSession client for the Appwrite 1.8 REST API (no SDK). Every failure is a `RemoteError`: the status and
/// the body's `type` go through `RemoteError.classify`, a `URLError` counts as no status. Only file uploads send `permissions` (M10 S1).
final class AppwriteHTTP: Sendable {
    static let responseFormat = "1.8.0"
    /// Appwrite writes its own mails (verification, recovery, invitation) in this language, like the app; the server
    /// default is English.
    static let mailLocale = "de"

    private let baseURL: URL
    private let projectId: String?
    private let session: URLSession
    private let cookies: SessionCookieStore

    init(config: BackendConfig, session: URLSession, cookies: SessionCookieStore, baseURL: URL = BackendConfig.endpoint) {
        self.baseURL = baseURL
        self.projectId = config.projectId
        self.session = session
        self.cookies = cookies
    }

    /// The one session the Appwrite clients run on (D17): no cookie jar, no cache. The session secret lives only in
    /// the Keychain store and goes out as `X-Fallback-Cookies`, so a logout really ends it.
    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.httpCookieAcceptPolicy = .never
        configuration.urlCache = nil
        return URLSession(configuration: configuration)
    }

    // MARK: - requests

    /// One request. `body` is a JSON object, `rawBody` replaces it (multipart). Returns the response body of a 2xx.
    func send(
        _ method: String,
        _ path: String,
        query: [(String, String)] = [],
        json: WireJSON? = nil,
        rawBody: Data? = nil,
        headers: [String: String] = [:]
    ) async throws -> Data {
        guard let projectId else { throw RemoteError.permanent("Backend is not configured") }
        var request = URLRequest(url: url(path, query: query))
        request.httpMethod = method
        request.setValue(projectId, forHTTPHeaderField: "X-Appwrite-Project")
        request.setValue(Self.mailLocale, forHTTPHeaderField: "X-Appwrite-Locale")
        request.setValue(Self.responseFormat, forHTTPHeaderField: "X-Appwrite-Response-Format")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let cookie = cookies.load() { request.setValue(cookie, forHTTPHeaderField: "X-Fallback-Cookies") }
        if let json {
            request.httpBody = json.data()
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        } else if let rawBody {
            request.httpBody = rawBody
        }
        for (name, value) in headers { request.setValue(value, forHTTPHeaderField: name) }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError {
            if error.code == .cancelled, Task.isCancelled { throw CancellationError() }
            throw RemoteError.classify(status: nil, type: nil)
        }
        guard let http = response as? HTTPURLResponse else { throw RemoteError.classify(status: nil, type: nil) }
        captureCookie(http)
        guard (200..<300).contains(http.statusCode) else {
            let failure = Self.failure(from: data)
            throw RemoteError.classify(status: http.statusCode, type: failure.type, message: failure.message)
        }
        return data
    }

    func sendObject(
        _ method: String,
        _ path: String,
        query: [(String, String)] = [],
        json: WireJSON? = nil
    ) async throws -> [String: WireJSON] {
        let data = try await send(method, path, query: query, json: json)
        guard let parsed = try? WireJSON(data: data), case let .object(members) = parsed else {
            throw RemoteError.permanent("Unexpected response from \(path)")
        }
        return members
    }

    // MARK: - session cookie

    /// The response's `X-Fallback-Cookies` replaces the stored one; an empty value ends the session.
    private func captureCookie(_ response: HTTPURLResponse) {
        guard let header = response.value(forHTTPHeaderField: "X-Fallback-Cookies") else { return }
        if let parsed = try? WireJSON(data: Data(header.utf8)), case let .object(members) = parsed, !members.isEmpty {
            cookies.save(header)
        } else {
            cookies.clear()
        }
    }

    private static func failure(from data: Data) -> (type: String?, message: String?) {
        guard let parsed = try? WireJSON(data: data), case let .object(members) = parsed else { return (nil, nil) }
        var type: String?
        var message: String?
        if case let .string(value)? = members["type"] { type = value }
        if case let .string(value)? = members["message"] { message = value }
        return (type, message)
    }

    // MARK: - URL

    private func url(_ path: String, query: [(String, String)]) -> URL {
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)!
        components.path += path
        if !query.isEmpty {
            components.percentEncodedQuery = query
                .map { "\(Self.encode($0.0))=\(Self.encode($0.1))" }
                .joined(separator: "&")
        }
        return components.url!
    }

    /// `URLComponents` leaves `+` and `&` of a query value as they are; the server would read `+` as a space.
    private static let unreserved = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")

    static func encode(_ text: String) -> String {
        text.addingPercentEncoding(withAllowedCharacters: unreserved) ?? text
    }

    /// A path segment (ids, tables) without `/`.
    static func segment(_ text: String) -> String { encode(text) }
}

// MARK: - account, teams, push targets

extension AppwriteHTTP {
    func currentUser() async throws -> [String: WireJSON] {
        try await sendObject("GET", "/account")
    }

    @discardableResult
    func emailLogin(email: String, password: String) async throws -> [String: WireJSON] {
        try await sendObject("POST", "/account/sessions/email", json: .object(["email": .string(email), "password": .string(password)]))
    }

    /// The session is forgotten locally when the server ended it or no longer knew it.
    func logout() async throws {
        do {
            _ = try await send("DELETE", "/account/sessions/current")
            cookies.clear()
        } catch RemoteError.auth {
            cookies.clear()
            throw RemoteError.auth
        }
    }

    /// The URL the browser opens for the OAuth token flow; the app reads `userId` and `secret` from the redirect.
    func oauthTokenURL(provider: String, success: String, failure: String) -> URL {
        url("/account/tokens/oauth2/\(Self.segment(provider))", query: [
            ("project", projectId ?? ""), ("success", success), ("failure", failure),
        ])
    }

    @discardableResult
    func createTokenSession(userId: String, secret: String) async throws -> [String: WireJSON] {
        try await sendObject("POST", "/account/sessions/token", json: .object(["userId": .string(userId), "secret": .string(secret)]))
    }

    func teams() async throws -> [[String: WireJSON]] {
        let body = try await sendObject("GET", "/teams")
        guard case let .array(items)? = body["teams"] else { return [] }
        return items.compactMap { if case let .object(members) = $0 { members } else { nil } }
    }

    func createPushTarget(targetId: String, identifier: String, providerId: String) async throws {
        _ = try await send("POST", "/account/targets/push", json: .object([
            "targetId": .string(targetId), "identifier": .string(identifier), "providerId": .string(providerId),
        ]))
    }

    func updatePushTarget(targetId: String, identifier: String) async throws {
        _ = try await send("PUT", "/account/targets/\(Self.segment(targetId))/push", json: .object(["identifier": .string(identifier)]))
    }

    func deletePushTarget(targetId: String) async throws {
        _ = try await send("DELETE", "/account/targets/\(Self.segment(targetId))/push")
    }
}
