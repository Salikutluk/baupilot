import Foundation

/// docs/ux-review-feedback.md FB-18d: the honest text of a network or server failure, from the error kinds the backend
/// layer already has (`RemoteError`, `AuthError`, the account requests' status). `nil` for every other failure: the
/// caller keeps its own message there. Port of Android `app/FailureTexts.kt`.
enum FailureTexts {
    static func of(_ error: Error) -> AppAlert? {
        switch error {
        case let remote as RemoteError: of(remote)
        case let auth as AuthError: auth == .offline ? .offline : auth == .serverDown ? .serverDown : nil
        case let failure as AppwriteAuth.Failure:
            failure.offline ? .offline : failure.status.map { of(RemoteError.classify(status: $0, type: failure.type)) } ?? nil
        case is URLError: .offline
        default: nil
        }
    }

    /// No status is a network failure; 408 and 5xx are the server; 429 and a misconfigured 404 keep their message.
    static func of(_ error: RemoteError) -> AppAlert? {
        switch error {
        case .offline: .offline
        case .unavailable: .serverDown
        case .forbidden: .forbidden
        case .auth: .sessionExpired
        case .transient, .notFound, .conflict, .permanent: nil
        }
    }

    /// „Passwort ändern“: a 401 there is a wrong current password, not an expired session; only network and server.
    static func network(_ error: Error) -> AppAlert? {
        let text = of(error)
        return text == .offline || text == .serverDown ? text : nil
    }
}
