import Foundation

/// Stamp of one field write: wall-clock millis, then the writing device.
/// Ordered by `at`, then by `by` in UTF-16 code-unit order (never Swift's `<` on `String`).
struct FieldStamp: Comparable, Codable, Sendable {
    let at: Int64
    let by: String

    static let zero = FieldStamp(at: 0, by: "")

    static func == (lhs: FieldStamp, rhs: FieldStamp) -> Bool {
        lhs.at == rhs.at && lhs.by.utf16.elementsEqual(rhs.by.utf16)
    }

    static func < (lhs: FieldStamp, rhs: FieldStamp) -> Bool {
        if lhs.at != rhs.at { return lhs.at < rhs.at }
        return lhs.by.utf16.lexicographicallyPrecedes(rhs.by.utf16)
    }
}

struct SyncRecord: Equatable, Sendable {
    let table: SyncSchema.Table
    let id: String
    let projectId: String
    let sortKey: Int64
    let fields: [String: WireJSON]
    let stamps: [String: FieldStamp]
    let deleted: Bool
}
