import SwiftUI

/// Rounded square holding one icon: the Login brand mark (40) and the feature bullets (32).
public struct IconTile: View {
    public enum Size {
        case brand40, feature32

        var side: CGFloat {
            switch self {
            case .brand40: return 40
            case .feature32: return 32
            }
        }

        var radius: CGFloat {
            switch self {
            case .brand40: return 11
            case .feature32: return 9
            }
        }

        var iconSize: CGFloat {
            switch self {
            case .brand40: return 22
            case .feature32: return 17
            }
        }
    }

    private let icon: BaupilotIcon
    private let size: Size
    private let background: ColorToken
    private let foreground: ColorToken

    public init(icon: BaupilotIcon, size: Size, background: ColorToken, foreground: ColorToken) {
        self.icon = icon
        self.size = size
        self.background = background
        self.foreground = foreground
    }

    public var body: some View {
        Icon(icon, size: size.iconSize, color: foreground.color)
            .frame(width: size.side, height: size.side)
            .background(
                RoundedRectangle(cornerRadius: size.radius).fill(background.color))
    }
}

/// A label that draws from the top of its bounds and never drops a line. `UILabel` centres its text vertically and
/// leaves out the last line when SwiftUI snaps the frame a hair below the text height (37.8 pt -> 37.67 pt).
final class TopAlignedLabel: UILabel {
    /// Line box, UIKit's baseline before the rise, the rise and Chrome's baseline (all from the box top) and display
    /// scale when every line's baseline is painted on a whole point (R19, docs/m5-offene-punkte.md); nil draws exactly as before.
    /// Combined with `GreedyLabel.snapsBaseline`: the offset is computed from the rise that `snapsBaseline` already applied.
    var lineSnap: (box: CGFloat, uikitBaseline: CGFloat, rise: CGFloat, chromeBaseline: CGFloat, scale: CGFloat)?

    override func drawText(in rect: CGRect) {
        let unbounded = CGRect(origin: rect.origin, size: CGSize(width: rect.width, height: .greatestFiniteMagnitude))
        let needed = textRect(forBounds: unbounded, limitedToNumberOfLines: numberOfLines)
        let drawRect = CGRect(origin: rect.origin, size: CGSize(width: rect.width, height: needed.height))
        guard let snap = lineSnap, snap.box > 0, let context = UIGraphicsGetCurrentContext() else {
            super.drawText(in: drawRect)
            return
        }
        // Chrome rounds each line's baseline separately: draw the text once per line band with that line's offset.
        let top = convert(rect.origin, to: nil).y
        let count = max(1, Int((needed.height / snap.box).rounded()))
        for index in 0..<count {
            let offset = WholePoint.labelLineOffset(
                top: top, index: index, box: snap.box, uikitBaseline: snap.uikitBaseline,
                rise: snap.rise, chromeBaseline: snap.chromeBaseline, scale: snap.scale)
            let bandTop = index == 0 ? rect.minY - snap.box : rect.minY + CGFloat(index) * snap.box
            let bandBottom = index == count - 1 ? rect.maxY + 2 * snap.box : rect.minY + CGFloat(index + 1) * snap.box
            context.saveGState()
            context.clip(to: CGRect(x: rect.minX - 20, y: bandTop, width: rect.width + 40, height: bandBottom - bandTop))
            super.drawText(in: drawRect.offsetBy(dx: 0, dy: offset))
            context.restoreGState()
        }
    }
}

/// Multi-line text that breaks like Chrome: greedily, with no last-word push-down. SwiftUI `Text`
/// moves a lone last word up ("welcher / Handwerker kommt"), `UILabel` with an empty line-break
/// strategy does not. `lineHeight` is the CSS line height; the label is exactly n line boxes tall.
struct GreedyLabel: View {
    let text: String
    let size: CGFloat
    let weight: InterWeight
    let color: ColorToken
    let lineHeight: LineHeight
    /// Rounds UIKit's baseline to the device pixel grid before Chrome's is subtracted. Plain `GreedyLabel` text sits
    /// 1 device px lower than SwiftUI `Text` at 13 pt; the `ListRow` subtitle opts in to land on the same row as `Text`.
    var snapsBaseline: Bool = false

