import Foundation

/// Signature strokes in a `w` x `h` space. Each stroke is a flat list `x0, y0, x1, y1, ...`; the origin is top left.
struct StrokesDTO: Equatable, Sendable {
    let w: Double
    let h: Double
    let strokes: [[Double]]

    func wire() -> WireJSON {
        .object([
            "w": .double(w),
            "h": .double(h),
            "strokes": .array(strokes.map { .array($0.map { .double($0) }) }),
        ])
    }
}

struct SignatureBlock: Equatable, Sendable {
    let role: String
    let name: String
    let label: String
    let strokes: StrokesDTO?
    let signedAt: String?

    func wire() -> WireJSON {
        .object([
            "role": .string(role),
            "name": .string(name),
            "label": .string(label),
            "strokes": strokes?.wire() ?? .null,
            "signedAt": signedAt.map { .string($0) } ?? .null,
        ])
    }
}

/// docs/eigene-pruefpunkte.md: an own point in the protocol; `photos` are the SHA-256 of its photo files.
struct ProtocolOwnPoint: Equatable, Sendable {
    let title: String
    /// „In Ordnung“ or „Mangel“.
    let result: String
    let text: String
    let photos: [String]

    func wire() -> WireJSON {
        .object([
            "title": .string(title),
            "result": .string(result),
            "text": .string(text),
            "photos": .array(photos.map { .string($0) }),
        ])
    }
}

/// docs/ux-review-2-messschritte.md MS-D1: a measured value next to its step, „Gefälle Abwasser · Gefälle jeder Leitung
/// messen“ and „1,4 % · Soll 1 %“.
struct ProtocolMeasurement: Equatable, Sendable {
    let step: String
    let value: String

    func wire() -> WireJSON { .object(["step": .string(step), "value": .string(value)]) }
}

/// The protocol as it is hashed and rendered, ported 1:1 from Android `protocol/ProtocolDocument.kt`.
struct ProtocolDocument: Equatable, Sendable {
    let protocolId: String
    let projectId: String
    let address: String
    let tradeId: String
    let tradeName: String
    let title: String
    let stats: [String]
    let defects: [String]
    let reservation: String?
    let signatures: [SignatureBlock]
    /// UTC ISO-8601 with `Z`, whole seconds.
    let createdAt: String
    /// Europe/Berlin, `dd.MM.yyyy HH:mm`.
    let createdLocal: String
    /// docs/eigene-pruefpunkte.md: left out of the JSON when empty, so older protocols keep their hash.
    var ownPoints: [ProtocolOwnPoint] = []
    /// Left out when empty like `ownPoints`: protocols without measured steps keep their content hash.
    var measurements: [ProtocolMeasurement] = []

    /// Every key, nulls included (Kotlin `encodeDefaults = true`); `ownPoints` only when there are any.
    func wire() -> WireJSON {
        var members: [String: WireJSON] = [
            "protocolId": .string(protocolId),
            "projectId": .string(projectId),
            "address": .string(address),
            "tradeId": .string(tradeId),
            "tradeName": .string(tradeName),
            "title": .string(title),
            "stats": .array(stats.map { .string($0) }),
            "defects": .array(defects.map { .string($0) }),
            "reservation": reservation.map { .string($0) } ?? .null,
            "signatures": .array(signatures.map { $0.wire() }),
            "createdAt": .string(createdAt),
            "createdLocal": .string(createdLocal),
        ]
        if !ownPoints.isEmpty { members["ownPoints"] = .array(ownPoints.map { $0.wire() }) }
        if !measurements.isEmpty { members["measurements"] = .array(measurements.map { $0.wire() }) }
        return .object(members)
    }
}
