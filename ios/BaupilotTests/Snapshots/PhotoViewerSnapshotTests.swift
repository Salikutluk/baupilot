import SwiftUI
import XCTest
@testable import Baupilot

/// docs/ux-review-3.md: screen 76 „Foto ansehen“ (UX3-11) against its app golden and design/reference/ios, and the
/// Gewerk-Menü state with „Behobene Mängel als PDF“ (UX3-2) against docs/ux-review-3/zustaende.
@MainActor
final class PhotoViewerSnapshotTests: XCTestCase {
    static let names = ["FotoAnsicht", "GewerkMenue_Bericht"]

    /// The prototype's content: „Ortgang links nicht verklebt“, 2 photos (not on this device), photo 1.
    static var prototype: PhotoViewerContent {
        PhotoViewerContent(
            photos: [.missing, .missing], index: 0, title: "Ortgang links nicht verklebt",
            sub: PhotoViewerCopy.defect("Dachdecker"))
    }

    private func view(_ name: String) async throws -> AnyView {
        BaupilotFonts.registerIfNeeded()
        if name == "FotoAnsicht" { return AnyView(PhotoViewer(content: Self.prototype)) }
        let data = try await AppData.load(from: MockRepository.bundled())
        let model = try XCTUnwrap(data.trades["screed"])
        return AnyView(ZStack {
            GewerkScreen(model: model, backLabel: "Übersicht", onBack: {}, onAction: { _ in })
            M10ScreenView(screen: .gewerkMenue, report: true)
        }.background(Tokens.bg.color))
    }

    private static func design(_ name: String, _ mode: SnapshotMode) throws -> UIImage {
        if name == "FotoAnsicht" { return try ReferenceSnapshot.loadReference(name: name, mode: mode) }
        return try ReferenceSnapshot.loadImage(at: ReferenceSnapshot.repoRootURL
            .appendingPathComponent("docs/ux-review-3/zustaende/\(name)_ios_\(mode.rawValue).png"))
    }

    func testLight() async throws {
        for name in Self.names { try GoldenSnapshot.verify(try await view(name), name: name, mode: .light) }
    }

    func testDark() async throws {
        for name in Self.names { try GoldenSnapshot.verify(try await view(name), name: name, mode: .dark) }
    }

    func testEveryGoldenIsWithinOnePointFivePercentOfItsDesign() throws {
        try XCTSkipIf(GoldenSnapshot.isRecording, "record mode writes goldens")
        for name in Self.names {
            for mode in [SnapshotMode.light, .dark] {
                let golden = try ReferenceSnapshot.loadImage(at: GoldenSnapshot.goldenURL(name: name, mode: mode))
                let percent = try M10SnapshotTests.meanDeltaPercent(golden, try Self.design(name, mode))
                print("UX3-GOLDEN \(name) \(mode.rawValue) \(String(format: "%.2f", percent)) %")
                XCTAssertLessThanOrEqual(percent, M10SnapshotTests.designTolerance, "\(name) \(mode.rawValue): \(percent) %")
            }
        }
    }
}
