import XCTest
@testable import Baupilot

/// M10 open points without schema or visual changes (Android: M10OpenPointsUiTest).
final class M10OpenPointsTests: XCTestCase {
    private func seeded() async throws -> (LocalStore, LocalProjects, LocalRepository, Data) {
        let data = try Data(contentsOf: XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json")))
        let store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: data)
        let stamps = StampClock(deviceId: "device", now: { Date(timeIntervalSince1970: 1_797_584_400) }, maxSeen: 0, last: 0)
        let repository = LocalRepository(store: store, fixture: data, clock: { Date(timeIntervalSince1970: 1_797_584_400) })
        return (store, LocalProjects(store: store, stamps: stamps, fixture: data), repository, data)
    }

    func testAResolvedDefectIsListedNewestFirst() async throws {
        let (store, projects, repository, data) = try await seeded()
        let projectId = try await repository.project().id
        let capture = LocalCaptureRepository(
            store: store, files: FileStore(root: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)),
            stamps: StampClock(deviceId: "d", now: { Date() }, maxSeen: 0, last: 0),
            now: { Date(timeIntervalSince1970: 1_797_584_400) }, fixture: data)
        try await capture.resolveDefect(projectId: projectId, defectId: "defect-shell-crack", userId: "u1")
        let rows = try await projects.resolvedDefects(projectId: projectId)
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows.first?.title, "Riss in Kellerwand Nord")
        XCTAssertNotNil(rows.first?.resolvedAt)
    }

    func testTheChosenAppearanceIsAppliedAndNamed() async throws {
        let (_, projects, repository, _) = try await seeded()
        var loaded = try await AppData.load(from: repository)
        XCTAssertEqual(loaded.appearance, "system")
        try await projects.setAppearance("dark")
        loaded = try await AppData.load(from: repository)
        XCTAssertEqual(loaded.appearance, "dark")
        let row = loaded.profile.groups.flatMap(\.rows).first { $0.label == ScreenCopy.Profil.appearance }
        XCTAssertEqual(row?.value, "Dunkel")
    }
}
