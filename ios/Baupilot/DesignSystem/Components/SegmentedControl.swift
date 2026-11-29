import SwiftUI

/// Prototype segmented control: a tinted container with a raised active segment.
public struct SegmentedControl: View {
    public enum SegmentHeight {
        case compact
        case regular
        case medium

        var points: CGFloat {
            switch self {
            case .compact: return 34
            case .regular: return 44
            case .medium: return 36
            }
        }
    }

    public enum Background {
        case chip(ColorToken = Tokens.chip.core)
        case seg

        var token: ColorToken {
            switch self {
            case .chip(let token): return token
            case .seg: return Tokens.seg
            }
        }
    }

    private let segments: [String]
    private let selection: Int
    private let height: SegmentHeight
    private let background: Background
    private let accessibilityLabel: String
    private let identifiers: [String]?
    private let onSelect: (Int) -> Void

    /// The tappable shape of a segment: the drawn box grown to 44 pt tall (D14), unchanged when already 44. It grows
    /// only the side that is below 44: the width stays, so a segment's hit shape never reaches into its neighbour.
    static func hitShape(for height: SegmentHeight) -> some Shape {
        MinimumHitShape()
    }

    public init(
        segments: [String],
        selection: Int,
        height: SegmentHeight = .compact,
        background: Background = .chip(),
        accessibilityLabel: String,
        identifiers: [String]? = nil,
        onSelect: @escaping (Int) -> Void
    ) {
        assert(
            identifiers == nil || identifiers?.count == segments.count,
            "SegmentedControl: one identifier per segment")
        self.segments = segments
        self.selection = selection
        self.height = height
        self.background = background
        self.accessibilityLabel = accessibilityLabel
        self.identifiers = identifiers
        self.onSelect = onSelect
    }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(segments.indices, id: \.self) { index in
                segment(index)
            }
        }
        .padding(2)
        .background(background.token.color, in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilityLabel)
    }

    private func segment(_ index: Int) -> some View {
        let active = index == selection
        // D14: the visual segment may be shorter than 44 pt; the hit area grows without changing layout.
        return Button {
            onSelect(index)
        } label: {
            Text(segments[index])
                .interText(14, active ? .semibold : .medium)
                .foregroundStyle(Tokens.text.color)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .frame(height: height.points)
                .background {
                    if active {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Tokens.surface.color)
                            .shadow(color: Tokens.segShadow.color, radius: 1.5, x: 0, y: 1)
                    }
                }
                .contentShape(Self.hitShape(for: height))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(active ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier(identifiers?[index] ?? "")
    }
}
