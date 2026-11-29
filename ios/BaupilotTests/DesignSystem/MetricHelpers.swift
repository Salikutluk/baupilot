import SnapshotTesting
import SwiftUI
import UIKit
import XCTest

/// Natural size of a component laid out at a fixed width. For components only, never `ScreenScaffold`;
/// greedy views report the proposal.
@MainActor
func size(of view: some View, width: CGFloat) -> CGSize {
    let hosting = UIHostingController(
        rootView: view.frame(width: width).fixedSize(horizontal: false, vertical: true))
    return hosting.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))
}

/// RGBA pixels of a view rendered at a fixed size and scale (premultiplied, row 0 on top).
struct Pixels {
    let width: Int
    let height: Int
    let rgba: [UInt8]

    func pixel(_ x: Int, _ y: Int) -> [UInt8] {
        let offset = (y * width + x) * 4
        return Array(rgba[offset..<offset + 4])
    }
}

/// Renders `view` into a `size` frame at `scale`; the displayScale environment matches so scale-aware views agree.
@MainActor
func render(_ view: some View, size: CGSize, scale: CGFloat) -> Pixels {
    let renderer = ImageRenderer(
        content: view.environment(\.displayScale, scale).frame(width: size.width, height: size.height))
    renderer.scale = scale
    guard let image = renderer.cgImage else { fatalError("ImageRenderer produced no image") }
    let width = image.width
    let height = image.height
    var data = [UInt8](repeating: 0, count: width * height * 4)
    let drawn = data.withUnsafeMutableBytes { buffer -> Bool in
        guard
            let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return false }
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return true
    }
    precondition(drawn, "bitmap context")
    return Pixels(width: width, height: height, rgba: data)
}

private final class HostedImageBox { var image: UIImage? }

/// Like `render`, but through SnapshotTesting's UIKit host (the one the screen snapshots use) so
/// `UIViewRepresentable` content (`GreedyLabel`) is drawn: `ImageRenderer` paints a placeholder for platform views.
@MainActor
func renderHosted(_ view: some View, size: CGSize, scale: CGFloat) -> Pixels {
    let traits = UITraitCollection { traits in
        traits.displayScale = scale
        traits.userInterfaceStyle = .light
    }
    let strategy = Snapshotting<AnyView, UIImage>.image(
        layout: .fixed(width: size.width, height: size.height), traits: traits)
    let content = AnyView(view.frame(width: size.width, height: size.height, alignment: .topLeading))
    let box = HostedImageBox()
    let done = XCTestExpectation(description: "renderHosted")
    strategy.snapshot(content).run { image in
        box.image = image
        done.fulfill()
    }
    guard XCTWaiter.wait(for: [done], timeout: 5) == .completed, let cgImage = box.image?.cgImage else {
        fatalError("renderHosted produced no image")
    }
    let width = cgImage.width
    let height = cgImage.height
    var data = [UInt8](repeating: 0, count: width * height * 4)
    let drawn = data.withUnsafeMutableBytes { buffer -> Bool in
        guard
            let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return false }
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        return true
    }
    precondition(drawn, "bitmap context")
    return Pixels(width: width, height: height, rgba: data)
}
