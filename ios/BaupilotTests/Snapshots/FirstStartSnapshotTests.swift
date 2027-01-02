import SwiftUI
import XCTest
@testable import Baupilot

/// docs/ux-review-2-erster-start.md: the gallery states of the overview and the switcher (`<Screen>_<Zustand>`) drawn by
/// the real shell, against their app goldens and within 1.5 % of
/// docs/ux-review-2/erster-start/zustaende/<Screen>_<Zustand>_ios_<mode>.png. Same tolerances as every snapshot.
@MainActor
final class FirstStartSnapshotTests: XCTestCase {
    static let states = ["Home_Schritte", "Home_Beispiel", "Home_SyncFehler", "Home_Bestaetigen", "ProjektWechseln_Beispiel"]

    private func view(_ name: String) async throws -> AnyView {
        BaupilotFonts.registerIfNeeded()
        let data = try await AppData.load(from: MockRepository.bundled())
        var state = try XCTUnwrap(DebugScreens.navigation(named: name == "ProjektWechseln_Beispiel" ? "ProjektWechseln" : "Home"))
        let content = AppContent(navigation: Binding(get: { state }, set: { state = $0 }), data: data)
            .background(Tokens.bg.color)
        switch name {
        case "Home_Schritte":
            return AnyView(content.environment(\.shellStates, ShellStates(firstSteps: FirstStepsCopy.sample)))
        case "Home_SyncFehler":
            return AnyView(content.environment(
                \.shellStates, ShellStates(sync: SyncStatus(offline: false, pending: 0, lastSyncAt: nil, failed: 2))))
        case "Home_Bestaetigen":
            // docs/willkommen-und-bestaetigung.md WB-3: the address is not confirmed yet.
            return AnyView(content.environment(\.shellStates, ShellStates(emailReminder: true)))
        default:
            return AnyView(content.environment(\.exampleMode, ExampleMode(onCreate: {}, onEnd: {})))
        }
    }

    func testLight() async throws {
        for name in Self.states { try GoldenSnapshot.verify(try await view(name), name: name, mode: .light) }
    }

    func testDark() async throws {
        for name in Self.states { try GoldenSnapshot.verify(try await view(name), name: name, mode: .dark) }
    }

    func testEveryGoldenIsWithinOnePointFivePercentOfItsDesign() throws {
        try XCTSkipIf(GoldenSnapshot.isRecording, "record mode writes goldens")
        for name in Self.states {
            for mode in [SnapshotMode.light, .dark] {
                let golden = try ReferenceSnapshot.loadImage(at: GoldenSnapshot.goldenURL(name: name, mode: mode))
                let design = try ReferenceSnapshot.loadImage(at: ReferenceSnapshot.repoRootURL
                    .appendingPathComponent("docs/ux-review-2/erster-start/zustaende/\(name)_ios_\(mode.rawValue).png"))
                let percent = try M10SnapshotTests.meanDeltaPercent(golden, design)
                print("ES-GOLDEN \(name) \(mode.rawValue) \(String(format: "%.2f", percent)) %")
                XCTAssertLessThanOrEqual(percent, M10SnapshotTests.designLimit(name), "\(name) \(mode.rawValue): \(percent) %")
            }
        }
    }
}
