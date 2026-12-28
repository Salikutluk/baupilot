import SwiftUI
import XCTest
@testable import Baupilot

/// docs/ux-review-2-felder.md: screen 73 „Als behoben markieren“ (FE-6) against its app golden and the design PNG, and
/// the package's states (`<Screen>_<Zustand>`) against their app goldens and within 1.5 % of
/// docs/ux-review-2/felder/zustaende/<Screen>_<Zustand>_ios_<mode>.png. Same tolerances as every snapshot.
@MainActor
final class FieldsSnapshotTests: XCTestCase {
    static let screen = "BehobenMarkieren"
    static let states = [
        "HausFragen_Frage6", "HausFragen_Frage7", "ZeitplanVorschau_Einzug", "BehobeneMaengel_Foto", "BehobenMarkieren_Foto",
    ]

    private func view(_ name: String) async throws -> AnyView {
        BaupilotFonts.registerIfNeeded()
        switch name {
        case "HausFragen_Frage6":
            return AnyView(HausFragenScreen(question: 6, answers: HausAnswers(basement: 1), month: "März 2027").background(Tokens.bg.color))
        case "HausFragen_Frage7":
            return AnyView(HausFragenScreen(question: 7, answers: HausAnswers(basement: 1), month: "Mai 2028").background(Tokens.bg.color))
        case "ZeitplanVorschau_Einzug":
            var plan = HausCopy.samplePlan
            plan.moveInMonth = RealProject.month("Mai 2028")
            return AnyView(ZeitplanVorschauScreen(plan: plan).background(Tokens.bg.color))
        case "BehobeneMaengel_Foto":
            // FE-8 gallery state: the newest row carries a photo whose file is not on the device (the placeholder).
            var live = M10ProjectsLive()
            let rows: [ResolvedRow] = M10Copy.resolved.enumerated().map { ($1.0, $1.1, $1.2, photo: $0 == 0 ? .some(nil) : nil) }
            live.resolved = (rows, 12)
            return AnyView(M10ScreenView(screen: .behobeneMaengel, live: live).background(Tokens.bg.color))
        default:
            // Screen 73 over „Offene Mängel“, as `AppShell` lays it over the app; the state holds a photo (the placeholder).
            let data = try await AppData.load(from: MockRepository.bundled())
            var state = try XCTUnwrap(DebugScreens.navigation(named: "AbnMaengel"))
            let content = AppContent(navigation: Binding(get: { state }, set: { state = $0 }), data: data)
                .background(Tokens.bg.color)
            let title = try XCTUnwrap(data.defectsBoard.cards.first?.title)
            return AnyView(ZStack {
                content
                ResolveDefectSheet(
                    title: title, now: data.now, photo: name == Self.screen ? nil : Data(), onConfirm: { _ in }, onCancel: {})
            })
        }
    }

    /// A state of a screen with an accepted value (M10SnapshotTests.acceptedAbove, I-D1) keeps that value: „Behobene
    /// Mängel“ itself is 2.53 / 2.22 % from its design, the photo row adds 0.01 (docs/ux-review-2-felder.md, Präzisierungen
    /// iOS). Every other image keeps 1.5 %.
    static func limit(_ name: String) -> Double {
        name == "BehobeneMaengel_Foto" ? M10SnapshotTests.acceptedAbove[.behobeneMaengel] ?? M10SnapshotTests.designTolerance
            : M10SnapshotTests.designTolerance
    }

    private static func design(_ name: String, _ mode: SnapshotMode) throws -> UIImage {
        guard name != screen else { return try ReferenceSnapshot.loadReference(name: name, mode: mode) }
        return try ReferenceSnapshot.loadImage(at: ReferenceSnapshot.repoRootURL
            .appendingPathComponent("docs/ux-review-2/felder/zustaende/\(name)_ios_\(mode.rawValue).png"))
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
                print("FE-GOLDEN \(name) \(mode.rawValue) \(String(format: "%.2f", percent)) %")
                XCTAssertLessThanOrEqual(percent, Self.limit(name), "\(name) \(mode.rawValue): \(percent) %")
            }
        }
    }
}
