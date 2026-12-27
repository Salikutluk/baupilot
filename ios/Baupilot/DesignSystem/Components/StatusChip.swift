import SwiftUI

/// docs/ux-review-2-farbe.md FA-5: one style for every status word. Height 24, padding 0 8, icon 12 (stroke 2.6) with a
/// gap of 4, 12/600, radius 7 (IosZeitplan:74). The kind sets colours and icon; a state never shows by colour alone.
public struct StatusChip: View {
    public enum Kind: CaseIterable {
        /// Erledigt, Bezahlt, OK, In Ordnung.
        case done
        /// Läuft, Heute, Angebote einholen.
        case running
        /// Geplant, KW ….
        case planned
        /// Optional: transparent, 1 pt dashed `fieldBorder`, text `muted`.
        case optional
        /// Eigenleistung.
        case selfWork
        /// 3 Tage überfällig.
        case overdue
        /// Mangel, Fehlt, Pflicht, Mit Vorbehalt.
        case finding
        /// noch 21 Tage.
        case dueSoon
        /// noch 28 Tage.
        case later
        /// Offen, Günstigstes: no icon.
        case neutral

        /// `nil`: transparent (optional).
        var background: ColorToken? {
            switch self {
            case .done: return Tokens.oSoft
            case .running: return Tokens.iSoft
            case .planned: return Tokens.open
            case .optional: return nil
            case .selfWork: return Tokens.pSoft
            case .overdue: return Tokens.eSoft.core
            case .finding, .dueSoon: return Tokens.wSoft
            case .later, .neutral: return Tokens.chip.core
            }
        }

        var foreground: ColorToken {
            switch self {
            case .done: return Tokens.oFg
            case .running: return Tokens.iFg
            case .planned: return Tokens.text
            case .optional, .later, .neutral: return Tokens.muted
            case .selfWork: return Tokens.pFg
            case .overdue: return Tokens.eFg
            case .finding, .dueSoon: return Tokens.wFg.core
            }
        }

        var icon: BaupilotIcon? {
            switch self {
            case .done: return .checkW26
            case .running: return .playW26
            case .planned: return .calendarW26
            case .optional: return .plusW26
            case .selfWork: return .userW26
            case .overdue, .finding: return .alertTriangleW26
            case .dueSoon, .later: return .clockW26
            case .neutral: return nil
            }
        }
    }

    public enum Size {
        /// The list chip: 24 high, 12 pt, radius 7.
        case regular
        /// The heading tag (IosGewerk:32, IosGewerkEigen:32): 13 pt, padding 6 10, radius 8.
        case header
    }

    private let text: String
    private let kind: Kind
    private let size: Size
    private let background: ColorToken?
    private let foreground: ColorToken

    /// `background`/`foreground` override the kind's colours where a screen has its own token (`perScreen`).
    public init(
        _ text: String, kind: Kind, size: Size = .regular, background: ColorToken? = nil, foreground: ColorToken? = nil
    ) {
        self.text = text
        self.kind = kind
        self.size = size
        self.background = background ?? kind.background
        self.foreground = foreground ?? kind.foreground
    }

    public var body: some View {
        let radius: CGFloat = size == .regular ? 7 : 8
        HStack(spacing: 4) {
            if let icon = kind.icon { Icon(icon, size: 12, color: foreground.color) }
            Text(text)
                .interText(size == .regular ? 12 : 13, .semibold)
                .foregroundStyle(foreground.color)
                .lineLimit(1)
                .fixedSize()
                // The text box comes out about 1 px wider than Chrome's fractional advance; this keeps the chip
                // at Chrome's width so the row text next to it breaks or truncates where the prototype does.
                .padding(.horizontal, -1.0 / 6)
        }
        .padding(.horizontal, size == .regular ? 8 : 10)
        .padding(.vertical, size == .regular ? 0 : 6)
        // At least 24 so larger Dynamic Type grows the chip instead of clipping its text.
        .frame(minHeight: size == .regular ? 24 : nil)
        .background(background?.color ?? .clear, in: RoundedRectangle(cornerRadius: radius))
        .overlay {
            if kind == .optional {
                RoundedRectangle(cornerRadius: radius)
                    .strokeBorder(Tokens.fieldBorder.color, style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
            }
        }
    }
}
