import Foundation

/// Euro amounts as the screens show them („9.800 €“, „9.800,50 €“).
enum Money {
    /// „9.800 €“, „9800“, „9.800,50“, „9800.50“ → the amount; anything else, zero and negative amounts `nil`.
    static func parse(_ text: String) -> Decimal? {
        var digits = text.replacingOccurrences(of: "€", with: "").replacingOccurrences(of: "EUR", with: "")
            .filter { !$0.isWhitespace }
        if digits.wholeMatch(of: /\d+\.\d{1,2}/) == nil {
            guard digits.wholeMatch(of: /(\d{1,3}(\.\d{3})+|\d+)(,\d{1,2})?/) != nil else { return nil }
            digits = digits.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
        }
        guard digits.count <= 14, let value = Decimal(string: digits, locale: Locale(identifier: "en_US_POSIX")), value > 0 else {
            return nil
        }
        return value
    }

    /// Cents only when there are some.
    static func format(_ value: Decimal) -> String {
        var rounded = Decimal()
        var input = value
        NSDecimalRound(&rounded, &input, 0, .down)
        let format = NumberFormatter()
        format.locale = Locale(identifier: "de_DE")
        format.numberStyle = .decimal
        format.minimumFractionDigits = rounded == value ? 0 : 2
        format.maximumFractionDigits = 2
        return (format.string(from: value as NSDecimalNumber) ?? "\(value)") + " €"
    }
}
