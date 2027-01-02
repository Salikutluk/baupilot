import AuthenticationServices
import Foundation
import OSLog
import UIKit
import UserNotifications

/// A build without Appwrite ids or the probe mode: no push target exists.
private struct NoPushRegistrar: PushRegistrar {
    func register(token: Data) async {}
    func unregister() async {}
}

/// Keeps the in-memory `SessionState` of the sync engine in step with the logins: a login sets it, a logout clears it.
private final class SessionBridgingAuth: AuthGateway {
    private let inner: AuthGateway
    private let session: SessionState

    init(inner: AuthGateway, session: SessionState) {
        self.inner = inner
        self.session = session
    }

    func logIn(email: String, password: String) async throws -> AuthUser {
        remember(try await inner.logIn(email: email, password: password))
    }

    func logInWithApple(presenter: OAuthPresenter) async throws -> AuthUser {
        remember(try await inner.logInWithApple(presenter: presenter))
    }

    func logOut() async {
        await inner.logOut()
        session.clear()
    }

    func cachedUser() async -> AuthUser? { await inner.cachedUser() }
    func account() async -> AccountInfo? { await inner.account() }

    func updatePrefs(_ prefs: [String: Bool]) async throws { try await inner.updatePrefs(prefs) }
    func createRecovery(email: String, url: URL) async throws { try await inner.createRecovery(email: email, url: url) }
    func createVerification(url: URL) async throws { try await inner.createVerification(url: url) }
    func adoptSession() async throws -> AuthUser { remember(try await inner.adoptSession()) }
    func updateProfile(name: String, phone: String) async throws { try await inner.updateProfile(name: name, phone: phone) }
    func updatePassword(_ password: String, old: String) async throws { try await inner.updatePassword(password, old: old) }
    func register(email: String, password: String, name: String) async throws -> AuthUser {
        remember(try await inner.register(email: email, password: password, name: name))
    }

    private func remember(_ user: AuthUser) -> AuthUser {
        session.set(userId: user.id, role: user.role?.rawValue)
        return user
    }
}

/// The composition root (§5.11, D14): builds the dependencies of one launch mode and owns the loading of `AppData`
/// (D5). `RootView` builds it once, injects `actions`, shows `rootActions`' alert and presentation, and calls
/// `loadAppData()` at start and `reloadIfChanged()` when the scene becomes active.
@MainActor
final class AppServices {
    #if DEBUG
    static let isDebugBuild = true
    #else
    static let isDebugBuild = false
    #endif

    private static let log = Logger(subsystem: "de.baupilot", category: "sync")

    let environment: AppEnvironment
    let actions: any AppActions
    /// The live actions; `nil` in demo mode. In probe mode `actions` wraps it.
    let rootActions: RootActions?
    /// The SwiftData store; `nil` in demo mode.
    let store: LocalStore?
    let scheduler: SyncScheduler?
    /// The gateway `AuthSelector` (or the probe) chose, before the sync session bridge.
    let selectedAuth: AuthGateway?
    let cameraPresenter: CameraPresenter?
    let documentPresenter: DocumentPresenter?
    let pendingReminder: PendingReminder
    /// True while the shown `AppData` comes from the bundled fixture because the live load threw (D5).
    private(set) var isShowingFallback = false
    #if DEBUG
    private(set) var probeActions: ProbeActions?
    #endif

    private let repository: BackendRepository?
    private let fallbackFixture: Data
    private var loadedVersion: Int64?

    init(
        environment: AppEnvironment,
        actions: any AppActions,
        rootActions: RootActions? = nil,
        repository: BackendRepository?,
        store: LocalStore? = nil,
        scheduler: SyncScheduler? = nil,
        selectedAuth: AuthGateway? = nil,
        cameraPresenter: CameraPresenter? = nil,
        documentPresenter: DocumentPresenter? = nil,
        pendingReminder: PendingReminder = PendingReminder(),
        fallbackFixture: Data
    ) {
        self.environment = environment
        self.actions = actions
        self.rootActions = rootActions
        self.repository = repository
        self.store = store
        self.scheduler = scheduler
        self.selectedAuth = selectedAuth
        self.cameraPresenter = cameraPresenter
        self.documentPresenter = documentPresenter
        self.pendingReminder = pendingReminder
        self.fallbackFixture = fallbackFixture
    }

    // MARK: - composition

