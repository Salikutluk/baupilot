import SwiftUI
import XCTest
@testable import Baupilot

/// docs/ux-review-2-messschritte.md: screen 75 „Messschritt“ against its app golden and the design PNG, and the states
/// „Formatfehler“ and „Tageswerte“ against their app goldens and within 1.5 % of docs/ux-review-2/messschritte/zustaende/.
/// Texts from fixtures/project-checklists.json, values as in the prototype. Same tolerances as every snapshot.
@MainActor
final class MeasureStepSnapshotTests: XCTestCase {
    static let screen = "Messschritt"
    static let states = ["Messschritt_Fehler", "Messschritt_Tage"]

    /// The step `n` of `trade`'s `check` as `ProjectInspections.stepScreens()` builds it, with `stored` values.
    static func model(_ trade: String, _ tradeName: String, _ check: String, step n: Int, stored: StoredMeasure) throws -> StepModel {
        let found = try XCTUnwrap(ProjectChecklists.bundled().trades[trade]?.first { $0.id == check })
        let steps = found.steps
        var model = StepModel(
            route: .inspectionStep(tradeId: trade, elementId: check, step: n), counter: "Schritt \(n) von \(steps.count)",
            title: found.name, subtitle: tradeName,
            done: steps.prefix(n - 1).map { StepModel.Done(label: $0.label, meta: "In Ordnung") },
            current: StepModel.Current(n: n, title: steps[n - 1].label, text: steps[n - 1].text, photoCaption: "", addPhotoLabel: "Foto"),
            guideLabel: "", defectLabel: "Mangel", okLabel: "In Ordnung",
            next: steps.enumerated().dropFirst(n).map { StepModel.Next(n: $0.offset + 1, label: $0.element.label) },
            defectTarget: .newDefect)
        model.photos = 0
        model.measure = try StepMeasure(spec: XCTUnwrap(steps[n - 1].measure), stored: stored)
        return model
    }

    private func view(_ name: String) throws -> AnyView {
        BaupilotFonts.registerIfNeeded()
        let model = switch name {
        case "Messschritt_Tage":
            try Self.model("screed", "Estrich", "heating", step: 2, stored: StoredMeasure(days: [1: 25, 2: 25, 3: 25]))
        default:
            try Self.model(
                "plumbing", "Sanitär & Heizung", "slope", step: 1,
                stored: StoredMeasure(measured: name == Self.screen ? "1.4" : "1.45", unit: "%"))
        }
        return AnyView(InspectionStepScreen(
            model: model, backLabel: model.subtitle, onBack: {}, showsErrors: name == "Messschritt_Fehler", onAction: { _ in })
            .background(Tokens.bg.color))
    }

    private static func design(_ name: String, _ mode: SnapshotMode) throws -> UIImage {
        guard name != screen else { return try ReferenceSnapshot.loadReference(name: name, mode: mode) }
        return try ReferenceSnapshot.loadImage(at: ReferenceSnapshot.repoRootURL
            .appendingPathComponent("docs/ux-review-2/messschritte/zustaende/\(name)_ios_\(mode.rawValue).png"))
    }

    func testLight() throws {
        for name in [Self.screen] + Self.states { try GoldenSnapshot.verify(try view(name), name: name, mode: .light) }
    }

    func testDark() throws {
        for name in [Self.screen] + Self.states { try GoldenSnapshot.verify(try view(name), name: name, mode: .dark) }
    }

    func testEveryGoldenIsWithinOnePointFivePercentOfItsDesign() throws {
        try XCTSkipIf(GoldenSnapshot.isRecording, "record mode writes goldens")
        for name in [Self.screen] + Self.states {
            for mode in [SnapshotMode.light, .dark] {
                let golden = try ReferenceSnapshot.loadImage(at: GoldenSnapshot.goldenURL(name: name, mode: mode))
                let percent = try M10SnapshotTests.meanDeltaPercent(golden, try Self.design(name, mode))
                print("MS-GOLDEN \(name) \(mode.rawValue) \(String(format: "%.2f", percent)) %")
                XCTAssertLessThanOrEqual(percent, M10SnapshotTests.designTolerance, "\(name) \(mode.rawValue): \(percent) %")
            }
        }
    }
}
