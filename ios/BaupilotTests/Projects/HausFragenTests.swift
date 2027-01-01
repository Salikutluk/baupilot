import XCTest
@testable import Baupilot

/// docs/haus-fragen.md: the rules of „Fragen zum Bauvorhaben“, „Zeitplan übernehmen“ and optional trades
/// (Android: HausPlanTest, HausFragenWritesTest).
final class HausFragenTests: XCTestCase {
    private var store: LocalStore!
    private var projects: LocalProjects!
    private var repository: LocalRepository!
    private var data: Data!
    private let now = Date(timeIntervalSince1970: 1_797_584_400)

    override func setUp() async throws {
        data = try Data(contentsOf: XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json")))
        store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: data)
        let stamps = StampClock(deviceId: "device", now: { [now] in now }, maxSeen: 0, last: 0)
        repository = LocalRepository(store: store, fixture: data, clock: { [now] in now })
        projects = LocalProjects(store: store, stamps: stamps, fixture: data)
        try await projects.create(
            projectId: "pnew", project: NewProject(name: "Haus", address: "Weg 1", constructionStart: "März 2026", construction: "Massiv"),
            userId: "user", role: "bauherr")
    }

    private func plan(_ answers: HausAnswers) -> HausPlan { HausPlan.make(answers, trades: HausCopy.standardTrades) }

    private func entry(_ plan: HausPlan, _ name: String) throws -> HausPlan.Entry {
        try XCTUnwrap(plan.entries.first { $0.name == name }, name)
    }

    // MARK: - the rules (pure)

    /// UX-31: „Frage n von N“ counts only the questions asked.
    func testTheCounterCountsTheQuestionsAsked() {
        func label(_ answers: HausAnswers, _ question: Int) -> String {
            HausCopy.progress(answers.position(of: question), of: answers.questions.count)
        }
        // FE-1/FE-2: Baubeginn (6) and Einzug (7) come before „Wie weit sind Sie?“ (8).
        XCTAssertEqual(label(HausAnswers(), 1), "Frage 1 von 8")
        XCTAssertEqual(label(HausAnswers(basement: 0), 1), "Frage 1 von 7")
        XCTAssertEqual(label(HausAnswers(basement: 0), 3), "Frage 2 von 7")
        XCTAssertEqual(label(HausAnswers(basement: 0), 5), "Frage 4 von 7")
        XCTAssertEqual(label(HausAnswers(basement: 0), 6), "Frage 5 von 7")
        XCTAssertEqual(label(HausAnswers(basement: 0), 8), "Frage 7 von 7")
        XCTAssertEqual(label(HausAnswers(basement: 1), 3), "Frage 3 von 8")
        XCTAssertEqual(label(HausAnswers(basement: 2), 5), "Frage 5 von 8")
        XCTAssertEqual(label(HausAnswers(basement: 2), 7), "Frage 7 von 8")
        XCTAssertEqual(label(HausAnswers(basement: 2), 8), "Frage 8 von 8")
    }

    /// FE-1/FE-2: the two optional month questions and „Wie weit sind Sie?“ as the last.
    func testTheMonthQuestions() {
        XCTAssertEqual(HausCopy.questions[5].title, "Wann soll es losgehen?")
        XCTAssertEqual(HausCopy.questions[6].title, "Wann möchten Sie einziehen?")
        XCTAssertEqual(HausAnswers.monthQuestions, [6, 7])
        XCTAssertEqual(HausAnswers.progressQuestion, 8)
    }

    /// FE-1/FE-2 „nur wenn geändert“: the same month (in either spelling) or both empty is no change.
    func testAMonthChangesOnlyWhenItNamesAnotherMonth() {
        XCTAssertFalse(HausAnswers.changes("März 2026", "März 2026"))
        XCTAssertFalse(HausAnswers.changes("März 2026", "01.03.2026"))
        XCTAssertFalse(HausAnswers.changes("", ""))
        XCTAssertTrue(HausAnswers.changes("April 2026", "März 2026"))
        XCTAssertTrue(HausAnswers.changes("", "März 2026"))
        XCTAssertTrue(HausAnswers.changes("März 2026", ""))
    }

