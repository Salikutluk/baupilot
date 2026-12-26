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
        XCTAssertTrue(trades.allSatisfy { $0.scheduleState == "planned" && !$0.askNow && $0.statusLabel == "Angebote einholen" })
        let rows = try await store.records(projectId: "pnew", table: .trades)
        XCTAssertTrue(rows.allSatisfy { $0.id.hasPrefix("pnew.") })
        let queued = try await store.outbox().filter { $0.projectId == "pnew" }.map(\.table)
        XCTAssertEqual(queued, ["projects"] + Array(repeating: "trades", count: 11) + ["members"])
        let known = await store.state(LocalStore.knownKey("pnew"))
        XCTAssertEqual(known, "1")
    }

    /// UX-5: an existing Baubeginn the month picker cannot read („bald“) stays as it is and gives a Zeitplan without
    /// axis or today line; the picker opens on this month.
    func testAnUnreadableBaubeginnGivesNoAxis() async throws {
        let (_, projects, repository) = try await seeded()
        let soon = NewProject(name: draft.name, address: draft.address, constructionStart: "bald", construction: "Holz")
        try await projects.create(
            projectId: "pnew", project: soon, userId: "user", role: "bauherr",
            owner: AccountInfo(name: "Erika Beispiel", email: "erika@example.com"))
        let data = try await AppData.load(from: repository)
        XCTAssertEqual(data.home.constructionLabel, "Baubeginn bald")
        XCTAssertEqual(data.schedule.layout.rows.count, 11)
        XCTAssertTrue(data.schedule.layout.monthLabels.isEmpty)
        XCTAssertFalse(data.schedule.layout.showsToday)
        XCTAssertNil(DateEntry.month(removable: true).date("bald"))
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
        XCTAssertEqual(data.home.trades.map(\.name), ["Erdarbeiten", "Rohbau", "Zimmerer"])
        XCTAssertEqual(data.home.trades.map(\.statusLabel), ["Anfragen", "Anfragen", "Anfragen"])
        XCTAssertEqual(data.home.docs.map(\.count), ["0", "0", "0", "0"])
        XCTAssertEqual(data.schedule.asks.map(\.target), [.trade(id: "earthworks"), .trade(id: "shell"), .trade(id: "carpentry")])
        XCTAssertEqual(data.trades.count, 11)
        XCTAssertEqual(data.schedule.layout.rows.count, 11)
        XCTAssertTrue(data.schedule.layout.rows.allSatisfy { $0.state == .planned && $0.diamondCenterX == nil })
        XCTAssertFalse(data.schedule.layout.showsToday)
        XCTAssertEqual(data.schedule.layout.monthLabels.map(\.label), ["Mai 27", "Sep", "Jan", "Mai 28", "Sep"])
        XCTAssertTrue(demo.schedule.layout.showsToday)
        XCTAssertEqual(RealProject.month("März 2026"), 2026 * 12 + 2)
        XCTAssertEqual(RealProject.month("Mär 2026"), 2026 * 12 + 2)
        XCTAssertEqual(RealProject.month("05.2027"), 2027 * 12 + 4)
        XCTAssertEqual(RealProject.month("12/2027"), 2027 * 12 + 11)
        XCTAssertEqual(RealProject.month("01.03.2027"), 2027 * 12 + 2)
        XCTAssertNil(RealProject.month("bald"))
        XCTAssertNil(RealProject.month("13.2027"))
        XCTAssertNil(data.documents.banner)
        XCTAssertTrue(data.documents.rows.isEmpty)
        XCTAssertEqual(data.documents.kicker, "0 Dokumente · 11 Gewerke")
        XCTAssertEqual(data.documents.filters.map(\.text), ["Alle 0", "Angebote 0", "Verträge 0", "Rechnungen 0", "Pläne 0"])
        XCTAssertEqual(data.inspections.rows.count, 11)
        XCTAssertTrue(data.inspections.rows.allSatisfy { $0.status == .planned && $0.target == .inspection(tradeId: $0.tradeId) })
        XCTAssertEqual(data.inspections.rows.first?.subtitle, "9 Prüfschritte")
        XCTAssertTrue(data.projectInspections.values.allSatisfy { !$0.canSign && !$0.signed })
        XCTAssertTrue(data.signOffs.isEmpty)
        XCTAssertTrue(data.defectsBoard.cards.isEmpty)
        XCTAssertTrue(data.comparisons.isEmpty)
        XCTAssertTrue(data.notifications.groups.isEmpty)
        XCTAssertEqual(data.profile.name, "Erika Beispiel")
        XCTAssertEqual(data.profile.initials, "EB")
        XCTAssertEqual(data.profile.contact, "erika@example.com · Bauherr")
        let bauvorhaben = try XCTUnwrap(data.profile.groups.first { $0.title == "Bauvorhaben" })
        XCTAssertEqual(bauvorhaben.rows.map(\.value), ["Lindenweg 3, 12345 Musterstadt", "Mai 2027", "", nil])
        // docs/ux-review-onboarding.md OB-35c: the questions again, last in the group.
        XCTAssertEqual(bauvorhaben.rows.last?.label, "Fragen zum Bauvorhaben")

        try await projects.setActive("musterweg-12")
        let back = try await AppData.load(from: repository)
        XCTAssertEqual(back.home.projectLabel, demo.home.projectLabel)
        XCTAssertEqual(back.home.trades.count, demo.home.trades.count)
        XCTAssertEqual(back.documents.kicker, demo.documents.kicker)
        XCTAssertNotNil(back.documents.banner)
        XCTAssertEqual(back.inspections.rows.count, demo.inspections.rows.count)
    }

    /// A created project is inspected like the demo: steps, a defect with its own title, the sign-off and the next phase.
    func testATradeOfACreatedProjectIsInspectedAndSignedOff() async throws {
        let (store, projects, repository) = try await seeded()
        try await projects.create(projectId: "pnew", project: draft, userId: "user", role: "bauherr")
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let files = FileStore(root: root)
        let now = Date(timeIntervalSince1970: 1_797_584_400)
        let capture = LocalCaptureRepository(
            store: store, files: files,
            stamps: StampClock(deviceId: "device", now: { now }, maxSeen: 0, last: 10), now: { now }, fixture: try fixture())
        let pit = { (n: Int) in AppRoute.inspectionStep(tradeId: "earthworks", elementId: "pit", step: n) }

        _ = try await capture.recordStep(projectId: "pnew", route: pit(1), part: nil, status: .ok, values: [:])
        _ = try await capture.recordStep(projectId: "pnew", route: pit(2), part: nil, status: .defect, values: [:])
        _ = try await capture.addStepPhoto(projectId: "pnew", route: pit(1), part: nil, jpeg: Data([1]))
        var data = try await AppData.load(from: repository)
        let form = try XCTUnwrap(data.defectForms[pit(2)])
        XCTAssertEqual(form.context, "Erdarbeiten · Baugrube")
        XCTAssertEqual(form.description, "")
        XCTAssertEqual(data.inspectionSteps[pit(1)]?.photos, 1)
        XCTAssertEqual(data.inspectionSteps[pit(1)]?.nextOpen, pit(3))
        XCTAssertFalse(try XCTUnwrap(data.inspectionSteps[pit(4)]).current.text.isEmpty)
        _ = try await capture.saveDefect(
            projectId: "pnew", draftId: "df_1", tradeId: "earthworks", stepKey: StepKeys.of(pit(2)),
            values: DefectFormValues(
                severity: 1, deadlineIndex: 0, deadlineText: "Fr, 15.01.2027", notify: false, description: "Rand bricht ab",
                title: "Rand bricht ab", responsible: form.responsible))

        data = try await AppData.load(from: repository)
        XCTAssertEqual(data.inspections.rows.first?.subtitle, "2 von 9 geprüft")
        let rows = try XCTUnwrap(data.projectInspections["earthworks"]).rows
        XCTAssertEqual(rows.map(\.statusLabel), ["Offen", "1 Mangel", "Offen"])
        XCTAssertEqual(rows[1].target, pit(3))
        XCTAssertEqual(data.defectsBoard.cards.map(\.title), ["Rand bricht ab"])
        XCTAssertEqual(data.defectsBoard.cards.map(\.trade), ["Erdarbeiten"])
        let signOff = try XCTUnwrap(data.signOffs["earthworks"])
        XCTAssertEqual(signOff.stats.map(\.value), ["2", "1", "1"])
        XCTAssertFalse(signOff.craftsmanSample)
        XCTAssertTrue(signOff.reservation.hasSuffix("7 von 9 Prüfschritten wurden nicht geprüft."))
        XCTAssertNil(data.signOffs["shell"])

        var strokes = SignatureStrokes(bounds: CGRect(x: 0, y: 0, width: 10, height: 10))
        strokes.begin(at: CGPoint(x: 1, y: 1))
        strokes.extend(to: CGPoint(x: 5, y: 5))
        strokes.end()
        let project = try await repository.project()
        let exported = try ProtocolExporter.export(
            signOff: signOff, project: project, tradeName: "Erdarbeiten", strokes: strokes, clock: { now }, files: files)
        _ = try await capture.saveSignOff(projectId: "pnew", inspectionId: "earthworks", strokes: strokes, protocol: exported)

        let record = try await store.record(table: .inspections, id: "pnew.earthworks")
        XCTAssertEqual(record?.projectId, "pnew")
        let hasProtocol = try await store.records(projectId: "pnew", table: .protocols).count
        XCTAssertEqual(hasProtocol, 1)
        data = try await AppData.load(from: repository)
        XCTAssertEqual(data.inspections.rows.first?.status, .reserved)
        XCTAssertEqual(data.projectInspections["earthworks"]?.signed, true)
        XCTAssertEqual(data.home.phaseTitle, "Rohbau")
        XCTAssertEqual(data.home.phaseLabel, "Phase 2 von 11")

        try await projects.setActive("musterweg-12")
        let demo = try await AppData.load(from: repository)
        XCTAssertTrue(demo.projectInspections.isEmpty)
        XCTAssertEqual(demo.defectForm.responsible, "Fensterbau Weber GmbH")
    }

    /// A created project offers what the demo shows: documents filed under a trade, its offers and their comparison.
    func testOffersOfACreatedProjectAreFiledComparedAndAwarded() async throws {
        let (store, projects, repository) = try await seeded()
        try await projects.create(projectId: "pnew", project: draft, userId: "user", role: "bauherr")
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let now = Date(timeIntervalSince1970: 1_797_584_400)
        let capture = LocalCaptureRepository(
            store: store, files: FileStore(root: root),
            stamps: StampClock(deviceId: "device", now: { now }, maxSeen: 0, last: 10), now: { now }, fixture: try fixture())
        var ids: [String] = []
        for (firm, amount) in [("Teuer GmbH", "12.500 €"), ("Mittel GmbH", "9800,50"), ("Wagner", "9.800")] {
            let id = try await capture.importDocument(
                projectId: "pnew", tradeId: nil, kind: "offer", fileName: "\(firm).pdf", data: Data("%PDF-1.4".utf8))
            try await capture.saveDocumentDetails(
                projectId: "pnew", documentId: id,
                details: DocumentDetails(kind: "offer", tradeId: "screed", firm: firm, amount: amount), withOffer: true)
            ids.append(id)
        }
        try await projects.addFirm(
            projectId: "pnew", name: "wagner", email: "w@example.com", phone: "", contact: "", tradeId: "screed")

        var data = try await AppData.load(from: repository)
        XCTAssertEqual(data.home.trades.first?.name, "Estrich")
        XCTAssertEqual(data.home.trades.first?.statusLabel, "Vergleichen")
        XCTAssertEqual(data.documentDetails[ids[1]], DocumentDetails(kind: "offer", tradeId: "screed", firm: "Mittel GmbH", amount: "9.800,50 €"))
        let trade = try XCTUnwrap(data.trades["screed"])
        XCTAssertEqual(trade.offers.filter(\.best).map(\.firm), ["Wagner"])
        XCTAssertEqual(trade.compareTarget, .compare(tradeId: "screed"))
        XCTAssertTrue(trade.offers.allSatisfy { $0.target != nil })
        let compare = try XCTUnwrap(data.comparisons["screed"])
        XCTAssertEqual(compare.columns.map(\.name), ["Wagner", "Mittel GmbH", "Teuer GmbH"])
        XCTAssertEqual(compare.rows.first?.values, ["9.800 €", "9.800,50 €", "12.500 €"])
        XCTAssertEqual(compare.rows[1].values, ["–", "+ 0,50 €", "+ 2.700 €"])
        XCTAssertEqual(compare.note, "Wagner ist 0,50 € günstiger als Mittel GmbH.")
        // Nothing is preselected: the owner picks the offer.
        XCTAssertTrue(compare.selectable)
        XCTAssertNil(compare.awardOfferId)
        XCTAssertEqual(compare.awardLabel, "Angebot auswählen")
        XCTAssertNil(compare.pending)

        try await capture.awardOffer(projectId: "pnew", offerId: compare.columns[0].offerId, userId: "user")
        let mails = try await store.records(projectId: "pnew", table: .outgoing)
        XCTAssertEqual(mails.count, 1)
        // The award shows on the Übersicht, the Gewerk screen and the Zeitplan.
        data = try await AppData.load(from: repository)
        let awardedRow = try XCTUnwrap(data.home.trades.first { $0.tradeId == "screed" })
        XCTAssertEqual(awardedRow.statusLabel, "Beauftragt")
        XCTAssertEqual(awardedRow.when, "Wagner")
        XCTAssertEqual(data.trades["screed"]?.awardedFirm, "Wagner")
        XCTAssertEqual(data.schedule.awarded.map(\.name), ["Estrich"])
        XCTAssertTrue(data.schedule.awarded.first?.sub.hasPrefix("✓ Wagner") == true)
        // Two offers leave the trade: one is no comparison.
        for id in ids.prefix(2) {
            try await capture.saveDocumentDetails(
                projectId: "pnew", documentId: id, details: DocumentDetails(kind: "plan"), withOffer: true)
        }
        data = try await AppData.load(from: repository)
        XCTAssertEqual(data.trades["screed"]?.statusLabel, "Beauftragt")
        XCTAssertEqual(data.trades["screed"]?.offers.map(\.firm), ["Wagner"])
        XCTAssertNil(data.comparisons["screed"])
        XCTAssertNil(data.documentDetails[ids[0]]?.tradeId)
    }

    /// A trade with a single offer awards it from the Gewerk screen; a comparison needs two.
    func testASingleOfferIsAwardedFromTheTrade() async throws {
        let (store, projects, repository) = try await seeded()
        try await projects.create(projectId: "pnew", project: draft, userId: "user", role: "bauherr")
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let now = Date(timeIntervalSince1970: 1_797_584_400)
        let capture = LocalCaptureRepository(
            store: store, files: FileStore(root: root),
            stamps: StampClock(deviceId: "device", now: { now }, maxSeen: 0, last: 10), now: { now }, fixture: try fixture())
        let id = try await capture.importDocument(
            projectId: "pnew", tradeId: nil, kind: "offer", fileName: "Wagner.pdf", data: Data("%PDF-1.4".utf8))
        try await capture.saveDocumentDetails(
            projectId: "pnew", documentId: id,
            details: DocumentDetails(kind: "offer", tradeId: "screed", firm: "Wagner", amount: "9.800"), withOffer: true)

        var data = try await AppData.load(from: repository)
        XCTAssertNil(data.comparisons["screed"])
        let trade = try XCTUnwrap(data.trades["screed"])
        XCTAssertNil(trade.compareTarget)
        let offerId = try XCTUnwrap(trade.awardOfferId)
        XCTAssertEqual(trade.awardTitle, "Wagner für 9.800 € beauftragen?")

        try await capture.awardOffer(projectId: "pnew", offerId: offerId, userId: "user")
        data = try await AppData.load(from: repository)
        XCTAssertEqual(data.trades["screed"]?.awardedFirm, "Wagner")
        XCTAssertNil(data.trades["screed"]?.awardOfferId)
    }

    func testMoneyReadsGermanAmounts() {
        XCTAssertEqual(Money.parse("9.800 €").map(Money.format), "9.800 €")
        XCTAssertEqual(Money.parse("9800").map(Money.format), "9.800 €")
        XCTAssertEqual(Money.parse("1.234.567,89").map(Money.format), "1.234.567,89 €")
        XCTAssertEqual(Money.parse("9800.5").map(Money.format), "9.800,50 €")
        for text in ["", "abc", "0", "-5", "9.80.0", "1,234.50", "9.800,"] { XCTAssertNil(Money.parse(text), text) }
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
