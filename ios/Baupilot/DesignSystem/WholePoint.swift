import SwiftUI

/// Chrome keeps the flow fractional but paints box edges and text baselines on whole CSS px (pt); SwiftUI paints on
/// the 1/3-pt device grid (docs/m5-offene-punkte.md R19). These helpers move only the painted result, never the flow.
/// Opt-in per screen through `\.paintsOnWholePoints` (default off, so other screens and the gallery stay unchanged).
enum WholePoint {
    /// Offset that moves a box edge `y` onto Chrome's whole point (`floor(y + 0.5)`).
    static func delta(_ y: CGFloat) -> CGFloat { (y + 0.5).rounded(.down) - y }

    /// Offset of a SwiftUI `.single` text: puts its baseline on `floor(top + baseline + 0.5)`. SwiftUI places the glyph
    /// origin (`ascent` above the baseline) on a device pixel, so the offset is computed from those two pixel positions;
    /// a fixed bias for all text is wrong (it moved ElUebersicht by −0.0048).
    static func textOffset(top: CGFloat, baseline: CGFloat, ascent: CGFloat, scale: CGFloat) -> CGFloat {
        let pixel = { (value: CGFloat) in (value * scale).rounded() / scale }
        let target = (top + baseline + 0.5).rounded(.down)
        return target - pixel(ascent) - pixel(top + baseline - ascent)
    }

    /// Chrome keeps layout in `LayoutUnit` (1/64 px) and truncates a fractional line height: 14 × 1.4 = 19.6 is 19.59375.
    /// The epsilon keeps products such as 15 × 1.45 (21.749999…) on their exact 1/64 step.
    static func layoutUnit(_ value: CGFloat) -> CGFloat { ((value * 64) + 1e-6).rounded(.down) / 64 }

    /// Offset of one `UILabel` line (`index`, 0-based) that puts its baseline on Chrome's whole point. UIKit puts line
    /// `i` at `uikitBaseline + i × box` rounded to the device pixel, raises the glyphs by `rise` (the baseline offset
    /// `GreedyLabel` sets) and draws them on the pixel at or below that (21.75 pt pitch at @3: 48, 114, 179, 244 px).
    /// It moves a drawing by whole device pixels only (the offset is rounded, halves away from zero; measured with
    /// uniform shifts of 1/12 pt). So the offset is the whole number of device pixels between that snapped line and
    /// Chrome's whole point, never a fraction on a rounding edge. Chrome's target is computed in `LayoutUnit` (1/64 pt)
    /// so exact halves (59.5 pt) round up the way Chrome does.
    /// - `top`: label top in global coordinates (on the device pixel grid).
    /// - `uikitBaseline`: line 0's baseline below the top before the rise (`box − descender`).
    /// - `chromeBaseline`: line 0's CSS baseline below the top.
    static func labelLineOffset(
        top: CGFloat, index: Int, box: CGFloat, uikitBaseline: CGFloat, rise: CGFloat, chromeBaseline: CGFloat,
        scale: CGFloat
    ) -> CGFloat {
        let pitch = CGFloat(index) * box
        let target = (((top + pitch + chromeBaseline) * 64).rounded() / 64 + 0.5).rounded(.down) * scale
        let placed = ((pitch + uikitBaseline) * scale).rounded() / scale
        let drawn = (top * scale).rounded() + ((placed - rise) * scale - 1e-3).rounded(.up)
        return (target - drawn) / scale
    }
}

private struct PaintsOnWholePointsKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var paintsOnWholePoints: Bool {
        get { self[PaintsOnWholePointsKey.self] }
        set { self[PaintsOnWholePointsKey.self] = newValue }
    }
}

/// Moves the painted view so its top edge (no `baseline`) or the baseline of its text lands on a whole point; layout
/// unchanged. `baseline` is Chrome's baseline below the view's top, `ascent` the glyph ascent of the `Text` inside.
struct WholePointPaintModifier: ViewModifier {
    var baseline: CGFloat? = nil
    var ascent: CGFloat = 0
    @Environment(\.paintsOnWholePoints) private var on
    @Environment(\.displayScale) private var displayScale

    func body(content: Content) -> some View {
        if on {
            let baseline = baseline
            let ascent = ascent
            let scale = max(displayScale, 1)
            content.visualEffect { content, proxy in
                let top = proxy.frame(in: .global).minY
                guard let baseline else { return content.offset(y: WholePoint.delta(top)) }
                return content.offset(y: WholePoint.textOffset(top: top, baseline: baseline, ascent: ascent, scale: scale))
            }
        } else {
            content
        }
    }
}

extension View {
    /// Flag off: `self` unchanged. Flag on: paint-only offset onto Chrome's whole point (see `WholePointPaintModifier`).
    func wholePointPaint(baseline: CGFloat? = nil, ascent: CGFloat = 0) -> some View {
        modifier(WholePointPaintModifier(baseline: baseline, ascent: ascent))
    }
}

/// Lays `content` over the parent's frame with its top and bottom edges on whole points (Chrome's pixel-snapped box),
/// for backgrounds, borders and masks. Only used under the flag.
struct WholePointFrame<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        GeometryReader { proxy in
            let frame = proxy.frame(in: .global)
            let top = (frame.minY + 0.5).rounded(.down)
            let bottom = (frame.maxY + 0.5).rounded(.down)
            content
                .frame(width: proxy.size.width, height: max(0, bottom - top))
                .offset(y: top - frame.minY)
        }
    }
}

/// Paints each line of a wrapping SwiftUI text with its own baseline on a whole point (Chrome rounds every line's
/// baseline). The original stays for layout and accessibility; band-masked copies draw the lines.
struct LineSnapModifier: ViewModifier {
    let box: CGFloat
    let baseline: CGFloat
    @Environment(\.paintsOnWholePoints) private var on

    func body(content: Content) -> some View {
        if on {
            content
                .opacity(0)
                .overlay(alignment: .topLeading) {
                    GeometryReader { proxy in
                        let top = proxy.frame(in: .global).minY
                        let count = max(1, Int((proxy.size.height / box).rounded()))
                        ZStack(alignment: .topLeading) {
                            ForEach(0..<count, id: \.self) { index in
                                let y = top + CGFloat(index) * box + baseline
                                let bandTop = index == 0 ? -box : CGFloat(index) * box
                                let bandBottom = index == count - 1 ? proxy.size.height + box : CGFloat(index + 1) * box
                                content
                                    .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
                                    .offset(y: WholePoint.delta(y))
                                    .mask(alignment: .topLeading) {
                                        Rectangle()
                                            .frame(width: proxy.size.width + 40, height: bandBottom - bandTop)
                                            .offset(x: -20, y: bandTop)
                                    }
                            }
                        }
                    }
                    .accessibilityHidden(true)
                }
                // An opacity-0 view leaves the accessibility tree; the unmodified original stays the element VoiceOver reads.
                .accessibilityRepresentation { content }
        } else {
            content
        }
    }
}
