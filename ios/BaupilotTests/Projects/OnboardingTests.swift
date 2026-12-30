import XCTest
@testable import Baupilot

/// docs/ux-review-onboarding.md (OB-35 … OB-41): question 6, the editable preview with months, protected trades on a
/// second „Zeitplan übernehmen“, the optional cost line, the Zeitplan card and the draft of the questions.
final class OnboardingTests: XCTestCase {
    private var store: LocalStore!
    private var projects: LocalProjects!
    private var repository: LocalRepository!
    private var prefs: HausPrefs!
    private var data: Data!
    private let now = Date(timeIntervalSince1970: 1_797_584_400)
    private let suite = "de.baupilot.tests.onboarding"

    override func setUp() async throws {
        data = try Data(contentsOf: XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json")))
        store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: data)
        let stamps = StampClock(deviceId: "device", now: { [now] in now }, maxSeen: 0, last: 0)
        prefs = HausPrefs.volatile(suite)
        repository = LocalRepository(store: store, fixture: data, clock: { [now] in now }, hausPrefs: prefs)
        projects = LocalProjects(store: store, stamps: stamps, fixture: data)
        try await projects.create(
            projectId: "pnew", project: NewProject(name: "Haus", address: "Weg 1", constructionStart: "März 2027", construction: "Massiv"),
            userId: "user", role: "bauherr")
    }

    override func tearDown() {
        UserDefaults().removePersistentDomain(forName: suite)
    }

    private func plan(_ answers: HausAnswers, protected: [String: String] = [:], trades: [PlanTrade] = HausPlan.standard) -> HausPlan {
        HausPlan.make(answers, trades: trades, protected: protected, startMonth: HausCopy.sampleStart)
    }

    private func entry(_ plan: HausPlan, _ name: String) throws -> HausPlan.Entry {
        try XCTUnwrap(plan.entries.first { $0.name == name }, name)
    }

    private func trade(_ name: String) async throws -> Trade {
        let found = try await repository.trades().first { $0.name == name }
        return try XCTUnwrap(found, name)
    }

    // MARK: - OB-36 „Wie weit sind Sie?“ (question 8 since FE-1/FE-2)

    func testTheProgressQuestionIsLastAndAlwaysAnswered() {
        XCTAssertEqual(HausAnswers(basement: 0).questions.count, 7)
        XCTAssertEqual(HausAnswers(basement: 1).questions.count, 8)
        XCTAssertEqual(HausAnswers().questions.last, 8)
        XCTAssertEqual(HausAnswers().answer(8), 0)
        XCTAssertEqual(HausCopy.questions[7].title, "Wie weit sind Sie?")
        XCTAssertEqual(HausCopy.questions[7].options.map(\.0), ["Wir haben noch nicht begonnen"])
        XCTAssertEqual(HausCopy.runningHeader, "Aktuell läuft:")
    }

    func testTheRunningTradeIsTheFirstOpenOne() {
        let plan = HausCopy.samplePlan
        var answers = HausCopy.sampleAnswers
        XCTAssertEqual(plan.firstOpen(answers, done: []).map { plan.entries[$0].name }, "Rohbau")
        answers.progress = "Elektro"
        XCTAssertEqual(plan.running(answers).map { plan.entries[$0].name }, "Elektro")
        XCTAssertEqual(plan.firstOpen(answers, done: []).map { plan.entries[$0].name }, "Elektro")
        // An optional trade is never the first open one without question 6; all done: none.
        XCTAssertEqual(plan.firstOpen(HausAnswers(), done: ["shell", "carpentry", "roofing"]).map { plan.entries[$0].name }, "Fenster & Türen")
        let done = Set(plan.entries.compactMap(\.id))
        let allNew = HausPlan(entries: plan.entries.filter { $0.id != nil }, removed: [], startMonth: nil)
        XCTAssertNil(allNew.firstOpen(HausAnswers(), done: done))
        answers.progress = "Garage"
        XCTAssertNil(plan.running(answers))
    }

