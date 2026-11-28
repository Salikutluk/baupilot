import AuthenticationServices
import Foundation

/// D16: Apple login through Appwrite's OAuth token flow in a web authentication session. The pure parts: the URL
/// the browser opens and the reading of the redirect. No native `ASAuthorizationController`.
enum AppleOAuth {
    static func callbackScheme(projectId: String) -> String { "appwrite-callback-\(projectId)" }

    /// `GET /account/tokens/oauth2/apple?project=…&success=…&failure=…`; both redirects go to the same URL, the
    /// failure one just carries no `userId` and `secret`.
    static func tokenURL(projectId: String, baseURL: URL = BackendConfig.endpoint) -> URL {
        let redirect = "\(callbackScheme(projectId: projectId))://auth"
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)!
        components.path += "/account/tokens/oauth2/apple"
        components.percentEncodedQuery = [("project", projectId), ("success", redirect), ("failure", redirect)]
            .map { "\(AppwriteHTTP.encode($0.0))=\(AppwriteHTTP.encode($0.1))" }
            .joined(separator: "&")
        return components.url!
    }

    /// The token of a successful redirect. A redirect without `userId` or `secret` is the failure one.
    static func credentials(from callback: URL) throws -> (userId: String, secret: String) {
        let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func value(_ name: String) -> String? {
            items.first { $0.name == name }?.value.flatMap { $0.isEmpty ? nil : $0 }
        }
        guard let userId = value("userId"), let secret = value("secret") else { throw AuthError.unknown }
        return (userId, secret)
    }
}

/// Shows the Apple sign-in page in an `ASWebAuthenticationSession`. `anchor` returns the window to present over.
@MainActor
final class WebAuthPresenter: NSObject, OAuthPresenter, ASWebAuthenticationPresentationContextProviding {
    private let anchor: @MainActor () -> ASPresentationAnchor
    private var session: ASWebAuthenticationSession?

    init(anchor: @escaping @MainActor () -> ASPresentationAnchor) {
        self.anchor = anchor
    }

    func authenticate(url: URL, callbackScheme: String) async throws -> URL {
        defer { session = nil }
        return try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(url: url, callbackURLScheme: callbackScheme) { callback, error in
                if let callback {
                    continuation.resume(returning: callback)
                } else if (error as? ASWebAuthenticationSessionError)?.code == .canceledLogin {
                    continuation.resume(throwing: AuthError.cancelled)
                } else {
                    continuation.resume(throwing: AuthError.unknown)
                }
            }
            session.presentationContextProvider = self
            self.session = session
            if !session.start() { continuation.resume(throwing: AuthError.unknown) }
        }
    }

    nonisolated func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        MainActor.assumeIsolated { anchor() }
    }
}
