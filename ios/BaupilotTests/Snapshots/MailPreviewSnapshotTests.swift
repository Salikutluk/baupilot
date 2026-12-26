import SwiftUI
import XCTest
@testable import Baupilot

/// docs/ux-review-rollen.md screen 70 „E-Mail-Vorschau“ (RO-I…): the defect reminder to Fensterbau Weber GmbH from the
/// fixtures over „Offene Mängel“, against its app golden (M10-D5, same tolerances) and within 1.5 % of the design PNG.
@MainActor
final class MailPreviewSnapshotTests: XCTestCase {
    static let name = "MailVorschau"

    /// The fixtures' F2 defect and its firm (`firms[firm-weber]` in fixtures/baupilot.json).
    static func fixturePreview() async throws -> MailPreview {
        let repository = try MockRepository.bundled()
        let defects = try await repository.defects()
        let address = try await repository.project().address
        let defect = try XCTUnwrap(defects.first { $0.id == "defect-window-f2" })
        let firm = try XCTUnwrap(defect.responsible)
        let mail = try XCTUnwrap(FirmMail.compose(
            kind: FirmMail.defectReminder, firmName: firm, address: address,
            title: defect.title, deadlineLabel: defect.deadlineLabel))
        return MailPreview(
            kind: FirmMail.defectReminder, refId: defect.id, firmId: "firm-weber", firmName: firm,
            email: "weber@example.com", mail: mail)
    }

    private func view() async throws -> AnyView {
        BaupilotFonts.registerIfNeeded()
        let data = try await AppData.load(from: MockRepository.bundled())
        var state = try XCTUnwrap(DebugScreens.navigation(named: "AbnMaengel"))
        let content = AppContent(navigation: Binding(get: { state }, set: { state = $0 }), data: data)
            .background(Tokens.bg.color)
        let preview = try await Self.fixturePreview()
        // As `AppShell` lays it over the screen that asked.
        return AnyView(ZStack { content; MailPreviewSheet(preview: preview, onSend: {}, onCancel: {}) })
    }

    func testLight() async throws {
        try GoldenSnapshot.verify(try await view(), name: Self.name, mode: .light)
    }

    func testDark() async throws {
        try GoldenSnapshot.verify(try await view(), name: Self.name, mode: .dark)
    }

    func testGoldenIsWithinOnePointFivePercentOfItsDesign() throws {
        try XCTSkipIf(GoldenSnapshot.isRecording, "record mode writes goldens")
        for mode in [SnapshotMode.light, .dark] {
            let golden = try ReferenceSnapshot.loadImage(at: GoldenSnapshot.goldenURL(name: Self.name, mode: mode))
            let design = try ReferenceSnapshot.loadReference(name: Self.name, mode: mode)
            let percent = try M10SnapshotTests.meanDeltaPercent(golden, design)
            print("RO-GOLDEN \(Self.name) \(mode.rawValue) \(String(format: "%.2f", percent)) %")
            XCTAssertLessThanOrEqual(percent, M10SnapshotTests.designTolerance, "\(Self.name) \(mode.rawValue): \(percent) %")
        }
    }
}
