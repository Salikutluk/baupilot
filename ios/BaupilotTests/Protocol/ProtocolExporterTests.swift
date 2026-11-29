import CryptoKit
import XCTest
@testable import Baupilot

final class ProtocolExporterTests: XCTestCase {
    private var root: URL!
    private var files: FileStore!
    /// 2026-11-26T09:30:15Z; the 123 ms must not leak into `createdAt`.
    private let clock = FakeWallClock(millis: 1_795_685_415_123)

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory
            .appendingPathComponent("protocol-exporter-\(UUID().uuidString)", isDirectory: true)
        files = FileStore(root: root)
        try files.prepareRoot()
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: root)
    }

    private func project() -> Project {
        Project(
            id: "pr1", buildingType: "Einfamilienhaus", address: "Hauptstr. 1 (Haus)", constructionStart: "03/2026",
            moveIn: "03/2027", phase: Project.Phase(current: 3, total: 12, tradeId: "rohbau", progressPercent: 25),
            unreadNotifications: 0,
            owner: Project.Owner(name: "Familie Berger", initials: "FB", email: "b@example.de", role: "Bauherr"))
    }

    private func signOff(reservation: String = "Vorbehalt: 500 € bis zur Nachbesserung") -> SignOffModel {
        SignOffModel(
            inspectionId: "elektro", title: "Abnahme Elektro", subtitle: "Sub",
            stats: [.init(value: "12", label: "Punkte geprüft", tone: .ok), .init(value: "2", label: "Mängel", tone: .error)],
            defects: [.init(title: "Steckdose schief", meta: "Flur", due: "Frist 03.12.2026")],
            reservation: reservation, craftsmanLabel: "Handwerker", craftsmanName: "Max Mustermann",
            craftsmanStatus: "signiert", ownerLabel: "Bauherr", ownerName: "Familie Berger", ownerPending: "offen",
            signHereLabel: "hier", signatureLabel: "Unterschrift", finishLabel: "Fertig", note: "n")
    }

    private func strokes() -> SignatureStrokes {
        var s = SignatureStrokes(bounds: CGRect(x: 0, y: 0, width: 300, height: 100))
        s.begin(at: CGPoint(x: 10, y: 10.3))
        s.extend(to: CGPoint(x: 100, y: 50))
        s.extend(to: CGPoint(x: 200, y: 90))
        s.end()
        return s
    }

    private func export(
        _ model: SignOffModel? = nil, strokes: SignatureStrokes? = nil, files store: FileStore? = nil
    ) throws -> ExportedProtocol {
        try ProtocolExporter.export(
            signOff: model ?? signOff(), project: project(), tradeName: "Elektro", strokes: strokes ?? self.strokes(),
            clock: clock.wallClock, files: store ?? files)
    }

    private func sha(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    func testExporterWritesFileWhoseShaMatches() throws {
        let out = try export()
        let bytes = try Data(contentsOf: out.fileURL)
        XCTAssertEqual(sha(bytes), out.fileSha256)
        XCTAssertEqual(out.contentJson, CanonicalJSON.encode(out.doc.wire()))
        XCTAssertEqual(sha(Data(out.contentJson.utf8)), out.contentSha256)
        XCTAssertTrue(out.fileURL.path.hasSuffix("projects/pr1/protocols/\(out.doc.protocolId).pdf"))
        XCTAssertTrue(String(data: bytes, encoding: .isoLatin1)!.contains("SHA-256 Inhalt: \(out.contentSha256)"))
    }

    func testDocumentCarriesModelFieldsAndBerlinTime() throws {
        let doc = try export().doc
        XCTAssertEqual(doc.createdAt, "2026-11-26T09:30:15Z")
        XCTAssertEqual(doc.createdLocal, "26.11.2026 10:30")
        XCTAssertEqual(doc.projectId, "pr1")
        XCTAssertEqual(doc.address, "Hauptstr. 1 (Haus)")
        XCTAssertEqual(doc.tradeId, "elektro")
        XCTAssertEqual(doc.tradeName, "Elektro")
        XCTAssertEqual(doc.title, "Abnahme Elektro")
        XCTAssertEqual(doc.stats, ["12 Punkte geprüft", "2 Mängel"])
        XCTAssertEqual(doc.defects, ["Steckdose schief · Flur · Frist 03.12.2026"])
        XCTAssertEqual(doc.reservation, "Vorbehalt: 500 € bis zur Nachbesserung")
        XCTAssertNil(try export(signOff(reservation: "  ")).doc.reservation)
    }

    func testOwnerDrawsCapturedStrokesAndCraftsmanIsTextOnly() throws {
        let out = try export()
        XCTAssertEqual(out.doc.signatures.map(\.role), ["owner", "craftsman"])
        let owner = out.doc.signatures[0]
        XCTAssertEqual(owner.name, "Familie Berger")
        XCTAssertEqual(owner.label, "Bauherr")
        XCTAssertEqual(owner.strokes, StrokesDTO(w: 300, h: 100, strokes: [[10, 10.3, 100, 50, 200, 90]]))
        XCTAssertEqual(owner.signedAt, "26.11.2026 10:30")
        XCTAssertEqual(
            out.doc.signatures[1],
            SignatureBlock(role: "craftsman", name: "Max Mustermann", label: "Handwerker", strokes: nil, signedAt: nil))
        let text = String(data: try Data(contentsOf: out.fileURL), encoding: .isoLatin1)!
        XCTAssertTrue(text.contains("\\(keine Unterschrift auf diesem Ger\u{E4}t erfasst\\)"))
        XCTAssertTrue(text.contains("Max Mustermann"))
    }

    func testSameInputGivesIdenticalBytes() throws {
        let other = FileStore(root: root.appendingPathComponent("second", isDirectory: true))
        let a = try export()
        let b = try export(files: other)
        XCTAssertEqual(a.doc.protocolId, b.doc.protocolId)
        XCTAssertEqual(try Data(contentsOf: a.fileURL), try Data(contentsOf: b.fileURL))
        XCTAssertEqual(a.fileSha256, b.fileSha256)
    }

    func testBerlinTimeFollowsDaylightSavingTime() throws {
        let cases: [(Int64, String, String)] = [
            (1_795_685_415_000, "2026-11-26T09:30:15Z", "26.11.2026 10:30"),
            (1_782_900_000_000, "2026-07-01T10:00:00Z", "01.07.2026 12:00"),
            (1_774_745_999_000, "2026-03-29T00:59:59Z", "29.03.2026 01:59"),
            (1_774_746_000_000, "2026-03-29T01:00:00Z", "29.03.2026 03:00"),
            (1_792_889_999_000, "2026-10-25T00:59:59Z", "25.10.2026 02:59"),
            (1_792_890_000_000, "2026-10-25T01:00:00Z", "25.10.2026 02:00"),
        ]
        for (millis, utc, local) in cases {
            clock.set(millis: millis)
            let doc = try export().doc
            XCTAssertEqual(doc.createdAt, utc)
            XCTAssertEqual(doc.createdLocal, local, utc)
        }
    }

    func testProtocolIdIsPrefixedHashOfInspectionAndSecond() {
        // printf 'elektro/2026-11-26T09:30:15Z' | shasum -a 256 | cut -c1-32
        XCTAssertEqual(
            ProtocolExporter.protocolId(inspectionId: "elektro", createdAt: "2026-11-26T09:30:15Z"),
            "pr_b531b70acf099e9718e2d0ab61be8cd4")
        XCTAssertEqual(try export().doc.protocolId, "pr_b531b70acf099e9718e2d0ab61be8cd4")
    }

    func testRefusesWithoutOwnerSignature() {
        let empty = SignatureStrokes(bounds: CGRect(x: 0, y: 0, width: 300, height: 100))
        XCTAssertThrowsError(try export(strokes: empty)) {
            XCTAssertEqual($0 as? ProtocolExportError, .missingOwnerSignature)
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: root.appendingPathComponent("projects").path))
    }

    func testStrokeCoordinatesPassThroughFloat() {
        XCTAssertEqual(ProtocolExporter.shortDouble(CGFloat(Float(12.3))), 12.3)
        XCTAssertEqual(ProtocolExporter.shortDouble(10.3), 10.3)
    }
}
