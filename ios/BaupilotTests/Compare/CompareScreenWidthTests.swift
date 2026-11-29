import SwiftUI
import UIKit
import XCTest
@testable import Baupilot

/// The Vergleich card is as wide as the content area (IosVergleich.dc.html:33, `104px 1fr 1fr` in a card between the
/// 20 pt gutters), not a fixed 350 pt: on a 375 pt screen it ends at 355 pt.
@MainActor
final class CompareScreenWidthTests: XCTestCase {
    private func pixels(of model: CompareModel, screenWidth: CGFloat) throws -> Pixels {
        let screen = CompareScreen(model: model, backLabel: "Estrich", onBack: {}, onAction: { _ in })
        let size = CGSize(width: screenWidth, height: 844)
        let scene = try XCTUnwrap(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first, "no window scene")
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: size)
        let hosting = UIHostingController(rootView: screen)
        window.rootViewController = hosting
        window.makeKeyAndVisible()
        // The table width is measured after the first layout; give the geometry update a turn to land.
        for _ in 0..<3 {
            hosting.view.layoutIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            hosting.view.drawHierarchy(in: hosting.view.bounds, afterScreenUpdates: true)
        }
        let cg = try XCTUnwrap(image.cgImage)
        var rgba = [UInt8](repeating: 0, count: cg.width * cg.height * 4)
        let drawn = rgba.withUnsafeMutableBytes { buffer -> Bool in
            guard
                let context = CGContext(
                    data: buffer.baseAddress, width: cg.width, height: cg.height, bitsPerComponent: 8,
                    bytesPerRow: cg.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            context.draw(cg, in: CGRect(x: 0, y: 0, width: cg.width, height: cg.height))
            return true
        }
        XCTAssertTrue(drawn)
        window.isHidden = true
        return Pixels(width: cg.width, height: cg.height, rgba: rgba)
    }

    /// Rows of the table area where the pixel at `x` pt differs from the screen background in the left gutter.
    private func inkRows(_ pixels: Pixels, x: CGFloat, from top: Int, to bottom: Int) -> [Int] {
        (top..<bottom).filter { y in
            pixels.pixel(Int(x * 3), y) != pixels.pixel(3, y)
        }
    }

    func testTableFitsA375ptScreen() async throws {
        BaupilotFonts.registerIfNeeded()
        let data = try await AppData.load(from: MockRepository.bundled())
        let model = try XCTUnwrap(data.comparisons["screed"])
        let narrow = try pixels(of: model, screenWidth: 375)
        // The table sits between 150 and 500 pt; it must be drawn at all (x = 40 pt is inside the card) ...
        XCTAssertFalse(inkRows(narrow, x: 40, from: 150 * 3, to: 500 * 3).isEmpty)
        // ... and the card (ends at 375 - 20 = 355 pt) must not reach into the right gutter at x = 360 pt.
        let overflow = inkRows(narrow, x: 360, from: 150 * 3, to: 500 * 3)
        XCTAssertTrue(overflow.isEmpty, "\(overflow.count) pixel rows of the card reach x = 360 pt")
    }
}
