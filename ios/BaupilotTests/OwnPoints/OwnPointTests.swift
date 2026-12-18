import CryptoKit
import UIKit
import XCTest
@testable import Baupilot

/// docs/eigene-pruefpunkte.md (EP-I…): keys and values, the counts on screen 14, the store writes and the protocol.
final class OwnPointTests: XCTestCase {
    private let projectId = "musterweg-12"
    private var roots: [URL] = []

    override func tearDown() {
        for root in roots { try? FileManager.default.removeItem(at: root) }
        roots = []
        super.tearDown()
    }

    // MARK: - keys and values

    func testStepKeyAndRoute() {
        XCTAssertEqual(OwnPoint.stepKey(tradeId: "windows", pointId: "op_1"), "windows/own/op_1")
        XCTAssertEqual(StepKeys.of(.ownPoint(tradeId: "windows", pointId: "op_1")), "windows/own/op_1")
        let id = OwnPoint.newId()
        XCTAssertTrue(id.hasPrefix("op_"))
        XCTAssertEqual(id.count, 35)
        XCTAssertNotEqual(id, OwnPoint.newId())
    }

    func testPointFromStepReadsTitleTextAndPhotos() throws {
        let step = LiveStep(
            key: "windows/own/op_1", tradeId: "windows", status: .defect, capturedOn: nil, photos: 1,
            values: ["title": .string("Rollladen"), "text": .string("klemmt")])
        let point = try XCTUnwrap(OwnPoint(step))
        XCTAssertEqual(point.id, "op_1")
        XCTAssertEqual(point.title, "Rollladen")
        XCTAssertEqual(point.text, "klemmt")
        XCTAssertEqual(point.meta, "Mangel · 1 Foto")
        XCTAssertNil(OwnPoint(LiveStep(key: "windows/element/F1/step/1", tradeId: "windows", status: .ok, capturedOn: nil)))
        XCTAssertNil(OwnPoint(LiveStep(key: "shell/own/op_1", tradeId: "windows", status: .ok, capturedOn: nil)))
    }

    func testMetaCountsPhotos() {
        func meta(_ status: StepStatus, _ photos: Int) -> String {
            OwnPoint(tradeId: "t", id: "op", title: "", text: "", status: status, photoFiles: Array(repeating: nil, count: photos)).meta
        }
        XCTAssertEqual(meta(.ok, 0), "In Ordnung")
        XCTAssertEqual(meta(.ok, 2), "In Ordnung · 2 Fotos")
        XCTAssertEqual(meta(.defect, 1), "Mangel · 1 Foto")
    }