    /// FE-3: the warning under „Letztes Gewerk endet …“ when the plan ends after the Einzug.
    func testThePlanWarnsWhenItEndsAfterTheMoveIn() throws {
        let start = try XCTUnwrap(RealProject.month("März 2026"))
        func plan(moveIn: String?) -> HausPlan {
            HausPlan.make(
                HausCopy.sampleAnswers, trades: HausCopy.standardTrades, startMonth: start,
                moveInMonth: moveIn.flatMap(RealProject.month))
        }
        XCTAssertEqual(plan(moveIn: "Mai 2027").late, "Ihr Zeitplan endet nach dem geplanten Einzug im Mai 2027.")
        XCTAssertNil(plan(moveIn: "Dezember 2030").late)
        XCTAssertNil(plan(moveIn: nil).late)
    }

    /// FE-1/FE-2: an answered month beats the stored one for the plan; applying writes only a changed month.
    func testTheMonthsFeedThePlanAndAreWrittenOnlyWhenChanged() async throws {
        let untouched = try await projects.hausPlan(projectId: "pnew", answers: HausCopy.sampleAnswers)
        XCTAssertEqual(untouched.startMonth, RealProject.month("März 2026"))
        XCTAssertNil(untouched.moveInMonth)
        var answers = HausCopy.sampleAnswers
        answers.start = "März 2026"
        answers.moveIn = "Mai 2028"
        let answered = try await projects.hausPlan(projectId: "pnew", answers: answers)
        XCTAssertEqual(answered.moveInMonth, RealProject.month("Mai 2028"))
        _ = try await projects.applyHausPlan(projectId: "pnew", answers: answers)
        let start = try await store.projectText(projectId: "pnew", key: "constructionStart")
        let moveIn = try await store.projectText(projectId: "pnew", key: "moveIn")
        XCTAssertEqual(start, "März 2026")
        XCTAssertEqual(moveIn, "Mai 2028")
        answers.start = ""
        _ = try await projects.applyHausPlan(projectId: "pnew", answers: answers)
        let removed = try await store.projectText(projectId: "pnew", key: "constructionStart")
        XCTAssertEqual(removed, "")
    }

    /// UX-30, UX-34: the reworded question 2, the basement hints and the „Vielleicht“ segment; „Später“ on question 1.
    func testTheTexts() {
        XCTAssertEqual(HausCopy.questions[0].options.map(\.1)[1...], ["Keine Kellerabdichtung zu prüfen", "Kellerabdichtung bleibt vorerst in den Prüfungen"])
        XCTAssertEqual(HausCopy.questions[1].title, "Vergeben Sie die Erdarbeiten an eine eigene Firma?")
        XCTAssertEqual(HausCopy.questions[1].options.map(\.0), ["Ja, eigene Firma", "Nein, macht die Rohbaufirma mit", "Weiß ich noch nicht"])
        XCTAssertEqual(HausCopy.segments, ["Ja", "Vielleicht", "Nein"])
        XCTAssertEqual(HausCopy.later, "Später")
    }

    func testABasementKeepsTheEarthworksAndSkipsQuestionTwo() throws {
        let answers = HausAnswers(basement: 0, earthworks: 1)
        XCTAssertEqual(answers.questions, [1, 3, 4, 5, 6, 7, 8])
        XCTAssertEqual(answers.basementValue, "yes")
        let plan = plan(answers)
        XCTAssertEqual(plan.entries.map(\.name), HausCopy.standardTrades.map(\.name))
        XCTAssertFalse(try entry(plan, "Erdarbeiten").optional)
        XCTAssertTrue(plan.removed.isEmpty)
    }

    func testNoEarthworksRemovesThemAndMovesTheFollowingTradesEarlier() throws {
        let answers = HausAnswers(basement: 1, earthworks: 1)
        XCTAssertEqual(answers.questions, [1, 2, 3, 4, 5, 6, 7, 8])
        XCTAssertEqual(answers.basementValue, "no")
        let plan = plan(answers)
        XCTAssertEqual(plan.removed, [HausPlan.Removed(id: "earthworks", name: "Erdarbeiten", reason: "keine Erdarbeiten")])
        XCTAssertEqual(plan.entries.first?.name, "Rohbau")
        XCTAssertEqual(try entry(plan, "Rohbau").window, Trade.Window(startMonth: 0, endMonth: 6.5))
        XCTAssertEqual(try entry(plan, "Außenanlagen").window, Trade.Window(startMonth: 14, endMonth: 16.5))
    }

