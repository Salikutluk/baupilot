import SwiftUI
import XCTest
@testable import Baupilot

/// M10 screens (CLAUDE.md, M10-D5): each is compared with its app golden (same tolerances as every snapshot);
/// `testEveryGoldenIsWithinOnePointFivePercentOfItsDesign` keeps the goldens within 1.5 % of the approved design PNG.
@MainActor
final class M10SnapshotTests: XCTestCase {
    static let designTolerance = 1.5
    /// Screens of rows 1–34: since 20.12.2026 compared with app goldens too (docs/snapshot-goldens.md).
    static let changed = ScreenSnapshotTests.names

    /// Accepted by the user on 06.12.2026 („those small ui differences are fine“, docs/m10-ios-offene-punkte.md I-D1):
    /// these screens may differ from the design up to the recorded value (rounded up to 0.1 %). The snapshot tolerance
    /// against the app goldens is unchanged.
    static let acceptedAbove: [M10Screen: Double] = [
        .projektWechseln: 2.0, .mitgliedEinladen: 1.9, .firmaHinzufuegen: 1.9, .behobeneMaengel: 2.5, // 2.6 until 30.12.2026; lowered after UX3-2a (2.50 / 2.19)
        .dokumenteNachGewerk: 2.7, .vorlagen: 2.9, .anleitung: 3.0,
    ]

    /// Entscheidung des Nutzers vom 28.12.2026 („Per screen, these 24 only“, docs/snapshot-goldens.md,
    /// docs/ux-review-2-farbe.md): each of these goldens may differ from its new design up to its own limit, the
    /// higher of the measured light / dark values rounded up to the next 0.05 % (at most 3.2 %). Keyed by golden
    /// name; every other golden keeps `designTolerance`. Used by M10, Fields and FirstStart.
    static let ownLimits: [String: Double] = [
        "SanUebersicht": 3.15, // 3.14 / 2.84
        "SanBad": 2.75, // 2.72 / 2.37
        "AbnMangel": 2.70, // 2.67 / 2.42
        "AbnMaengel": 2.55, // 2.51 / 2.22
        "Rohbau": 2.50, // 2.50 (2.495) / 2.23
        "ElUebersicht": 2.30, // 2.27 / 2.03
        "Gewerk": 2.25, // 2.23 / 2.05
        "FlUebersicht": 2.25, // 2.23 / 1.97
        "ElRauchmelder": 2.20, // 2.16 / 1.80
        "Login": 2.00, // 1.98 / 1.86
        "EsBelegreife": 2.00, // 1.97 / 1.79
        "EsUebersicht": 1.90, // 1.89 / 1.67
        "FlBad": 1.75, // 1.71 / 1.61
        "Abschlag": 1.60, // 1.57 / 1.50
        "Home": 1.55, // 1.53 / 1.42
        "BehobeneMaengel_Foto": 2.55, // 2.51 / 2.20 since UX3-2a on 30.12.2026 (own entry, not BehobeneMaengel's)
        "Home_Beispiel": 1.60, // 1.55 (1.554) light
        "Home_Bestaetigen": 1.65, // 1.62 / 1.45, user's decision on 02.01.2027 (WB-3)
    ]

    static func designLimit(_ name: String) -> Double { ownLimits[name] ?? designTolerance }

