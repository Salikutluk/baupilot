import XCTest
@testable import Baupilot

final class AuthSelectorTests: XCTestCase {
    private let configured = BackendConfig(projectId: "proj1", apnsProviderId: "apns")
    private let unconfigured = BackendConfig(projectId: nil, apnsProviderId: "apns")

    func testConfiguredPicksAppwriteInDebugAndRelease() {
        XCTAssertTrue(AuthSelector.select(config: configured, isDebug: true) is AppwriteAuth)
        XCTAssertTrue(AuthSelector.select(config: configured, isDebug: false) is AppwriteAuth)
    }

    func testUnconfiguredDebugPicksDemo() {
        XCTAssertTrue(AuthSelector.select(config: unconfigured, isDebug: true) is DemoAuth)
    }

    func testUnconfiguredReleaseNeverLetsAnyoneIn() async {
        let auth = AuthSelector.select(config: unconfigured, isDebug: false)
        XCTAssertTrue(auth is UnconfiguredAuth)
        do {
            _ = try await auth.logIn(email: "", password: "")
            XCTFail("a Release build without a backend must refuse")
        } catch {
            XCTAssertEqual(error as? AuthError, .notConfigured)
        }
        let cached = await auth.cachedUser()
        XCTAssertNil(cached)
    }

    func testDemoAcceptsAnythingAndPersistsNothing() async throws {
        let auth = DemoAuth()
        let viaEmail = try await auth.logIn(email: "", password: "")
        XCTAssertEqual(viaEmail, AuthUser(id: "demo", role: nil))
        let viaApple = try await auth.logInWithApple(presenter: NeverPresenter())
        XCTAssertEqual(viaApple, AuthUser(id: "demo", role: nil))
        let cached = await auth.cachedUser()
        XCTAssertNil(cached)
    }
}

/// A presenter that must not be asked to show anything.
@MainActor
struct NeverPresenter: OAuthPresenter {
    func authenticate(url: URL, callbackScheme: String) async throws -> URL {
        XCTFail("the demo login never opens a browser")
        throw AuthError.cancelled
    }
}
