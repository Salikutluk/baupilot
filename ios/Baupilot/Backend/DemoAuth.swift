import Foundation

/// The M7 behaviour for a build without a backend: anyone gets in as `demo`, nothing is persisted. Debug builds only
/// (`AuthSelector`).
struct DemoAuth: AuthGateway {
    static let user = AuthUser(id: "demo", role: nil)

    func logIn(email: String, password: String) async throws -> AuthUser { Self.user }
    func logInWithApple(presenter: OAuthPresenter) async throws -> AuthUser { Self.user }
    func logOut() async {}
    func cachedUser() async -> AuthUser? { nil }
}

/// A Release build without backend ids: nobody gets in.
struct UnconfiguredAuth: AuthGateway {
    func logIn(email: String, password: String) async throws -> AuthUser { throw AuthError.notConfigured }
    func logInWithApple(presenter: OAuthPresenter) async throws -> AuthUser { throw AuthError.notConfigured }
    func logOut() async {}
    func cachedUser() async -> AuthUser? { nil }
}
