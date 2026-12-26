import SwiftUI
import XCTest
@testable import Baupilot

/// docs/ux-review-maengel.md MA-16b: screen 69 „Protokoll prüfen“ against its app golden (same tolerances), and the
/// golden within 1.5 % of the design PNG.
@MainActor
final class ProtocolReviewSnapshotTests: XCTestCase {
    static let name = "ProtokollPruefen"

    private func view() async throws -> some View {
        BaupilotFonts.registerIfNeeded()
        let data = try await AppData.load(from: MockRepository.bundled())
        var state = try XCTUnwrap(DebugScreens.navigation(named: Self.name))
        return AppContent(navigation: Binding(get: { state }, set: { state = $0 }), data: data)
            .background(Tokens.bg.color)
    }

    func testLight() async throws { try GoldenSnapshot.verify(try await view(), name: Self.name, mode: .light) }

    func testDark() async throws { try GoldenSnapshot.verify(try await view(), name: Self.name, mode: .dark) }

    func testGoldenIsWithinOnePointFivePercentOfItsDesign() throws {
        try XCTSkipIf(GoldenSnapshot.isRecording, "record mode writes goldens")
        for mode in [SnapshotMode.light, .dark] {
            let golden = try ReferenceSnapshot.loadImage(at: GoldenSnapshot.goldenURL(name: Self.name, mode: mode))
            let design = try ReferenceSnapshot.loadReference(name: Self.name, mode: mode)
            let percent = try M10SnapshotTests.meanDeltaPercent(golden, design)
            print("MA-GOLDEN \(Self.name) \(mode.rawValue) \(String(format: "%.2f", percent)) %")
            XCTAssertLessThanOrEqual(percent, M10SnapshotTests.designTolerance, "\(mode.rawValue): \(percent) %")
        }
    }
}