    private func view(_ screen: M10Screen) async throws -> AnyView {
        BaupilotFonts.registerIfNeeded()
        if screen == .gewerkMenue || screen == .planAnpassen {
            let data = try await AppData.load(from: MockRepository.bundled())
            let model = try XCTUnwrap(data.trades["screed"])
            return AnyView(ZStack {
                GewerkScreen(model: model, backLabel: "Übersicht", onBack: {}, onAction: { _ in })
                M10ScreenView(screen: screen)
            }.background(Tokens.bg.color))
        }
        // docs/kosten-endpreis.md: Kosten with the demo's numbers; Endpreis over the sign-off of Fenster & Türen.
        // docs/finanzierung.md: Finanzierung with the demo's sources; the warnings count from the prototype's 23.12.2026.
        // docs/ux-review-2-navigation.md: Kosten is the tab root (Budget is pushed on it).
        if screen == .kosten || screen == .endpreis || screen == .budget {
            var data = try await AppData.load(from: MockRepository.bundled())
            data.costs.today = "2026-12-23"
            var state = try XCTUnwrap(DebugScreens.navigation(named: screen == .endpreis ? "AbnSignatur" : "Kosten"))
            if screen != .kosten { state.open(.m10(screen)) }
            return AnyView(
                AppContent(navigation: Binding(get: { state }, set: { state = $0 }), data: data).background(Tokens.bg.color))
        }
        // NV-7b: „Bauvorhaben wechseln“ is the sheet over the Übersicht.
        if screen == .projektWechseln {
            let data = try await AppData.load(from: MockRepository.bundled())
            var state = try XCTUnwrap(DebugScreens.navigation(named: "ProjektWechseln"))
            return AnyView(
                AppContent(navigation: Binding(get: { state }, set: { state = $0 }), data: data).background(Tokens.bg.color))
        }
        // docs/eigenleistung.md: the demo's Maler as the app shows it.
        if screen == .gewerkEigen {
            let data = try await AppData.load(from: MockRepository.bundled())
            var state = try XCTUnwrap(DebugScreens.navigation(named: "Home"))
            state.open(.trade(id: "painting"))
            return AnyView(
                AppContent(navigation: Binding(get: { state }, set: { state = $0 }), data: data).background(Tokens.bg.color))
        }
        return AnyView(M10ScreenView(screen: screen).background(Tokens.bg.color))
    }

    func testM10Light() async throws {
        for screen in M10Screen.allCases {
            try GoldenSnapshot.verify(try await view(screen), name: screen.name, mode: .light)
        }
    }

    func testM10Dark() async throws {
        for screen in M10Screen.allCases {
            try GoldenSnapshot.verify(try await view(screen), name: screen.name, mode: .dark)
        }
    }

    /// The documented check of M10-D5: mean channel difference of the golden against the design PNG.
    func testEveryGoldenIsWithinOnePointFivePercentOfItsDesign() throws {
        try XCTSkipIf(GoldenSnapshot.isRecording, "record mode writes goldens")
        let screens = M10Screen.allCases.map { ($0.name, Self.acceptedAbove[$0] ?? Self.designLimit($0.name)) }
            + Self.changed.map { ($0, Self.designLimit($0)) }
        for (name, limit) in screens {
            for mode in [SnapshotMode.light, .dark] {
                let golden = try ReferenceSnapshot.loadImage(at: GoldenSnapshot.goldenURL(name: name, mode: mode))
                let design = try ReferenceSnapshot.loadReference(name: name, mode: mode)
                let percent = try Self.meanDeltaPercent(golden, design)
                XCTAssertLessThanOrEqual(percent, limit, "\(name) \(mode.rawValue): \(percent) %")
            }
        }
    }

    static func meanDeltaPercent(_ a: UIImage, _ b: UIImage) throws -> Double {
        let pa = try pixels(a), pb = try pixels(b)
        XCTAssertEqual(pa.count, pb.count)
        var sum = 0
        for i in stride(from: 0, to: min(pa.count, pb.count), by: 4) {
            sum += abs(Int(pa[i]) - Int(pb[i])) + abs(Int(pa[i + 1]) - Int(pb[i + 1])) + abs(Int(pa[i + 2]) - Int(pb[i + 2]))
        }
        return 100.0 * Double(sum) / Double(pa.count / 4 * 3 * 255)
    }

    private static func pixels(_ image: UIImage) throws -> [UInt8] {
        let cg = try XCTUnwrap(image.cgImage)
        var data = [UInt8](repeating: 0, count: cg.width * cg.height * 4)
        let context = try XCTUnwrap(CGContext(
            data: &data, width: cg.width, height: cg.height, bitsPerComponent: 8, bytesPerRow: cg.width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(cg, in: CGRect(x: 0, y: 0, width: cg.width, height: cg.height))
        return data
    }
}
