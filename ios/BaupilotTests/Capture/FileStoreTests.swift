import XCTest
@testable import Baupilot

final class FileStoreTests: XCTestCase {
    private var root: URL!
    private var store: FileStore!

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory
            .appendingPathComponent("filestore-\(UUID().uuidString)", isDirectory: true)
        store = FileStore(root: root)
        try store.prepareRoot()
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: root)
    }

    func testLayout() throws {
        let base = root.appendingPathComponent("projects/musterweg-12")
        XCTAssertEqual(try store.url(projectId: "musterweg-12", kind: .photos, id: "ph_1").path,
                       base.appendingPathComponent("photos/ph_1.jpg").path)
        XCTAssertEqual(try store.url(projectId: "musterweg-12", kind: .documents, id: "d-2").path,
                       base.appendingPathComponent("documents/d-2.pdf").path)
        XCTAssertEqual(try store.url(projectId: "musterweg-12", kind: .protocols, id: "pr3").path,
                       base.appendingPathComponent("protocols/pr3.pdf").path)
    }

    func testEscapingIdsAreRefused() {
        for bad in ["", "..", ".", "../x", "a/b", "a\\b", "-lead", "_lead", "a.b", "a b", "é"] {
            XCTAssertThrowsError(try store.url(projectId: "p1", kind: .photos, id: bad), bad) {
                XCTAssertEqual($0 as? FileStoreError, .invalidPath)
            }
            XCTAssertThrowsError(try store.url(projectId: bad, kind: .photos, id: "x"), bad) {
                XCTAssertEqual($0 as? FileStoreError, .invalidPath)
            }
        }
    }

    func testResolveStaysUnderRoot() throws {
        let ok = try store.resolve(relative: "projects/p1/photos/a.jpg")
        XCTAssertTrue(ok.path.hasSuffix("projects/p1/photos/a.jpg"))
        for bad in ["", "/etc/passwd", "../outside", "projects/../../outside", "projects/.."] {
            XCTAssertThrowsError(try store.resolve(relative: bad), bad) {
                XCTAssertEqual($0 as? FileStoreError, .invalidPath)
            }
        }
    }

    func testWriteReturnsSha256AndBytes() throws {
        let url = try store.url(projectId: "p1", kind: .documents, id: "d1")
        let result = try store.write(Data("abc".utf8), to: url)
        XCTAssertEqual(result.sha256, "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        XCTAssertEqual(result.bytes, 3)
        XCTAssertEqual(try Data(contentsOf: url), Data("abc".utf8))
    }

    func testRootExcludedFromBackup() throws {
        let values = try root.resourceValues(forKeys: [.isExcludedFromBackupKey])
        XCTAssertEqual(values.isExcludedFromBackup, true)
    }

    func testDeleteProject() throws {
        let url = try store.url(projectId: "p1", kind: .photos, id: "a")
        try store.write(Data([1]), to: url)
        store.deleteProject("p1")
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.deletingLastPathComponent().deletingLastPathComponent().path))
    }

    func testSweepOrphans() throws {
        let now = Date()
        func put(_ pid: String, _ kind: FileStore.Kind, _ id: String, age: TimeInterval) throws -> URL {
            let url = try store.url(projectId: pid, kind: kind, id: id)
            try store.write(Data([1]), to: url)
            try FileManager.default.setAttributes([.modificationDate: now.addingTimeInterval(-age)], ofItemAtPath: url.path)
            return url
        }
        let referencedOld = try put("p1", .photos, "kept", age: 200_000)
        let orphanOld = try put("p1", .documents, "orphan", age: 200_000)
        let orphanFresh = try put("p1", .protocols, "fresh", age: 60)
        let unknown = try put("gone", .photos, "x", age: 10)

        let deleted = store.sweepOrphans(knownProjects: ["p1"], referenced: ["kept"], now: now)

        XCTAssertEqual(deleted, 2)
        let fm = FileManager.default
        XCTAssertTrue(fm.fileExists(atPath: referencedOld.path))
        XCTAssertFalse(fm.fileExists(atPath: orphanOld.path))
        XCTAssertTrue(fm.fileExists(atPath: orphanFresh.path))
        XCTAssertFalse(fm.fileExists(atPath: unknown.deletingLastPathComponent().deletingLastPathComponent().path))
    }
}
