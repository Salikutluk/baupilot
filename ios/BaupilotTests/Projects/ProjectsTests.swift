import XCTest
@testable import Baupilot

/// M10 N3/S1: invitation links, project creation, listing, switching and discovery (Android: InvitationTest,
/// ProjectsTest, ProjectDiscoveryTest).
final class ProjectsTests: XCTestCase {
    private func fixture() throws -> Data {
        try Data(contentsOf: XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json")))
    }

    private func seeded() async throws -> (LocalStore, LocalProjects, LocalRepository) {
        let data = try fixture()
        let store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: data)
        let stamps = StampClock(deviceId: "device", now: { Date(timeIntervalSince1970: 1_797_584_400) }, maxSeen: 0, last: 0)
        let repository = LocalRepository(store: store, fixture: data, clock: { Date(timeIntervalSince1970: 1_797_584_400) })
        return (store, LocalProjects(store: store, stamps: stamps, fixture: data), repository)
    }

    private let draft = NewProject(name: "Garage Lindenweg 3", address: "Lindenweg 3, 12345 Musterstadt", constructionStart: "Mai 2027", construction: "Holz")

    // MARK: - invitation link

    func testACompleteInvitationLinkParses() throws {
        let url = try XCTUnwrap(URL(string: "baupilot://invite?teamId=p-musterweg-12&membershipId=m1&userId=u1&secret=s%2B3"))
        let invitation = try XCTUnwrap(Invitation.parse(url))
        XCTAssertEqual(invitation, Invitation(teamId: "p-musterweg-12", membershipId: "m1", userId: "u1", secret: "s+3"))
        XCTAssertEqual(invitation.projectId, "musterweg-12")
        XCTAssertEqual(ProjectService.teamId("musterweg-12"), "p-musterweg-12")
        XCTAssertEqual(AppwriteGateway.readPermission(projectId: "x"), #"read("team:p-x")"#)
    }

    func testAnythingElseIsIgnored() {
        for text in [
            "baupilot://invite?teamId=p-x&membershipId=m1&userId=u1",
            "baupilot://invite?teamId=bauherr&membershipId=m1&userId=u1&secret=s",
            "baupilot://invite?teamId=p-&membershipId=m1&userId=u1&secret=s",
            "https://invite?teamId=p-x&membershipId=m1&userId=u1&secret=s",
            "baupilot://other?teamId=p-x&membershipId=m1&userId=u1&secret=s",
        ] {
            XCTAssertNil(Invitation.parse(URL(string: text)), text)
        }
        XCTAssertNil(Invitation.parse(nil))
        XCTAssertEqual(ProjectRole.allCases.map(\.label), ["Bauherr", "Bauleitung", "Handwerker"])
    }

    // MARK: - device

    func testTheFixtureProjectIsListedActiveWithItsTitle() async throws {
        let (_, projects, _) = try await seeded()
        let list = try await projects.summaries(userId: "user")
        XCTAssertEqual(list.map(\.title), ["Einfamilienhaus Musterweg 12"])
        XCTAssertEqual(list.first?.constructionStart, "März 2026")
        XCTAssertEqual(list.first?.active, true)
    }

    func testANewProjectStartsWithTheStandardTradesPlannedAndBecomesActive() async throws {
        let (store, projects, repository) = try await seeded()
        try await projects.create(projectId: "pnew", project: draft, userId: "user", role: "bauherr")

        let list = try await projects.summaries(userId: "user")
        XCTAssertEqual(Set(list.map(\.id)), ["musterweg-12", "pnew"])
        let created = try XCTUnwrap(list.first { $0.id == "pnew" })
        XCTAssertTrue(created.active)
        XCTAssertEqual(created.title, "Garage Lindenweg 3")
        XCTAssertEqual(created.role, "bauherr")

        let project = try await repository.project()
        XCTAssertEqual(project.id, "pnew")
        XCTAssertEqual(project.phase.tradeId, "earthworks")
        let trades = try await repository.trades()
        XCTAssertEqual(trades.count, 11)
        XCTAssertTrue(trades.allSatisfy { $0.scheduleState == "planned" && !$0.askNow && $0.statusLabel == nil && $0.detail == nil })
        let rows = try await store.records(projectId: "pnew", table: .trades)
        XCTAssertTrue(rows.allSatisfy { $0.id.hasPrefix("pnew.") })
        let queued = try await store.outbox().filter { $0.projectId == "pnew" }.map(\.table)
        XCTAssertEqual(queued, ["projects"] + Array(repeating: "trades", count: 11) + ["members"])
        let known = await store.state(LocalStore.knownKey("pnew"))
        XCTAssertEqual(known, "1")
    }

    /// M10 A-P8: a created project shows its own data only; switching back shows the demo project unchanged.
    func testANewProjectShowsNoDemoData() async throws {
        let (_, projects, repository) = try await seeded()
        let demo = try await AppData.load(from: repository)
        try await projects.create(
            projectId: "pnew", project: draft, userId: "user", role: "bauherr",
            owner: AccountInfo(name: "Erika Beispiel", email: "erika@example.com"))
        let isDemo = await repository.isDemoProject()
        XCTAssertFalse(isDemo)
        let data = try await AppData.load(from: repository)

        XCTAssertEqual(data.home.projectLabel, "Garage Lindenweg 3 · Lindenweg 3, 12345 Musterstadt")
        XCTAssertEqual(data.home.phaseLabel, "Phase 1 von 11")
        XCTAssertEqual(data.home.phaseTitle, "Erdarbeiten")
        XCTAssertEqual(data.home.constructionLabel, "Baubeginn Mai 2027")
        XCTAssertEqual(data.home.moveInLabel, "")
        XCTAssertTrue(data.home.trades.isEmpty)
        XCTAssertEqual(data.home.docs.map(\.count), ["0", "0", "0", "0"])
        XCTAssertTrue(data.schedule.asks.isEmpty)
        XCTAssertEqual(data.schedule.layout.rows.count, 11)
        XCTAssertTrue(data.schedule.layout.rows.allSatisfy { $0.state == .planned && $0.diamondCenterX == nil })
        XCTAssertFalse(data.schedule.layout.showsToday)
        XCTAssertEqual(data.schedule.layout.monthLabels.map(\.label), ["Mai 27", "Sep", "Jan", "Mai 28", "Sep"])
        XCTAssertTrue(demo.schedule.layout.showsToday)
        XCTAssertEqual(RealProject.month("März 2026"), 2026 * 12 + 2)
        XCTAssertEqual(RealProject.month("Mär 2026"), 2026 * 12 + 2)
        XCTAssertEqual(RealProject.month("05.2027"), 2027 * 12 + 4)
        XCTAssertEqual(RealProject.month("12/2027"), 2027 * 12 + 11)
        XCTAssertNil(RealProject.month("bald"))
        XCTAssertNil(RealProject.month("13.2027"))
        XCTAssertNil(data.documents.banner)
        XCTAssertTrue(data.documents.rows.isEmpty)
        XCTAssertEqual(data.documents.kicker, "0 Dokumente · 11 Gewerke")
        XCTAssertEqual(data.documents.filters.map(\.text), ["Alle 0", "Angebote 0", "Verträge 0", "Rechnungen 0", "Pläne 0"])
        XCTAssertTrue(data.inspections.rows.isEmpty)
        XCTAssertTrue(data.defectsBoard.cards.isEmpty)
        XCTAssertTrue(data.comparisons.isEmpty)
        XCTAssertTrue(data.notifications.groups.isEmpty)
        XCTAssertEqual(data.profile.name, "Erika Beispiel")
        XCTAssertEqual(data.profile.initials, "EB")
        XCTAssertEqual(data.profile.contact, "erika@example.com · Bauherr")
        let bauvorhaben = try XCTUnwrap(data.profile.groups.first { $0.title == "Bauvorhaben" })
        XCTAssertEqual(bauvorhaben.rows.map(\.value), ["Lindenweg 3, 12345 Musterstadt", "Mai 2027", ""])

        try await projects.setActive("musterweg-12")
        let back = try await AppData.load(from: repository)
        XCTAssertEqual(back.home.projectLabel, demo.home.projectLabel)
        XCTAssertEqual(back.home.trades.count, demo.home.trades.count)
        XCTAssertEqual(back.documents.kicker, demo.documents.kicker)
        XCTAssertNotNil(back.documents.banner)
        XCTAssertEqual(back.inspections.rows.count, demo.inspections.rows.count)
    }

    func testSwitchingAndPreselecting() async throws {
        let (_, projects, repository) = try await seeded()
        try await projects.create(projectId: "pnew", project: draft, userId: nil, role: nil)
        try await projects.setActive("musterweg-12")
        var id = try await repository.project().id
        XCTAssertEqual(id, "musterweg-12")
        try await projects.setActive("nope")
        id = try await repository.project().id
        XCTAssertEqual(id, "musterweg-12")
        try await projects.preselect("pnew")
        let active = try await projects.summaries(userId: nil).first { $0.active }?.id
        XCTAssertEqual(active, "pnew")
    }

    // MARK: - sync

    func testAJoinedProjectIsStoredMarkedKnownAndPulled() async throws {
        let (store, _, _) = try await seeded()
        let gateway = FakeGateway()
        gateway.put(SyncRecord(
            table: .projects, id: "p2", projectId: "p2", sortKey: 0,
            fields: ["id": .string("p2"), "name": .string("Garage Lindenweg 3")], stamps: [:], deleted: false))
        gateway.put(SyncRecord(
            table: .trades, id: "p2.shell", projectId: "p2", sortKey: 0,
            fields: ["id": .string("shell"), "name": .string("Rohbau")], stamps: [:], deleted: false))
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("projects-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let engine = SyncEngine(
            store: store, gateway: gateway, session: SessionState(userId: "user", role: "handwerker"),
            clock: StampClock(deviceId: "devA", now: { Date() }, maxSeen: 0, last: 0), files: FileStore(root: root),
            queries: FakePullQueries())

        _ = await engine.drain()

        let ids = try await store.localProjectIds()
        XCTAssertTrue(ids.contains("p2"))
        let known = await store.state(LocalStore.knownKey("p2"))
        XCTAssertEqual(known, "1")
        let trade = try await store.record(table: .trades, id: "p2.shell")
        XCTAssertNotNil(trade, "the project's rows are pulled in the same drain")
    }
}
