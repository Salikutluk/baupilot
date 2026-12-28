import SwiftUI

/// Label size of a text button; every size is weight 600.
public enum ButtonSize {
    case large, medium, small
    /// 44 tall, padding 0 16, radius 12, hugging its label (IosEsBelegreife:51); only `PrimaryButton` honours it.
    case compact

    var fontSize: CGFloat {
        switch self {
        case .large: return 17
        case .medium: return 16
        case .small, .compact: return 15
        }
    }
}

private enum ButtonMetrics {
    static let height: CGFloat = 50
    static let radius: CGFloat = 14
    /// CSS `1.5px` borders render 1 pt wide (measured in the reference PNGs).
    static let outlineWidth: CGFloat = 1
    static let dash: [CGFloat] = [3, 2]
}

/// Draws the label exactly as given: no system tint, no pressed-state opacity.
private struct FlatButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
    }
}

/// A button whose `action` may be nil: it then renders identically and does nothing.
private struct FlatButton<Label: View>: View {
    let action: (() -> Void)?
    let label: Label

    init(action: (() -> Void)?, @ViewBuilder label: () -> Label) {
        self.action = action
        self.label = label()
    }

    var body: some View {
        Button(action: action ?? {}) { label }
            .buttonStyle(FlatButtonStyle())
    }
}

private struct TextButtonFace: View {
    let title: String
    let size: ButtonSize
    let icon: BaupilotIcon?
    let iconSize: CGFloat
    let foreground: ColorToken
    let background: ColorToken?
    let outline: ColorToken?
    var height: CGFloat = ButtonMetrics.height
    var iconSpacing: CGFloat = 6
    /// The outline inside the box (border-box `<a>`, IosEigenerPruefpunkt:50) instead of around it.
    var outlineInside = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: ButtonMetrics.radius)
        HStack(spacing: iconSpacing) {
            if let icon {
                Icon(icon, size: iconSize, color: foreground.color)
            }
            Text(title)
                .interText(size.fontSize, .semibold)
                .foregroundStyle(foreground.color)
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background {
            if let background {
                shape.fill(background.color)
            }
        }
        // The outline lies outside the 50 pt content box (content-box `<a>`), so it adds 2 x width.
        .padding(outline == nil || outlineInside ? 0 : ButtonMetrics.outlineWidth)
        .overlay {
            if let outline {
                shape.strokeBorder(outline.color, lineWidth: ButtonMetrics.outlineWidth)
            }
        }
        .contentShape(shape)
    }
}

/// Content height of a text button: `.regular` is the 50 pt default, `.tall` the 52 pt Login look.
public enum ButtonHeight {
    case regular, tall

    var points: CGFloat {
        switch self {
        case .regular: return ButtonMetrics.height
        case .tall: return 52
        }
    }
}

/// Filled accent button, 50 tall (52 with `.tall`), radius 14; `size: .compact` is the 44 tall, width-hugging variant.
public struct PrimaryButton: View {
    private let title: String
    private let size: ButtonSize
    private let height: ButtonHeight
    private let action: (() -> Void)?

    public init(
        _ title: String, size: ButtonSize = .large, height: ButtonHeight = .regular,
        action: (() -> Void)?
    ) {
        self.title = title
        self.size = size
        self.height = height
        self.action = action
    }

    public var body: some View {
        FlatButton(action: action) {
            if size == .compact {
                let shape = RoundedRectangle(cornerRadius: 12)
                Text(title)
                    .interText(size.fontSize, .semibold)
                    .foregroundStyle(Tokens.onAccent.color)
                    .padding(.horizontal, 16)
                    .frame(height: 44)
                    .background(shape.fill(Tokens.accent.color))
                    .contentShape(shape)
                    .fixedSize()
            } else {
                TextButtonFace(
                    title: title, size: size, icon: nil, iconSize: 0,
                    foreground: Tokens.onAccent, background: Tokens.accent, outline: nil,
                    height: height.points)
            }
        }
    }
}

/// Inverted button (fill `text`, ink `bg`) with an optional leading icon; 52 tall by default.
public struct InvertedButton: View {
    private let title: String
    private let icon: BaupilotIcon?
    private let height: ButtonHeight
    private let action: (() -> Void)?

