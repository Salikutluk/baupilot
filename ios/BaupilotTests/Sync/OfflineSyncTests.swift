import XCTest
@testable import Baupilot

/// Acceptance A2: a capture made offline stays in the outbox and reaches the gateway once the network is back,
/// without a manual step.
final class OfflineSyncTests: XCTestCase {
    private let jpeg = Data([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3])
    private let step = AppRoute.inspectionStep(tradeId: "shell", elementId: "W1", step: 2)
    private var roots: [URL] = []

    override func tearDown() {
        for root in roots { try? FileManager.default.removeItem(at: root) }
        roots = []
        super.tearDown()
    }

    /// Lets the scheduler's tasks run until `condition` holds; no clock involved.
    private func eventually(
        _ condition: () async throws -> Bool, file: StaticString = #filePath, line: UInt = #line
    ) async rethrows {
        for _ in 0..<200_000 {
            if try await condition() { return }
            await Task.yield()
        }
        XCTFail("condition not reached", file: file, line: line)
    }

    func testOfflineCaptureSyncsAfterReconnect() async throws {
        // Given a seeded store, a capture repository and an engine whose gateway is offline.
        let url = try XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json"))
        let fixture = try Data(contentsOf: url)
        let store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: fixture)
        let projectIds = try await store.localProjectIds()
        let projectId = try XCTUnwrap(projectIds.first)
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("offline-sync-\(UUID().uuidString)")
        roots.append(root)
        let files = FileStore(root: root)
        try files.prepareRoot()
        let wallClock = FakeWallClock(millis: 1_767_225_600_000)
        let stamps = StampClock(deviceId: "dev-1", now: wallClock.wallClock, maxSeen: 0, last: 0)
        let ids = FakeIds()
        let repo = LocalCaptureRepository(
            store: store, files: files, stamps: stamps, now: wallClock.wallClock,
            fixture: fixture, makeId: ids.generator, beforeCommit: nil
        )
        let gateway = FakeGateway()
        let project = try await store.record(table: .projects, id: projectId)
        gateway.put(try XCTUnwrap(project))
        gateway.setOnline(false)
        let engine = SyncEngine(
            store: store, gateway: gateway, session: SessionState(userId: "user", role: "bauherr"),
            clock: stamps, files: files, queries: FakePullQueries()
        )

        // When a step and a photo are captured offline.
        let stepId = try await repo.recordStep(
            projectId: projectId, route: step, part: nil, status: .ok, values: ["actualW": .int(2400)]
        )
        let photoId = try await repo.addStepPhoto(projectId: projectId, route: step, part: nil, jpeg: jpeg)

        // Then the drain fails as transient and everything stays queued, file included.
        let offline = await engine.drain()
        XCTAssertEqual(offline, .retry)
        let queued = try await store.outbox()
        XCTAssertEqual(Set(queued.map { "\($0.kind.rawValue) \($0.table)/\($0.rowId)" }), [
            "uploadFile /\(photoId)", "upsert photos/\(photoId)", "upsert steps/\(stepId)",
        ])
        XCTAssertTrue(queued.allSatisfy { $0.state == .pending })
        XCTAssertEqual(gateway.rowCount(.steps), 0)
        XCTAssertEqual(gateway.rowCount(.photos), 0)
        XCTAssertTrue(gateway.uploads.isEmpty)
        let path = "projects/\(projectId)/photos/\(photoId).jpg"
        XCTAssertEqual(try Data(contentsOf: files.resolve(relative: path)), jpeg)

        // When the network comes back, the scheduler drains by itself.
        gateway.setOnline(true)
        let network = FakeNetworkPath()
        let scheduler = SyncScheduler(engine: engine, path: network, sleeper: ImmediateSleeper())
        await scheduler.start()
        network.send(satisfied: true)
        try await eventually { try await store.outbox().isEmpty }
        await scheduler.stop()

        // Then the rows and the file reached the gateway and the outbox is empty.
        XCTAssertEqual(gateway.record(.steps, stepId)?.fields["stepKey"], .string("shell/element/W1/step/2"))
        XCTAssertEqual(gateway.record(.photos, photoId)?.fields["fileId"], .string(photoId))
        XCTAssertTrue(gateway.upserts.contains("upsertRow:steps/\(stepId)"))
        XCTAssertTrue(gateway.upserts.contains("upsertRow:photos/\(photoId)"))
        XCTAssertEqual(gateway.uploads["photos/\(photoId)"], "\(projectId)/photos/\(photoId).jpg")
        let remaining = try await store.outbox()
        XCTAssertTrue(remaining.isEmpty)
    }
}
