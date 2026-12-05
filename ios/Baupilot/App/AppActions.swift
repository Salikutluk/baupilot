import SwiftUI

/// What the screens' hosts (`AppShell`, `AppContent`) call to act on the world: sign in, write captures, save,
/// sign off, import. The default `NoAppActions` keeps the demo behaviour of M7.
@MainActor
protocol AppActions: Sendable {
    func logIn(email: String, password: String) async -> Bool
    func logInWithApple() async -> Bool
    /// Returns `true` when this call ended the session; `false` when it was dropped (a logout is already running) or
    /// there is no session to end. The caller navigates to the login only on `true`.
    func logOut() async -> Bool
    func recordStep(route: AppRoute, part: String?, status: StepStatus?, values: [String: WireJSON]) async
    func capturePhoto(route: AppRoute, part: String?) async
    /// Feeds the `DefectDraftTracker`.
    func navigationChanged(_ navigation: AppNavigation)
    func captureDraftPhoto() async
    func saveDefect(tradeId: String, stepRoute: AppRoute?, values: DefectFormValues) async -> Bool
    func finishSignOff(inspectionId: String, strokes: SignatureStrokes) async -> Bool
    func importDocument(tradeId: String?, kind: String) async
    /// M9 F4: "In Ordnung" on an element step. `true` once the capture is stored: the shell then opens the next open
    /// step. The default only records and returns `false`, so `NoAppActions` and test doubles never navigate.
    func passStep(route: AppRoute) async -> Bool
}

extension AppActions {
    func passStep(route: AppRoute) async -> Bool {
        await recordStep(route: route, part: nil, status: .ok, values: [:])
        return false
    }
}

/// The demo behaviour: a login and a sign-off succeed at once, everything else does nothing (Apple login included).
struct NoAppActions: AppActions {
    func logIn(email: String, password: String) async -> Bool { true }
    func logInWithApple() async -> Bool { false }
    func logOut() async -> Bool { false }
    func recordStep(route: AppRoute, part: String?, status: StepStatus?, values: [String: WireJSON]) async {}
    func capturePhoto(route: AppRoute, part: String?) async {}
    func navigationChanged(_ navigation: AppNavigation) {}
    func captureDraftPhoto() async {}
    func saveDefect(tradeId: String, stepRoute: AppRoute?, values: DefectFormValues) async -> Bool { true }
    func finishSignOff(inspectionId: String, strokes: SignatureStrokes) async -> Bool { true }
    func importDocument(tradeId: String?, kind: String) async {}
}

private struct AppActionsKey: EnvironmentKey {
    static let defaultValue: any AppActions = NoAppActions()
}

extension EnvironmentValues {
    var appActions: any AppActions {
        get { self[AppActionsKey.self] }
        set { self[AppActionsKey.self] = newValue }
    }
}