    func testUnknownEarthworksStayAsOptional() throws {
        let answers = HausAnswers(basement: 2, earthworks: 2)
        XCTAssertEqual(answers.basementValue, "open")
        let plan = plan(answers)
        XCTAssertTrue(try entry(plan, "Erdarbeiten").optional)
        XCTAssertEqual(try entry(plan, "Rohbau").window, Trade.Window(startMonth: 1.5, endMonth: 8))
        XCTAssertEqual(plan.optionalCount, 1)
    }

    func testAFlatRoofRemovesTheCarpenterAndAnOpenRoofMakesItOptional() throws {
        let flat = plan(HausAnswers(basement: 0, roof: 1))
        XCTAssertEqual(flat.removed.map(\.reason), ["Flachdach"])
        XCTAssertNil(flat.entries.first { $0.name == "Zimmerer" })
        XCTAssertEqual(try entry(flat, "Rohbau").window, Trade.Window(startMonth: 1.5, endMonth: 8))
        let roofing = try entry(flat, "Dachdecker").window
        XCTAssertEqual(roofing.startMonth, 7.9, accuracy: 1e-9)
        XCTAssertEqual(roofing.endMonth, 8.6, accuracy: 1e-9)
        let open = plan(HausAnswers(basement: 0, roof: 2))
        XCTAssertTrue(try entry(open, "Zimmerer").optional)
        XCTAssertTrue(open.removed.isEmpty)
    }

    func testPhotovoltaicsFollowTheRooferAndPushNothing() throws {
        let yes = plan(HausAnswers(basement: 0, pv: 0))
        let names = yes.entries.map(\.name)
        XCTAssertEqual(names[names.firstIndex(of: "Dachdecker")! + 1], "Photovoltaik")
        XCTAssertEqual(try entry(yes, "Photovoltaik").window, Trade.Window(startMonth: 9.5, endMonth: 10.5))
        XCTAssertFalse(try entry(yes, "Photovoltaik").optional)
        XCTAssertEqual(try entry(yes, "Fenster & Türen").window, Trade.Window(startMonth: 9.4, endMonth: 10))
        XCTAssertTrue(try entry(plan(HausAnswers(basement: 0, pv: 2)), "Photovoltaik").optional)
        XCTAssertNil(plan(HausAnswers(basement: 0, pv: 1)).entries.first { $0.name == "Photovoltaik" })
    }

    func testTheExtrasGoAfterTheirPredecessorAndOutdoorWorksCanBeLeftOut() throws {
        let plan = plan(HausAnswers(basement: 0, extras: [2, 0, 1, 0, 0]))
        XCTAssertEqual(plan.entries.map(\.name), [
            "Erdarbeiten", "Rohbau", "Zimmerer", "Dachdecker", "Fenster & Türen", "Elektro", "Trockenbau", "Sanitär & Heizung",
            "Estrich", "Treppe", "Fliesen", "Maler", "Bodenleger", "Küche",
        ])
        XCTAssertEqual(plan.removed, [HausPlan.Removed(id: "landscaping", name: "Außenanlagen", reason: "nicht geplant")])
        XCTAssertTrue(try entry(plan, "Trockenbau").optional)
        XCTAssertEqual(try entry(plan, "Trockenbau").window, Trade.Window(startMonth: 12, endMonth: 13))
        XCTAssertEqual(try entry(plan, "Treppe").window, Trade.Window(startMonth: 13, endMonth: 14))
        XCTAssertEqual(try entry(plan, "Bodenleger").window, Trade.Window(startMonth: 15, endMonth: 16))
        XCTAssertEqual(try entry(plan, "Küche").window, Trade.Window(startMonth: 15, endMonth: 16))
        XCTAssertTrue(try entry(self.plan(HausAnswers(basement: 0, extras: [1, 2, 2, 2, 2])), "Außenanlagen").optional)
    }

