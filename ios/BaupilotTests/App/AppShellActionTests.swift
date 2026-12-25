import SwiftUI
import XCTest
@testable import Baupilot

@MainActor
private final class RecordingActions: AppActions {
    var calls: [String] = []
    var logInResult = true
    var saveResult = true
    var signOffResult = true
    var savedStepRoute: AppRoute??

    func logIn(email: String, password: String) async -> Bool {
        calls.append("logIn \(email)")
        return logInResult
    }
    func logInWithApple() async -> Bool {
        calls.append("apple")
        return logInResult
    }
    var logOutResult = true
    func logOut() async -> Bool {
        calls.append("logOut")
        return logOutResult
    }
    func recordStep(route: AppRoute, part: String?, status: StepStatus?, values: [String: WireJSON]) async {
        calls.append("record \(part ?? "-") \(status.map { String(describing: $0) } ?? "nil")")
    }
    func capturePhoto(route: AppRoute, part: String?) async { calls.append("photo \(part ?? "-")") }
    func navigationChanged(_ navigation: AppNavigation) {}
    func captureDraftPhoto() async -> Bool { false }
    func saveDefect(tradeId: String, stepRoute: AppRoute?, values: DefectFormValues) async -> Bool {
        calls.append("saveDefect \(tradeId)")
        savedStepRoute = .some(stepRoute)
        return saveResult
    }
    func finishSignOff(inspectionId: String, strokes: SignatureStrokes) async -> Bool {
        calls.append("signOff \(inspectionId)")
        return signOffResult
    }
    func importDocument(tradeId: String?, kind: String) async -> String? { nil }
    var passResult: Bool?
    func passStep(route: AppRoute) async -> Bool {
        calls.append("pass")
        return passResult ?? false
    }
}

@MainActor
final class AppShellActionTests: XCTestCase {
    private let step = AppRoute.inspectionStep(tradeId: "shell", elementId: "e1", step: 2)
    private let values = DefectFormValues(
        severity: 0, deadlineIndex: 0, deadlineText: "Fr, 15.01.2027", notify: false, description: "")

    private func loggedInNavigation() -> AppNavigation {
        var nav = AppNavigation()
        nav.logIn()
        return nav
    }

    func testDefectStepRecordsThenOpensTheForm() async {
        var state = loggedInNavigation()
        let binding = Binding(get: { state }, set: { state = $0 })
        let actions = RecordingActions()
        let record = AppShellRouting.run(
            AppShellRouting.effect(StepAction.record(status: .defect, values: [:])), route: step, actions: actions,
            navigation: binding)
        AppShellRouting.run(
            AppShellRouting.effect(StepAction.open(.newDefect)), route: step, actions: actions, navigation: binding)
        XCTAssertEqual(state.path(for: .home), [.newDefect])
        await record?.value
        XCTAssertEqual(actions.calls, ["record - defect"])
    }

    func testPhotoAndPartEffects() async {
        var state = loggedInNavigation()
        let binding = Binding(get: { state }, set: { state = $0 })
        XCTAssertEqual(AppShellRouting.effect(StepAction.photo(part: nil)), .photo(part: nil))
        XCTAssertEqual(AppShellRouting.effect(PressureAction.photo(part: "pressure")), .photo(part: "pressure"))
        XCTAssertEqual(
            AppShellRouting.effect(ObjectCheckAction.record(status: .ok, values: [:], part: "object/1")),
            .record(part: "object/1", status: .ok, values: [:]))
        let actions = RecordingActions()
        await AppShellRouting.run(.photo(part: "slope"), route: step, actions: actions, navigation: binding)?.value
        XCTAssertEqual(actions.calls, ["photo slope"])
    }

    func testFlatnessSaveKeepsThePointsAsValues() {
        let points = ["points": WireJSON.array([.int(3), .int(5)])]
        XCTAssertEqual(
            AppShellRouting.effect(FlatnessAction.record(status: nil, values: points)),
            .record(part: nil, status: nil, values: points))
    }

    func testLogInNavigatesOnlyAfterSuccess() async {
        var state = AppNavigation()
        let binding = Binding(get: { state }, set: { state = $0 })
        let actions = RecordingActions()
        actions.logInResult = false
        await AppShellRouting.logIn(.submit(email: "a@b.c", password: "x"), actions: actions, navigation: binding)
        XCTAssertFalse(state.isLoggedIn)
        actions.logInResult = true
        await AppShellRouting.logIn(.apple, actions: actions, navigation: binding)
        XCTAssertTrue(state.isLoggedIn)
        XCTAssertEqual(actions.calls, ["logIn a@b.c", "apple"])
    }

    func testDemoActionsLogInAtOnce() async {
        var state = AppNavigation()
        let binding = Binding(get: { state }, set: { state = $0 })
        await AppShellRouting.logIn(.submit(email: "", password: ""), actions: NoAppActions(), navigation: binding)
        XCTAssertTrue(state.isLoggedIn)
    }

    func testSaveDefectNavigatesOnlyOnTrueAndPassesTheStepRoute() async {
        var state = loggedInNavigation()
        state.open(.inspection(tradeId: "shell"))
        state.open(step)
        state.open(.newDefect)
        let binding = Binding(get: { state }, set: { state = $0 })
        let actions = RecordingActions()
        actions.saveResult = false
        await AppShellRouting.saveDefect(
            tradeId: "shell", values: values, hasSignOff: false, actions: actions, navigation: binding)
        XCTAssertEqual(state.path(for: .home).last, .newDefect)
        XCTAssertEqual(actions.savedStepRoute, .some(step))
        actions.saveResult = true
        await AppShellRouting.saveDefect(
            tradeId: "shell", values: values, hasSignOff: false, actions: actions, navigation: binding)
        XCTAssertEqual(state.path(for: .home), [.inspection(tradeId: "shell")])
    }

