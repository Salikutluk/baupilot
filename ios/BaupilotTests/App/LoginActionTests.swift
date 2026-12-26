import XCTest
@testable import Baupilot

@MainActor
final class LoginActionTests: XCTestCase {
    private let model = LoginModel(
        features: [], title: "", headline: [], intro: "", emailLabel: "", emailPlaceholder: "",
        passwordLabel: "", forgot: "", submit: "", social: "", newHere: "", create: "")

    func testOnSubmitInitMapsSubmitAndIgnoresApple() {
        var submits = 0
        let screen = LoginScreen(model: model, onSubmit: { submits += 1 })
        screen.onAction(.apple)
        XCTAssertEqual(submits, 0)
        screen.onAction(.submit(email: "a@b.c", password: "x"))
        XCTAssertEqual(submits, 1)
    }

    func testOnActionReceivesTheAction() {
        var received: [String] = []
        let screen = LoginScreen(model: model, onAction: { action in
            switch action {
            case .submit(let email, let password): received.append("\(email)|\(password)")
            case .apple: received.append("apple")
            case .create: received.append("create")
            }
        })
        screen.onAction(.submit(email: "a@b.c", password: "x"))
        screen.onAction(.apple)
        XCTAssertEqual(received, ["a@b.c|x", "apple"])
    }

    /// UX-1: the default build (BAUPILOT_APPLE_SIGNIN = NO) hides „Mit Apple anmelden“.
    func testAppleSignInIsOffByDefault() {
        XCTAssertFalse(BackendConfig.appleSignInEnabled)
        XCTAssertFalse(LoginScreen(model: model).appleSignIn)
    }
}
