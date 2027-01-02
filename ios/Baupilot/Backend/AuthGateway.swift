import Foundation
import os

/// The role the Appwrite team ids of a user stand for (D25). The raw value is the team id.
enum Role: String, Sendable {
    case bauherr, architekt, handwerker
}

struct AuthUser: Equatable, Sendable {
    let id: String
    let role: Role?
}

/// Why a login did not happen. Ported from Android's `LoginRefusal` (§5.9).
enum AuthError: Error, Equatable, Sendable {
    case invalidCredentials
    case offline
    case rateLimited
    case notConfigured
    case cancelled
    case unknown
    /// „Konto erstellen“: an account with this e-mail exists (409).
    case emailTaken
    /// „Konto erstellen“: Appwrite rejects the password (400, e.g. a common one) or the e-mail.
    case invalidRegistration
    /// Apple/Google sign-in is switched off on the server (412 `project_provider_disabled`).
    case providerDisabled
    /// docs/ux-review-feedback.md FB-18d: the server does not answer (408, 5xx).
    case serverDown

    /// A response status of a refused login; no status (an unparseable response) is `.unknown`.
    static func from(status: Int?) -> AuthError {
        switch status {
        case 400, 401: .invalidCredentials
        case 429: .rateLimited
        case 408: .serverDown
        case let status? where status >= 500: .serverDown
        default: .unknown
        }
    }
}

/// Where the browser of an OAuth login is shown. The concrete one wraps `ASWebAuthenticationSession`.
@MainActor
protocol OAuthPresenter: Sendable {
    /// Opens `url` and returns the URL the browser was redirected to (its scheme is `callbackScheme`).
    /// A user who closes the browser makes this throw `AuthError.cancelled`.
    func authenticate(url: URL, callbackScheme: String) async throws -> URL
}

protocol AuthGateway: Sendable {
    func logIn(email: String, password: String) async throws -> AuthUser
    func logInWithApple(presenter: OAuthPresenter) async throws -> AuthUser
    /// Ends the server session and forgets the cookie, the cached user and the role; errors are ignored. The push
    /// target is unregistered by the caller before this (`PushRegistrar.unregister()`).
    func logOut() async
    func cachedUser() async -> AuthUser?
    /// M9 W2: merges `prefs` into the signed-in user's prefs; a gateway without a backend keeps nothing.
    func updatePrefs(_ prefs: [String: Bool]) async throws
    /// M9 W18: asks the backend to mail a reset link that opens `url`; a gateway without a backend refuses.
    func createRecovery(email: String, url: URL) async throws
    /// Asks Appwrite to mail the signed-in user a confirmation link that opens `url` (the verify page); a gateway
    /// without a backend does nothing.
    func createVerification(url: URL) async throws
    /// M10 S1: accepting an invitation signs the app in as the invited user; this adopts that session like a login
    /// (caches user and role). A gateway without a backend refuses.
    func adoptSession() async throws -> AuthUser
    /// M10 N4: the account's name and the phone in its prefs; a gateway without a backend keeps nothing.
    func updateProfile(name: String, phone: String) async throws
    /// M10 A-P2: Appwrite checks `old` and sets `password`; a gateway without a backend refuses.
    func updatePassword(_ password: String, old: String) async throws
    /// „Konto erstellen“: creates the account, then signs in like `logIn`.
    func register(email: String, password: String, name: String) async throws -> AuthUser
    /// M10 A-P8: the signed-in account's name and e-mail (`GET /account`); `nil` offline or signed out.
    func account() async -> AccountInfo?
    /// docs/willkommen-und-bestaetigung.md WB-3: whether the signed-in account's address is confirmed (`GET /account`
    /// `emailVerification`); `nil` offline, on an error, signed out or without a backend.
    func emailVerified() async -> Bool?
}

extension AuthGateway {
    func adoptSession() async throws -> AuthUser { throw AuthError.notConfigured }
    func updateProfile(name: String, phone: String) async throws {}
    func updatePassword(_ password: String, old: String) async throws { throw AuthError.notConfigured }
    func updatePrefs(_ prefs: [String: Bool]) async throws {}
    func createRecovery(email: String, url: URL) async throws { throw AuthError.notConfigured }
    func createVerification(url: URL) async throws {}
    func register(email: String, password: String, name: String) async throws -> AuthUser { throw AuthError.notConfigured }
    func account() async -> AccountInfo? { nil }
    func emailVerified() async -> Bool? { nil }
}

/// M10 A-P8: name and e-mail of the signed-in account; a created project's owner.
struct AccountInfo: Equatable, Sendable {
    let name: String
    let email: String
}

/// Where the cached user and role are kept: the `cachedUser` and `cachedRole` keys of the state entity (`StateKey`).
/// `LocalStore` already has both functions, so it conforms through the empty extension below.
protocol AuthStateStore: Sendable {
    func state(_ key: String) async -> String?
    func setState(_ key: String, _ value: String?) async throws
}

/// A state store that forgets everything with the process; the default of `AuthSelector`.
final class InMemoryAuthState: AuthStateStore {
    private let values = OSAllocatedUnfairLock<[String: String]>(initialState: [:])

    func state(_ key: String) async -> String? { values.withLock { $0[key] } }

    func setState(_ key: String, _ value: String?) async throws {
        values.withLock { $0[key] = value }
    }
}

extension LocalStore: AuthStateStore {}
