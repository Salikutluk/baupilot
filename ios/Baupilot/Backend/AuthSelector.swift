import Foundation

/// D15: which `AuthGateway` the app runs with. A Release build without backend ids never lets anyone in silently.
enum AuthSelector {
    static func select(
        config: BackendConfig,
        isDebug: Bool,
        state: AuthStateStore = InMemoryAuthState(),
        cookies: SessionCookieStore = KeychainCookieStore(),
        session: URLSession = AppwriteHTTP.makeSession()
    ) -> AuthGateway {
        if config.projectId != nil {
            return AppwriteAuth(config: config, session: session, cookies: cookies, state: state)
        }
        return isDebug ? DemoAuth() : UnconfiguredAuth()
    }
}
