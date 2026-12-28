import SwiftUI
import XCTest
@testable import Baupilot

/// docs/ux-review-2-scannen.md: screen 74 „Dokument hinzufügen“ against its app golden and the design PNG, and the
/// package's states against their app goldens and within 1.5 % of docs/ux-review-2/scannen/zustaende/. „Ausgabe“ (54)
/// itself is in M10SnapshotTests. Same tolerances as every snapshot.
@MainActor
final class ScanSnapshotTests: XCTestCase {
    static let screen = "DokQuelle"
    static let states = ["DokQuelle_Beleg", "Ausgabe_Beleg"]

    private func view(_ name: String) async throws -> AnyView {
        BaupilotFonts.registerIfNeeded()
        switch name {
        case "Ausgabe_Beleg":
            return AnyView(ExpenseScreen(live: nil, sampleReceipt: true).background(Tokens.bg.color))
        case "DokQuelle_Beleg":
            return AnyView(ZStack {
                M10ScreenView(screen: .ausgabe, live: nil).background(Tokens.bg.color)
                DocumentSourceSheet(
                    title: DocumentSourceCopy.receiptTitle, onScan: {}, onLibrary: {}, onFile: {}, onCancel: {})
            })
        default:
            // Screen 74 over „Dokumente“, as `RootView` lays it over the app.
            let data = try await AppData.load(from: MockRepository.bundled())
            var state = try XCTUnwrap(DebugScreens.navigation(named: "Dokumente"))
            let content = AppContent(navigation: Binding(get: { state }, set: { state = $0 }), data: data)
                .background(Tokens.bg.color)
            return AnyView(ZStack { content; DocumentSourceSheet(onScan: {}, onLibrary: {}, onFile: {}, onCancel: {}) })
        }
    }

    private static func design(_ name: String, _ mode: SnapshotMode) throws -> UIImage {
        guard name != screen else { return try ReferenceSnapshot.loadReference(name: name, mode: mode) }
        return try ReferenceSnapshot.loadImage(at: ReferenceSnapshot.repoRootURL
            .appendingPathComponent("docs/ux-review-2/scannen/zustaende/\(name)_ios_\(mode.rawValue).png"))
    }

    func testLight() async throws {
        for name in [Self.screen] + Self.states { try GoldenSnapshot.verify(try await view(name), name: name, mode: .light) }
    }

    func testDark() async throws {
        for name in [Self.screen] + Self.states { try GoldenSnapshot.verify(try await view(name), name: name, mode: .dark) }
    }

    func testEveryGoldenIsWithinOnePointFivePercentOfItsDesign() throws {
        try XCTSkipIf(GoldenSnapshot.isRecording, "record mode writes goldens")
        for name in [Self.screen] + Self.states {
            for mode in [SnapshotMode.light, .dark] {
                let golden = try ReferenceSnapshot.loadImage(at: GoldenSnapshot.goldenURL(name: name, mode: mode))
                let percent = try M10SnapshotTests.meanDeltaPercent(golden, try Self.design(name, mode))
                print("SC-GOLDEN \(name) \(mode.rawValue) \(String(format: "%.2f", percent)) %")
                XCTAssertLessThanOrEqual(percent, M10SnapshotTests.designTolerance, "\(name) \(mode.rawValue): \(percent) %")
            }
        }
    }
}