    func testApplyingWithARunningTradeMarksTheEarlierOnesDoneAndKeepsTheirDates() async throws {
        var answers = HausCopy.sampleAnswers
        answers.progress = "Dachdecker"
        let before = try await trade("Rohbau")
        let applied = try await projects.applyHausPlan(projectId: "pnew", answers: answers)
        XCTAssertEqual(applied?.firstOpen, HausApplied.Open(id: "roofing", name: "Dachdecker"))
        let trades = try await repository.trades()
        XCTAssertEqual(trades.filter { $0.scheduleState == PlanShift.done }.map(\.name), ["Rohbau", "Zimmerer"])
        let roofer = try await trade("Dachdecker").scheduleState
        XCTAssertEqual(roofer, "running")
        let windows = try await trade("Fenster & Türen").scheduleState
        XCTAssertEqual(windows, "planned")
        // Termine bleiben: the window is the plan's (shifted by the removed Erdarbeiten), no end date was set.
        let shell = try await trade("Rohbau")
        XCTAssertEqual(shell.window, Trade.Window(startMonth: before.window.startMonth - 1.5, endMonth: before.window.endMonth - 1.5))
        let dates = try await projects.tradeDates(projectId: "pnew", tradeId: "shell")
        XCTAssertNil(dates?.end)
        let project = try await repository.project()
        XCTAssertEqual(project.phase.tradeId, "roofing")
        XCTAssertEqual(project.phase.current, 3)
    }

    func testADoneTradeIsNeverReopened() async throws {
        _ = try await projects.markTradeDone(projectId: "pnew", tradeId: "windows", today: now)
        let applied = try await projects.applyHausPlan(projectId: "pnew", answers: HausCopy.sampleAnswers)
        XCTAssertEqual(applied?.firstOpen?.id, "shell")
        let windowsAfter = try await trade("Fenster & Türen").scheduleState
        XCTAssertEqual(windowsAfter, PlanShift.done)
    }

    // MARK: - OB-38 months

    func testTheMonthsOfARow() {
        let start = RealProject.month("März 2027")
        let plan = HausPlan(entries: [], removed: [], startMonth: start)
        func label(_ a: Double, _ b: Double) -> String {
            plan.label(HausPlan.Entry(id: nil, name: "x", window: Trade.Window(startMonth: a, endMonth: b), optional: false))
        }
        XCTAssertEqual(label(0, 2), "Mär – Apr 2027")
        XCTAssertEqual(label(0, 1), "Mär 2027")
        XCTAssertEqual(label(0.2, 0.9), "Mär 2027")
        XCTAssertEqual(label(9, 11), "Dez 2027 – Jan 2028")
        XCTAssertEqual(label(0, 6.5), "Mär – Sep 2027")
        let samples = HausCopy.samplePlan
        XCTAssertEqual(samples.entries.map(samples.label), [
            "Mär – Sep 2027", "Sep – Okt 2027", "Okt 2027", "Nov 2027", "Okt – Nov 2027", "Nov 2027 – Jan 2028",
            "Dez 2027 – Jan 2028", "Jan – Feb 2028", "Feb – Mär 2028", "Feb – Apr 2028", "Apr – Mai 2028", "Mai – Jul 2028",
        ])
        XCTAssertEqual(samples.lastEnd, "Letztes Gewerk endet voraussichtlich Juli 2028")
        XCTAssertFalse((samples.lastEnd ?? "").contains("Einzug"))
    }

    func testWithoutABaubeginnTheRowsShowDurations() throws {
        let plan = HausPlan.make(HausCopy.sampleAnswers, trades: HausPlan.standard)
        XCTAssertNil(plan.lastEnd)
        XCTAssertEqual(plan.label(try entry(plan, "Rohbau")), "7 Monate")
        XCTAssertEqual(plan.label(try entry(plan, "Photovoltaik")), "1 Monat")
        XCTAssertEqual(plan.label(try entry(plan, "Fenster & Türen")), "1 Monat")
        XCTAssertEqual(HausCopy.noStart, "Mit einem Baubeginn zeigen wir hier Monate statt Dauern.")
    }

