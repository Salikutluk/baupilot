import UIKit
import XCTest
@testable import Baupilot

/// M10 data (decisions 2, 3, 6 of 06.12.2026): trade dates, firm contact and trade, own templates, the profile photo,
/// the ZIP export and a store without a project (Android: M10DataUiTest, M10PhotoExportTest).
@MainActor
final class M10DataTests: XCTestCase {
    private func seeded(avatar: URL? = nil) async throws -> (LocalStore, LocalProjects, LocalRepository, String) {
        let data = try Data(contentsOf: XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json")))
        let store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: data)
        let stamps = StampClock(deviceId: "device", now: { Date(timeIntervalSince1970: 1_797_584_400) }, maxSeen: 0, last: 0)
        let repository = LocalRepository(
            store: store, fixture: data, clock: { Date(timeIntervalSince1970: 1_797_584_400) }, avatarURL: avatar)
        let projectId = try await repository.project().id
        return (store, LocalProjects(store: store, stamps: stamps, fixture: data), repository, projectId)
    }

    func testGermanDatesBecomeIsoAndInvalidOnesAreRefused() {
        XCTAssertEqual(RootActions.isoDate("11.01.2027"), "2027-01-11")
        XCTAssertNil(RootActions.isoDate("11.13.2027"))
        XCTAssertNil(RootActions.isoDate("31.02.2027"))
        XCTAssertNil(RootActions.isoDate("1.1.2027"))
        XCTAssertEqual(RootActions.germanDate("2027-01-22"), "22.01.2027")
    }

    func testTradeDatesAreStoredQueuedAndCleared() async throws {
        let (store, projects, _, projectId) = try await seeded()
        let stored = try await projects.saveTradeDates(
            projectId: projectId, tradeId: "screed",
            dates: TradeDates(start: "2027-01-11", end: "2027-01-22", acceptance: nil, showInSchedule: false, remind: true))
        XCTAssertTrue(stored.stored)
        let dates = try await projects.tradeDates(projectId: projectId, tradeId: "screed")
        XCTAssertEqual(dates, TradeDates(start: "2027-01-11", end: "2027-01-22", acceptance: nil, showInSchedule: false, remind: true))
        let ops = try await store.outbox()
        XCTAssertTrue(ops.contains { $0.table == "trades" && $0.rowId == "screed" })
        let unknown = try await projects.saveTradeDates(projectId: projectId, tradeId: "nope", dates: TradeDates())
        XCTAssertFalse(unknown.stored)
    }

    func testAFirmKeepsItsContactAndTrade() async throws {
        let (store, projects, _, projectId) = try await seeded()
        try await projects.addFirm(
            projectId: projectId, name: "Estrich Nord GmbH", email: "", phone: "", contact: "Nina Nord", tradeId: "screed")
        let firms = try await store.records(projectId: projectId, table: .firms)
        let firm = try XCTUnwrap(firms.first { $0.fields["name"] == .string("Estrich Nord GmbH") })
        XCTAssertEqual(firm.fields["contact"], .string("Nina Nord"))
        XCTAssertEqual(firm.fields["tradeId"], .string("screed"))
    }

    func testOwnTemplatesAreStoredInOrder() async throws {
        let (_, projects, _, projectId) = try await seeded()
        try await projects.addTemplate(projectId: projectId, title: "Fuge offen", text: "Silikonfuge an der Duschtasse offen.")
        try await projects.addTemplate(projectId: projectId, title: "Kratzer", text: "Kratzer im Parkett.")
        let own = try await projects.templates(projectId: projectId)
        XCTAssertEqual(own.map(\.title), ["Fuge offen", "Kratzer"])
    }

    func testAPhotoIsJpegOrPngAndShowsInTheProfile() async throws {
        XCTAssertEqual(RootActions.avatarMime(Data([0xFF, 0xD8, 0xFF, 0xE0])), "image/jpeg")
        XCTAssertNil(RootActions.avatarMime(Data("%PDF-1.4".utf8)))
        let jpeg = try XCTUnwrap(M10Copy.avatarJPEG(XCTUnwrap(UIGraphicsImageRenderer(size: CGSize(width: 2000, height: 1000))
            .image { $0.fill(CGRect(x: 0, y: 0, width: 2000, height: 1000)) }.pngData())))
        XCTAssertEqual(RootActions.avatarMime(jpeg), "image/jpeg")
        XCTAssertEqual(UIImage(data: jpeg)?.size, CGSize(width: 1024, height: 512))

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("avatar-\(UUID().uuidString)")
        try jpeg.write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        let (_, _, repository, _) = try await seeded(avatar: url)
        let data = try await AppData.load(from: repository)
        XCTAssertEqual(data.profile.photo, url)
    }

    func testTheExportZipsTheRowsTheDefectsAndTheFiles() async throws {
        let (_, projects, _, projectId) = try await seeded()
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("export-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let files = FileStore(root: root)
        try files.write(Data("jpeg".utf8), to: files.url(projectId: projectId, kind: .photos, id: "ph_test"))
        let tables = try await projects.exportTables(projectId: projectId)
        XCTAssertFalse(tables["defects", default: []].isEmpty)
        let zip = try ProjectExport.write(
            name: "baupilot-\(projectId)", tables: tables, projectDir: files.projectDir(projectId), into: files.freshExportsDir())
        let bytes = try Data(contentsOf: zip)
        XCTAssertTrue(bytes.starts(with: [0x50, 0x4B]), "a ZIP")
        let text = String(decoding: bytes, as: UTF8.self)
        XCTAssertTrue(text.contains("maengel.csv") && text.contains("daten/defects.json") && text.contains("fotos/ph_test.jpg"))
        files.deleteAll()
        XCTAssertFalse(FileManager.default.fileExists(atPath: zip.path))
    }

    func testCsvPutsIdFirstAndQuotesSeparators() {
        let csv = ProjectExport.csv([
            ["title": .string("Riss; groß"), "id": .string("d1"), "count": .int(2)],
            ["id": .string("d2"), "title": .string("Fuge \"offen\"")],
        ])
        XCTAssertEqual(csv, "id;count;title\r\nd1;2;\"Riss; groß\"\r\nd2;;\"Fuge \"\"offen\"\"\"\r\n")
    }

    /// Decision 3: a wipe of a backend build leaves the store without a project (the app then shows the empty state).
    func testAWipeWithoutFixtureLeavesNoProject() async throws {
        let (store, _, _, _) = try await seeded()
        try await store.wipe(fixture: nil)
        let active = try await store.activeProjectId()
        XCTAssertNil(active)
    }
}