    /// - Parameters:
    ///   - config: the backend ids; `Info.plist` of `bundle` when `nil`.
    ///   - filesRoot: where photos, documents and protocols go; `Application Support/Baupilot` for a live store on
    ///     disk, a fresh temporary folder otherwise.
    ///
    /// A store that cannot be opened is logged and the demo composition is returned, so the app never starts empty.
    static func make(
        _ env: AppEnvironment,
        bundle: Bundle = .main,
        config: BackendConfig? = nil,
        isDebug: Bool = AppServices.isDebugBuild,
        filesRoot: URL? = nil
    ) async -> AppServices {
        let fixture = bundledFixture(bundle)
        switch env {
        case .demo:
            return demo(fixture: fixture)
        case let .live(inMemory):
            let config = config ?? BackendConfig.fromInfoPlist(bundle)
            let built = await compose(
                env, fixture: fixture, config: config, isDebug: isDebug, inMemory: inMemory, filesRoot: filesRoot,
                n1: N1Content.bundled(bundle))
            return built ?? demo(fixture: fixture)
        case .probe:
            #if DEBUG
            let built = await compose(
                env, fixture: fixture, config: BackendConfig(projectId: nil, apnsProviderId: ""), isDebug: true,
                inMemory: true, filesRoot: filesRoot, n1: N1Content.bundled(bundle))
            return built ?? demo(fixture: fixture)
            #else
            return demo(fixture: fixture)
            #endif
        }
    }

