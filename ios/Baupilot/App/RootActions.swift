import Foundation
import Observation
import OSLog

/// What `RootActions` needs of the sync scheduler. `SyncScheduler` conforms; tests inject a fake.
protocol SyncTriggering: Sendable {
    func start() async
    func stop() async
    func requestSync() async
}

extension SyncScheduler: SyncTriggering {}

/// The live `AppActions` (D4, §5.11): turns each UI action into capture, auth, sync, push and media calls. A refusal
/// raises `alert` and returns `false` (or does nothing); it never writes and never navigates (I4). Success paths only
/// return: `AppShell` navigates after a `true`.
@MainActor
@Observable
final class RootActions: AppActions {
    private static let log = Logger(subsystem: "de.baupilot", category: "actions")

    /// The alert `RootView` shows; it clears it when the user dismisses it.
    var alert: AppAlert?
    /// The picker `RootView` shows while a photo or a document is being taken.
    private(set) var presentation: MediaRequest?
    /// Set by `RootView` after each load: the sign-off model and the trade names come from here.
    @ObservationIgnored var data: AppData?

    /// The follow-up work of the last successful login; tests await it, the UI never does.
    @ObservationIgnored private(set) var loginFollowUp: Task<Void, Never>?
    /// The last draft discard; tests await it.
    @ObservationIgnored private(set) var draftDiscard: Task<Void, Never>?

    @ObservationIgnored private let auth: AuthGateway
    @ObservationIgnored private let capture: CaptureRepository
    @ObservationIgnored private let sync: SyncTriggering
    @ObservationIgnored private let push: PushRegistrar
    @ObservationIgnored private let photos: PhotoSource
    @ObservationIgnored private let documents: DocumentSource
    @ObservationIgnored private let haptics: Haptics
    @ObservationIgnored private let files: FileStore
    @ObservationIgnored private let clock: WallClock
    @ObservationIgnored private let presenter: OAuthPresenter
    @ObservationIgnored private let project: @Sendable () async throws -> Project
    @ObservationIgnored private let requeueParked: @Sendable () async throws -> Void
    @ObservationIgnored private let registerForPush: (@MainActor () async -> Void)?

    @ObservationIgnored private var inFlight: Set<String> = []
    @ObservationIgnored private var tracker: DefectDraftTracker
    @ObservationIgnored private var defectSaved = false

    /// - Parameters:
    ///   - project: the active project of the store; its id is the `projectId` of every write.
    ///   - requeueParked: gives the ops parked by a refused session another try (`LocalStore.requeueParked`).
    ///   - registerForPush: asks for the notification permission and for the device token; `nil` in an unconfigured
    ///     build, where nothing is registered.
    init(
        auth: AuthGateway, capture: CaptureRepository, sync: SyncTriggering, push: PushRegistrar,
        photos: PhotoSource, documents: DocumentSource, haptics: Haptics, files: FileStore,
        clock: @escaping WallClock, presenter: OAuthPresenter,
        project: @escaping @Sendable () async throws -> Project,
        requeueParked: @escaping @Sendable () async throws -> Void,
        registerForPush: (@MainActor () async -> Void)?,
        tracker: DefectDraftTracker = DefectDraftTracker()
    ) {
        self.auth = auth
        self.capture = capture
        self.sync = sync
        self.push = push
        self.photos = photos
        self.documents = documents
        self.haptics = haptics
        self.files = files
        self.clock = clock
        self.presenter = presenter
        self.project = project
        self.requeueParked = requeueParked
        self.registerForPush = registerForPush
        self.tracker = tracker
    }

    // MARK: - auth

    func logIn(email: String, password: String) async -> Bool {
        await login { try await auth.logIn(email: email, password: password) }
    }

    func logInWithApple() async -> Bool {
        await login { try await auth.logInWithApple(presenter: presenter) }
    }

    private func login(_ attempt: () async throws -> AuthUser) async -> Bool {
        guard begin("login") else { return false }
        defer { finish("login") }
        do {
            let user = try await attempt()
            loginFollowUp = Task { await self.afterLogin(user) }
            return true
        } catch let error as AuthError {
            if let refusal = AppAlert.login(error) { alert = refusal }
            return false
        } catch {
            alert = .loginUnknown
            return false
        }
    }

    /// Port of Android `RootActions.kt:177-185`: each step is guarded and only logged, so one failing step never
    /// blocks the next and navigation never waits for any of them.
    private func afterLogin(_ user: AuthUser) async {
        await guarded("requeueParked") { try await requeueParked() }
        if let role = user.role {
            await guarded("ensureMember") {
                let projectId = try await project().id
                try await capture.ensureMember(projectId: projectId, userId: user.id, role: role.rawValue)
            }
        }
        await startSession()
    }

    /// A relaunch with a cached user (D17): the same push registration and sync start as after a login, without the
    /// requeue and member steps, which belong to a fresh session.
    func resumeSession() async {
        await startSession()
    }

    private func startSession() async {
        if let registerForPush { await registerForPush() }
        await sync.start()
        await sync.requestSync()
    }

    /// Order of Android `RootActions.kt:188-205`: push target, session, then the scheduler. Local records and the
    /// outbox stay (D24); the draft goes with the navigation change that follows.
    func logOut() async -> Bool {
        guard begin("logout") else { return false }
        defer { finish("logout") }
        await push.unregister()
        await auth.logOut()
        await sync.stop()
        return true
    }

    // MARK: - steps and photos

