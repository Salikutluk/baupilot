import SwiftUI

/// The stand-in picture of an own point's photo without a file (IosEigenerPruefpunkt:41-42): a 160° gradient with a
/// roller shutter (frame and four slats) in a 100 × 80 box drawn `xMidYMid slice`. `variant` 0 is „Foto 1“ (grey-blue),
/// 1 is „Foto 2“ (sand).
public struct ShutterPlaceholder: View {
    private let variant: Int

    public init(variant: Int) {
        self.variant = variant
    }

    private var stops: [ColorToken] {
        variant % 2 == 0
            ? [Tokens.ownPhoto1Top, Tokens.ownPhoto1Mid, Tokens.ownPhoto1Bottom]
            : [Tokens.ownPhoto2Top, Tokens.ownPhoto2Mid, Tokens.ownPhoto2Bottom]
    }

    public var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let line = CssGradient.endpoints(angleDegrees: 160, width: size.width, height: size.height)
            let fit = SliceTransform.fit(viewBox: CGSize(width: 100, height: 80), into: size)
            ZStack {
                LinearGradient(
                    stops: zip([0, 0.6, 1], stops).map { Gradient.Stop(color: $1.color, location: $0) },
                    startPoint: UnitPoint(x: line.start.x / size.width, y: line.start.y / size.height),
                    endPoint: UnitPoint(x: line.end.x / size.width, y: line.end.y / size.height))
                Canvas { context, _ in
                    context.translateBy(x: fit.offsetX, y: fit.offsetY)
                    context.scaleBy(x: fit.scale, y: fit.scale)
                    context.stroke(
                        Path(CGRect(x: 18, y: 8, width: 64, height: 66)), with: .color(Tokens.photoFrame.color), lineWidth: 4)
                    var slats = Path()
                    for y in [18, 26, 34, 42] as [CGFloat] {
                        slats.move(to: CGPoint(x: 20, y: y))
                        slats.addLine(to: CGPoint(x: 80, y: y))
                    }
                    context.stroke(slats, with: .color(Tokens.ownPhotoSlat.color), lineWidth: 3)
                }
            }
            .frame(width: size.width, height: size.height)
        }
        .accessibilityHidden(true)
    }
}
