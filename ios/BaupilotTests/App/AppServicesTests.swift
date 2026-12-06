import XCTest
@testable import Baupilot

@MainActor
final class AppServicesTests: XCTestCase {
    private var roots: [URL] = []

    override func tearDown() async throws {
        for root in roots { try? FileManager.default.removeItem(at: root) }
        roots = []
    }

    // MARK: - helpers

    private func tempRoot() -> URL {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("appservices-\(UUID().uuidString)")
        roots.append(root)
        return root
    }

    private func fixtureData() throws -> Data {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json"))
        return try Data(contentsOf: url)
    }

    private func live(
        config: BackendConfig = BackendConfig(projectId: nil, apnsProviderId: "apns"), isDebug: Bool = true
    ) async -> AppServices {
        await AppServices.make(
            .live(inMemory: true), config: config, isDebug: isDebug, filesRoot: tempRoot())
    }

    // MARK: - composition

    func testDemoHasNoStoreNoSyncAndNoAppActions() async throws {
        let services = await AppServices.make(.demo)
        XCTAssertEqual(services.environment, .demo)
        XCTAssertNil(services.store)
        XCTAssertNil(services.scheduler)
        XCTAssertNil(services.rootActions)
        XCTAssertTrue(services.actions is NoAppActions)
        let data = await services.loadAppData()
        XCTAssertNotNil(data)
        XCTAssertFalse(services.isShowingFallback)
        let reloaded = await services.reloadIfChanged()
        XCTAssertNil(reloaded)
    }

    func testLiveComposesStoreSchedulerAndRootActions() async throws {
        let services = await live()
        XCTAssertEqual(services.environment, .live(inMemory: true))
        XCTAssertNotNil(services.store)
        XCTAssertNotNil(services.scheduler)
        XCTAssertNotNil(services.rootActions)
        XCTAssertTrue(services.actions is RootActions)
        XCTAssertNotNil(services.cameraPresenter)
        XCTAssertNotNil(services.documentPresenter)
    }

    func testLiveAuthFollowsAuthSelector() async throws {
        let unconfiguredDebug = await live(isDebug: true)
        XCTAssertTrue(unconfiguredDebug.selectedAuth is DemoAuth)
        let unconfiguredRelease = await live(isDebug: false)
        XCTAssertTrue(unconfiguredRelease.selectedAuth is UnconfiguredAuth)
        let configured = await live(config: BackendConfig(projectId: "p1", apnsProviderId: "apns"), isDebug: false)
        XCTAssertTrue(configured.selectedAuth is AppwriteAuth)
    }

    func testLiveLoginReachesTheSelectedAuth() async throws {
        let services = await live(isDebug: true)
        let rootActions = try XCTUnwrap(services.rootActions)
        let ok = await rootActions.logIn(email: "a@b.c", password: "x")
        XCTAssertTrue(ok)
        let refused = await live(isDebug: false)
        let blocked = try await XCTUnwrap(refused.rootActions).logIn(email: "a@b.c", password: "x")
        XCTAssertFalse(blocked)
    }

    func testNoSessionIsResumedWithoutACachedUser() async throws {
        let demo = await AppServices.make(.demo)
        let demoResumed = await demo.resumeSession()
        XCTAssertFalse(demoResumed)

        let services = await live()
        let fresh = await services.resumeSession()
        XCTAssertFalse(fresh, "no cached user: the login screen stays")
    }

    func testTheLiveStoreSitsInsideTheFileRootThatIsExcludedFromBackup() throws {
        let files = FileStore(root: tempRoot())
        let url = try XCTUnwrap(AppServices.storeURL(inMemory: false, files: files))
        XCTAssertEqual(url.deletingLastPathComponent().path, files.root.path)
        XCTAssertEqual(url.lastPathComponent, "store.sqlite")
        XCTAssertNil(AppServices.storeURL(inMemory: true, files: files))
    }

    func testTheAppwriteSessionHasNoCookieJar() {
        let configuration = AppwriteHTTP.makeSession().configuration
        XCTAssertNil(configuration.httpCookieStorage)
        XCTAssertFalse(configuration.httpShouldSetCookies)
        XCTAssertNil(configuration.urlCache)
    }

