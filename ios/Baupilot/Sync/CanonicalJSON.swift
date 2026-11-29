import Foundation

/// Canonical JSON, byte-for-byte equal to Android's `protocol/CanonicalJson.kt`:
/// object keys sorted by UTF-16 code units, no whitespace, RFC 8259 escapes.
/// Doubles print like JVM `Double.toString`.
///
/// A non-finite `double` has no JSON form and traps (`precondition`); values
/// parsed from JSON can never be non-finite.
enum CanonicalJSON {
    static func encode(_ value: WireJSON) -> String {
        var out = ""
        write(value, into: &out)
        return out
    }

    private static func write(_ value: WireJSON, into out: inout String) {
        switch value {
        case .null:
            out += "null"
        case .bool(let b):
            out += b ? "true" : "false"
        case .int(let i):
            out += String(i)
        case .double(let d):
            out += format(d)
        case .string(let s):
            writeString(s, into: &out)
        case .array(let items):
            out += "["
            for (index, item) in items.enumerated() {
                if index > 0 { out += "," }
                write(item, into: &out)
            }
            out += "]"
        case .object(let members):
            out += "{"
            let keys = members.keys
                .map { (key: $0, units: Array($0.utf16)) }
                .sorted { $0.units.lexicographicallyPrecedes($1.units) }
            for (index, entry) in keys.enumerated() {
                if index > 0 { out += "," }
                writeString(entry.key, into: &out)
                out += ":"
                write(members[entry.key]!, into: &out)
            }
            out += "}"
        }
    }

    private static func writeString(_ s: String, into out: inout String) {
        out += "\""
        for scalar in s.unicodeScalars {
            switch scalar {
            case "\"": out += "\\\""
            case "\\": out += "\\\\"
            case "\u{8}": out += "\\b"
            case "\u{C}": out += "\\f"
            case "\n": out += "\\n"
            case "\r": out += "\\r"
            case "\t": out += "\\t"
            default:
                if scalar.value < 0x20 {
                    let hex = String(scalar.value, radix: 16)
                    out += "\\u" + String(repeating: "0", count: 4 - hex.count) + hex
                } else {
                    out.unicodeScalars.append(scalar)
                }
            }
        }
        out += "\""
    }

    /// JVM `Double.toString`: plain decimal for 1e-3 <= |x| < 1e7 (and zero),
    /// otherwise `<d>.<ddd>E<exp>` with a mantissa of at least one fraction digit.
    private static func format(_ d: Double) -> String {
        precondition(d.isFinite, "CanonicalJSON cannot encode a non-finite double")
        let magnitude = abs(d)
        if d == 0 || (magnitude >= 1e-3 && magnitude < 1e7) { return d.description }

        // Swift prints the shortest round-trip digits, e.g. "1e-05" or "1.2345e+20".
        let (digits, pointPosition) = decimalDigits(of: magnitude.description)
        var fraction = String(digits.dropFirst())
        if fraction.isEmpty { fraction = "0" }
        return (d < 0 ? "-" : "") + String(digits.first!) + "." + fraction + "E" + String(pointPosition - 1)
    }

    /// Significant digits (no leading or trailing zeros) and the position of the
    /// decimal point relative to the first digit, for a positive Swift description.
    private static func decimalDigits(of description: String) -> (digits: String, pointPosition: Int) {
        let parts = description.split(separator: "e", maxSplits: 1)
        let exponent = parts.count > 1 ? Int(parts[1])! : 0
        let mantissa = parts[0].split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        let integer = String(mantissa[0])
        let fraction = mantissa.count > 1 ? String(mantissa[1]) : ""
        var digits = Substring(integer + fraction)
        var pointPosition = integer.count + exponent
        while digits.first == "0" { digits = digits.dropFirst(); pointPosition -= 1 }
        while digits.last == "0" { digits = digits.dropLast() }
        return (String(digits), pointPosition)
    }
}
