import SwiftUI

public enum InterWeight: Int {
    case regular = 400, medium = 500, semibold = 600, bold = 700

    var postScriptName: String {
        switch self {
        case .regular: return "Inter-Regular"
        case .medium: return "Inter-Medium"
        case .semibold: return "Inter-SemiBold"
        case .bold: return "Inter-Bold"
        }
    }
}

public extension Font {
    /// Inter at a fixed point size. Letter spacing is applied per call site with `.tracking(_:)`.
    static func inter(_ size: CGFloat, _ weight: InterWeight) -> Font {
        Font.custom(weight.postScriptName, size: size)
    }
}

/// Chrome's rounded "normal" line box for Inter: `floor(x + 0.5)` of ascent and descent separately
/// (hhea values of the bundled TTFs, pinned by `FontTests`).
public enum InterMetrics {
    static let ascender: CGFloat = 1984
    static let descender: CGFloat = 494
    static let unitsPerEm: CGFloat = 2048

    /// `scale` is the grid Chrome rounds on: 1 (CSS pixels, the default) or 3 (device pixels of a 3× render,
    /// `browserLineMetrics()`).
    private static func rounded(_ units: CGFloat, _ size: CGFloat, scale: CGFloat) -> CGFloat {
        (units * size * scale / unitsPerEm + 0.5).rounded(.down) / scale
    }

    static func ascent(_ size: CGFloat, scale: CGFloat = 1) -> CGFloat { rounded(ascender, size, scale: scale) }
    static func descent(_ size: CGFloat, scale: CGFloat = 1) -> CGFloat { rounded(descender, size, scale: scale) }

    static func lineBox(_ size: CGFloat, scale: CGFloat = 1) -> CGFloat { ascent(size, scale: scale) + descent(size, scale: scale) }

    /// Baseline distance from the top of the line box: the rounded ascent. Where rounding shrinks the descent,
    /// Blink's Linux font metrics (the references' renderer) move one unit from ascent to descent so the
    /// glyphs are not cut off; the box keeps its height and the baseline rises by one. The 3× renders do not show
    /// that shift (measured on screens 65/66: 13 and 17 pt sit at the rounded ascent), so the device-pixel grid
    /// keeps the rounded ascent.
    static func baselineOffset(_ size: CGFloat, scale: CGFloat = 1) -> CGFloat {
        let ascent = ascent(size, scale: scale)
        guard scale == 1 else { return ascent }
        let shrunk = descent(size) < descender * size / unitsPerEm
        return shrunk && ascent >= 1 ? ascent - 1 : ascent
    }

    /// Height of the unrounded content area, which is what iOS lays out for one line.
    static func naturalHeight(_ size: CGFloat) -> CGFloat { (ascender + descender) / unitsPerEm * size }
}

public enum LineHeight {
    /// Chrome's rounded `line-height: normal`.
    case normal
    /// Explicit CSS `line-height: <factor>`: `size × factor`, unrounded.
    case factor(CGFloat)
}

extension LineHeight {
    /// Line box height and the baseline's distance from its top.
    func box(for size: CGFloat, scale: CGFloat = 1) -> (box: CGFloat, baseline: CGFloat) {
        let lineBox = InterMetrics.lineBox(size, scale: scale), baseline = InterMetrics.baselineOffset(size, scale: scale)
        switch self {
        case .normal:
            return (lineBox, baseline)
        case .factor(let factor):
            let box = size * factor
            // Chrome floors the half-leading (LayoutNG `FontHeight::AddLeading`), on the grid it lays out on.
            return (box, ((box - lineBox) * scale / 2).rounded(.down) / scale + baseline)
        }
    }

    /// The line box at a Dynamic Type category. At `.large` and below it is `box(for: size)`; above, the same formula
    /// at the size `Font.custom` renders (the body text-style curve).
    func box(for size: CGFloat, category: UIContentSizeCategory, scale: CGFloat = 1) -> (box: CGFloat, baseline: CGFloat) {
        box(for: InterMetrics.scaledSize(size, category: category), scale: scale)
    }
}

private struct InterLineScaleKey: EnvironmentKey {
    static let defaultValue: CGFloat = 1
}

extension EnvironmentValues {
    /// The grid Chrome rounds Inter's `normal` line box and half-leading on (see `browserLineMetrics()`).
    var interLineScale: CGFloat {
        get { self[InterLineScaleKey.self] }
        set { self[InterLineScaleKey.self] = newValue }
    }
}

public extension View {
    /// The design renders are made at 3×, where Chrome rounds Inter's ascent, descent and half-leading in device
    /// pixels, not in CSS pixels as `InterMetrics` does by default: a 17 pt line is 20⅓ high with the baseline at 16
    /// (1× grid: 20 and 15), so text sits up to 1⅓ pt higher than in the design. Opt-in per screen (screens 65 and 66,
    /// docs/ux-review-4-ios.md); the design system default and every other screen are unchanged.
    func browserLineMetrics() -> some View { environment(\.interLineScale, 3) }
}

extension InterMetrics {
    /// `size` grown along the body text-style curve and rounded to a whole point, which is what `Font.custom` and
    /// `UIFontMetrics.scaledFont` render; unchanged at `.large` and below.
    static func scaledSize(_ size: CGFloat, category: UIContentSizeCategory) -> CGFloat {
        guard category > .large else { return size }
        return UIFontMetrics(forTextStyle: .body).scaledValue(
            for: size, compatibleWith: UITraitCollection(preferredContentSizeCategory: category)
        ).rounded()
    }
}