    /// DEBUG probe: `-BaupilotRole <bauherr|architekt|handwerker>` signs the probe in with that role (RO-24 UI tests).
    private static var probeUser: AuthUser? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "BaupilotRole").flatMap(Role.init(rawValue:))
            .map { AuthUser(id: ProbeMembers.userId, role: $0) }
        #else
        nil
        #endif
    }

    private static func bundledFixture(_ bundle: Bundle) -> Data {
        guard let url = bundle.url(forResource: "baupilot", withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            log.error("The bundled fixture baupilot.json is missing")
            return Data()
        }
        return data
    }

    private static func demo(fixture: Data) -> AppServices {
        let reminder = AppDelegate.pendingReminder
        reminder.isDemo = true
        return AppServices(
            environment: .demo, actions: NoAppActions(), repository: try? MockRepository(data: fixture),
            pendingReminder: reminder, fallbackFixture: fixture)
    }

    private static func compose(
        _ env: AppEnvironment, fixture: Data, config: BackendConfig, isDebug: Bool, inMemory: Bool, filesRoot: URL?,
        n1: Data?
    ) async -> AppServices? {
        let isProbe = env == .probe
        let store: LocalStore
        let files: FileStore
        do {
            files = try makeFiles(inMemory: inMemory, filesRoot: filesRoot)
            let location = storeURL(inMemory: inMemory, files: files)
            // A `@ModelActor` created on the main actor runs on the main queue on iOS 17 (plan §8).
            store = try await Task.detached { try LocalStore.make(inMemory: inMemory, url: location) }.value
        } catch {
            log.error("The local store could not be opened: \(String(describing: error), privacy: .public)")
            return nil
        }
        // M10 (decision 3, 06.12.2026): with a backend no demo project is seeded; without a project the app shows the
        // empty state. Demo, probe and the UI tests' builds without a backend keep the fixture project.
        // docs/ux-review-3.md UX3-12 (UI tests): `-BaupilotNoProject` starts the probe signed in without any project.
        let seedsDemo = (config.projectId == nil || isProbe) && !(isProbe && ProcessInfo.processInfo.arguments.contains("-BaupilotNoProject"))
        do {
            if seedsDemo { try await store.seedIfNeeded(fixture: fixture) }
        } catch {
            log.error("Seeding the store failed: \(String(describing: error), privacy: .public)")
        }

        #if DEBUG
        // UI tests: a created project beside the demo one (creating one in the app needs the server).
        if isProbe, ProcessInfo.processInfo.arguments.contains("-BaupilotOwnProject") {
            try? await LocalProjects(store: store, stamps: await stampClock(store), fixture: fixture).create(
                projectId: "own", project: NewProject(
                    name: "Haus Lindenweg", address: "Lindenweg 3, 12345 Musterstadt", constructionStart: "01.01.2027",
                    // docs/ux-review-4.md UX4-A (UI tests): `-BaupilotPrefab` makes it a Fertighaus.
                    construction: ProcessInfo.processInfo.arguments.contains("-BaupilotPrefab") ? HausPlan.prefabConstruction : "Massiv"),
                userId: nil, role: nil)
        }
        #endif

        // M9 F1: the DEBUG test modes (probe and the in-memory store of the UI tests) keep the design day 18.12.2026,
        // 10:00 Berlin, so due texts, late defects and deadline chips match the fixture whatever the simulator's date.
        let clock: @Sendable () -> Date
        if isProbe || inMemory {
            clock = { Date(timeIntervalSince1970: 1_797_584_400) }
        } else {
            clock = { Date() }
        }
        // M10 N1 (I-D32): the live app lays the provisional inspection content over the fixture; demo and snapshots do not.
        // OB-35b/e: the probe and the UI tests start without the card flags and drafts of an earlier run.
        let repository = LocalRepository(
            store: store, fixture: fixture, clock: clock, avatarURL: files.avatarURL, n1: n1, files: files,
            hausPrefs: isProbe || inMemory ? .probe(keep: ProcessInfo.processInfo.arguments.contains("-BaupilotKeepHausPrefs")) : .shared)
        let stamps = await stampClock(store)
        let configured = config.projectId != nil && !isProbe
        let urlSession = AppwriteHTTP.makeSession()
        let http = AppwriteHTTP(config: config, session: urlSession, cookies: KeychainCookieStore())
        let gateway: RemoteGateway? = configured ? AppwriteGateway(http: http) : nil
        let session = SessionState()
        let selected: AuthGateway = isProbe
            ? DemoAuth(cached: probeUser)
            : AuthSelector.select(config: config, isDebug: isDebug, state: store, session: urlSession)
        if let cached = await selected.cachedUser() { session.set(userId: cached.id, role: cached.role?.rawValue) }
        let engine = SyncEngine(
            store: store, gateway: gateway, session: session, clock: stamps, files: files, queries: PullQuery())
        let scheduler = SyncScheduler(engine: engine, path: SystemNetworkPath(), sleeper: TaskSleeper(), polls: configured)
        let push: PushRegistrar = configured
            ? AppwritePushRegistrar(http: http, state: LocalStorePushState(store: store), providerId: config.apnsProviderId)
            : NoPushRegistrar()

        let local = LocalCaptureRepository(
            store: store, files: files, stamps: stamps, now: clock, fixture: fixture)
        let camera: CameraPresenter?
        let documents: DocumentPresenter?
        let photoSource: PhotoSource
        let documentSource: DocumentSource
        #if DEBUG
        let tap = ProbeCaptureTap(inner: local)
        let capture: CaptureRepository = isProbe ? tap : local
        #else
        let capture: CaptureRepository = local
        #endif
        if isProbe {
            camera = nil
            documents = nil
            #if DEBUG
            photoSource = ProbePhotoSource()
            documentSource = ProbeDocumentSource()
            #else
            photoSource = CameraPresenter()
            documentSource = DocumentPresenter()
            #endif
        } else {
            let cameraPresenter = CameraPresenter()
            let documentPresenter = DocumentPresenter()
            camera = cameraPresenter
            documents = documentPresenter
            photoSource = cameraPresenter
            documentSource = documentPresenter
        }

        let rootActions = RootActions(
            auth: SessionBridgingAuth(inner: selected, session: session), capture: capture, sync: scheduler,
            push: push, photos: photoSource, documents: documentSource, haptics: SystemHaptics(), files: files,
            clock: clock, presenter: WebAuthPresenter(anchor: keyWindow),
            project: { try await repository.project() },
            requeueParked: { try await store.requeueParked() },
            registerForPush: configured ? registerForPush : nil)
        rootActions.repository = repository
        rootActions.pdfs = PdfCache(store: store, files: files, remote: gateway)
        rootActions.resetURL = config.resetURL
        rootActions.verifyURL = config.verifyURL
        rootActions.inviteURL = config.inviteURL
        rootActions.projects = configured ? ProjectService(http: http) : NoProjectService()
        #if DEBUG
        if isProbe, let members = ProbeMembers.fromDefaults() { rootActions.projects = members }
        #endif
        rootActions.projectStore = LocalProjects(store: store, stamps: stamps, fixture: fixture)
        // M9 W3: the UI tests' in-memory store plans no notification (no permission prompt in the run).
        if inMemory { rootActions.scheduleReminder = { _, _, _ in } }
        rootActions.outboxCount = { (try? await store.outbox().count) ?? 0 }
        // docs/ux-review-feedback.md FB-17: only with a backend. The UI tests' probe asks for it with
        // `-BaupilotSyncStatus` (and `-BaupilotOffline` for a device without network).
        let arguments = ProcessInfo.processInfo.arguments
        if configured || (isProbe && arguments.contains("-BaupilotSyncStatus")) {
            let network = NetworkState()
            let offline = isProbe && arguments.contains("-BaupilotOffline")
            rootActions.syncSource = {
                SyncStatus(
                    offline: offline || !network.online, pending: (try? await store.pendingCount()) ?? 0,
                    lastSyncAt: await store.lastSyncAt(), failed: (try? await store.failedCount()) ?? 0)
            }
            // ES-9: „Erneut senden“ queues the failed entries again; the caller asks for a sync.
            rootActions.requeueFailed = { try? await store.requeueFailed() }
        }
        rootActions.wipe = {
            try await store.wipe(fixture: seedsDemo ? fixture : nil)
            files.deleteAll()
        }

        let reminder = AppDelegate.pendingReminder
        reminder.isDemo = false
        AppDelegate.registrar = push
        AppDelegate.scheduler = scheduler

        var actions: any AppActions = rootActions
        #if DEBUG
        var probe: ProbeActions?
        if isProbe {
            let wrapped = ProbeActions(inner: rootActions, tap: tap)
            probe = wrapped
            actions = wrapped
        }
        #endif
        let services = AppServices(
            environment: env, actions: actions, rootActions: rootActions, repository: repository, store: store,
            scheduler: scheduler, selectedAuth: selected, cameraPresenter: camera, documentPresenter: documents,
            pendingReminder: reminder, fallbackFixture: fixture)
        #if DEBUG
        services.probeActions = probe
        #endif
        return services
    }

    /// D27: the SQLite store sits inside the file root, which is excluded from backup, never at SwiftData's default
    /// location. `nil` for an in-memory store.
    static func storeURL(inMemory: Bool, files: FileStore) -> URL? {
        inMemory ? nil : files.root.appendingPathComponent("store.sqlite", isDirectory: false)
    }

    private static func makeFiles(inMemory: Bool, filesRoot: URL?) throws -> FileStore {
        if let filesRoot {
            let files = FileStore(root: filesRoot)
            try files.prepareRoot()
            return files
        }
        if inMemory {
            let files = FileStore(
                root: FileManager.default.temporaryDirectory.appendingPathComponent("baupilot-\(UUID().uuidString)"))
            try files.prepareRoot()
            return files
        }
        return try FileStore.live()
    }

    /// The device id is made once and kept; the clock starts past every stamp the store has seen.
    private static func stampClock(_ store: LocalStore) async -> StampClock {
        var deviceId = await store.state(StateKey.deviceId)
        if deviceId == nil {
            let made = UUID().uuidString.lowercased()
            do { try await store.setState(StateKey.deviceId, made) } catch {
                log.warning("The device id could not be stored: \(String(describing: error), privacy: .public)")
            }
            deviceId = made
        }
        let maxSeen = await store.state(StateKey.maxSeenAt)
        let last = await store.state(StateKey.lastStamp)
        return StampClock(
            deviceId: deviceId ?? "", now: { Date() }, maxSeen: Int64(maxSeen ?? "") ?? 0,
            last: Int64(last ?? "") ?? 0)
    }

    @MainActor
    private static func keyWindow() -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first ?? ASPresentationAnchor()
    }

    @MainActor
    private static func registerForPush() async {
        let granted = (try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        if granted { UIApplication.shared.registerForRemoteNotifications() }
    }

    // MARK: - session

    /// D17: a live launch with a cached user starts logged in, so the app works offline after a relaunch. Starts the
    /// scheduler (and with it the network monitor), registers for push and schedules the background refresh. Returns
    /// whether a session was resumed; `RootView` then navigates past the login. Demo, probe and a build without a
    /// cached user return `false`.
    func resumeSession() async -> Bool {
        guard case .live = environment, let rootActions, let selectedAuth, let scheduler,
              await selectedAuth.cachedUser() != nil else { return false }
        await rootActions.resumeSession()
        await scheduler.scheduleBackgroundRefresh()
        return true
    }

    // MARK: - loading (D5)

    /// The first load. A throwing live load is logged and the bundled fixture is loaded instead, so the root is never
    /// empty; `nil` only when the fixture does not load either.
    func loadAppData() async -> AppData? {
        let version = await store?.dataVersion()
        if let repository {
            do {
                let data = try await liveData(repository)
                return shown(data, version: version, fallback: false)
            } catch {
                Self.log.error("The first load failed: \(String(describing: error), privacy: .public)")
            }
        }
        do {
            let data = try await AppData.load(from: MockRepository(data: fallbackFixture))
            return shown(data, version: version, fallback: true)
        } catch {
            Self.log.error("The bundled fixture failed to load: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    /// For `scenePhase == .active`: loads again only when `LocalStore.dataVersion` changed since the last load and
    /// returns the new data. The old data stays visible meanwhile, and after a failed load (`nil`).
    func reloadIfChanged() async -> AppData? {
        guard let store, let repository else { return nil }
        let version = await store.dataVersion()
        guard version != loadedVersion else { return nil }
        do {
            let data = try await liveData(repository)
            return shown(data, version: version, fallback: false)
        } catch {
            Self.log.warning("The reload failed, keeping the shown data: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    /// M10 A-P10: without a project the fixture fills the screens behind the empty state (`AppData.noProject`).
    private func liveData(_ repository: BackendRepository) async throws -> AppData {
        if let store, try await store.activeProjectId() == nil {
            var data = try await AppData.load(from: MockRepository(data: fallbackFixture))
            data.noProject = true
            return data
        }
        return try await AppData.load(from: repository)
    }

    private func shown(_ data: AppData, version: Int64?, fallback: Bool) -> AppData {
        loadedVersion = version
        isShowingFallback = fallback
        rootActions?.data = data
        return data
    }
}