    func recordStep(route: AppRoute, part: String?, status: StepStatus?, values: [String: WireJSON]) async {
        guard StepKeys.of(route, part: part) != nil else { return }
        do {
            let projectId = try await project().id
            _ = try await capture.recordStep(
                projectId: projectId, route: route, part: part, status: status, values: values)
            await sync.requestSync()
        } catch {
            fail("recordStep", error)
        }
    }

    /// M9 F4: like `recordStep` with `.ok`, but reports whether the capture was stored.
    func passStep(route: AppRoute) async -> Bool {
        guard StepKeys.of(route) != nil else { return false }
        do {
            let projectId = try await project().id
            _ = try await capture.recordStep(projectId: projectId, route: route, part: nil, status: .ok, values: [:])
            await sync.requestSync()
            return true
        } catch {
            fail("recordStep", error)
            return false
        }
    }

    func capturePhoto(route: AppRoute, part: String?) async {
        guard StepKeys.of(route, part: part) != nil, begin("photo") else { return }
        defer { finish("photo") }
        guard let jpeg = await takePhoto() else { return }
        do {
            let projectId = try await project().id
            _ = try await capture.addStepPhoto(projectId: projectId, route: route, part: part, jpeg: jpeg)
            haptics.success()
            await sync.requestSync()
        } catch {
            fail("capturePhoto", error)
        }
    }

    func captureDraftPhoto() async {
        guard let draftId = tracker.draftId, begin("draftPhoto") else { return }
        defer { finish("draftPhoto") }
        guard let jpeg = await takePhoto() else { return }
        do {
            let projectId = try await project().id
            _ = try await capture.addDraftPhoto(projectId: projectId, draftId: draftId, jpeg: jpeg)
            haptics.success()
        } catch {
            fail("captureDraftPhoto", error)
        }
    }

    private func takePhoto() async -> Data? {
        presentation = .camera
        defer { presentation = nil }
        return await photos.capture()
    }

    // MARK: - defects

    func navigationChanged(_ navigation: AppNavigation) {
        let saved = defectSaved
        defectSaved = false
        switch tracker.update(paths: navigation.paths, saved: saved) {
        case let .discarded(draftId):
            let capture = capture
            draftDiscard = Task {
                do { try await capture.discardDraft(draftId: draftId) } catch {
                    Self.log.warning("discardDraft failed: \(String(describing: error), privacy: .public)")
                }
            }
        case .started, .none:
            break
        }
    }

    func saveDefect(tradeId: String, stepRoute: AppRoute?, values: DefectFormValues) async -> Bool {
        guard begin("saveDefect") else { return false }
        defer { finish("saveDefect") }
        do {
            let projectId = try await project().id
            let draftId = tracker.draftId ?? DefectDraftTracker.randomId()
            let stepKey = stepRoute.flatMap { StepKeys.of($0) }
            _ = try await capture.saveDefect(
                projectId: projectId, draftId: draftId, tradeId: tradeId, stepKey: stepKey, values: values)
            defectSaved = true
            await sync.requestSync()
            return true
        } catch {
            fail("saveDefect", error)
            return false
        }
    }

    // MARK: - sign-off

    func finishSignOff(inspectionId: String, strokes: SignatureStrokes) async -> Bool {
        if strokes.isEmpty {
            alert = .signOffNeedsSignature
            return false
        }
        guard begin("signOff") else { return false }
        defer { finish("signOff") }
        guard let data, let model = data.signOffs[inspectionId] else {
            alert = .saveFailed
            return false
        }
        do {
            let project = try await project()
            let exported = try ProtocolExporter.export(
                signOff: model, project: project, tradeName: data.tradeNames[inspectionId] ?? inspectionId,
                strokes: strokes, clock: clock, files: files)
            _ = try await capture.saveSignOff(
                projectId: project.id, inspectionId: inspectionId, strokes: strokes, protocol: exported)
            await sync.requestSync()
            return true
        } catch {
            fail("finishSignOff", error)
            return false
        }
    }

    // MARK: - documents

    func importDocument(tradeId: String?, kind: String) async {
        guard begin("import") else { return }
        defer { finish("import") }
        presentation = .documentPicker(tradeId: tradeId, kind: kind)
        let picked = await documents.pick()
        presentation = nil
        guard let picked else { return }
        do {
            let projectId = try await project().id
            _ = try await capture.importDocument(
                projectId: projectId, tradeId: tradeId, kind: kind, fileName: picked.name, data: picked.data)
            await sync.requestSync()
        } catch let error as CaptureError {
            alert = Self.alert(for: error)
            Self.log.info("importDocument refused: \(String(describing: error), privacy: .public)")
        } catch {
            fail("importDocument", error)
        }
    }

    // MARK: - helpers

    /// Refusals of an import have their own texts; every other failure is a storage failure.
    private static func alert(for error: CaptureError) -> AppAlert {
        switch error {
        case .notPDF: .importNotPDF
        case .tooLarge: .importTooLarge
        default: .saveFailed
        }
    }

    private func fail(_ what: String, _ error: Error) {
        Self.log.warning("\(what, privacy: .public) failed: \(String(describing: error), privacy: .public)")
        alert = .saveFailed
    }

    /// `false` while the same action is running: a second tap is ignored.
    private func begin(_ key: String) -> Bool {
        inFlight.insert(key).inserted
    }

    private func finish(_ key: String) {
        inFlight.remove(key)
    }

    private func guarded(_ what: String, _ step: () async throws -> Void) async {
        do { try await step() } catch {
            Self.log.warning("\(what, privacy: .public) failed: \(String(describing: error), privacy: .public)")
        }
    }
}