extension UIContentSizeCategory {
    init(_ size: DynamicTypeSize) {
        switch size {
        case .xSmall: self = .extraSmall
        case .small: self = .small
        case .medium: self = .medium
        case .large: self = .large
        case .xLarge: self = .extraLarge
        case .xxLarge: self = .extraExtraLarge
        case .xxxLarge: self = .extraExtraExtraLarge
        case .accessibility1: self = .accessibilityMedium
        case .accessibility2: self = .accessibilityLarge
        case .accessibility3: self = .accessibilityExtraLarge
        case .accessibility4: self = .accessibilityExtraExtraLarge
        case .accessibility5: self = .accessibilityExtraExtraExtraLarge
        @unknown default: self = .large
        }
    }
}

public enum TextLines {
    /// One line that may wrap when the text grows past `.large` (Dynamic Type).
    case single
    /// One line that stays one line and truncates at every size. Only where the prototype element has
    /// `white-space: nowrap` / `text-overflow: ellipsis`; cite the prototype line at the call site.
    case singleTruncating
    /// Wrapping text laid out with `lineSpacing` only (the geometry `StepRow` and `BottomActionBar` are tuned to).
    case multi
    /// Wrapping text as a CSS block: n line boxes tall, first baseline where Chrome puts it.
    case block
    /// Wrapping text that breaks greedily like Chrome (no last-word push-down). A modifier cannot read the string,
    /// so a component that owns it renders `.greedy` through `GreedyLabel`; `interText` itself lays the view out as
    /// `.block`, the same n-line-box geometry.
    case greedy
}

public extension View {
    /// Inter text in Chrome's line box. A modifier cannot detect wrapping, so the caller states `lines`.
    /// Text inside a `TextField` keeps `.font(.inter(...))`: its container has a fixed height.
    func interText(
        _ size: CGFloat, _ weight: InterWeight, tracking: CGFloat = 0,
        lineHeight: LineHeight = .normal, lines: TextLines = .single
    ) -> some View {
        modifier(InterTextModifier(size: size, weight: weight, tracking: tracking, lineHeight: lineHeight, lines: lines))
    }

    /// A fixed-height container that holds text: exactly `height` at `.large` and below, at least `height` above, so
    /// larger text is not clipped.
    func scaledFrame(height: CGFloat, alignment: Alignment = .center) -> some View {
        modifier(ScaledFrameModifier(height: height, alignment: alignment))
    }
}

struct ScaledFrameModifier: ViewModifier {
    let height: CGFloat
    let alignment: Alignment

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // One modifier chain at every size, no `if`/`else` branch: with a conditional body here, rendering Login before
    // FlUebersicht moved FlUebersicht's status badges by 3 pt (docs/m7-ios-offene-punkte.md, "FlUebersicht_light").
    func body(content: Content) -> some View {
        let grows = UIContentSizeCategory(dynamicTypeSize) > .large
        // `fixedSize` so a stack that runs out of room cannot compress the text into an ellipsis.
        return content
            .frame(minHeight: height, maxHeight: grows ? nil : height, alignment: alignment)
            .fixedSize(horizontal: false, vertical: grows)
    }
}

struct InterTextModifier: ViewModifier {
    let size: CGFloat
    let weight: InterWeight
    let tracking: CGFloat
    let lineHeight: LineHeight
    let lines: TextLines

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.interLineScale) private var lineScale

    @ViewBuilder
    func body(content: Content) -> some View {
        let category = UIContentSizeCategory(dynamicTypeSize)
        let grown = category > .large
        // The glyphs grow with the environment on their own (`Font.custom`); the boxes follow the same curve.
        let effective = InterMetrics.scaledSize(size, category: category)
        let (box, baseline) = lineHeight.box(for: size, category: category, scale: lineScale)
        let styled = content.font(.inter(size, weight)).tracking(tracking)
        switch lines {
        case .single where grown:
            styled
                .alignmentGuide(.top) { $0[.firstTextBaseline] - baseline }
                .frame(minHeight: box, alignment: .top)
                .fixedSize(horizontal: false, vertical: true)
                .alignmentGuide(.firstTextBaseline) { _ in baseline }
        case .single, .singleTruncating:
            styled
                .lineLimit(1)
                .alignmentGuide(.top) { $0[.firstTextBaseline] - baseline }
                .frame(height: box, alignment: .top)
                .alignmentGuide(.firstTextBaseline) { _ in baseline }
        case .multi:
            styled.lineSpacing(max(0, box - InterMetrics.naturalHeight(effective)))
        case .block, .greedy:
            let natural = InterMetrics.naturalHeight(effective)
            let leading = max(0, box - natural)
            // iOS puts `lineSpacing` between lines only and rounds a multi-line height up to the pixel grid; a CSS
            // block of n lines is exactly n line boxes tall. The layout counts the lines and reports `n × box`.
            BlockTextLayout(
                box: box, natural: natural, leading: leading,
                top: baseline - InterMetrics.ascender / InterMetrics.unitsPerEm * effective
            ) {
                styled.lineSpacing(leading)
            }
        }
    }
}

/// Lays one wrapping `Text` out as a CSS block: n line boxes tall, the first baseline where Chrome puts it.
struct BlockTextLayout: Layout {
    /// Line box height.
    let box: CGFloat
    /// Unrounded height of one line of text.
    let natural: CGFloat
    /// Space SwiftUI adds between lines (`box − natural`).
    let leading: CGFloat
    /// Offset of the text's own top below the block's top (Chrome's baseline minus the text's ascent).
    let top: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let text = subviews.first else { return .zero }
        let fitted = text.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
        let lines = max(1, ((fitted.height + leading) / (natural + leading)).rounded())
        return CGSize(width: fitted.width, height: lines * box)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(
            at: CGPoint(x: bounds.minX, y: bounds.minY + top), anchor: .topLeading,
            proposal: ProposedViewSize(width: bounds.width, height: nil))
    }
}
