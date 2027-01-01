import XCTest
@testable import Baupilot

/// M10 A-P2/A-P6: profile, trade delete and firm writes on the device (Android: M10WritesUiTest).
final class M10WritesTests: XCTestCase {
    private func seeded() async throws -> (LocalStore, LocalProjects, LocalRepository) {
        let data = try Data(contentsOf: XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json")))
        let store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: data)
        let stamps = StampClock(deviceId: "device", now: { Date(timeIntervalSince1970: 1_797_584_400) }, maxSeen: 0, last: 0)
        let repository = LocalRepository(store: store, fixture: data, clock: { Date(timeIntervalSince1970: 1_797_584_400) })
        return (store, LocalProjects(store: store, stamps: stamps, fixture: data), repository)
    }

    func testInitials() {
        XCTAssertEqual(SavedProfile.initials("Max Mustermann"), "MM")
        XCTAssertEqual(SavedProfile.initials("Anna Maria Berger"), "AB")
        XCTAssertEqual(SavedProfile.initials("Cher"), "C")
    }

    func testASavedProfileReplacesTheOwnersNameInTheProfile() async throws {
        let (_, projects, repository) = try await seeded()
        try await projects.saveProfile(name: "Erika Muster", phone: "+49 171 7654321")
        let saved = await repository.savedProfile()
        XCTAssertEqual(saved, SavedProfile(name: "Erika Muster", phone: "+49 171 7654321"))
        let data = try await AppData.load(from: repository)
        XCTAssertEqual(data.profile.name, "Erika Muster")
        XCTAssertEqual(data.profile.initials, "EM")
        XCTAssertEqual(data.profile.phone, "+49 171 7654321")
    }

    func testDeletingATradeTombstonesAndQueuesIt() async throws {
        let (store, projects, repository) = try await seeded()
        let projectId = try await repository.project().id
        let deleted = try await projects.deleteTrade(projectId: projectId, tradeId: "screed")
        XCTAssertTrue(deleted)
        let record = try await store.record(table: .trades, id: "screed")
        XCTAssertEqual(record?.deleted, true)
        let trades = try await repository.trades()
        XCTAssertFalse(trades.contains { $0.id == "screed" })
        let ops = try await store.outbox()
        XCTAssertTrue(ops.contains { $0.table == "trades" && $0.rowId == "screed" })
        let again = try await projects.deleteTrade(projectId: projectId, tradeId: "screed")
        XCTAssertFalse(again, "an unknown or deleted trade")
        XCTAssertEqual(projects.fixturePhaseTradeId, "windows")
    }

    func testAddingAFirmStoresItForTheProject() async throws {
        let (store, projects, repository) = try await seeded()
        let projectId = try await repository.project().id
        try await projects.addFirm(projectId: projectId, name: "Estrich Nord GmbH", email: "info@estrich-nord.example", phone: "",
            contact: "", tradeId: "")
        let firms = try await store.records(projectId: projectId, table: .firms)
        let firm = try XCTUnwrap(firms.first { $0.fields["name"] == .string("Estrich Nord GmbH") })
        XCTAssertEqual(firm.fields["email"], .string("info@estrich-nord.example"))
        XCTAssertNil(firm.fields["phone"])
        XCTAssertTrue(firm.id.hasPrefix("fm_") && firm.id.count <= 36)
    }
}
