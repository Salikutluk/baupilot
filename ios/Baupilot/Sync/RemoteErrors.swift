import Foundation

/// How a remote failure is handled. Ported from Android's `sync/RemoteErrors.kt`.
enum RemoteError: Error, Equatable, Sendable {
    /// docs/ux-review-feedback.md FB-18d: the three retryable kinds are told apart only for the texts (`FailureTexts`);
    /// the sync treats them alike. No status (a network failure).
    case offline
    /// 408 and 5xx: the server does not answer.
    case unavailable
    /// 429 and a misconfigured 404.
    case transient
    case auth
    case forbidden
    case notFound
    case conflict
    case permanent(String)

    /// Appwrite types of a 404 that mean a deploy or console mistake, not a missing row: retry once the operator fixed it.
    private static let misconfigured: Set<String> = [
        "database_not_found", "table_not_found", "collection_not_found", "project_not_found",
        "storage_bucket_not_found", "bucket_not_found",
    ]

    /// No status (a network failure) is `.offline`, 408 and 5xx `.unavailable`, 429 `.transient`; all three are retried.
    /// Any other 4xx is permanent.
    /// `type` is the Appwrite error type: a 404 is `.notFound` only for `row_not_found` (any other 404 must never be
    /// taken for "the row is gone"), and a 401 `user_unauthorized` is a missing permission (`.forbidden`), not an
    /// expired session. `message` only fills the text of a `.permanent`.
    static func classify(status: Int?, type: String?, message: String? = nil) -> RemoteError {
        guard let status else { return .offline }
        switch status {
        case 401:
            return type == "user_unauthorized" ? .forbidden : .auth
        case 403:
            return .forbidden
        case 404:
            if type == "row_not_found" { return .notFound }
            if let type, misconfigured.contains(type) { return .transient }
            return .permanent(message ?? type ?? "HTTP 404")
        case 409:
            return .conflict
        case 408, 500...:
            return .unavailable
        case 429:
            return .transient
        default:
            return .permanent(message ?? type ?? "HTTP \(status)")
        }
    }

    /// The text stored with a dead-lettered op.
    var summary: String {
        switch self {
        case .offline: "offline"
        case .unavailable: "unavailable"
        case .transient: "transient"
        case .auth: "auth"
        case .forbidden: "forbidden"
        case .notFound: "notFound"
        case .conflict: "conflict"
        case .permanent(let message): message
        }
    }
}
