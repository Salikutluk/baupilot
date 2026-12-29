import SwiftUI

/// Offer comparison card: a header with the two column names and one row per fact (IosVergleich:32).
/// The widths come in as `ComparisonLayout.Widths`; `highlighted` comes in per row from the model.
public struct ComparisonTable: View {
    public struct Column {
        public let name: String
        public let badge: String?
        public let action: (() -> Void)?
        public let identifier: String?

        public init(name: String, badge: String?, action: (() -> Void)?, identifier: String? = nil) {
            self.name = name
            self.badge = badge
            self.action = action
            self.identifier = identifier
        }
    }

    public struct Row {
        public let label: String
        /// One value per column.
        public let values: [String]
        public let strong: Bool
        public let highlighted: Bool

        public init(label: String, a: String, b: String, strong: Bool, highlighted: Bool) {
            self.init(label: label, values: [a, b], strong: strong, highlighted: highlighted)
        }

        public init(label: String, values: [String], strong: Bool, highlighted: Bool) {
            self.label = label
            self.values = values
            self.strong = strong
            self.highlighted = highlighted
        }
    }

    /// The „Auswahl“ row of a real project: one radio per column, nothing picked until the owner taps one.
    public struct Selection {
        public let label: String
        public let selected: Int?
        public let onSelect: (Int) -> Void

        public init(label: String, selected: Int?, onSelect: @escaping (Int) -> Void) {
            self.label = label
            self.selected = selected
            self.onSelect = onSelect
        }
    }

    struct HeaderCell: View {
        let column: Column
        let width: CGFloat
        var badgeBackground: ColorToken = Tokens.chip.core

        /// A header cell shorter than 44 pt grows its hit shape to 44 pt without moving the layout; a taller one (XL
        /// text) keeps its own height, so its frame never reaches into the next row.
        static var hitShape: some Shape { MinimumHitShape() }

        var body: some View {
            if let action = column.action {
                Button(action: action) { content }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier(column.identifier ?? "")
            } else if let identifier = column.identifier {
                content
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier(identifier)
            } else {
                content
            }
        }

        private var content: some View {
            VStack(alignment: .leading, spacing: 4) {
                if let badge = column.badge {
                    StatusBadge(badge, tone: .tag(bg: badgeBackground), size: .micro, weight: .bold)
                }
                Text(column.name)
                    .interText(14, .bold, lineHeight: .factor(1.25), lines: .block)
                    .foregroundStyle(Tokens.text.color)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(width: width, alignment: .leading)
            .contentShape(Self.hitShape)
        }
    }

    struct RowView: View {
        let row: Row
        let widths: ComparisonLayout.Widths
        let minHeight: CGFloat
        let highlight: ColorToken

        var body: some View {
            VStack(spacing: 0) {
                Rectangle().fill(Tokens.border.core.color).frame(height: 1)
                HStack(spacing: 10) {
                    // Short texts keep the one-line geometry; longer ones (the AI rows) wrap instead of truncating.
                    ViewThatFits(in: .horizontal) {
                        label(.single)
                        label(.block)
                    }
                    .frame(width: widths.label, alignment: .leading)
                    ForEach(Array(row.values.enumerated()), id: \.offset) { _, text in value(text) }
                }
                .padding(.horizontal, 14)
                .frame(minHeight: minHeight)
                .background(row.highlighted ? highlight.color : Color.clear, in: Rectangle())
            }
            .accessibilityElement(children: .combine)
        }

        private func label(_ lines: TextLines) -> some View {
            Text(row.label)
                .interText(13, .regular, lines: lines)
                .foregroundStyle(Tokens.muted.color)
                .fixedSize(horizontal: lines == .single, vertical: false)
        }

        private func value(_ text: String) -> some View {
            ViewThatFits(in: .horizontal) {
                value(text, .single)
                value(text, .block)
            }
            .frame(width: widths.value, alignment: .leading)
        }

        private func value(_ text: String, _ lines: TextLines) -> some View {
            Text(text)
                .interText(14, row.strong ? .bold : .medium, lines: lines)
                .fixedSize(horizontal: lines == .single, vertical: false)
                .foregroundStyle(Tokens.text.color)
                // A 17 pt line box centred in 40 sits at 11.5; Chrome paints it at 12. 1 pt of padding makes the
                // box 18 tall, which centres at 11 and moves the glyphs down by that half point.
                .padding(.top, 1)
        }
    }

    private let columns: [Column]
    private let rows: [Row]
    private let widths: ComparisonLayout.Widths
    private let rowMinHeight: CGFloat
    private let highlight: ColorToken
    private var badgeBackground: ColorToken = Tokens.chip.core
    private let accessibilityLabel: String
    private let selection: Selection?

    public init(
        columns: [Column], rows: [Row], widths: ComparisonLayout.Widths, rowMinHeight: CGFloat = 40,
        highlight: ColorToken = Tokens.diff, badgeBackground: ColorToken = Tokens.chip.core,
        accessibilityLabel: String, selection: Selection? = nil
    ) {
        self.badgeBackground = badgeBackground
        self.selection = selection
        self.columns = columns
        self.rows = rows
        self.widths = widths
        self.rowMinHeight = rowMinHeight
        self.highlight = highlight
        self.accessibilityLabel = accessibilityLabel
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16)
        // More than two offers: the table scrolls sideways at the same column widths.
        Group {
            if columns.count > 2 {
                ScrollView(.horizontal, showsIndicators: false) { table }
            } else {
                table
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Tokens.surface.color, in: shape)
        .clipShape(shape)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityLabel)
    }

    private var table: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 10) {
                Color.clear.frame(width: widths.label, height: 0)
                ForEach(Array(columns.enumerated()), id: \.offset) { _, column in
                    HeaderCell(column: column, width: widths.value, badgeBackground: badgeBackground)
                }
            }
            .padding(EdgeInsets(top: 12, leading: 14, bottom: 10, trailing: 14))
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                RowView(row: row, widths: widths, minHeight: rowMinHeight, highlight: highlight)
            }
            if let selection {
                VStack(spacing: 0) {
                    Rectangle().fill(Tokens.border.core.color).frame(height: 1)
                    HStack(spacing: 10) {
                        Text(selection.label)
                            .interText(13, .regular)
                            .foregroundStyle(Tokens.muted.color)
                            .frame(width: widths.label, alignment: .leading)
                        ForEach(Array(columns.enumerated()), id: \.offset) { index, column in
                            SelectionCell(
                                picked: selection.selected == index, name: column.name, width: widths.value
                            ) { selection.onSelect(index) }
                        }
                    }
                    .padding(.horizontal, 14)
                }
            }
        }
    }

    /// A radio with its word, 44 pt tall.
    struct SelectionCell: View {
        let picked: Bool
        let name: String
        let width: CGFloat
        let action: () -> Void

        var body: some View {
            Button(action: action) {
                HStack(spacing: 8) {
                    ZStack {
                        Circle().strokeBorder(picked ? Tokens.accent.color : Tokens.muted.color, lineWidth: 2)
                        if picked { Circle().fill(Tokens.accent.color).padding(5) }
                    }
                    .frame(width: 22, height: 22)
                    Text(picked ? String(localized: "Gewählt") : String(localized: "Wählen"))
                        .interText(14, picked ? .bold : .medium)
                        .foregroundStyle(picked ? Tokens.accent.color : Tokens.text.color)
                }
                .frame(width: width, alignment: .leading)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(name)
            .accessibilityAddTraits(picked ? .isSelected : [])
            .accessibilityIdentifier("compare.select.\(name)")
        }
    }
}
