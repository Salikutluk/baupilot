import SwiftUI

/// Pill label for a status. Colours come from the tone; the screen picks the tone.
public struct StatusBadge: View {
    public enum Tone {
        case accent
        case ok
        case info
        case error(eSoft: ColorToken = Tokens.eSoft.core)
        case warn(fg: ColorToken = Tokens.wFg.core)
        case neutral(bg: ColorToken = Tokens.chip.core)
        case open
        /// docs/ux-review-2-farbe.md FA-3: a neutral tag in `text` („Günstigstes“).
        case tag(bg: ColorToken = Tokens.chip.core)

        var background: ColorToken {
            switch self {
            case .accent: return Tokens.aSoft
            case .ok: return Tokens.oSoft
            case .info: return Tokens.iSoft
            case .error(let eSoft): return eSoft
            case .warn: return Tokens.wSoft
            case .neutral(let bg): return bg
            case .open: return Tokens.open
            case .tag(let bg): return bg
            }
        }

        var foreground: ColorToken {
            switch self {
            case .accent: return Tokens.aFg
            case .ok: return Tokens.oFg
            case .info: return Tokens.iFg
            case .error: return Tokens.eFg
            case .warn(let fg): return fg
            case .neutral: return Tokens.muted
            case .open, .tag: return Tokens.text
            }
        }
    }

    public enum Size {
        case compact
        case roomy
        case mini
        /// 11 pt, padding 6 x 2, radius 5 (IosVergleich:36).
        case micro

        var fontSize: CGFloat { self == .mini || self == .micro ? 11 : 12 }
        var horizontal: CGFloat {
            switch self {
            case .compact: return 8
            case .roomy: return 9
            case .mini: return 7
            case .micro: return 6
            }
        }
        var vertical: CGFloat {
            switch self {
            case .compact: return 4
            case .roomy: return 5
            case .mini: return 3
            case .micro: return 2
            }
        }
        var radius: CGFloat {
            switch self {
            case .compact: return 7
            case .roomy: return 8
            case .mini: return 6
            case .micro: return 5
            }
        }
    }

    private let text: String
    private let tone: Tone
    private let size: Size
    private let weight: InterWeight

    public init(_ text: String, tone: Tone, size: Size = .compact, weight: InterWeight = .semibold) {
        self.text = text
        self.tone = tone
        self.size = size
        self.weight = weight
    }

    public var body: some View {
        Text(text)
            .interText(size.fontSize, weight)
            .foregroundStyle(tone.foreground.color)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, size.horizontal)
            .padding(.vertical, size.vertical)
            .background(tone.background.color, in: RoundedRectangle(cornerRadius: size.radius))
    }
}
