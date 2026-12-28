import SwiftUI

/// UX-12: tapping the stepper's number asks for a typed value (number keyboard, prefilled with `text`). „OK“ hands
/// the text to `onEnter`, which parses and clamps it; unreadable text changes nothing.
public struct StepperEntry {
    let text: String
    let decimal: Bool
    let onEnter: (String) -> Void

    public init(text: String, decimal: Bool, onEnter: @escaping (String) -> Void) {
        self.text = text
        self.decimal = decimal
        self.onEnter = onEnter
    }

    /// „12“ → 12; anything else `nil`.
    public static func whole(_ text: String) -> Int? { Int(text.trimmingCharacters(in: .whitespaces)) }

    /// „1,5“ / „1.5“ / „2“ → tenths (15, 20), half up; anything else `nil`.
    public static func tenths(_ text: String) -> Int? {
        let normalized = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard !normalized.isEmpty, let value = Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX")),
              normalized.allSatisfy({ $0.isNumber || $0 == "." || $0 == "-" }) else { return nil }
        var tenths = value * 10, rounded = Decimal()
        NSDecimalRound(&rounded, &tenths, 0, .plain)
        return NSDecimalNumber(decimal: rounded).intValue
    }

    /// 15 tenths → „1,5“.
    public static func tenthsText(_ tenths: Int) -> String { "\(tenths / 10),\(abs(tenths % 10))" }
}

/// Minus / value / plus stepper on a `chip` capsule (IosRohbauMasse:39-43): 48 tall, r12, padding 0 4, gap 4.
/// The 40 pt buttons keep their drawn size; their tappable shape grows to 44. `fillsWidth` (IosSanGefaelle:46-51)
/// stretches the capsule over its column: buttons at the ends, the value centred, no minimum width.
public struct ValueStepper: View {
    static let minusGlyph = "−"
    static let plusGlyph = "+"

    /// One 40 pt button: r10 `surface`, 20/600 `text` glyph. The hit shape is the box inset by -2 (44 pt).
    struct StepButton: View {
        static let hitInset: CGFloat = -2

        /// The tappable shape: the drawn box grown 2 pt on every side.
        static var hitShape: some Shape { Rectangle().inset(by: hitInset) }

        let glyph: String
        let label: String
        var identifier: String?
        var action: (() -> Void)?

        var body: some View {
            let face = Text(glyph)
                .interText(20, .semibold)
                .foregroundStyle(Tokens.text.color)
                .frame(width: 40, height: 40)
                .background(RoundedRectangle(cornerRadius: 10).fill(Tokens.surface.color))
                .contentShape(Self.hitShape)
            Group {
                if let action {
                    Button(action: action) { face }.buttonStyle(.plain)
                } else {
                    face
                }
            }
            .accessibilityLabel(label)
            .accessibilityIdentifier(identifier ?? "")
        }
    }

    private let label: String
    private let value: String
    private let valueMinWidth: CGFloat
    private let fillsWidth: Bool
    private let valueSize: CGFloat
    private let onDecrement: (() -> Void)?
    private let onIncrement: (() -> Void)?
    private let identifiers: (dec: String, value: String, inc: String)?
    private let entry: StepperEntry?
    @State private var entering = false
    @State private var typed = ""

    public init(
        label: String, value: String, valueMinWidth: CGFloat = 54, fillsWidth: Bool = false,
        valueSize: CGFloat = 16, onDecrement: (() -> Void)?, onIncrement: (() -> Void)?,
        identifiers: (dec: String, value: String, inc: String)? = nil, entry: StepperEntry? = nil
    ) {
        self.entry = entry
        self.fillsWidth = fillsWidth
        self.valueSize = valueSize
        self.label = label
        self.value = value
        self.valueMinWidth = valueMinWidth
        self.onDecrement = onDecrement
        self.onIncrement = onIncrement
        self.identifiers = identifiers
    }

    @ViewBuilder
    private var valueText: some View {
        let text = Text(value)
            .interText(valueSize, .bold)
            .foregroundStyle(Tokens.text.color)
        if fillsWidth {
            text.frame(maxWidth: .infinity)
        } else {
            text.frame(minWidth: valueMinWidth)
        }
    }

    public var body: some View {
        HStack(spacing: 4) {
            StepButton(
                glyph: Self.minusGlyph, label: String(localized: "\(label) verringern"), identifier: identifiers?.dec,
                action: onDecrement)
            valueEntry
                .accessibilityIdentifier(identifiers?.value ?? "")
            StepButton(
                glyph: Self.plusGlyph, label: String(localized: "\(label) erhöhen"), identifier: identifiers?.inc, action: onIncrement)
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: fillsWidth ? .infinity : nil)
        .frame(height: 48)
        .background(RoundedRectangle(cornerRadius: 12).fill(Tokens.chip.core.color))
        .alert(label, isPresented: $entering) {
            TextField(label, text: $typed)
                .keyboardType(entry?.decimal == true ? .decimalPad : .numberPad)
                .accessibilityIdentifier("\(identifiers?.value ?? "stepper").field")
            Button("OK") { entry?.onEnter(typed) }
            Button("Abbrechen", role: .cancel) {}
        }
    }

    /// The number; with an `entry` a 48 pt tall button that opens the prompt (pixels unchanged).
    @ViewBuilder
    private var valueEntry: some View {
        if let entry {
            Button {
                typed = entry.text
                entering = true
            } label: {
                valueText.frame(maxHeight: .infinity).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("\(label) eingeben")
        } else {
            valueText
        }
    }
}