    public init(
        _ title: String, icon: BaupilotIcon? = nil, height: ButtonHeight = .tall,
        action: (() -> Void)?
    ) {
        self.title = title
        self.icon = icon
        self.height = height
        self.action = action
    }

    public var body: some View {
        FlatButton(action: action) {
            TextButtonFace(
                title: title, size: .large, icon: icon, iconSize: 18,
                foreground: Tokens.bg, background: Tokens.text, outline: nil,
                height: height.points, iconSpacing: 8)
        }
    }
}

/// docs/ux-review-2-farbe.md FA-6: secondary button, 50 tall, radius 14, a 1 pt `fieldBorder` outline inside the box
/// (border-box `<a>`, IosProtokollPruefen:62), transparent inside, label in `text`.
public struct SecondaryButton: View {
    private let title: String
    private let size: ButtonSize
    private let action: (() -> Void)?

    public init(_ title: String, size: ButtonSize = .large, action: (() -> Void)?) {
        self.title = title
        self.size = size
        self.action = action
    }

    public var body: some View {
        FlatButton(action: action) {
            TextButtonFace(
                title: title, size: size, icon: nil, iconSize: 0,
                foreground: Tokens.text, background: nil, outline: Tokens.fieldBorder, outlineInside: true)
        }
    }
}

/// FA-6: square 50 x 50 secondary icon button, 1 pt `fieldBorder` outline inside, transparent (IosGewerkEigen:84).
public struct SecondaryIconButton: View {
    private let icon: BaupilotIcon
    private let label: String
    private let action: (() -> Void)?

    public init(icon: BaupilotIcon = .plusW22, label: String, action: (() -> Void)?) {
        self.icon = icon
        self.label = label
        self.action = action
    }

    public var body: some View {
        FlatButton(action: action) {
            let shape = RoundedRectangle(cornerRadius: ButtonMetrics.radius)
            Icon(icon, size: 22, color: Tokens.text.color)
                .frame(width: ButtonMetrics.height, height: ButtonMetrics.height)
                .overlay(shape.strokeBorder(Tokens.fieldBorder.color, lineWidth: ButtonMetrics.outlineWidth))
                .contentShape(shape)
        }
        .accessibilityLabel(label)
    }
}

/// Finding button ("Mangel", FA-3: warning amber `wFg`, not red): outlined by default (50 pt content plus an outer 1 pt border, 52 pt tall), or `.filled`
/// (50 tall, `fill` background, `ink` label, no border; FlBad "Als Mangel").
public struct DefectButton: View {
    public enum Style {
        case outlined
        case filled(fill: ColorToken, ink: ColorToken)
    }

    private let title: String
    private let size: ButtonSize
    private let showsIcon: Bool
    private let errColor: ColorToken
    private let style: Style
    private let iconSize: CGFloat
    private let outlineInside: Bool
    private let action: (() -> Void)?

    /// `iconSize` 20 and `outlineInside` are the bottom bar of IosEigenerPruefpunkt:50-53.
    public init(
        _ title: String,
        size: ButtonSize = .small,
        showsIcon: Bool = false,
        errColor: ColorToken = Tokens.wFg.core,
        style: Style = .outlined,
        iconSize: CGFloat = 18,
        outlineInside: Bool = false,
        action: (() -> Void)?
    ) {
        self.iconSize = iconSize
        self.outlineInside = outlineInside
        self.title = title
        self.size = size
        self.showsIcon = showsIcon
        self.errColor = errColor
        self.style = style
        self.action = action
    }

    public var body: some View {
        FlatButton(action: action) {
            switch style {
            case .outlined:
                TextButtonFace(
                    title: title, size: size, icon: showsIcon ? .alertTriangleW22 : nil, iconSize: iconSize,
                    foreground: errColor, background: nil, outline: errColor, outlineInside: outlineInside)
            case .filled(let fill, let ink):
                TextButtonFace(
                    title: title, size: size, icon: showsIcon ? .alertTriangleW22 : nil, iconSize: 18,
                    foreground: ink, background: fill, outline: nil)
            }
        }
    }
}

