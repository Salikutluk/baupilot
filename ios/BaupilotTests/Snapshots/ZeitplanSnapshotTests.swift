import SwiftUI
import XCTest
@testable import Baupilot

/// docs/ux-review-zeitplan.md (ZP-I…): screen 68, the Zeitplan as „Balken“, against its app golden (M10-D5, same
/// tolerances), and the golden within 1.5 % of the approved design PNG. Screen 3 (the list) is in ScreenSnapshotTests.
@MainActor
final class ZeitplanSnapshotTests: XCTestCase {
    private func view() async throws -> some View {
        BaupilotFonts.registerIfNeeded()
        let data = try await AppData.load(from: MockRepository.bundled())
        var state = try XCTUnwrap(DebugScreens.navigation(named: "ZeitplanBalken"))
        return AppContent(navigation: Binding(get: { state }, set: { state = $0 }), data: data).background(Tokens.bg.color)
    }

    func testLight() async throws { try GoldenSnapshot.verify(try await view(), name: "ZeitplanBalken", mode: .light) }

    func testDark() async throws { try GoldenSnapshot.verify(try await view(), name: "ZeitplanBalken", mode: .dark) }

    func testGoldenIsWithinOnePointFivePercentOfItsDesign() throws {
        try XCTSkipIf(GoldenSnapshot.isRecording, "record mode writes goldens")
        for mode in [SnapshotMode.light, .dark] {
            let golden = try ReferenceSnapshot.loadImage(at: GoldenSnapshot.goldenURL(name: "ZeitplanBalken", mode: mode))
            let design = try ReferenceSnapshot.loadReference(name: "ZeitplanBalken", mode: mode)
            let percent = try M10SnapshotTests.meanDeltaPercent(golden, design)
            print("ZP-GOLDEN ZeitplanBalken \(mode.rawValue) \(String(format: "%.2f", percent)) %")
            XCTAssertLessThanOrEqual(percent, M10SnapshotTests.designTolerance, "ZeitplanBalken \(mode.rawValue): \(percent) %")
        }
    }
}
