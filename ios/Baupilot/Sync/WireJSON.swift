import Foundation

/// Lossless JSON value. `int` and `double` stay apart so that `2` and `2.0`
/// hash differently, exactly as on Android.
///
/// `init(data:)` and `data()` are the lossless path. `Codable` goes through
/// `JSONEncoder`, which prints a whole `double` such as `2.0` as `2`; use it
/// only where that does not matter.
enum WireJSON: Equatable, Sendable {
    case null
    case bool(Bool)
    case int(Int64)
    case double(Double)
    case string(String)
    case array([WireJSON])
    case object([String: WireJSON])

    struct ParseError: Error, Equatable {
        let reason: String
    }

    init(data: Data) throws {
        let any = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
        self = try WireJSON(foundation: any)
    }

    /// Canonical JSON as UTF-8 bytes.
    func data() -> Data {
        Data(CanonicalJSON.encode(self).utf8)
    }

    private init(foundation any: Any) throws {
        switch any {
        case is NSNull:
            self = .null
        case let number as NSNumber:
            if CFGetTypeID(number) == CFBooleanGetTypeID() {
                self = .bool(number.boolValue)
            } else if CFNumberIsFloatType(number) {
                self = .double(number.doubleValue)
            } else {
                self = .int(number.int64Value)
            }
        case let string as String:
            self = .string(string)
        case let array as [Any]:
            self = .array(try array.map { try WireJSON(foundation: $0) })
        case let object as [String: Any]:
            self = .object(try object.mapValues { try WireJSON(foundation: $0) })
        default:
            throw ParseError(reason: "unsupported JSON value \(type(of: any))")
        }
    }
}

extension WireJSON: Codable {
    init(from decoder: Decoder) throws {
        if var unkeyed = try? decoder.unkeyedContainer() {
            var items: [WireJSON] = []
            while !unkeyed.isAtEnd { items.append(try unkeyed.decode(WireJSON.self)) }
            self = .array(items)
            return
        }
        if let keyed = try? decoder.container(keyedBy: DynamicKey.self) {
            var members: [String: WireJSON] = [:]
            for key in keyed.allKeys { members[key.stringValue] = try keyed.decode(WireJSON.self, forKey: key) }
            self = .object(members)
            return
        }
        let single = try decoder.singleValueContainer()
        if single.decodeNil() { self = .null }
        else if let value = try? single.decode(Bool.self) { self = .bool(value) }
        else if let value = try? single.decode(Int64.self) { self = .int(value) }
        else if let value = try? single.decode(Double.self) { self = .double(value) }
        else { self = .string(try single.decode(String.self)) }
    }

    func encode(to encoder: Encoder) throws {
        switch self {
        case .null:
            var c = encoder.singleValueContainer(); try c.encodeNil()
        case .bool(let v):
            var c = encoder.singleValueContainer(); try c.encode(v)
        case .int(let v):
            var c = encoder.singleValueContainer(); try c.encode(v)
        case .double(let v):
            var c = encoder.singleValueContainer(); try c.encode(v)
        case .string(let v):
            var c = encoder.singleValueContainer(); try c.encode(v)
        case .array(let items):
            var c = encoder.unkeyedContainer()
            for item in items { try c.encode(item) }
        case .object(let members):
            var c = encoder.container(keyedBy: DynamicKey.self)
            for (key, value) in members { try c.encode(value, forKey: DynamicKey(key)) }
        }
    }

    private struct DynamicKey: CodingKey {
        let stringValue: String
        var intValue: Int? { nil }
        init(_ string: String) { stringValue = string }
        init?(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }
}
