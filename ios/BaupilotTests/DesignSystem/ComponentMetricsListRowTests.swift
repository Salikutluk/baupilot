import SwiftUI
import UIKit
import XCTest
@testable import Baupilot

@MainActor
final class ComponentMetricsListRowTests: XCTestCase {
    /// The tile is measured through `ListRow.LeadingView`, the exact view the row places in its
    /// HStack, at its intrinsic size.
    private func intrinsic(_ leading: ListRow.Leading) -> CGSize {
        let hosting = UIHostingController(rootView: ListRow.LeadingView(leading: leading).fixedSize())
        return hosting.sizeThatFits(
            in: CGSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude))
    }

    func testListRowIconTileSizes() {
        XCTAssertEqual(intrinsic(.iconTile(.bell, size: .s38)), CGSize(width: 38, height: 38))
        XCTAssertEqual(intrinsic(.iconTile(.bell, size: .s34r9)), CGSize(width: 34, height: 34))
        XCTAssertEqual(intrinsic(.iconTile(.bell, size: .s34r10)), CGSize(width: 34, height: 34))
        XCTAssertEqual(intrinsic(.iconTile(.bell, size: .s36r10)), CGSize(width: 36, height: 36))
    }

    func testListRowTextTileSizes() {
        XCTAssertEqual(intrinsic(.textTile("KW", .s48x40)), CGSize(width: 48, height: 40))
        XCTAssertEqual(intrinsic(.textTile("E1", .s36)), CGSize(width: 36, height: 36))
    }

    func testListRowPaddedHeightFollowsDensity() {
        let regular = ListRow(
            title: "Titel", leading: .iconTile(.bell, size: .s38), showsDivider: false, action: nil)
        XCTAssertEqual(size(of: regular, width: 350).height, 38 + 24)

        let dense = ListRow(
            title: "Titel", leading: .iconTile(.bell, size: .s38), density: .padded(v: 11),
            showsDivider: false, action: nil)
        XCTAssertEqual(size(of: dense, width: 350).height, 38 + 22)

        let minimum = ListRow(title: "Titel", density: .minHeight(56), showsDivider: false, action: nil)
        XCTAssertEqual(size(of: minimum, width: 350).height, 56)
    }

    func testListRowDividerAddsOnePoint() {
        let plain = ListRow(title: "Titel", showsDivider: false, action: nil)
        let divided = ListRow(title: "Titel", showsDivider: true, action: nil)
        XCTAssertEqual(
            size(of: divided, width: 350).height, size(of: plain, width: 350).height + 1)
    }

    func testListRowDefaultDividerColourIsCoreBorder() {
        XCTAssertEqual(
            ListRow(title: "Titel", showsDivider: true, action: nil).dividerColor, Tokens.border.core)
    }

    /// CSS `background` on the row's anchor: it paints under the divider too and adds no height.
    func testListRowBackgroundIsOptionalAndKeepsHeight() {
        XCTAssertNil(ListRow(title: "Titel", showsDivider: true, action: nil).background)
        let tinted = ListRow(title: "Titel", showsDivider: true, background: Tokens.hi, action: nil)
        XCTAssertEqual(tinted.background, Tokens.hi)
        XCTAssertEqual(
            size(of: tinted, width: 350).height,
            size(of: ListRow(title: "Titel", showsDivider: true, action: nil), width: 350).height)
    }

    func testListRowSubtitleWrapsOnlyWhenAsked() {
        let long = "9 Prüfschritte · abgenommen 14.04. und noch ein langer Text bis zum Umbruch"
        let single = ListRow(title: "Titel", subtitle: long, density: .minHeight(54), showsDivider: false, action: nil)
        let block = ListRow(
            title: "Titel", subtitle: long, density: .minHeight(54), showsDivider: false,
            subtitleLines: .block, action: nil)
        XCTAssertEqual(size(of: single, width: 200).height, 54)
        XCTAssertGreaterThan(size(of: block, width: 200).height, 54)
    }

    /// Text ink on the white page `renderHosted` paints: a clearly non-white pixel (the muted text is mid grey).
    private func isInk(_ pixels: Pixels, _ x: Int, _ y: Int) -> Bool {
        pixels.pixel(x, y)[0] < 200
    }

    /// Width of the ink in the pixel rows `[top, bottom)` of a render, in points (0 when the rows are empty).
    private func inkWidth(_ pixels: Pixels, rows: Range<Int>, scale: CGFloat) -> CGFloat {
        var first = pixels.width
        var last = -1
        for y in rows {
            for x in 0..<pixels.width where isInk(pixels, x, y) {
                first = min(first, x)
                last = max(last, x)
            }
        }
        return last < first ? 0 : CGFloat(last - first + 1) / scale
    }

    private func firstInkRow(_ pixels: Pixels) -> Int? {
        (0..<pixels.height).first { y in (0..<pixels.width).contains { isInk(pixels, $0, y) } }
    }

    /// IosAbnGewerke:34: Chrome breaks "9 Prüfschritte · abgenommen 14.04." after "abgenommen" in the 186.33 pt text
    /// column; `.block` (SwiftUI `Text`) pushes "abgenommen" down to line 2.
    func testGreedySubtitleKeepsAbgenommenOnTheFirstLine() {
        BaupilotFonts.registerIfNeeded()
        let scale: CGFloat = 3
        let row = ListRow(
            title: "Elektro", subtitle: "9 Prüfschritte · abgenommen 14.04.", titleSize: .large,
            density: .padded(v: 0), showsDivider: false, subtitleLines: .greedy, action: nil)
        let width: CGFloat = 186.33 + 28
        let height = size(of: row, width: width).height
        let pixels = renderHosted(row, size: CGSize(width: width, height: height), scale: scale)
        let lineBox = InterMetrics.lineBox(13)
        let secondLine = Int(((height - lineBox) * scale).rounded())..<pixels.height
        XCTAssertGreaterThan(height, 2 * lineBox, "title plus two subtitle lines")
        let firstLine = 0..<Int((height - lineBox) * scale)
        XCTAssertGreaterThan(inkWidth(pixels, rows: firstLine, scale: scale), 100, "the render shows the text")
        let line2 = inkWidth(pixels, rows: secondLine, scale: scale)
        XCTAssertGreaterThan(line2, 20, "line 2 holds the date")
        XCTAssertLessThan(line2, 60, "only \"14.04.\" on line 2")
    }

    /// `GreedyLabel` draws 13 pt text 1 device px below `Text`; `snapsBaseline` puts it on the same row.
    func testSnappedGreedySubtitleInkMatchesText() {
        BaupilotFonts.registerIfNeeded()
        let scale: CGFloat = 3
        let canvas = CGSize(width: 200, height: 40)
        let text = "Prüfschritte"
        let reference = renderHosted(
            Text(text).interText(13, .regular, lines: .block).foregroundStyle(Tokens.muted.color),
            size: canvas, scale: scale)
        let snapped = renderHosted(
            GreedyLabel(
                text: text, size: 13, weight: .regular, color: Tokens.muted, lineHeight: .normal, snapsBaseline: true),
            size: canvas, scale: scale)
        let plain = renderHosted(
            GreedyLabel(text: text, size: 13, weight: .regular, color: Tokens.muted, lineHeight: .normal),
            size: canvas, scale: scale)
        let expected = firstInkRow(reference)
        XCTAssertNotNil(expected)
        XCTAssertEqual(firstInkRow(snapped), expected)
        XCTAssertEqual(firstInkRow(plain), expected.map { $0 + 1 })
    }

    func testListRowAmountTrailingStacksBadgeUnderAmountWithGap4() {
        let amount = ListRow(
            title: "Wagner", trailing: .amount("4.820 €", size: 15, weight: .bold, color: Tokens.text),
            showsDivider: false, action: nil)
        let withBadge = ListRow(
            title: "Wagner",
            trailing: .amount(
                "4.820 €", size: 15, weight: .bold, color: Tokens.text,
                badge: StatusBadge("Günstigstes", tone: .ok, size: .micro, weight: .bold)),
            showsDivider: false, action: nil)
        let badgeHeight = size(
            of: StatusBadge("Günstigstes", tone: .ok, size: .micro, weight: .bold), width: 200
        ).height
        let amountColumn = InterMetrics.lineBox(15)
        // Column: amount line box + gap 4 + badge; the row pads 12 above and below.
        XCTAssertEqual(
            size(of: withBadge, width: 350).height, amountColumn + 4 + badgeHeight + 24,
            accuracy: 0.5)
        XCTAssertGreaterThanOrEqual(
            size(of: withBadge, width: 350).height, size(of: amount, width: 350).height)
    }

    private let compareWidths = ComparisonLayout.columns(
        cardWidth: 350, padding: 14, gap: 10, labelColumn: 104)

    /// IosVergleich:44: `min-height: 40px` content box plus the 1 px top border (Vergleich_light.png rows repeat every 41 pt).
    func testComparisonRowMinHeight40() {
        BaupilotFonts.registerIfNeeded()
        let row = ComparisonTable.RowView(
            row: .init(label: "Dicke", a: "65 mm", b: "50 mm", strong: false, highlighted: true),
            widths: compareWidths, minHeight: 40, highlight: Tokens.diff)
        XCTAssertEqual(size(of: row, width: 350).height, 41)
    }

    /// The hit shape is the cell grown to 44 pt, without moving the layout; a taller cell keeps its height.
    func testComparisonColumnHeaderHitArea44() {
        BaupilotFonts.registerIfNeeded()
        let nameOnly = ComparisonTable.HeaderCell(
            column: .init(name: "Fließestrich Hahn", badge: nil, action: {}), width: compareWidths.value)
        let cell = size(of: nameOnly, width: compareWidths.value)
        let hit = ComparisonTable.HeaderCell.hitShape.path(in: CGRect(origin: .zero, size: cell)).boundingRect
        XCTAssertGreaterThanOrEqual(hit.height, 44)
        let tall = CGSize(width: cell.width, height: 66)
        XCTAssertEqual(ComparisonTable.HeaderCell.hitShape.path(in: CGRect(origin: .zero, size: tall)).boundingRect.height, 66)
    }
}