    func testThePreviewReadsTheProjectsBaubeginn() async throws {
        let plan = try await projects.hausPlan(projectId: "pnew", answers: HausCopy.sampleAnswers)
        XCTAssertEqual(plan, HausCopy.samplePlan)
    }

    // MARK: - OB-39 choices

    func testAChoiceBeatsTheAnswerAndSurvivesChangedAnswers() throws {
        var answers = HausCopy.sampleAnswers
        answers.overrides = ["bodenleger": .fixed, "zimmerer": .optional, "erdarbeiten": .fixed, "elektro": .excluded]
        var plan = plan(answers)
        XCTAssertFalse(try entry(plan, "Bodenleger").optional)
        XCTAssertTrue(try entry(plan, "Zimmerer").optional)
        XCTAssertEqual(plan.entries.first?.name, "Erdarbeiten")
        XCTAssertEqual(plan.removed, [HausPlan.Removed(id: "electrical", name: "Elektro", reason: "nicht geplant")])
        // „Nicht einplanen“ moves nothing: Sanitär & Heizung keeps the months it has with Elektro in the plan.
        var withElectrical = answers
        withElectrical.overrides["elektro"] = nil
        XCTAssertEqual(try entry(plan, "Sanitär & Heizung").window, try entry(self.plan(withElectrical), "Sanitär & Heizung").window)
        // Back to question 3: Flachdach would remove the Zimmerer, the choice keeps it.
        answers.roof = 1
        plan = self.plan(answers)
        XCTAssertTrue(try entry(plan, "Zimmerer").optional)
        // A trade that leaves the plan takes its choice with it: Bodenleger „Nein“.
        answers.extras[1] = 2
        plan = self.plan(answers)
        XCTAssertNil(plan.entries.first { $0.name == "Bodenleger" })
        XCTAssertFalse(plan.removed.contains { $0.name == "Bodenleger" })
    }

    func testANewTradeLeftOutIsListedSoItCanComeBack() throws {
        var answers = HausCopy.sampleAnswers
        answers.overrides = ["photovoltaik": .excluded]
        let out = plan(answers)
        XCTAssertNil(out.entries.first { $0.name == "Photovoltaik" })
        XCTAssertEqual(out.removed.last, HausPlan.Removed(id: nil, name: "Photovoltaik", reason: "nicht geplant"))
        answers.overrides = ["photovoltaik": .fixed]
        XCTAssertFalse(try entry(plan(answers), "Photovoltaik").optional)
    }

    func testAnAddedTradeGoesToItsStandardPlaceElseToTheEnd() throws {
        var answers = HausCopy.sampleAnswers
        answers.added = ["Treppe", "Gerüstbau"]
        let plan = plan(answers)
        let names = plan.entries.map(\.name)
        XCTAssertEqual(names[names.firstIndex(of: "Estrich")! + 1], "Treppe")
        XCTAssertEqual(names.last, "Gerüstbau")
        let scaffold = try entry(plan, "Gerüstbau")
        XCTAssertEqual(scaffold.window, Trade.Window(startMonth: 16.5, endMonth: 17.5))
        XCTAssertFalse(scaffold.optional)
        // A standard trade the project lacks comes back at its place.
        let noRoofer = HausPlan.standard.filter { $0.id != "carpentry" }
        var flat = HausAnswers(basement: 0, roof: 0, pv: 1)
        flat.added = []
        XCTAssertEqual(self.plan(flat, trades: noRoofer).entries.map(\.name)[2], "Zimmerer")
    }

    // MARK: - OB-35d protected trades