    func testTheSamplePlanIsThePrototypes() {
        let plan = HausCopy.samplePlan
        XCTAssertEqual(plan.entries.map(\.name), [
            "Rohbau", "Zimmerer", "Dachdecker", "Photovoltaik", "Fenster & Türen", "Elektro", "Sanitär & Heizung", "Estrich",
            "Fliesen", "Maler", "Bodenleger", "Außenanlagen",
        ])
        XCTAssertEqual(plan.entries.filter(\.optional).map(\.name), ["Photovoltaik", "Bodenleger"])
        XCTAssertEqual(HausCopy.optionalCount(plan.optionalCount), "2 optional")
        XCTAssertEqual(plan.removed.map(\.name), ["Erdarbeiten"])
    }

    // MARK: - the store

    func testTheStandardTradesOfTheStoreAreThoseOfTheSample() async throws {
        let trades = try await store.planTrades(projectId: "pnew")
        XCTAssertEqual(trades.map(\.id), HausCopy.standardTrades.map(\.id))
        XCTAssertEqual(trades.map(\.window), HausCopy.standardTrades.map(\.window))
    }

    func testOnlyApplyingThePlanWrites() async throws {
        let before = try await store.outbox().count
        _ = try await projects.hausPlan(projectId: "pnew", answers: HausCopy.sampleAnswers)
        let after = try await store.outbox().count
        XCTAssertEqual(after, before)
        let flags = try await store.planFlags(projectId: "pnew")
        XCTAssertEqual(flags.basement, "")
        XCTAssertTrue(flags.optional.isEmpty)
    }

    func testApplyingWritesTradesPhasesOptionalAndBasement() async throws {
        let applied = try await projects.applyHausPlan(projectId: "pnew", answers: HausCopy.sampleAnswers)
        XCTAssertEqual(applied?.firstOpen?.id, "shell")
        let trades = try await repository.trades()
        XCTAssertEqual(trades.map(\.name), HausCopy.samplePlan.entries.map(\.name))
        XCTAssertEqual(trades.map(\.phase), Array(1...12))
        XCTAssertEqual(trades.first?.window, Trade.Window(startMonth: 0, endMonth: 6.5))
        let pv = try XCTUnwrap(trades.first { $0.name == "Photovoltaik" })
        XCTAssertTrue(pv.id.hasPrefix("t_"))
        let flags = try await store.planFlags(projectId: "pnew")
        XCTAssertEqual(flags.basement, "no")
        XCTAssertEqual(flags.optional, [pv.id, try XCTUnwrap(trades.first { $0.name == "Bodenleger" }).id])
        // Erdarbeiten can come back through „Gewerk hinzufügen“.
        let gone = try await projects.deletedTrades(projectId: "pnew")
        XCTAssertEqual(gone.map(\.name), ["Erdarbeiten"])
        let ops = try await store.outbox()
        XCTAssertTrue(ops.contains { $0.table == "trades" && $0.rowId == "pnew.earthworks" })
        XCTAssertTrue(ops.contains { $0.table == "trades" && $0.rowId == RemoteIds.composite(projectId: "pnew", pv.id) })
        XCTAssertTrue(ops.contains { $0.table == "projects" && $0.rowId == "pnew" })
        // Optional trades count neither in the phase nor in the progress: 12 trades, 2 optional.
        let project = try await repository.project()
        XCTAssertEqual(project.phase.total, 10)
        XCTAssertEqual(project.phase.tradeId, "shell")
    }

    func testOptionalTradesAreDashedAndLeaveTheForecast() async throws {
        let marked = try await projects.setTradeOptional(projectId: "pnew", tradeId: "tiles", optional: true)
        XCTAssertTrue(marked)
        _ = try await projects.setFinalPrice(projectId: "pnew", tradeId: "tiles", cents: 1_200_000, today: "2026-12-18")
        let data = try await AppData.load(from: repository)
        XCTAssertFalse(data.costs.trades.contains { $0.tradeId == "tiles" })
        XCTAssertEqual(data.costs.paidCents, 0)
        XCTAssertEqual(data.optionalTrades, ["tiles"])
        XCTAssertEqual(data.schedule.layout.rows.filter(\.optional).map(\.tradeId), ["tiles"])
        let project = try await repository.project()
        XCTAssertEqual(project.phase.total, 10)
        // „Fest einplanen“ counts it again.
        _ = try await projects.setTradeOptional(projectId: "pnew", tradeId: "tiles", optional: false)
        let again = try await AppData.load(from: repository)
        XCTAssertTrue(again.costs.trades.contains { $0.tradeId == "tiles" })
        XCTAssertTrue(again.schedule.layout.rows.allSatisfy { !$0.optional })
    }

