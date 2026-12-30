import XCTest
@testable import Baupilot

/// docs/ux-review-4.md UX4-A (Fertighaus: Ausbaustufe, Bodenplatte/Keller, Hausmontage, Hausanbieter) and UX4-B (four
/// more rows in question 5). VORLÄUFIG: the tables are a draft without expert review.
final class UXReview4Tests: XCTestCase {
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
        repository = LocalRepository(store: store, fixture: data, clock: { [now] in now }, hausPrefs: HausPrefs.volatile("de.baupilot.tests.ux4"))
        projects = LocalProjects(store: store, stamps: stamps, fixture: data)
        try await projects.create(
            projectId: "pfh", project: NewProject(name: "Haus", address: "Weg 1", constructionStart: "März 2027", construction: "Fertighaus"),
            userId: "user", role: "bauherr")
    }

    private func plan(_ answers: HausAnswers, protected: [String: String] = [:]) -> HausPlan {
        HausPlan.make(answers, trades: HausPlan.standard, protected: protected, startMonth: HausCopy.sampleStart)
    }

    private func prefab(_ level: Int?, basement: Int? = 1, extras: [Int] = HausAnswers.defaultExtras) -> HausAnswers {
        HausAnswers(basement: basement, earthworks: 1, roof: 0, pv: 1, extras: extras, prefab: true, level: level)
    }

    private func covered(_ plan: HausPlan) -> [String] { plan.entries.filter { $0.provider != nil }.map(\.name) }

    private func offers() async throws -> [SyncRecord] {
        try await store.records(projectId: "pfh", table: .offers).filter { !$0.deleted }
    }

    private func firms() async throws -> [SyncRecord] {
        try await store.records(projectId: "pfh", table: .firms).filter { !$0.deleted }
    }

    // MARK: - questions

    func testAFertighausAsksTheAusbaustufeFirst() {
        func label(_ answers: HausAnswers, _ question: Int) -> String {
            HausCopy.progress(answers.position(of: question), of: answers.questions.count)
        }
        XCTAssertEqual(label(HausAnswers(prefab: true), 9), "Frage 1 von 9")
        XCTAssertEqual(label(HausAnswers(prefab: true), 1), "Frage 2 von 9")
        XCTAssertEqual(label(HausAnswers(basement: 0, prefab: true), 9), "Frage 1 von 8")
        XCTAssertEqual(label(HausAnswers(basement: 0, prefab: true), 8), "Frage 8 von 8")
        XCTAssertEqual(label(HausAnswers(), 1), "Frage 1 von 8")
        XCTAssertEqual(HausCopy.questions[8].title, "Wie weit baut Ihr Hausanbieter aus?")
        XCTAssertEqual(HausCopy.questions[8].options.map(\.0), ["Ausbauhaus", "Technikfertig", "Belagsfertig", "Schlüsselfertig", "Weiß ich noch nicht"])
        var answers = HausAnswers(prefab: true)
        XCTAssertNil(answers.answer(9))
        answers.set(9, 3)
        XCTAssertEqual(answers.level, 3)
    }

    func testQuestionFiveHasFourMoreRowsAndOldAnswersRestoreWithNein() throws {
        XCTAssertEqual(HausCopy.extras.map(\.0), [
            "Außenanlagen", "Bodenleger", "Trockenbau", "Küche", "Treppe", "Innenputz", "Außenputz/Fassade", "Innentüren", "Garage/Carport",
        ])
        XCTAssertEqual(HausAnswers().extras, [0, 2, 2, 2, 2, 2, 2, 2, 2])
        XCTAssertEqual(HausAnswers(extras: [2, 0, 1, 0, 0]).extras, [2, 0, 1, 0, 0, 2, 2, 2, 2])
        // A draft saved before UX4-A/B: five rows, no `prefab` and no `level`.
        let old = #"{"answers":{"basement":1,"earthworks":1,"roof":0,"pv":2,"extras":[0,1,2,2,0],"overrides":{},"added":[]},"step":4,"preview":false}"#
        let draft = try JSONDecoder().decode(HausDraft.self, from: Data(old.utf8))
        XCTAssertEqual(draft.answers.extras, [0, 1, 2, 2, 0, 2, 2, 2, 2])
        XCTAssertFalse(draft.answers.prefab)
        XCTAssertNil(draft.answers.level)
        XCTAssertEqual(draft.step, 4)
        let again = try JSONDecoder().decode(HausDraft.self, from: JSONEncoder().encode(HausDraft(answers: prefab(2), step: 1, preview: true)))
        XCTAssertEqual(again.answers, prefab(2))
    }

    func testTheNewRowsGoToTheirPlaces() throws {
        let plan = plan(HausAnswers(basement: 0, roof: 0, pv: 1, extras: [0, 0, 2, 0, 2, 0, 1, 0, 0]))
        let names = plan.entries.map(\.name)
        func after(_ name: String) -> String { names[(names.firstIndex(of: name) ?? 0) - 1] }
        XCTAssertEqual(after("Innenputz"), "Sanitär & Heizung")
        XCTAssertEqual(after("Außenputz/Fassade"), "Fenster & Türen")
        XCTAssertEqual(after("Innentüren"), "Küche")
        XCTAssertEqual(after("Küche"), "Bodenleger")
        XCTAssertEqual(after("Bodenleger"), "Maler")
        XCTAssertEqual(after("Garage/Carport"), "Außenanlagen")
        XCTAssertTrue(try XCTUnwrap(plan.entries.first { $0.name == "Außenputz/Fassade" }).optional)
        // One month each, pushing nothing; no provider outside a Fertighaus.
        let massiv = self.plan(HausAnswers(basement: 0, roof: 0, pv: 1))
        for entry in massiv.entries { XCTAssertEqual(plan.entries.first { $0.name == entry.name }?.window, entry.window, entry.name) }
        XCTAssertTrue(covered(plan).isEmpty)
        let garage = try XCTUnwrap(plan.entries.first { $0.name == "Garage/Carport" })
        XCTAssertEqual(garage.window.endMonth - garage.window.startMonth, 1)
        XCTAssertFalse(names.contains("Bodenplatte"))
    }

    // MARK: - the plan of a Fertighaus

    func testTheSamplePlanIsThePrototypes() {
        let plan = HausCopy.samplePrefabPlan
        let rows = plan.entries.map { "\($0.name)|\($0.optional ? "opt" : "")|\(plan.label($0))|\($0.hint ?? "")" }
        let m = "Hausmontage · über Hausanbieter", h = "über Hausanbieter"
        XCTAssertEqual(rows, [
            "Bodenplatte||Mär 2027|", "Rohbau||Apr 2027|\(m)", "Zimmerer||Apr 2027|\(m)", "Dachdecker||Apr 2027|\(m)",
            "Photovoltaik|opt|Mai 2027|", "Fenster & Türen||Apr 2027|\(m)", "Elektro||Mai – Jun 2027|\(h)",
            "Sanitär & Heizung||Mai – Jul 2027|\(h)", "Estrich||Jun – Jul 2027|", "Fliesen||Jul – Aug 2027|", "Maler||Aug – Sep 2027|",
            "Bodenleger|opt|Okt 2027|", "Außenanlagen||Okt – Dez 2027|",
        ])
        XCTAssertEqual(plan.lastEnd, "Letztes Gewerk endet voraussichtlich Dezember 2027")
    }

    func testTheTradesOverTheProviderPerAusbaustufe() {
        let all = [0, 0, 0, 0, 0, 0, 0, 0, 0]
        let shell = ["Rohbau", "Zimmerer", "Dachdecker", "Fenster & Türen", "Außenputz/Fassade"]
        let technical = shell + ["Elektro", "Sanitär & Heizung"]
        let surfaces = technical + ["Estrich", "Innenputz", "Trockenbau"]
        let turnkey = surfaces + ["Fliesen", "Maler", "Bodenleger", "Innentüren", "Treppe"]
        for (level, expected) in [(0, shell), (1, technical), (2, surfaces), (3, turnkey), (4, shell), (nil, shell)] as [(Int?, [String])] {
            XCTAssertEqual(Set(covered(plan(prefab(level, extras: all)))), Set(expected), "\(String(describing: level))")
        }
        // Question-5 trades only when they are in the plan; never Erdarbeiten, Bodenplatte, Außenanlagen, PV, Küche, Garage.
        XCTAssertEqual(Set(covered(plan(prefab(3)))), Set(["Rohbau", "Zimmerer", "Dachdecker", "Fenster & Türen", "Elektro",
            "Sanitär & Heizung", "Estrich", "Fliesen", "Maler"]))
        let never = Set(covered(plan(prefab(3, basement: 0, extras: all)))).intersection(
            ["Erdarbeiten", "Keller", "Außenanlagen", "Photovoltaik", "Küche", "Garage/Carport"])
        XCTAssertTrue(never.isEmpty)
        let assembly = plan(prefab(3, extras: all)).entries.filter { $0.provider == .assembly }.map(\.name)
        XCTAssertEqual(assembly, ["Rohbau", "Zimmerer", "Dachdecker", "Fenster & Türen"])
    }

    func testBodenplatteOrKellerBeforeTheHouseAndTheHausmontageMovesTheRest() throws {
        func first(_ plan: HausPlan) -> HausPlan.Entry? { plan.entries.first { HausPlan.foundationNames.contains($0.name) } }
        // „Ja, mit Keller“: Erdarbeiten stay, Keller 2 months at the Rohbau's start, then one month Hausmontage.
        let keller = plan(prefab(1, basement: 0))
        XCTAssertEqual(keller.entries.map(\.name).prefix(3), ["Erdarbeiten", "Keller", "Rohbau"])
        XCTAssertEqual(first(keller)?.window, Trade.Window(startMonth: 1.5, endMonth: 3.5))
        let shell = try XCTUnwrap(keller.entries.first { $0.name == "Rohbau" })
        XCTAssertEqual(shell.window, Trade.Window(startMonth: 3.5, endMonth: 4.5))
        // The following trades move by the old end of the hull (Fenster & Türen 10) minus the new one (4.5).
        let electrical = try XCTUnwrap(keller.entries.first { $0.name == "Elektro" })
        XCTAssertEqual(electrical.window.startMonth, 10.1 - 5.5, accuracy: 1e-9)
        XCTAssertEqual(electrical.window.endMonth, 12 - 5.5, accuracy: 1e-9)
        XCTAssertEqual(first(plan(prefab(1, basement: 1)))?.name, "Bodenplatte")
        XCTAssertEqual(first(plan(prefab(1, basement: 2)))?.name, "Bodenplatte/Keller")
        XCTAssertEqual(first(plan(prefab(1, basement: nil)))?.name, "Bodenplatte/Keller")
        XCTAssertEqual(first(plan(prefab(1, basement: 2))).map { $0.window.endMonth - $0.window.startMonth }, 1)
        // Massiv: nothing of this.
        XCTAssertNil(first(plan(HausAnswers(basement: 1, earthworks: 1, roof: 0, pv: 1))))
    }

    func testAProtectedTradeNeitherMovesNorGoesToTheProvider() throws {
        let hint = HausProtection.offers.hint
        let plan = plan(prefab(1), protected: ["electrical": hint, "carpentry": hint])
        let electrical = try XCTUnwrap(plan.entries.first { $0.name == "Elektro" })
        XCTAssertNil(electrical.provider)
        XCTAssertEqual(electrical.hint, hint)
        XCTAssertEqual(electrical.window, HausPlan.standard[5].window)
        let carpentry = try XCTUnwrap(plan.entries.first { $0.name == "Zimmerer" })
        XCTAssertNil(carpentry.provider)
        XCTAssertEqual(carpentry.window, HausPlan.standard[2].window)
    }

    // MARK: - „Zeitplan übernehmen“

    func testApplyingAwardsTheCoveredTradesToOneHausanbieter() async throws {
        let answers = prefab(1)
        let preview = try await projects.hausPlan(projectId: "pfh", answers: HausAnswers(basement: 1, earthworks: 1, roof: 0, pv: 1, level: 1))
        XCTAssertEqual(covered(preview), covered(plan(answers)), "the store reads the Bauweise, not the draft")
        _ = try await projects.applyHausPlan(projectId: "pfh", answers: answers)
        let firms = try await firms()
        let firm = try XCTUnwrap(firms.first { $0.fields["name"] == .string("Hausanbieter") })
        XCTAssertEqual(firms.count, 1)
        XCTAssertEqual(firm.fields["tradeId"], .string("shell"))
        let offers = try await offers()
        let expected = ["shell", "carpentry", "roofing", "windows", "electrical", "plumbing"]
        XCTAssertEqual(Set(offers.compactMap { if case let .string(t)? = $0.fields["tradeId"] { t } else { nil } }), Set(expected))
        XCTAssertEqual(offers.count, expected.count)
        for offer in offers {
            XCTAssertEqual(offer.fields["firm"], .string("Hausanbieter"))
            XCTAssertEqual(offer.fields["firmId"], .string(firm.id))
            XCTAssertEqual(offer.fields["state"], .string("awarded"))
            XCTAssertEqual(offer.fields["price"], .string(""))
            XCTAssertEqual(offer.fields["meta"], .string("über Hausanbieter"))
            XCTAssertNotNil(offer.fields["awardedAt"])
        }
        // No mail, no notification.
        let outgoing = try await store.records(projectId: "pfh", table: .outgoing)
        XCTAssertTrue(outgoing.isEmpty)
        // The Bodenplatte is a new trade, before the Rohbau.
        let names = try await store.planTrades(projectId: "pfh").map(\.name)
        XCTAssertEqual(names.prefix(2), ["Bodenplatte", "Rohbau"])

        // Again: no second firm, no second offer, the trades with an award stay as they are (OB-35d).
        let again = try await projects.hausPlan(projectId: "pfh", answers: prefab(3))
        XCTAssertEqual(again.entries.filter { $0.name == "Bodenplatte" }.count, 1)
        XCTAssertEqual(try XCTUnwrap(again.entries.first { $0.name == "Rohbau" }).hint, HausProtection.firm.hint)
        _ = try await projects.applyHausPlan(projectId: "pfh", answers: prefab(3))
        let firmsAgain = try await self.firms()
        XCTAssertEqual(firmsAgain.count, 1)
        let offersAgain = try await self.offers()
        XCTAssertEqual(offersAgain.count, expected.count + 3, "Estrich, Fliesen, Maler")
        XCTAssertTrue(offersAgain.allSatisfy { $0.fields["firmId"] == .string(firm.id) })
    }

    func testATradeWithDataIsNotAwarded() async throws {
        let document = try await LocalCaptureRepository(
            store: store, files: FileStore(root: FileManager.default.temporaryDirectory.appendingPathComponent("ux4-\(UUID().uuidString)")),
            stamps: StampClock(deviceId: "device", now: { [now] in now }, maxSeen: 0, last: 0), now: { [now] in now }, fixture: data
        ).importDocument(projectId: "pfh", tradeId: "electrical", kind: "plan", fileName: "a.pdf", data: Data("%PDF-1.4".utf8))
        XCTAssertFalse(document.isEmpty)
        _ = try await projects.applyHausPlan(projectId: "pfh", answers: prefab(1))
        let offers = try await offers()
        XCTAssertFalse(offers.contains { $0.fields["tradeId"] == .string("electrical") })
        XCTAssertTrue(offers.contains { $0.fields["tradeId"] == .string("plumbing") })
    }

    func testTheDemoAndAMassivProjectGetNoProvider() async throws {
        try await projects.create(
            projectId: "pm", project: NewProject(name: "M", address: "", constructionStart: "März 2027", construction: "Massiv"),
            userId: "user", role: "bauherr")
        var answers = prefab(3)
        answers.prefab = true
        _ = try await projects.applyHausPlan(projectId: "pm", answers: answers)
        let offers = try await store.records(projectId: "pm", table: .offers)
        XCTAssertTrue(offers.isEmpty)
        let names = try await store.planTrades(projectId: "pm").map(\.name)
        XCTAssertFalse(names.contains("Bodenplatte"))
        let isPrefab = try await projects.isPrefab(projectId: "pm")
        XCTAssertFalse(isPrefab)
    }

    func testSavingTheProviderRenamesTheFirmInEveryOffer() async throws {
        _ = try await projects.applyHausPlan(projectId: "pfh", answers: prefab(1))
        let loaded = try await projects.houseProvider(projectId: "pfh", tradeId: "electrical")
        var provider = try XCTUnwrap(loaded)
        XCTAssertEqual(provider.name, "Hausanbieter")
        XCTAssertEqual(provider.email, "")
        let none = try await projects.houseProvider(projectId: "pfh", tradeId: "screed")
        XCTAssertNil(none)
        provider.name = "Musterhaus GmbH"
        provider.email = "info@musterhaus.example"
        provider.contact = "Frau Klein"
        let saved = try await projects.saveHouseProvider(projectId: "pfh", provider: provider)
        XCTAssertTrue(saved)
        let first = try await firms().first
        let firm = try XCTUnwrap(first)
        XCTAssertEqual(firm.fields["name"], .string("Musterhaus GmbH"))
        XCTAssertEqual(firm.fields["email"], .string("info@musterhaus.example"))
        XCTAssertEqual(firm.fields["contact"], .string("Frau Klein"))
        let offers = try await offers()
        XCTAssertTrue(offers.allSatisfy { $0.fields["firm"] == .string("Musterhaus GmbH") })
        let reloaded = try await projects.houseProvider(projectId: "pfh", tradeId: "shell")
        XCTAssertEqual(reloaded, provider)
        // Applying again finds the renamed firm (no second „Hausanbieter“).
        _ = try await projects.applyHausPlan(projectId: "pfh", answers: prefab(2))
        let firms = try await firms()
        XCTAssertEqual(firms.count, 1)
        let more = try await self.offers()
        XCTAssertTrue(more.allSatisfy { $0.fields["firm"] == .string("Musterhaus GmbH") })
    }

    /// An awarded offer without a price: awarded, no amount, not in the forecast; no comparison; the Zeitplan names the firm.
    func testAnUnpricedAwardKeepsCostsCompareAndScheduleWhole() async throws {
        try await projects.setActive("pfh")
        _ = try await projects.applyHausPlan(projectId: "pfh", answers: prefab(1))
        let data = try await AppData.load(from: repository)
        let shell = try XCTUnwrap(data.costs.trades.first { $0.tradeId == "shell" })
        XCTAssertEqual(shell.kind, .open)
        XCTAssertNil(shell.cents)
        XCTAssertTrue(shell.offerAwarded)
        XCTAssertEqual(shell.openRestCents, 0)
        XCTAssertEqual(data.costs.forecastCents, 0)
        XCTAssertNil(data.comparisons["shell"])
        XCTAssertEqual(data.schedule.list.rows.first { $0.name == "Rohbau" }?.firm, "Hausanbieter")
        XCTAssertEqual(data.trades["shell"]?.awardedFirm, "Hausanbieter")
        XCTAssertEqual(data.trades["shell"]?.statusLabel, DocumentDetails.awarded)
    }
}