    func testFixturePointIsTheDemosRollladen() throws {
        let fixture = try Data(contentsOf: try XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json")))
        let steps = OwnPoint.fixtureSteps(fixture)
        XCTAssertEqual(steps.count, 1)
        let point = try XCTUnwrap(OwnPoint.byTrade(steps)["windows"]?.first)
        XCTAssertEqual(point.id, "op_demo_rollladen")
        XCTAssertEqual(point.title, "Rollladen Wohnen läuft leise")
        XCTAssertEqual(point.meta, "In Ordnung · 2 Fotos")
    }

    // MARK: - screen 14

    func testDemoSignOffCountsTheOwnPoint() async throws {
        let data = try await AppData.load(from: MockRepository.bundled())
        let model = try XCTUnwrap(data.signOffs["windows"])
        XCTAssertEqual(model.stats.map(\.value), ["13", "12", "1"])
        XCTAssertEqual(model.ownPoints.map(\.title), ["Rollladen Wohnen läuft leise"])
        XCTAssertEqual(model.ownPoints.first?.meta, "In Ordnung · 2 Fotos")
        XCTAssertEqual(model.ownPoints.first?.route, .ownPoint(tradeId: "windows", pointId: "op_demo_rollladen"))
    }

    func testAddingCountsCheckedAndOk() {
        let base = SignOffModel(
            inspectionId: "t", title: "", subtitle: "",
            stats: [.init(value: "3", label: "geprüft", tone: .surface), .init(value: "2", label: "in Ordnung", tone: .ok),
                    .init(value: "1", label: "Mangel", tone: .error)],
            defects: [], reservation: "", craftsmanLabel: "", craftsmanName: "", craftsmanStatus: "", ownerLabel: "",
            ownerName: "", ownerPending: "", signHereLabel: "", signatureLabel: "", finishLabel: "", note: "")
        let model = base.adding([
            OwnPoint(tradeId: "t", id: "a", title: "A", text: "", status: .ok),
            OwnPoint(tradeId: "t", id: "b", title: "B", text: "", status: .defect),
        ])
        // A defect point counts to Mangel through the defect it creates, not here.
        XCTAssertEqual(model.stats.map(\.value), ["5", "3", "1"])
        XCTAssertEqual(model.ownPoints.map(\.ok), [true, false])
    }

    // MARK: - store

    private func harness() async throws -> (LocalStore, LocalCaptureRepository, FileStore) {
        let fixture = try Data(contentsOf: try XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json")))
        let store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: fixture)
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("own-\(UUID().uuidString)")
        roots.append(root)
        let files = FileStore(root: root)
        try files.prepareRoot()
        let clock = FakeWallClock(millis: 1_797_584_400_000)
        let repo = LocalCaptureRepository(
            store: store, files: files, stamps: StampClock(deviceId: "dev-1", now: clock.wallClock, maxSeen: 0, last: 0),
            now: clock.wallClock, fixture: fixture, makeId: FakeIds().generator, beforeCommit: nil)
        return (store, repo, files)
    }

    func testSeededDemoPointIsALiveStep() async throws {
        let (store, _, _) = try await harness()
        let steps = try await store.liveSteps()
        let point = try XCTUnwrap(OwnPoint.byTrade(steps)["windows"]?.first)
        XCTAssertEqual(point.id, "op_demo_rollladen")
        XCTAssertEqual(point.photoFiles.count, 2)
        let ops = try await store.outbox()
        XCTAssertTrue(ops.isEmpty)
    }

    func testSaveMovesTheDraftPhotosOntoThePointAndQueuesThem() async throws {
        let (store, repo, _) = try await harness()
        let photo = try await repo.addDraftPhoto(projectId: projectId, draftId: "dp_1", jpeg: Data([0xFF, 0xD8, 1]))
        try await repo.saveOwnPoint(
            projectId: projectId, tradeId: "shell", pointId: "op_1", draftId: "dp_1", title: String(repeating: "x", count: 130),
            text: "Text", status: .ok)
        let stepId = StepKeys.recordId(projectId: projectId, stepKey: "shell/own/op_1")
        let step = try await store.record(table: .steps, id: stepId)
        XCTAssertEqual(step?.fields["stepKey"], .string("shell/own/op_1"))
        XCTAssertEqual(step?.fields["status"], .string("ok"))
        XCTAssertEqual(step?.fields["values"], .object(["title": .string(String(repeating: "x", count: 120)), "text": .string("Text")]))
        let owned = try await store.record(table: .photos, id: photo)
        XCTAssertEqual(owned?.fields["ownerTable"], .string("steps"))
        XCTAssertEqual(owned?.fields["ownerId"], .string(stepId))
        let ops = try await store.outbox().map { "\($0.kind.rawValue) \($0.table)/\($0.rowId)" }
        XCTAssertEqual(ops.count, 3)
        XCTAssertTrue(ops[0].hasPrefix("uploadFile "), ops[0])
        XCTAssertEqual(Array(ops.dropFirst()), ["upsert photos/\(photo)", "upsert steps/\(stepId)"])
        // Leaving the screen afterwards discards nothing of the saved point.
        try await repo.discardDraft(draftId: "dp_1")
        let kept = try await store.record(table: .photos, id: photo)
        XCTAssertNotNil(kept)
    }

    func testDeleteTombstonesThePointAndItsPhotos() async throws {
        let (store, repo, _) = try await harness()
        try await repo.deleteOwnPoint(projectId: projectId, tradeId: "windows", pointId: "op_demo_rollladen")
        let stepId = StepKeys.recordId(projectId: projectId, stepKey: "windows/own/op_demo_rollladen")
        let step = try await store.record(table: .steps, id: stepId)
        XCTAssertEqual(step?.deleted, true)
        let steps = try await store.liveSteps()
        XCTAssertNil(OwnPoint.byTrade(steps)["windows"])
        let ops = try await store.outbox().map { "\($0.kind.rawValue) \($0.table)" }
        XCTAssertEqual(ops.sorted(), ["upsert photos", "upsert photos", "upsert steps"])
    }

    // MARK: - protocol

    private func jpeg(_ gray: CGFloat) -> Data {
        UIGraphicsImageRenderer(size: CGSize(width: 40, height: 30)).jpegData(withCompressionQuality: 0.9) { context in
            context.cgContext.setFillColor(gray: gray, alpha: 1)
            context.fill(CGRect(x: 0, y: 0, width: 40, height: 30))
        }
    }

    func testProtocolWithoutOwnPointsKeepsItsJson() {
        let doc = ProtocolDocument(
            protocolId: "p", projectId: "x", address: "a", tradeId: "t", tradeName: "T", title: "Ti", stats: [],
            defects: [], reservation: nil, signatures: [], createdAt: "2026-12-18T09:00:00Z", createdLocal: "18.12.2026 10:00")
        XCTAssertFalse(CanonicalJSON.encode(doc.wire()).contains("ownPoints"))
        var with = doc
        with.ownPoints = [ProtocolOwnPoint(title: "R", result: "In Ordnung", text: "leise", photos: ["ab"])]
        XCTAssertTrue(CanonicalJSON.encode(with.wire()).contains(
            #""ownPoints":[{"photos":["ab"],"result":"In Ordnung","text":"leise","title":"R"}]"#))
    }

    func testExportPutsOwnPointsAndTheirPhotosIntoThePDF() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("own-pdf-\(UUID().uuidString)")
        roots.append(root)
        let files = FileStore(root: root)
        try files.prepareRoot()
        var urls: [URL?] = []
        for (i, color) in [0.1, 0.3, 0.5, 0.7, 0.9].enumerated() {
            let url = root.appendingPathComponent("p\(i).jpg")
            try jpeg(color).write(to: url)
            urls.append(url)
        }
        urls.append(nil)  // a photo without file (demo) is left out
        let point = OwnPoint(
            tradeId: "windows", id: "op_1", title: "Rollladen", text: "läuft leise", status: .defect, photoFiles: urls)
        var strokes = SignatureStrokes(bounds: CGRect(x: 0, y: 0, width: 100, height: 40))
        strokes.begin(at: CGPoint(x: 1, y: 1))
        strokes.extend(to: CGPoint(x: 50, y: 20))
        strokes.end()
        let model = SignOffModel(
            inspectionId: "windows", title: "Abnahme abschließen", subtitle: "", stats: [], defects: [], reservation: "",
            craftsmanLabel: "Handwerker", craftsmanName: "A", craftsmanStatus: "", ownerLabel: "Bauherr", ownerName: "B",
            ownerPending: "", signHereLabel: "", signatureLabel: "", finishLabel: "", note: "")
        let project = Project(
            id: "pr1", buildingType: "", address: "Musterweg 12", constructionStart: "", moveIn: "",
            phase: Project.Phase(current: 1, total: 1, tradeId: "windows", progressPercent: 0), unreadNotifications: 0,
            owner: Project.Owner(name: "B", initials: "B", email: "", role: ""))
        let exported = try ProtocolExporter.export(
            signOff: model, project: project, tradeName: "Fenster & Türen", strokes: strokes,
            clock: FakeWallClock(millis: 1_797_584_400_000).wallClock, files: files, ownPoints: [point])
        XCTAssertEqual(exported.doc.ownPoints.count, 1)
        XCTAssertEqual(exported.doc.ownPoints[0].result, "Mangel")
        XCTAssertEqual(exported.doc.ownPoints[0].photos.count, 5)
        XCTAssertEqual(exported.doc.ownPoints[0].photos[0], SHA256.hash(data: try Data(contentsOf: urls[0]!)).map { String(format: "%02x", $0) }.joined())
        let pdf = String(decoding: try Data(contentsOf: exported.fileURL), as: UTF8.self)
        XCTAssertTrue(pdf.contains("Eigene Pr"))
        XCTAssertTrue(pdf.contains("(Rollladen \u{FFFD} Mangel) Tj") || pdf.contains("Rollladen"))
        // Four of the five photos, each one DCTDecode image drawn once.
        XCTAssertEqual(pdf.components(separatedBy: "/Filter /DCTDecode").count - 1, 4)
        XCTAssertEqual(pdf.components(separatedBy: " Do Q").count - 1, 4)
        XCTAssertTrue(pdf.contains("/XObject << /Im1 "))
        let again = try ProtocolExporter.export(
            signOff: model, project: project, tradeName: "Fenster & Türen", strokes: strokes,
            clock: FakeWallClock(millis: 1_797_584_400_000).wallClock, files: files, ownPoints: [point])
        XCTAssertEqual(again.fileSha256, exported.fileSha256)
    }
}
