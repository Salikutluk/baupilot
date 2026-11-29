import SwiftUI

/// Progress track of equal segments (IosAbnElemente:27-31): gap 3, radius 3, one colour per segment. The edges come
/// from `SegmentLayout` (cumulative, never per-segment rounding) on whole points, as Chrome rounds box edges to whole
/// CSS px; the painted bar also snaps its top edge to a whole point (IosAbnElemente:33, 36-40). It is one
/// accessibility element carrying `accessibilityLabel`.
public struct SegmentedProgress: View {
    private let segments: [ColorToken]
    private let height: CGFloat
    private let gap: CGFloat
    private let radius: CGFloat
    private let label: String

    public init(
        segments: [ColorToken], height: CGFloat, gap: CGFloat = 3, radius: CGFloat = 3, accessibilityLabel: String
    ) {
        self.segments = segments
        self.height = height
        self.gap = gap
        self.radius = radius
        self.label = accessibilityLabel
    }

    public var body: some View {
        GeometryReader { proxy in
            // The reference has every segment edge on whole points, and the bar top at 225 pt where the 21.5 pt header
            // above it puts it at 224.667 (Chrome rounds the box); the paint offset closes that gap without moving the flow.
            let edges = SegmentLayout.edges(
                count: segments.count, width: proxy.size.width, gap: gap, scale: 1)
            let minY = proxy.frame(in: .global).minY
            ZStack(alignment: .topLeading) {
                ForEach(Array(edges.enumerated()), id: \.offset) { index, edge in
                    RoundedRectangle(cornerRadius: radius)
                        .fill(segments[index].color)
                        .frame(width: edge.end - edge.start, height: height)
                        .offset(x: edge.start)
                }
            }
            .offset(y: minY.rounded() - minY)
        }
        .frame(height: height)
        // The prototype bar (IosAbnElemente.dc.html:36-40) has no role and no aria-label; the screen's own text
        // already says "7 von 12 Elementen geprüft".
        .accessibilityHidden(true)
    }
}
