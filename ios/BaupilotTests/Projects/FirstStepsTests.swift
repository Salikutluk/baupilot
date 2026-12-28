import XCTest
@testable import Baupilot

/// docs/ux-review-2-erster-start.md ES-2–ES-4: „Erste Schritte“ from the project's data and the device's state, and the
/// Zeitplan card beside them.
final class FirstStepsTests: XCTestCase {
    private var store: LocalStore!
    private var projects: LocalProjects!
    private var repository: LocalRepository!
    private var prefs: HausPrefs!
    private var stamps: StampClock!
    private let now = Date(timeIntervalSince1970: 1_797_584_400)

    override func setUp() async throws {
        let data = try Data(contentsOf: XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json")))
        store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: data)
        stamps = StampClock(deviceId: "device", now: { [now] in now }, maxSeen: 0, last: 0)
        prefs = HausPrefs.volatile("de.baupilot.test.firststeps")
        repository = LocalRepository(store: store, fixture: data, clock: { [now] in now }, hausPrefs: prefs)
        projects = LocalProjects(store: store, stamps: stamps, fixture: data)
        try await projects.create(
            projectId: "pnew", project: NewProject(name: "Haus", address: "Weg 1", constructionStart: "März 2026", construction: "Massiv"),
            userId: "user", role: "bauherr")
    }

    func testOnlyAProjectCreatedOnThisDeviceShowsTheSteps() async {
        let none = await repository.firstSteps()
        XCTAssertNil(none, "older, joined or second-device projects have no local state")
        prefs.setFirstSteps(.open, projectId: "pnew")
        let fresh = await repository.firstSteps()
        XCTAssertEqual(fresh?.done, [false, false, false, false])
    }

    func testEachStepIsDoneByItsDataAndAllFourEndTheCardForGood() async throws {
        prefs.setFirstSteps(.open, projectId: "pnew")
        _ = try await projects.applyHausPlan(projectId: "pnew", answers: HausCopy.sampleAnswers)
        var steps = await repository.firstSteps()
        XCTAssertEqual(steps?.done, [true, false, false, false])
        try await projects.addFirm(projectId: "pnew", name: "Bau GmbH", email: "", phone: "", contact: "", tradeId: "shell")
        steps = await repository.firstSteps()
        XCTAssertEqual(steps?.done, [true, true, false, false])
        XCTAssertEqual(steps?.firmTrades, ["shell"])
        prefs.markInvited("pnew")
        steps = await repository.firstSteps()
        XCTAssertEqual(steps?.done, [true, true, true, false])
        try await store.captureChanges(
            projectId: "pnew", [(.documents, "doc1", ["title": .string("Plan")], false)], stamp: await stamps.next(), hook: nil)
        let done = await repository.firstSteps()
        XCTAssertNil(done)
        XCTAssertEqual(prefs.firstSteps("pnew"), .done)
        // „done“ stays even when the data would open a step again (ES-3).
        prefs.save(nil, projectId: "pnew")
        let still = await repository.firstSteps()
        XCTAssertNil(still, "done stays done")
    }

    func testHiddenStepsStayAway() async {
        prefs.setFirstSteps(.hidden, projectId: "pnew")
        let hidden = await repository.firstSteps()
        XCTAssertNil(hidden)
    }

    /// ES-4: the card shows while `basement` is empty and no „Nicht mehr anzeigen“ was chosen.
    func testTheZeitplanCardFollowsTheBasementAndTheLocalFlag() async throws {
        let open = await repository.hausCard()
        XCTAssertTrue(open)
        _ = try await projects.applyHausPlan(projectId: "pnew", answers: HausCopy.sampleAnswers)
        let applied = await repository.hausCard()
        XCTAssertFalse(applied)
    }

    func testTheDemoProjectHasNoSteps() async throws {
        let data = try Data(contentsOf: XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json")))
        let demoStore = try LocalStore.make(inMemory: true, url: nil)
        try await demoStore.seedIfNeeded(fixture: data)
        let demo = LocalRepository(store: demoStore, fixture: data, clock: { [now] in now }, hausPrefs: prefs)
        let steps = await demo.firstSteps()
        XCTAssertNil(steps)
    }
}
