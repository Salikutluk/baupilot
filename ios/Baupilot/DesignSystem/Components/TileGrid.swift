import SwiftUI

/// The tile raster of a room check (IosFlBad:49): equal columns (`repeat(8, minmax(0, 1fr))`) of `tileHeight` tall
/// tiles on a `background` plate with `padding` and `gap`. For accessibility the grid is one element (M7 D8): the
/// label describes the raster and the value lists the hollow tiles; a tile has no semantics and no action. A hollow
/// tile carries a 2 pt `border` inside its box and a short label. Built from stacks, not a lazy grid, so the
/// height is known to a parent that sizes to its content.
public struct TileGrid: View {
    public struct Tile {
        public struct Style {
            public let fill: ColorToken
            public let border: ColorToken?
            public let labelColor: ColorToken

            public init(fill: ColorToken, border: ColorToken?, labelColor: ColorToken) {
                self.fill = fill
                self.border = border
                self.labelColor = labelColor
            }
        }

        public let id: String
        public let style: Style
        public let label: String?
        public let accessibilityLabel: String

        public init(id: String, style: Style, label: String?, accessibilityLabel: String) {
            self.id = id
            self.style = style
            self.label = label
            self.accessibilityLabel = accessibilityLabel
        }
    }

    private let tiles: [Tile]
    private let columns: Int
    private let gap: CGFloat
    private let padding: CGFloat
    private let radius: CGFloat
    private let tileRadius: CGFloat
    private let tileHeight: CGFloat
    private let background: ColorToken
    private let accessibilityLabel: String
    /// M9 W13: with a handler each tile is its own toggle button (`tiles.tile.<id>`); without, the grid stays one
    /// element without action (M7 D8).
    private let onToggle: ((String) -> Void)?

    public init(
        tiles: [Tile], columns: Int, gap: CGFloat = 4, padding: CGFloat = 8, radius: CGFloat, tileRadius: CGFloat,
        tileHeight: CGFloat = 44, background: ColorToken, accessibilityLabel: String,
        onToggle: ((String) -> Void)? = nil
    ) {
        self.onToggle = onToggle
        self.tiles = tiles
        self.columns = columns
        self.gap = gap
        self.padding = padding
        self.radius = radius
        self.tileRadius = tileRadius
        self.tileHeight = tileHeight
        self.background = background
        self.accessibilityLabel = accessibilityLabel
    }

    /// The `accessibilityLabel` strings of the hollow tiles (the ones with a `border`), joined with ", "; empty when
    /// no tile is hollow.
    public static func accessibilityValue(tiles: [Tile]) -> String {
        tiles.filter { $0.style.border != nil }.map(\.accessibilityLabel).joined(separator: ", ")
    }

    private var rows: [[Int]] {
        stride(from: 0, to: tiles.count, by: columns).map { start in
            Array(start..<min(start + columns, tiles.count))
        }
    }

    public var body: some View {
        if onToggle == nil {
            grid
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(accessibilityLabel))
                .accessibilityValue(Text(Self.accessibilityValue(tiles: tiles)))
                .accessibilityIdentifier("tiles.grid")
        } else {
            grid
                .accessibilityElement(children: .contain)
                .accessibilityLabel(Text(accessibilityLabel))
                .accessibilityIdentifier("tiles.grid")
        }
    }

    private var grid: some View {
        VStack(spacing: gap) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: gap) {
                    ForEach(0..<columns, id: \.self) { column in
                        if column < row.count {
                            tileView(tiles[row[column]])
                        } else {
                            Color.clear.frame(maxWidth: .infinity).frame(height: tileHeight)
                        }
                    }
                }
            }
        }
        .padding(padding)
        .frame(maxWidth: .infinity)
        .background(background.color, in: RoundedRectangle(cornerRadius: radius))
    }

    @ViewBuilder
    private func tileView(_ tile: Tile) -> some View {
        if let onToggle {
            Button { onToggle(tile.id) } label: { tileFace(tile) }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(tile.accessibilityLabel))
                .accessibilityAddTraits(tile.style.border != nil ? .isSelected : [])
                .accessibilityIdentifier("tiles.tile.\(tile.id)")
        } else {
            tileFace(tile)
        }
    }

    private func tileFace(_ tile: Tile) -> some View {
        let shape = RoundedRectangle(cornerRadius: tileRadius)
        return Color.clear
            .frame(maxWidth: .infinity)
            .frame(height: tileHeight)
            .background(tile.style.fill.color, in: shape)
            .overlay {
                if let border = tile.style.border {
                    shape.strokeBorder(border.color, lineWidth: 2)
                }
            }
            .overlay {
                if let label = tile.label {
                    Text(label)
                        .interText(10, .bold)
                        .foregroundStyle(tile.style.labelColor.color)
                        .fixedSize()
                }
            }
    }
}