    /// Inter at `size`, grown along the body text-style curve like `Font.custom` does (the factor is 1 at `.large` and below).
    /// A `UIFontMetrics` font at every size: the accessibility audit counts a plain `UIFont` as unsupported Dynamic Type.
    static func font(weight: InterWeight, size: CGFloat, category: UIContentSizeCategory) -> UIFont {
        let base = UIFont(name: weight.postScriptName, size: size) ?? .systemFont(ofSize: size)
        return UIFontMetrics(forTextStyle: .body).scaledFont(
            for: base, compatibleWith: UITraitCollection(preferredContentSizeCategory: max(category, .large)))
    }

    /// The label is never interactive: without `allowsHitTesting(false)` the representable swallows taps
    /// that belong to the `Button` it sits in (list rows, text links).
    var body: some View {
        GreedyLabelRepresentable(
            text: text, size: size, weight: weight, color: color, lineHeight: lineHeight, snapsBaseline: snapsBaseline)
            .allowsHitTesting(false)
    }
}

private struct GreedyLabelRepresentable: UIViewRepresentable {
    let text: String
    let size: CGFloat
    let weight: InterWeight
    let color: ColorToken
    let lineHeight: LineHeight
    let snapsBaseline: Bool

    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.displayScale) private var displayScale
    @Environment(\.paintsOnWholePoints) private var paintsOnWholePoints

    private var category: UIContentSizeCategory { UIContentSizeCategory(dynamicTypeSize) }

    func makeUIView(context: Context) -> TopAlignedLabel {
        let label = TopAlignedLabel()
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.adjustsFontForContentSizeCategory = true
        label.setContentHuggingPriority(.defaultLow, for: .horizontal)
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return label
    }

    private var lineBox: (box: CGFloat, baseline: CGFloat) {
        let (box, baseline) = lineHeight.box(for: size, category: category)
        // R19 screens: Chrome floors a fractional line height to 1/64 px (LayoutUnit).
        return (paintsOnWholePoints ? WholePoint.layoutUnit(box) : box, baseline)
    }

    /// UIKit sits the baseline of a fixed-height line at `box − descender`; CSS puts it at the (half-leading
    /// floored) rounded ascent. The difference is how far the glyphs are raised to land on Chrome's baseline.
    private var baselineRise: CGFloat {
        let uikitBaseline =
            lineBox.box - InterMetrics.descender * InterMetrics.scaledSize(size, category: category) / InterMetrics.unitsPerEm
        let placed = snapsBaseline ? (uikitBaseline * displayScale).rounded() / displayScale : uikitBaseline
        return placed - lineBox.baseline
    }

    func updateUIView(_ label: TopAlignedLabel, context: Context) {
        let style = NSMutableParagraphStyle()
        style.lineBreakStrategy = []
        style.minimumLineHeight = lineBox.box
        style.maximumLineHeight = lineBox.box
        label.attributedText = NSAttributedString(
            string: text,
            attributes: [
                .font: GreedyLabel.font(weight: weight, size: size, category: category),
                .foregroundColor: UIColor(color.color(scheme)),
                .paragraphStyle: style,
                .baselineOffset: baselineRise,
            ])
        if paintsOnWholePoints {
            let uikitBaseline =
                lineBox.box
                - InterMetrics.descender * InterMetrics.scaledSize(size, category: category) / InterMetrics.unitsPerEm
            label.lineSnap = (lineBox.box, uikitBaseline, baselineRise, lineBox.baseline, displayScale)
            label.setNeedsDisplay()
        } else {
            label.lineSnap = nil
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: TopAlignedLabel, context: Context) -> CGSize? {
        let width = proposal.width ?? .greatestFiniteMagnitude
        updateUIView(uiView, context: context)
        let fitted = uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        // UIKit rounds the height up to the pixel grid; n lines are n boxes tall.
        let lines = max(1, (fitted.height / lineBox.box).rounded())
        return CGSize(width: min(fitted.width, width), height: lines * lineBox.box)
    }
}

/// Feature bullet: a 32 pt soft accent tile and a 15/500 text, gap 12.
public struct FeatureRow: View {
    private let icon: BaupilotIcon
    private let text: String

    public init(icon: BaupilotIcon, text: String) {
        self.icon = icon
        self.text = text
    }

    public var body: some View {
        HStack(spacing: 12) {
            IconTile(
                icon: icon, size: .feature32, background: Tokens.accentSoft,
                foreground: Tokens.accent)
            GreedyLabel(text: text, size: 15, weight: .medium, color: Tokens.text, lineHeight: .normal)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
