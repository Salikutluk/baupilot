import CryptoKit
import Foundation

/// Identity of an inspection step, derived from the route (D7), and the record id built from it.
enum StepKeys {
    /// `nil` for routes that capture nothing. `part` names one input of the screen and is appended as `/part`.
    static func of(_ route: AppRoute, part: String? = nil) -> String? {
        let base: String
        switch route {
        case let .inspectionStep(tradeId, elementId, step): base = "\(tradeId)/element/\(elementId)/step/\(step)"
        case let .inspectionCheck(tradeId, check): base = "\(tradeId)/check/\(check)"
        case let .inspectionRoom(tradeId, roomId): base = "\(tradeId)/room/\(roomId)"
        case let .inspectionCheckItem(tradeId, check, item): base = "\(tradeId)/check/\(check)/\(item)"
        case let .ownPoint(tradeId, pointId): base = OwnPoint.stepKey(tradeId: tradeId, pointId: pointId)
        default: return nil
        }
        return part.map { "\(base)/\($0)" } ?? base
    }

    /// `st_` + the first 32 hex characters of SHA-256 of `"<projectId>/<stepKey>"`: 35 characters, project scoped.
    static func recordId(projectId: String, stepKey: String) -> String {
        let digest = SHA256.hash(data: Data("\(projectId)/\(stepKey)".utf8))
        return "st_" + String(digest.map { String(format: "%02x", $0) }.joined().prefix(32))
    }
}
