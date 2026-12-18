import SwiftUI
import XCTest
@testable import Baupilot

/// docs/eigene-pruefpunkte.md (EP-I8): screens 14, 59 and 60 against their app goldens (M10-D5, same tolerances), and
/// each golden within 1.5 % of the approved design PNG.
@MainActor
final class OwnPointSnapshotTests: XCTestCase {
    static let names = ["AbnSignatur", "EigenerPruefpunkt", "FotoQuelle"]

    private func view(_ name: String) async throws -> AnyView {
        BaupilotFonts.registerIfNeeded()
        let data = try await AppData.load(from: MockRepository.bundled())
        var state = try XCTUnwrap(DebugScreens.navigation(named: name == "FotoQuelle" ? "EigenerPruefpunkt" : name))
        let content = AppContent(navigation: Binding(get: { state }, set: { state = $0 }), data: data)
            .background(Tokens.bg.color)
        guard name == "FotoQuelle" else { return AnyView(content) }
        // Screen 60 is the source sheet over screen 59, as `RootView` lays it over the app.
        return AnyView(ZStack { content; PhotoSourceSheet(onCamera: {}, onLibrary: {}, onCancel: {}) })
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
                let design = try ReferenceSnapshot.loadReference(name: name, mode: mode)
                let percent = try M10SnapshotTests.meanDeltaPercent(golden, design)
                print("EP-GOLDEN \(name) \(mode.rawValue) \(String(format: "%.2f", percent)) %")
                XCTAssertLessThanOrEqual(percent, M10SnapshotTests.designTolerance, "\(name) \(mode.rawValue): \(percent) %")
            }
        }
    }
}