    func testStepRouteBelowTheFormIsNilForNonStepRoutes() {
        XCTAssertEqual(AppShellRouting.stepRoute(below: [step, .newDefect]), step)
        XCTAssertNil(AppShellRouting.stepRoute(below: [.inspection(tradeId: "shell"), .newDefect]))
        XCTAssertNil(AppShellRouting.stepRoute(below: [.newDefect]))
        XCTAssertNil(AppShellRouting.stepRoute(below: [step]))
    }

    func testSignOffNavigatesOnlyOnTrue() async {
        var state = loggedInNavigation()
        let binding = Binding(get: { state }, set: { state = $0 })
        let actions = RecordingActions()
        actions.signOffResult = false
        let strokes = SignatureStrokes(bounds: .zero)
        await AppShellRouting.finishSignOff(
            inspectionId: "shell", target: .tab(.documents), strokes: strokes, actions: actions, navigation: binding)
        XCTAssertEqual(state.selectedTab, .home)
        actions.signOffResult = true
        await AppShellRouting.finishSignOff(
            inspectionId: "shell", target: .tab(.documents), strokes: strokes, actions: actions, navigation: binding)
        XCTAssertEqual(state.selectedTab, .documents)
    }

    /// MA-16b: from „Protokoll prüfen“ the review leaves the stack before the target opens; a refusal keeps it.
    func testSignOffFromTheReviewLeavesTheReview() async {
        var state = loggedInNavigation()
        state.open(.signOff(inspectionId: "shell"))
        state.push(.signOffReview(inspectionId: "shell"))
        let binding = Binding(get: { state }, set: { state = $0 })
        let actions = RecordingActions()
        let strokes = SignatureStrokes(bounds: .zero)
        actions.signOffResult = false
        await AppShellRouting.finishSignOff(
            inspectionId: "shell", target: .push(.inspection(tradeId: "shell")), strokes: strokes, actions: actions,
            navigation: binding)
        XCTAssertEqual(state.path(for: .home).last, .signOffReview(inspectionId: "shell"))
        actions.signOffResult = true
        await AppShellRouting.finishSignOff(
            inspectionId: "shell", target: .push(.inspection(tradeId: "shell")), strokes: strokes, actions: actions,
            navigation: binding)
        XCTAssertEqual(state.path(for: .home), [.signOff(inspectionId: "shell"), .inspection(tradeId: "shell")])
    }

    func testSignOutResetsNavigationAfterTheLogOut() async {
        var state = loggedInNavigation()
        state.select(.profile)
        let binding = Binding(get: { state }, set: { state = $0 })
        let actions = RecordingActions()
        await AppShellRouting.signOut(actions: actions, navigation: binding)
        XCTAssertEqual(actions.calls, ["logOut"])
        XCTAssertEqual(state, AppNavigation())
    }

    func testSignOutDoesNotNavigateWhenTheLogOutWasDropped() async {
        var state = loggedInNavigation()
        state.select(.profile)
        let before = state
        let binding = Binding(get: { state }, set: { state = $0 })
        let actions = RecordingActions()
        actions.logOutResult = false
        await AppShellRouting.signOut(actions: actions, navigation: binding)
        XCTAssertEqual(actions.calls, ["logOut"])
        XCTAssertEqual(state, before)
    }

    func testSignOutStaysInertInTheDemoEnvironment() async {
        var state = loggedInNavigation()
        state.select(.profile)
        let before = state
        let binding = Binding(get: { state }, set: { state = $0 })
        await AppShellRouting.signOut(actions: NoAppActions(), navigation: binding)
        XCTAssertEqual(state, before)
    }

    // MARK: - M9 F4

    private func onStep(_ n: Int) -> (AppNavigation, AppRoute) {
        var nav = loggedInNavigation()
        nav.select(.inspections)
        nav.open(.inspection(tradeId: "windows"))
        let route = AppRoute.inspectionStep(tradeId: "windows", elementId: "F8", step: n)
        nav.open(route)
        return (nav, route)
    }

    func testPassedStepOpensTheNextOpenStep() async {
        var (state, route) = onStep(3)
        let binding = Binding(get: { state }, set: { state = $0 })
        let actions = RecordingActions()
        actions.passResult = true
        let next = AppRoute.inspectionStep(tradeId: "windows", elementId: "F8", step: 4)
        await AppShellRouting.passStep(route: route, next: next, actions: actions, navigation: binding)
        XCTAssertEqual(state.path(for: .inspections), [.inspection(tradeId: "windows"), next])
    }

    func testTheLastStepReturnsToTheElements() async {
        var (state, route) = onStep(6)
        let binding = Binding(get: { state }, set: { state = $0 })
        let actions = RecordingActions()
        actions.passResult = true
        await AppShellRouting.passStep(route: route, next: nil, actions: actions, navigation: binding)
        XCTAssertEqual(state.path(for: .inspections), [.inspection(tradeId: "windows")])
    }

    func testWithoutAStoredPassNothingMoves() async {
        var (state, route) = onStep(3)
        let before = state
        let binding = Binding(get: { state }, set: { state = $0 })
        await AppShellRouting.passStep(
            route: route, next: .inspectionStep(tradeId: "windows", elementId: "F8", step: 4),
            actions: RecordingActions(), navigation: binding)
        XCTAssertEqual(state, before)
        // NoAppActions keeps the placeholder rule: it records nothing and does not move.
        let none = await NoAppActions().passStep(route: route)
        XCTAssertFalse(none)
    }
}
