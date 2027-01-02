import Foundation
@testable import Baupilot

/// An `AuthGateway` with a scripted answer; it can hold a login open until released.
final class FakeAuth: AuthGateway, @unchecked Sendable {
    private let lock = NSLock()
    private var outcome: Result<AuthUser, AuthError>
    private var gate: CheckedContinuation<Void, Never>?
    private var holdLogin = false
    private var log: [String] = []
    private let shared: CallLog?

    /// `shared` receives `auth.logOut`, so a test can check the order against other fakes.
    init(_ outcome: Result<AuthUser, AuthError> = .success(AuthUser(id: "u1", role: nil)), shared: CallLog? = nil) {
        self.outcome = outcome
        self.shared = shared
    }

    var calls: [String] { lock.withLock { log } }

    func set(_ outcome: Result<AuthUser, AuthError>) { lock.withLock { self.outcome = outcome } }

    func holdNextLogin() { lock.withLock { holdLogin = true } }

    func releaseLogin() {
        let waiting = lock.withLock { () -> CheckedContinuation<Void, Never>? in
            holdLogin = false
            defer { gate = nil }
            return gate
        }
        waiting?.resume()
    }

    func logIn(email: String, password: String) async throws -> AuthUser {
        try await answer("logIn \(email)")
    }

    func logInWithApple(presenter: OAuthPresenter) async throws -> AuthUser {
        try await answer("logInWithApple")
    }

    func register(email: String, password: String, name: String) async throws -> AuthUser {
        try await answer("register \(email) \(name)")
    }

    /// WB-3: what `createVerification` throws (`nil`: it succeeds) and what `emailVerified` answers.
    var verificationError: Error? {
        get { lock.withLock { storedVerificationError } }
        set { lock.withLock { storedVerificationError = newValue } }
    }
    private var storedVerificationError: Error?
    var verified: Bool? {
        get { lock.withLock { storedVerified } }
        set { lock.withLock { storedVerified = newValue } }
    }
    private var storedVerified: Bool?

    func createVerification(url: URL) async throws {
        let error = lock.withLock { () -> Error? in
            log.append("createVerification \(url.absoluteString)")
            return storedVerificationError
        }
        if let error { throw error }
    }

    func emailVerified() async -> Bool? { verified }

    func logOut() async {
        lock.withLock { log.append("logOut") }
        shared?.add("auth.logOut")
    }

    /// The signed-in user a role check reads (`nil`: none, the server decides).
    private var cached: AuthUser?
    func setCached(_ user: AuthUser?) { lock.withLock { cached = user } }
    func cachedUser() async -> AuthUser? { lock.withLock { cached } }

    private func answer(_ call: String) async throws -> AuthUser {
        let hold = lock.withLock { () -> Bool in
            log.append(call)
            defer { holdLogin = false }
            return holdLogin
        }
        if hold {
            await withCheckedContinuation { continuation in
                lock.withLock { gate = continuation }
            }
        }
        return try lock.withLock { outcome }.get()
    }
}