    // MARK: - loading

    func testLiveFirstLoadReadsTheSeededStoreAndSetsActionsData() async throws {
        let services = await live()
        let data = await services.loadAppData()
        XCTAssertNotNil(data)
        XCTAssertFalse(services.isShowingFallback)
        XCTAssertNotNil(services.rootActions?.data)
    }

    func testReloadHappensOnlyWhenTheDataVersionChanged() async throws {
        let services = await live()
        _ = await services.loadAppData()
        let unchanged = await services.reloadIfChanged()
        XCTAssertNil(unchanged)
        let store = try XCTUnwrap(services.store)
        let version = await store.dataVersion()
        try await store.setState(StateKey.dataVersion, String(version + 1))
        let changed = await services.reloadIfChanged()
        XCTAssertNotNil(changed)
        let again = await services.reloadIfChanged()
        XCTAssertNil(again)
    }

    func testFirstLoadFallsBackToFixture() async throws {
        let fixture = try fixtureData()
        guard case var .object(root) = try WireJSON(data: fixture) else { return XCTFail("fixture is no object") }
        root.removeValue(forKey: "project")
        let broken = WireJSON.object(root).data()
        let store = try LocalStore.make(inMemory: true, url: nil)
        // A seeded project: without one the app shows the empty state from the fixture instead (decision 3).
        try await store.seedIfNeeded(fixture: fixture)
        let services = AppServices(
            environment: .live(inMemory: true), actions: NoAppActions(),
            repository: LocalRepository(store: store, fixture: broken), store: store, fallbackFixture: fixture)
        let data = await services.loadAppData()
        XCTAssertNotNil(data)
        XCTAssertTrue(services.isShowingFallback)
    }

    func testReloadThatThrowsReturnsNothing() async throws {
        let fixture = try fixtureData()
        let store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: fixture)
        let services = AppServices(
            environment: .live(inMemory: true), actions: NoAppActions(),
            repository: LocalRepository(store: store, fixture: Data("{}".utf8)), store: store,
            fallbackFixture: fixture)
        let first = await services.loadAppData()
        XCTAssertNotNil(first)
        XCTAssertTrue(services.isShowingFallback)
        try await store.setState(StateKey.dataVersion, "99")
        let reloaded = await services.reloadIfChanged()
        XCTAssertNil(reloaded)
        XCTAssertTrue(services.isShowingFallback)
    }

    // MARK: - probe

    #if DEBUG
    func testProbeComposesProbeActionsAndLogsAnOutcome() async throws {
        let services = await AppServices.make(.probe, filesRoot: tempRoot())
        XCTAssertNotNil(services.store)
        XCTAssertTrue(services.actions is ProbeActions)
        let probe = try XCTUnwrap(services.probeActions)
        let data = await services.loadAppData()
        XCTAssertNotNil(data)
        let logged = await probe.logIn(email: "a@b.c", password: "x")
        XCTAssertTrue(logged)
        XCTAssertTrue(probe.probeLog.contains("login ok"), probe.probeLog)
    }

    func testProbeActionsLogsStepPhotoAndImportOutcomes() async throws {
        let services = await AppServices.make(.probe, filesRoot: tempRoot())
        let probe = try XCTUnwrap(services.probeActions)
        _ = await services.loadAppData()
        let route = AppRoute.inspectionStep(tradeId: "windows", elementId: "F8", step: 3)
        await probe.recordStep(route: route, part: nil, status: .ok, values: [:])
        XCTAssertTrue(probe.probeLog.contains("step windows/element/F8/step/3 ok"), probe.probeLog)
        await probe.capturePhoto(route: route, part: nil)
        XCTAssertTrue(probe.probeLog.contains("photo windows/element/F8/step/3 ph_"), probe.probeLog)
        await probe.importDocument(tradeId: nil, kind: "plan")
        XCTAssertTrue(probe.probeLog.contains("import dc_"), probe.probeLog)
        XCTAssertTrue(probe.probeLog.contains(" plan"), probe.probeLog)
    }
    #endif
}
