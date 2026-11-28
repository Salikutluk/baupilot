import SwiftUI
import XCTest
@testable import Baupilot

@MainActor
final class NoAppActionsTests: XCTestCase {
    func testLogInAndFinishSignOffSucceedImmediately() async {
        let actions = NoAppActions()
        let loggedIn = await actions.logIn(email: "a@b.c", password: "x")
        XCTAssertTrue(loggedIn)
        let signedOff = await actions.finishSignOff(inspectionId: "i1", strokes: SignatureStrokes(bounds: .zero))
        XCTAssertTrue(signedOff)
    }

    func testTheOtherActionsReturnWithoutEffectsAndAppleStaysInert() async {
        let actions = NoAppActions()
        let apple = await actions.logInWithApple()
        XCTAssertFalse(apple)
        let loggedOut = await actions.logOut()
        XCTAssertFalse(loggedOut)
        await actions.recordStep(route: .newDefect, part: nil, status: .ok, values: [:])
        await actions.capturePhoto(route: .newDefect, part: "before")
        actions.navigationChanged(AppNavigation())
        await actions.captureDraftPhoto()
        let values = DefectFormValues(
            severity: 0, deadlineIndex: 0, deadlineText: "Fr, 15.01.2027", notify: false, description: "")
        let saved = await actions.saveDefect(tradeId: "t1", stepRoute: nil, values: values)
        XCTAssertTrue(saved)
        await actions.importDocument(tradeId: nil, kind: "pdf")
    }

    func testTheEnvironmentDefaultIsNoAppActions() {
        XCTAssertTrue(EnvironmentValues().appActions is NoAppActions)
    }
}
