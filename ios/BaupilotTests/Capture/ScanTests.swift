import ImageIO
import UIKit
import UniformTypeIdentifiers
import XCTest
@testable import Baupilot

/// docs/ux-review-2-scannen.md SC-2–SC-6: scans and photos become one PDF of JPEG pages without metadata, and a receipt
/// is written with its expense in one transaction (Android: ScanTest).
@MainActor
final class ScanTests: XCTestCase {
    private let projectId = "musterweg-12"
    private var roots: [URL] = []

    override func tearDown() {
        for root in roots { try? FileManager.default.removeItem(at: root) }
        roots = []
        super.tearDown()
    }

    // MARK: - images → PDF

    /// A JPEG with GPS and EXIF, as a camera writes it.
    private func photo(width: Int = 400, height: Int = 300) throws -> Data {
        let image = UIGraphicsImageRenderer(size: CGSize(width: width, height: height)).image { context in
            UIColor(Tokens.accent.color).setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
        let out = NSMutableData()
        let destination = try XCTUnwrap(CGImageDestinationCreateWithData(out, UTType.jpeg.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, try XCTUnwrap(image.cgImage), [
            kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 52.5, kCGImagePropertyGPSLongitude: 13.4],
            kCGImagePropertyExifDictionary: [kCGImagePropertyExifUserComment: "Baustelle"],
        ] as CFDictionary)
        XCTAssertTrue(CGImageDestinationFinalize(destination))
        let data = out as Data
        let source = try XCTUnwrap(CGImageSourceCreateWithData(data as CFData, nil))
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        XCTAssertNotNil(properties?[kCGImagePropertyGPSDictionary], "the fixture carries GPS")
        return data
    }

    private func presenter() -> DocumentPresenter {
        let presenter = DocumentPresenter()
        presenter.now = { Date(timeIntervalSince1970: 1_797_500_000) }  // 17.12.2026 in Berlin
        return presenter
    }

    private func picked(_ presenter: DocumentPresenter, _ finish: (DocumentPresenter) -> Void) async -> PickedDocument? {
        let task = Task { await presenter.pick(title: DocumentSourceCopy.receiptTitle) }
        while presenter.step != .choose { await Task.yield() }
        XCTAssertEqual(presenter.title, "Beleg hinzufügen")
        finish(presenter)
        return await task.value
    }

    func testAPhotoBecomesOneA4WidePageWithoutGPSOrExif() async throws {
        let presenter = presenter()
        let jpeg = try photo()
        let result = await picked(presenter) { $0.chooseLibrary(); $0.finishPhoto(jpeg) }
        let document = try XCTUnwrap(result)
        XCTAssertEqual(document.name, "Foto 17.12.2026")
        let text = String(decoding: document.data, as: UTF8.self)
        XCTAssertTrue(text.hasPrefix("%PDF-"))
        XCTAssertTrue(text.contains("/Count 1 "))
        XCTAssertTrue(text.contains("/MediaBox [0 0 595 446.25]"))
        XCTAssertTrue(text.contains("/Filter /DCTDecode"))
        let embedded = try XCTUnwrap(Self.firstJPEG(in: document.data))
        let source = try XCTUnwrap(CGImageSourceCreateWithData(embedded as CFData, nil))
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        XCTAssertNil(properties?[kCGImagePropertyGPSDictionary])
        XCTAssertNil((properties?[kCGImagePropertyExifDictionary] as? [CFString: Any])?[kCGImagePropertyExifUserComment])
        XCTAssertNil(presenter.notice)
    }

    func testAScanKeepsItsPagesInOrder() async throws {
        let presenter = presenter()
        let pages = [try photo(width: 300, height: 600), try photo(width: 600, height: 300)]
        let result = await picked(presenter) { $0.step = .scan; $0.finishScan(pages) }
        let document = try XCTUnwrap(result)
        XCTAssertEqual(document.name, "Scan 17.12.2026")
        let text = String(decoding: document.data, as: UTF8.self)
        XCTAssertTrue(text.contains("/Count 2 "))
        let first = try XCTUnwrap(text.range(of: "/MediaBox [0 0 595 1190]"))
        let second = try XCTUnwrap(text.range(of: "/MediaBox [0 0 595 297.5]"))
        XCTAssertLessThan(first.lowerBound, second.lowerBound)
    }

    func testAFailedScanOrUnreadablePhotoShowsItsHintAndReturnsNothing() async {
        let scanner = presenter()
        let none = await picked(scanner) { $0.step = .scan; $0.finishScan(nil) }
        XCTAssertNil(none)
        XCTAssertEqual(scanner.notice, "Der Scanner ist gerade nicht verfügbar. Wählen Sie ein Foto oder eine Datei.")
        let library = presenter()
        let unreadable = await picked(library) { $0.chooseLibrary(); $0.finishPhoto(Data([1, 2, 3])) }
        XCTAssertNil(unreadable)
        XCTAssertEqual(library.notice, "Das Foto konnte nicht gelesen werden.")
    }

    func testCancelAndRefusedCameraReturnNothing() async {
        let cancelled = presenter()
        let none = await picked(cancelled) { $0.finish(nil) }
        XCTAssertNil(none)
        XCTAssertNil(cancelled.notice)
        let denied = presenter()
        denied.cameraAccess = { .denied }
        let refused = await picked(denied) { presenter in Task { await presenter.chooseScan() } }
        XCTAssertNil(refused)
        XCTAssertTrue(denied.cameraDenied)
    }

    private static func firstJPEG(in pdf: Data) -> Data? {
        let bytes = [UInt8](pdf)
        guard let start = (0..<bytes.count - 1).first(where: { bytes[$0] == 0xFF && bytes[$0 + 1] == 0xD8 }),
              let end = (start..<bytes.count - 1).first(where: { bytes[$0] == 0xFF && bytes[$0 + 1] == 0xD9 }) else { return nil }
        return Data(bytes[start...end + 1])
    }

    // MARK: - receipt (SC-5)

    private func stores() async throws -> (LocalStore, LocalCaptureRepository, LocalProjects, LocalRepository, FileStore) {
        let fixture = try Data(contentsOf: XCTUnwrap(Bundle.main.url(forResource: "baupilot", withExtension: "json")))
        let store = try LocalStore.make(inMemory: true, url: nil)
        try await store.seedIfNeeded(fixture: fixture)
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("scan-\(UUID().uuidString)")
        roots.append(root)
        let files = FileStore(root: root)
        try files.prepareRoot()
        let now = Date(timeIntervalSince1970: 1_797_500_000)
        let stamps = StampClock(deviceId: "dev-1", now: { now }, maxSeen: 0, last: 0)
        let capture = LocalCaptureRepository(store: store, files: files, stamps: stamps, now: { now }, fixture: fixture)
        return (store, capture, LocalProjects(store: store, stamps: stamps, fixture: fixture),
                LocalRepository(store: store, fixture: fixture, clock: { now }), files)
    }

    func testAReceiptIsWrittenWithItsExpenseAndRemovingItOnlyUnlinks() async throws {
        let (store, capture, projects, repository, files) = try await stores()
        let staged = try await capture.stageReceipt(
            projectId: projectId, tradeId: "tiles", title: DocumentSourceCopy.receiptName("Silikon"), data: Data("%PDF-1.4 x".utf8))
        let before = try await store.outbox().count
        let expense = ExpenseRecord(id: "", title: "Silikon", vendor: nil, amountCents: 4215, date: "2026-12-12", tradeId: "tiles")
        let added = try await projects.saveExpense(projectId: projectId, expense: expense, userId: "u", receipt: staged)
        let id = try XCTUnwrap(added)
        let ops = try await store.outbox().dropFirst(before).map { "\($0.kind.rawValue) \($0.table)/\($0.rowId)" }
        XCTAssertEqual(ops, ["uploadFile /\(staged.id)", "upsert documents/\(staged.id)", "upsert expenses/\(id)"])
        let found = try await store.record(table: .documents, id: staged.id)
        let document = try XCTUnwrap(found)
        XCTAssertEqual(document.fields["kind"], .string("invoice"))
        XCTAssertEqual(document.fields["title"], .string("Beleg · Silikon"))
        XCTAssertEqual(document.fields["tradeId"], .string("tiles"))
        let saved = try await repository.costInputs().expenses.first { $0.id == id }
        XCTAssertEqual(saved?.documentId, staged.id)

        var unlinked = try XCTUnwrap(saved)
        unlinked.documentId = ""
        _ = try await projects.saveExpense(projectId: projectId, expense: unlinked, userId: "u")
        let row = try await store.records(projectId: projectId, table: .expenses).first { $0.fields["id"] == .string(id) }
        XCTAssertEqual(row?.fields["documentId"], .string(""))
        let after = try await repository.costInputs().expenses.first { $0.id == id }
        XCTAssertNil(after?.documentId)
        let kept = try await store.record(table: .documents, id: staged.id)
        XCTAssertEqual(kept?.deleted, false)
        XCTAssertTrue(FileManager.default.fileExists(atPath: try files.url(projectId: projectId, kind: .documents, id: staged.id).path))
    }

    func testADiscardedOrRefusedReceiptLeavesNothing() async throws {
        let (store, capture, _, _, files) = try await stores()
        let before = try await store.outbox().count
        let staged = try await capture.stageReceipt(projectId: projectId, tradeId: nil, title: "Beleg · X", data: Data("%PDF-1.4".utf8))
        let url = try files.url(projectId: projectId, kind: .documents, id: staged.id)
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
        capture.discardStaged(staged)
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
        do {
            _ = try await capture.stageReceipt(projectId: projectId, tradeId: nil, title: "Beleg · X", data: Data("JPEG".utf8))
            XCTFail("not a PDF")
        } catch {
            XCTAssertEqual(error as? CaptureError, .notPDF)
        }
        let after = try await store.outbox().count
        XCTAssertEqual(after, before)
        let row = try await store.record(table: .documents, id: staged.id)
        XCTAssertNil(row)
    }
}
