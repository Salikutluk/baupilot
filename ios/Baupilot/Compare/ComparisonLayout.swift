import CoreGraphics

/// Column widths of the Vergleich table (IosVergleich:33, `104px 1fr 1fr`). Pure maths, no UI.
public enum ComparisonLayout {
    public struct Widths: Equatable, Sendable {
        public let label: CGFloat
        public let value: CGFloat

        public init(label: CGFloat, value: CGFloat) {
            self.label = label
            self.value = value
        }
    }

    /// The two value columns share what the card leaves after padding, the label column and both gaps.
    public static func columns(cardWidth: CGFloat, padding: CGFloat, gap: CGFloat, labelColumn: CGFloat) -> Widths {
        let value = (cardWidth - 2 * padding - labelColumn - 2 * gap) / 2
        return Widths(label: labelColumn, value: max(0, value))
    }

    /// The two bottom-bar buttons split `contentWidth - gap` as `1fr` : `ratio fr` (IosVergleich:65, `minmax(0, 1fr)
    /// minmax(0, 1.4fr)`).
    public static func barButtons(contentWidth: CGFloat, gap: CGFloat, ratio: CGFloat) -> (ask: CGFloat, award: CGFloat) {
        let free = max(0, contentWidth - gap)
        return (free / (1 + ratio), free * ratio / (1 + ratio))
    }
}
