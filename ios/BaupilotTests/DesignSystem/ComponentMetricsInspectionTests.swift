import SwiftUI
import XCTest
@testable import Baupilot

@MainActor
final class ComponentMetricsInspectionTests: XCTestCase {
    func testSegmentedProgressIsEightTallAndFillsTheWidth() {
        let bar = SegmentedProgress(
            segments: [Tokens.ok.core, Tokens.err.abnElemente, Tokens.track.abnElemente], height: 8,
            accessibilityLabel: "3 Segmente")
        let measured = size(of: bar, width: 322)
        XCTAssertEqual(measured.height, 8)
        XCTAssertEqual(measured.width, 322)
    }

    /// Opaque runs along the middle row: each run is one segment, so its ends are the edges. The reference puts them on
    /// whole points (IosAbnElemente:27-31), whatever the device scale.
    func testSegmentedProgressSegmentsStartAndEndOnTheSnappedEdges() {
        let scale: CGFloat = 3
        let bar = SegmentedProgress(
            segments: [Tokens.ok.core, Tokens.err.abnElemente, Tokens.track.abnElemente], height: 8,
            accessibilityLabel: "3 Segmente")
        let pixels = render(bar, size: CGSize(width: 322, height: 8), scale: scale)
        let row = Int(4 * scale)
        var runs: [ClosedRange<Int>] = []
        var start: Int?
        for x in 0..<pixels.width {
            let opaque = pixels.pixel(x, row)[3] > 200
            if opaque && start == nil { start = x }
            if !opaque, let first = start { runs.append(first...(x - 1)); start = nil }
        }
        if let first = start { runs.append(first...(pixels.width - 1)) }

        let edges = SegmentLayout.edges(count: 3, width: 322, gap: 3, scale: 1)
        XCTAssertEqual(runs.count, 3)
        XCTAssertEqual(runs.map { $0.lowerBound }, edges.map { Int($0.start * scale) })
        XCTAssertEqual(runs.map { $0.upperBound + 1 }, edges.map { Int($0.end * scale) })
    }

    /// IosAbnElemente:33-36: Chrome rounds the bar's box to a whole point; the bar below a 0.5 pt offset follows.
    func testSegmentedProgressSnapsItsTopEdgeToAWholePoint() {
        let scale: CGFloat = 3
        let bar = SegmentedProgress(
            segments: [Tokens.ok.core, Tokens.err.abnElemente, Tokens.track.abnElemente], height: 6,
            accessibilityLabel: "3 Segmente")
        let page = VStack(spacing: 0) {
            Color.clear.frame(height: 0.5)
            bar
            Spacer(minLength: 0)
        }
        let pixels = render(page, size: CGSize(width: 322, height: 20), scale: scale)
        let column = Int(40 * scale)
        let first = (0..<pixels.height).first { pixels.pixel(column, $0)[3] > 200 }
        XCTAssertNotNil(first)
        XCTAssertEqual((first ?? 1) % Int(scale), 0)
    }

    func testProgressLegendIsOneLineBoxTall() {
        let legend = ProgressLegend(items: [
            .init(label: "6 in Ordnung", color: Tokens.ok.core),
            .init(label: "1 Mangel", color: Tokens.err.abnElemente),
            .init(label: "5 offen", color: Tokens.track.abnElemente),
        ])
        XCTAssertEqual(size(of: legend, width: 322).height, InterMetrics.lineBox(13))
    }

    func testDetailTitleSize30StacksTitleAndSubtitleWithGap4() {
        let title = DetailTitle("Fenster & Türen", subtitle: "Fensterbau Weber GmbH · Fr, 18.12.2026", style: .size30)
        XCTAssertEqual(size(of: title, width: 350).height, InterMetrics.lineBox(30) + 4 + InterMetrics.lineBox(14))
    }

    func testCapsHeaderWithLinkKeepsTheLinkAtTheLineHeight() {
        let link = SectionHeader.Link(title: "Alle 6", size: 13, action: nil)
        let header = SectionHeader("Erdgeschoss", style: .caps(inset: 4, link: link))
        // min-height 44 with a -14 margin on both sides = 16, above the 13 pt line box.
        XCTAssertEqual(size(of: header, width: 350).height, max(InterMetrics.lineBox(13), 44 - 28))
    }

    func testCapsHeaderWithoutLinkIsUnchanged() {
        XCTAssertEqual(size(of: SectionHeader("Heute", style: .caps(inset: 4)), width: 350).height, InterMetrics.lineBox(13))
    }

    func testSectionHeaderLinkSizeDefaultsTo15() {
        XCTAssertEqual(SectionHeader.Link(title: "Alle", action: nil).size, 15)
    }

    func testInlineLinkKeepsA44HitAreaAndTrimsTheMargin() {
        XCTAssertEqual(size(of: InlineLink("Anleitung", size: 14, action: nil), width: 120).height, 44 - 24)
    }

    /// IosAbnPruefung:51: the tick badge is 20 pt, 6 pt from the top and the right edge.
    func testPhotoTileBadgeIs20At6() {
        XCTAssertEqual(size(of: PhotoTile.Badge(), width: 20), CGSize(width: 20, height: 20))
        XCTAssertEqual(PhotoTile.Badge.inset, 6)
    }

    /// The badge is the only difference between a checked and an unchecked scene tile; its box sits 6 pt from the
    /// top and the right edge and is 20 pt wide.
    func testCheckedSceneTilePlacesTheBadgeAt6FromTheTopRight() {
        func tile(checked: Bool) -> Pixels {
            let tile = PhotoTile(
                kind: .scene(AnyView(Color.clear), caption: nil, checked: checked), height: .h84)
            return render(tile, size: CGSize(width: 100, height: 84), scale: 2)
        }
        let plain = tile(checked: false)
        let checked = tile(checked: true)
        var minX = Int.max, maxX = -1, minY = Int.max, maxY = -1
        for y in 0..<plain.height {
            for x in 0..<plain.width
            where zip(plain.pixel(x, y), checked.pixel(x, y)).contains(where: { abs(Int($0) - Int($1)) > 24 }) {
                minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
            }
        }
        XCTAssertEqual(CGFloat(minX) / 2, 100 - 6 - 20, accuracy: 0.5)
        XCTAssertEqual(CGFloat(maxX + 1) / 2, 100 - 6, accuracy: 0.5)
        XCTAssertEqual(CGFloat(minY) / 2, 6, accuracy: 0.5)
        XCTAssertEqual(CGFloat(maxY + 1) / 2, 6 + 20, accuracy: 0.5)
    }

    func testPhotoTileKindsKeepTheirHeight() {
        let kinds: [PhotoTile.Kind] = [
            .scene(AnyView(PhotoPlaceholder()), caption: "Foto oben", checked: true),
            .icon(.camera),
            .icon(.image, fill: Tokens.chip.abnGewerke),
            .add(label: nil),
            .add(label: "Foto seitlich"),
        ]
        for kind in kinds {
            XCTAssertEqual(size(of: PhotoTile(kind: kind, height: .h84), width: 99.333).height, 84)
            XCTAssertEqual(size(of: PhotoTile(kind: kind, height: .h76), width: 99.333).height, 76)
        }
    }

    func testWindowLevelSketchIs56By44() {
        let sketch = WindowLevelSketchView(stroke: Tokens.muted, level: Tokens.accent, bubble: Tokens.chip.core)
        XCTAssertEqual(size(of: sketch, width: 56), CGSize(width: 56, height: 44))
    }
}