    func testAProtectedTradeStaysWithItsHintAndMovesNothing() throws {
        let hint = HausProtection.offers.hint
        let plan = plan(HausCopy.sampleAnswers, protected: ["earthworks": hint])
        let earthworks = try entry(plan, "Erdarbeiten")
        XCTAssertEqual(earthworks.protectedReason, "bleibt, weil bereits Angebote vorliegen")
        XCTAssertEqual(earthworks.window, Trade.Window(startMonth: 0, endMonth: 1.5))
        XCTAssertTrue(plan.removed.isEmpty)
        XCTAssertEqual(try entry(plan, "Rohbau").window, Trade.Window(startMonth: 1.5, endMonth: 8))
        // A protected trade is not switched to optional either, and a later removal does not move it.
        var open = HausAnswers(basement: 2, earthworks: 2, roof: 1, pv: 1)
        open.extras = [0, 2, 2, 2, 2]
        let kept = self.plan(open, protected: ["earthworks": hint, "windows": HausProtection.done.hint])
        XCTAssertFalse(try entry(kept, "Erdarbeiten").optional)
        XCTAssertEqual(try entry(kept, "Fenster & Türen").window, Trade.Window(startMonth: 9.4, endMonth: 10))
        XCTAssertEqual(try entry(kept, "Elektro").window.startMonth, 10.1 - 0.9, accuracy: 1e-9)
    }

    func testTheFirstReasonInTheSpecsOrder() {
        XCTAssertEqual(HausProtection.hint([.documents, .offers, .payments]), "bleibt, weil bereits Angebote vorliegen")
        XCTAssertEqual(HausProtection.hint([.firm, .done]), "bleibt, weil es erledigt ist")
        XCTAssertEqual(HausProtection.hint([.inspections, .documents]), "bleibt, weil Prüfungen erfasst sind")
        XCTAssertEqual(HausProtection.hint([.documents]), "bleibt, weil Dokumente vorliegen")
        XCTAssertEqual(HausProtection.firm.hint, "bleibt, weil eine Firma beauftragt ist")
        XCTAssertEqual(HausProtection.payments.hint, "bleibt, weil Zahlungen erfasst sind")
        XCTAssertNil(HausProtection.hint([]))
    }