/// Neutral outlined button ("Keine Hohlstellen"): 50 tall, radius 14, a 1 pt `border` drawn inside the box
/// (border-box `<button>`), transparent inside, label in `text`.
public struct NeutralOutlineButton: View {
    private let title: String
    private let size: ButtonSize
    private let border: ColorToken
    private let text: ColorToken
    private let action: (() -> Void)?

    public init(
        _ title: String, size: ButtonSize = .small, border: ColorToken = Tokens.muted, text: ColorToken = Tokens.text,
        action: (() -> Void)?
    ) {
        self.title = title
        self.size = size
        self.border = border
        self.text = text
        self.action = action
    }

    public var body: some View {
        FlatButton(action: action) {
            let shape = RoundedRectangle(cornerRadius: ButtonMetrics.radius)
            Text(title)
                .interText(size.fontSize, .semibold)
                .foregroundStyle(text.color)
                .frame(maxWidth: .infinity)
                .frame(height: ButtonMetrics.height)
                .overlay { shape.strokeBorder(border.color, lineWidth: ButtonMetrics.outlineWidth) }
                .contentShape(shape)
        }
    }
}

/// Filled ok button ("In Ordnung"), 50 tall.
public struct OkButton: View {
    private let title: String
    private let size: ButtonSize
    private let showsIcon: Bool
    private let ok: ColorToken
    private let okInk: ColorToken
    private let iconSize: CGFloat
    private let action: (() -> Void)?

    public init(
        _ title: String,
        size: ButtonSize = .medium,
        showsIcon: Bool = false,
        ok: ColorToken = Tokens.ok.core,
        okInk: ColorToken = Tokens.okInk.core,
        iconSize: CGFloat = 18,
        action: (() -> Void)?
    ) {
        self.iconSize = iconSize
        self.title = title
        self.size = size
        self.showsIcon = showsIcon
        self.ok = ok
        self.okInk = okInk
        self.action = action
    }

    public var body: some View {
        FlatButton(action: action) {
            TextButtonFace(
                title: title, size: size, icon: showsIcon ? .checkW30 : nil, iconSize: iconSize,
                foreground: okInk, background: ok, outline: nil)
        }
    }
}

/// Dashed accent camera button: 50 x 50 with an accessibility label, or full width via `wide`.
public struct PhotoButton: View {
    private let label: String
    private let title: String?
    private let action: (() -> Void)?

    public init(label: String, action: (() -> Void)?) {
        self.label = label
        self.title = nil
        self.action = action
    }

    private init(wideTitle: String, action: (() -> Void)?) {
        self.label = wideTitle
        self.title = wideTitle
        self.action = action
    }

    /// Full-width variant with a 15/600 title next to a 20 pt camera icon.
    public static func wide(_ title: String, action: (() -> Void)?) -> PhotoButton {
        PhotoButton(wideTitle: title, action: action)
    }

    private var dashedBorder: some View {
        RoundedRectangle(cornerRadius: ButtonMetrics.radius)
            .strokeBorder(
                Tokens.accent.color,
                style: StrokeStyle(lineWidth: ButtonMetrics.outlineWidth, dash: ButtonMetrics.dash))
    }

    public var body: some View {
        FlatButton(action: action) {
            if let title {
                HStack(spacing: 8) {
                    Icon(.camera, size: 20, color: Tokens.accent.color)
                    Text(title)
                        .interText(15, .semibold)
                        .foregroundStyle(Tokens.accent.color)
                }
                .frame(maxWidth: .infinity)
                .frame(height: ButtonMetrics.height)
                .overlay { dashedBorder }
                .contentShape(RoundedRectangle(cornerRadius: ButtonMetrics.radius))
            } else {
                Icon(.camera, size: 22, color: Tokens.accent.color)
                    .frame(width: ButtonMetrics.height, height: ButtonMetrics.height)
                    .overlay { dashedBorder }
                    .contentShape(RoundedRectangle(cornerRadius: ButtonMetrics.radius))
            }
        }
        .accessibilityLabel(label)
    }
}
