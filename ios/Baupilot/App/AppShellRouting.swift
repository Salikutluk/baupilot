import SwiftUI

/// The pure part of `AppShell`'s action routing (D6, D7): which screen action writes, and when a navigation may
/// follow. A navigation that depends on an async result happens only after a `true` from the `AppActions`; with
/// `NoAppActions` every such result is `true`, so the demo behaves as in M7.
@MainActor
enum AppShellRouting {
    /// What a step-like screen action asks of the host: navigate, write the step, or take a photo of it.
    enum Effect: Equatable {
        case open(AppRoute)
        case record(part: String?, status: StepStatus?, values: [String: WireJSON])
        case photo(part: String?)
    }

    static func effect(_ action: StepAction) -> Effect {
        switch action {
        case let .open(route): return .open(route)
        case let .record(status, values): return .record(part: nil, status: status, values: values)
        case let .photo(part): return .photo(part: part)
        }
    }

    static func effect(_ action: CheckStepAction) -> Effect {
        switch action {
        case let .open(route): return .open(route)
        case let .record(status, values): return .record(part: nil, status: status, values: values)
        case let .photo(part): return .photo(part: part)
        }
    }

    static func effect(_ action: MeasureAction) -> Effect {
        switch action {
        case let .open(route): return .open(route)
        case let .record(status, values): return .record(part: nil, status: status, values: values)
        case let .photo(part): return .photo(part: part)
        }
    }

    static func effect(_ action: SlopeAction) -> Effect {
        switch action {
        case let .open(route): return .open(route)
        case let .record(status, values): return .record(part: nil, status: status, values: values)
        case let .photo(part): return .photo(part: part)
        }
    }

    static func effect(_ action: FlatnessAction) -> Effect {
        switch action {
        case let .open(route): return .open(route)
        case let .record(status, values): return .record(part: nil, status: status, values: values)
        case let .photo(part): return .photo(part: part)
        }
    }

    static func effect(_ action: ObjectCheckAction) -> Effect {
        switch action {
        case let .record(status, values, part): return .record(part: part, status: status, values: values)
        }
    }

    static func effect(_ action: PressureAction) -> Effect {
        switch action {
        case let .photo(part): return .photo(part: part)
        case let .record(values): return .record(part: nil, status: nil, values: values)
        }
    }

    static func effect(_ action: ElectricalAction) -> Effect {
        switch action {
        case let .open(route): return .open(route)
        }
    }

    static func effect(_ action: OverviewAction) -> Effect {
        switch action {
        case let .open(route): return .open(route)
        }
    }

    /// Runs `effect` for the screen of `route`. Navigation is immediate; a write or a photo runs in the returned
    /// task, started before any navigation that follows it (a defect step records `.defect`, then opens the form).
    @discardableResult
    static func run(
        _ effect: Effect, route: AppRoute, actions: any AppActions, navigation: Binding<AppNavigation>
    ) -> Task<Void, Never>? {
        switch effect {
        case let .open(target):
            navigation.wrappedValue.open(target)
            return nil
        case let .record(part, status, values):
            return Task { await actions.recordStep(route: route, part: part, status: status, values: values) }
        case let .photo(part):
            return Task { await actions.capturePhoto(route: route, part: part) }
        }
    }

    /// The step route directly below `.newDefect` on `path`; `nil` when the form is not on the stack or that route
    /// is not a step route.
    static func stepRoute(below path: [AppRoute]) -> AppRoute? {
        guard let index = path.lastIndex(of: .newDefect), index > 0 else { return nil }
        let below = path[index - 1]
        return StepKeys.of(below) == nil ? nil : below
    }

    static func logIn(
        _ action: LoginAction, actions: any AppActions, navigation: Binding<AppNavigation>
    ) async {
        let succeeded: Bool
        switch action {
        case let .submit(email, password): succeeded = await actions.logIn(email: email, password: password)
        case .apple: succeeded = await actions.logInWithApple()
        case .create:
            navigation.wrappedValue.registering = true
            return
        }
        if succeeded { navigation.wrappedValue.logIn() }
    }

    static func saveDefect(
        tradeId: String, values: DefectFormValues, hasSignOff: Bool, actions: any AppActions,
        navigation: Binding<AppNavigation>
    ) async {
        let nav = navigation.wrappedValue
        let stepRoute = stepRoute(below: nav.currentPath)
        guard await actions.saveDefect(tradeId: tradeId, stepRoute: stepRoute, values: values) else { return }
        navigation.wrappedValue.saveDefect(formTradeId: tradeId, hasSignOff: hasSignOff)
    }

    static func finishSignOff(
        inspectionId: String, target: NavigationTarget, strokes: SignatureStrokes, craftsman: SignatureStrokes? = nil,
        actions: any AppActions, navigation: Binding<AppNavigation>
    ) async {
        guard await actions.finishSignOff(inspectionId: inspectionId, strokes: strokes, craftsman: craftsman) else { return }
        // MA-16b: from „Protokoll prüfen“ the review leaves first, so the target opens above the sign-off as before.
        if case .signOffReview = navigation.wrappedValue.currentPath.last {
            navigation.wrappedValue.pop()
        }
        navigation.wrappedValue.go(target)
    }

    /// M9 F4: after a stored "In Ordnung" the step is replaced by `next`, or popped back to the element list without
    /// one. Nothing moves when the write was not stored (`false`, also from `NoAppActions`) or the step is no longer on top.
    static func passStep(
        route: AppRoute, next: AppRoute?, values: [String: WireJSON] = [:], actions: any AppActions,
        navigation: Binding<AppNavigation>
    ) async {
        let passed = values.isEmpty ? await actions.passStep(route: route) : await actions.passStep(route: route, values: values)
        guard passed else { return }
        var nav = navigation.wrappedValue
        guard nav.currentPath.last == route else { return }
        nav.pop()
        if let next { nav.open(next) }
        navigation.wrappedValue = nav
    }

    /// M9 S3: the question before a sign-out that discards unsent captures.
    static let unsentTitle = String(localized: "Nicht übertragene Erfassungen verwerfen?")
    static let unsentConfirm = String(localized: "Verwerfen und abmelden")
    static func unsent(_ count: Int) -> String {
        (count == 1 ? String(localized: "1 Erfassung ist") : String(localized: "\(count) Erfassungen sind"))
            + String(localized: " noch nicht übertragen. Beim Abmelden werden sie und alle Daten auf diesem Gerät gelöscht.")
    }

    static func signOut(actions: any AppActions, navigation: Binding<AppNavigation>) async {
        // A dropped tap (a logout is running) and the demo environment (D6) return `false`: nothing navigates.
        guard await actions.logOut() else { return }
        navigation.wrappedValue.logOut()
    }
}