    func testWithoutABasementTheBasementSealingCheckIsHidden() async throws {
        var data = try await AppData.load(from: repository)
        XCTAssertTrue(try XCTUnwrap(data.projectInspections["shell"]).rows.contains { $0.id == "basementSealing" })
        _ = try await projects.applyHausPlan(projectId: "pnew", answers: HausAnswers(basement: 1, earthworks: 0, roof: 0, pv: 1))
        data = try await AppData.load(from: repository)
        let rows = try XCTUnwrap(data.projectInspections["shell"]).rows
        XCTAssertFalse(rows.contains { $0.id == "basementSealing" })
        XCTAssertTrue(rows.contains { $0.id == "earthElectrode" })
    }

    // MARK: - RootActions

    @MainActor
    private func actions(role: Role?) async throws -> (RootActions, FakeAuth) {
        let auth = FakeAuth()
        auth.setCached(AuthUser(id: "user", role: role))
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("haus-\(UUID().uuidString)")
        let files = FileStore(root: root)
        try files.prepareRoot()
        let stamps = StampClock(deviceId: "device", now: { [now] in now }, maxSeen: 0, last: 0)
        let repository = repository!
        let actions = RootActions(
            auth: auth, capture: LocalCaptureRepository(store: store, files: files, stamps: stamps, now: { [now] in now }, fixture: data),
            sync: FakeScheduler(), push: FakePushRegistrar(), photos: FakePhotoSource(result: nil),
            documents: FakeDocumentSource(result: nil), haptics: FakeHaptics(), files: files, clock: { [now] in now },
            presenter: HausNoPresenter(), project: { try await repository.project() }, requeueParked: {}, registerForPush: nil)
        actions.repository = repository
        actions.projectStore = projects
        return (actions, auth)
    }

    @MainActor
    func testTheMenuTogglesOptionalForTheLeadRolesOnly() async throws {
        let (lead, _) = try await actions(role: .bauherr)
        let marked = await lead.setTradeOptional("tiles", optional: true)
        XCTAssertTrue(marked)
        XCTAssertEqual(lead.alert, .tradeOptional)
        var flags = try await store.planFlags(projectId: "pnew")
        XCTAssertEqual(flags.optional, ["tiles"])
        let fixed = await lead.setTradeOptional("tiles", optional: false)
        XCTAssertTrue(fixed)
        XCTAssertEqual(lead.alert, .tradeFixed)

        let (craft, _) = try await actions(role: .handwerker)
        let refused = await craft.setTradeOptional("tiles", optional: true)
        XCTAssertFalse(refused)
        XCTAssertEqual(craft.alert, .tradeOptionalForbidden)
        flags = try await store.planFlags(projectId: "pnew")
        XCTAssertTrue(flags.optional.isEmpty)
    }

    @MainActor
    func testTheDemoProjectIsNeitherPlannedNorToggled() async throws {
        let demo = try await MockRepository.bundled().project().id
        try await projects.setActive(demo)
        let (actions, _) = try await actions(role: .bauherr)
        let toggled = await actions.setTradeOptional("tiles", optional: true)
        XCTAssertFalse(toggled)
        let applied = await actions.applyHausPlan(HausCopy.sampleAnswers)
        XCTAssertNil(applied)
        let plan = await actions.hausPlan(HausCopy.sampleAnswers)
        XCTAssertNil(plan)
        XCTAssertNil(actions.alert)
        let names = try await repository.trades().map(\.name)
        XCTAssertEqual(names, HausCopy.standardTrades.map(\.name))
    }
}

@MainActor
private struct HausNoPresenter: OAuthPresenter {
    func authenticate(url: URL, callbackScheme: String) async throws -> URL { url }
}