    func testTheStoreFindsTheTradesWithData() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let capture = LocalCaptureRepository(
            store: store, files: FileStore(root: root),
            stamps: StampClock(deviceId: "device", now: { [now] in now }, maxSeen: 0, last: 10), now: { [now] in now }, fixture: data)
        let offer = try await capture.importDocument(
            projectId: "pnew", tradeId: nil, kind: "offer", fileName: "a.pdf", data: Data("%PDF-1.4".utf8))
        try await capture.saveDocumentDetails(
            projectId: "pnew", documentId: offer,
            details: DocumentDetails(kind: "offer", tradeId: "earthworks", firm: "Erdbau", amount: "4.000 €"), withOffer: true)
        let plan = try await capture.importDocument(
            projectId: "pnew", tradeId: "tiles", kind: "plan", fileName: "b.pdf", data: Data("%PDF-1.4".utf8))
        _ = plan
        try await projects.addFirm(projectId: "pnew", name: "Dach", email: "", phone: "", contact: "", tradeId: "carpentry")
        _ = try await projects.markTradeDone(projectId: "pnew", tradeId: "shell", today: now)
        _ = try await projects.saveExpense(
            projectId: "pnew", expense: ExpenseRecord(id: "", title: "Erde", vendor: nil, amountCents: 100, date: "2026-12-01", tradeId: "landscaping"),
            userId: "user")
        let reasons = try await store.protectedTrades(projectId: "pnew")
        XCTAssertEqual(reasons, [
            "earthworks": "bleibt, weil bereits Angebote vorliegen", "tiles": "bleibt, weil Dokumente vorliegen",
            "carpentry": "bleibt, weil eine Firma beauftragt ist", "shell": "bleibt, weil es erledigt ist",
            "landscaping": "bleibt, weil Zahlungen erfasst sind",
        ])
    }

    func testApplyingAgainKeepsTradesWithDataAndRestoresWhatIsWanted() async throws {
        _ = try await projects.applyHausPlan(projectId: "pnew", answers: HausCopy.sampleAnswers)
        let pv = try await trade("Photovoltaik")
        _ = try await projects.markTradeDone(projectId: "pnew", tradeId: "shell", today: now)
        _ = try await projects.saveExpense(
            projectId: "pnew", expense: ExpenseRecord(id: "", title: "Kabel", vendor: nil, amountCents: 100, date: "2026-12-01", tradeId: "carpentry"),
            userId: "user")
        // Now: a basement (Erdarbeiten again), a flat roof (Zimmerer has an expense: it stays), no PV (no data: it goes).
        let again = HausAnswers(basement: 0, roof: 1, pv: 1, extras: [0, 1, 2, 2, 2])
        let plan = try await projects.hausPlan(projectId: "pnew", answers: again)
        XCTAssertEqual(try entry(plan, "Zimmerer").protectedReason, "bleibt, weil Zahlungen erfasst sind")
        XCTAssertEqual(try entry(plan, "Rohbau").protectedReason, "bleibt, weil es erledigt ist")
        XCTAssertNil(try entry(plan, "Erdarbeiten").id)
        XCTAssertEqual(plan.removed.map(\.name), ["Photovoltaik"])
        let applied = try await projects.applyHausPlan(projectId: "pnew", answers: again)
        XCTAssertEqual(applied?.firstOpen?.id, "earthworks")
        let names = try await repository.trades().map(\.name)
        XCTAssertEqual(names, [
            "Erdarbeiten", "Rohbau", "Zimmerer", "Dachdecker", "Fenster & Türen", "Elektro", "Sanitär & Heizung", "Estrich",
            "Fliesen", "Maler", "Bodenleger", "Außenanlagen",
        ])
        let earthworksId = try await trade("Erdarbeiten").id
        XCTAssertEqual(earthworksId, "earthworks")
        let shellState = try await trade("Rohbau").scheduleState
        XCTAssertEqual(shellState, PlanShift.done)
        let pvLeft = try await repository.trades().contains { $0.id == pv.id }
        XCTAssertFalse(pvLeft)
        // Only the user's own trade outside the standard list is never touched by an answer.
        _ = try await projects.addTrade(projectId: "pnew", name: "Garage", after: nil, start: nil, end: nil)
        let own = try await projects.hausPlan(projectId: "pnew", answers: HausAnswers(basement: 1, earthworks: 1, roof: 1, pv: 1, extras: [2, 2, 2, 2, 2]))
        XCTAssertNotNil(own.entries.first { $0.name == "Garage" })
    }

    // MARK: - OB-40 costs

    func testTheOptionalLine() {
        XCTAssertEqual(
            CostCopy.optionalLine([OptionalCost(name: "Photovoltaik", cheapestCents: 1_240_000), OptionalCost(name: "Küche", cheapestCents: nil)]),
            "Optional, nicht eingerechnet: Photovoltaik ab 12.400 €, Küche")
        XCTAssertNil(CostCopy.optionalLine([]))
    }

    func testTheCostsNameTheOptionalTradesAndTheDemoNone() async throws {
        _ = try await projects.setTradeOptional(projectId: "pnew", tradeId: "tiles", optional: true)
        let data = try await AppData.load(from: repository)
        XCTAssertEqual(data.costs.optional, [OptionalCost(name: "Fliesen", cheapestCents: nil)])
        let forecast = data.costs.forecastCents
        _ = try await projects.setTradeOptional(projectId: "pnew", tradeId: "tiles", optional: false)
        let forecastAfter = try await AppData.load(from: repository).costs.forecastCents
        XCTAssertEqual(forecastAfter, forecast)
        let demo = try await AppData.load(from: MockRepository.bundled())
        XCTAssertTrue(demo.costs.optional.isEmpty)
    }

    // MARK: - OB-35 card, Profil row, draft

    func testTheCardShowsInARealProjectUntilSettledAndNeverInTheDemo() async throws {
        var data = try await AppData.load(from: repository)
        XCTAssertTrue(data.showsHausCard)
        prefs.settle("pnew")
        data = try await AppData.load(from: repository)
        XCTAssertFalse(data.showsHausCard)
        let demo = try await MockRepository.bundled().project().id
        try await projects.setActive(demo)
        let demoInStore = try await AppData.load(from: repository).showsHausCard
        XCTAssertFalse(demoInStore)
        let bundled = try await AppData.load(from: MockRepository.bundled()).showsHausCard
        XCTAssertFalse(bundled)
        XCTAssertEqual(HausCopy.cardTitle, "Zeitplan an Ihr Haus anpassen")
        XCTAssertEqual(HausCopy.cardText, "Ein paar Fragen zu Keller, Dach und Ausbau. Danach passt der Plan zu Ihrem Haus.")
    }

    func testTheProfilRowIsInRealProjectsOnly() async throws {
        let real = try await AppData.load(from: repository)
        XCTAssertEqual(real.profile.groups.first?.rows.last?.label, "Fragen zum Bauvorhaben")
        let demo = try await AppData.load(from: MockRepository.bundled())
        XCTAssertFalse(demo.profile.groups.flatMap(\.rows).contains { $0.label == "Fragen zum Bauvorhaben" })
    }

    func testTheDraftSurvivesPerProject() throws {
        var answers = HausCopy.sampleAnswers
        answers.progress = "Elektro"
        answers.overrides = ["küche": .optional]
        answers.added = ["Gerüstbau"]
        let draft = HausDraft(answers: answers, step: 4, preview: true)
        prefs.save(draft, projectId: "pnew")
        // A new instance on the same defaults, like a new launch.
        let again = HausPrefs(defaults: try XCTUnwrap(UserDefaults(suiteName: suite)))
        XCTAssertEqual(again.draft("pnew"), draft)
        XCTAssertNil(again.draft("other"))
        again.save(nil, projectId: "pnew")
        XCTAssertNil(prefs.draft("pnew"))
    }

    // MARK: - RootActions

    @MainActor
    private func actions() throws -> RootActions {
        let auth = FakeAuth()
        auth.setCached(AuthUser(id: "user", role: .bauherr))
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("onboarding-\(UUID().uuidString)")
        let files = FileStore(root: root)
        try files.prepareRoot()
        let stamps = StampClock(deviceId: "device", now: { [now] in now }, maxSeen: 0, last: 0)
        let repository = repository!
        let actions = RootActions(
            auth: auth, capture: LocalCaptureRepository(store: store, files: files, stamps: stamps, now: { [now] in now }, fixture: data),
            sync: FakeScheduler(), push: FakePushRegistrar(), photos: FakePhotoSource(result: nil),
            documents: FakeDocumentSource(result: nil), haptics: FakeHaptics(), files: files, clock: { [now] in now },
            presenter: OnboardingNoPresenter(), project: { try await repository.project() }, requeueParked: {}, registerForPush: nil)
        actions.repository = repository
        actions.projectStore = projects
        return actions
    }

    @MainActor
    func testApplyingSettlesTheCardAndForgetsTheDraft() async throws {
        let actions = try actions()
        await actions.saveHausDraft(HausDraft(answers: HausCopy.sampleAnswers, step: 2, preview: false))
        let step = await actions.hausDraft()?.step
        XCTAssertEqual(step, 2)
        let applied = await actions.applyHausPlan(HausCopy.sampleAnswers)
        XCTAssertEqual(applied?.firstOpen?.name, "Rohbau")
        XCTAssertTrue(prefs.isSettled("pnew"))
        let draft = await actions.hausDraft()
        XCTAssertNil(draft)
    }

    @MainActor
    func testNotShowingAgainSettlesTheCard() async throws {
        let actions = try actions()
        let before = await repository.dataVersion()
        await actions.dismissHausCard()
        XCTAssertTrue(prefs.isSettled("pnew"))
        let after = await repository.dataVersion()
        XCTAssertGreaterThan(after, before)
        let card = await repository.hausCard()
        XCTAssertFalse(card)
    }
}

@MainActor
private struct OnboardingNoPresenter: OAuthPresenter {
    func authenticate(url: URL, callbackScheme: String) async throws -> URL { url }
}
