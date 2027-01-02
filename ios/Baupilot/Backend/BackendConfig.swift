import Foundation

/// Backend settings read from Info.plist. The ids come from the git-ignored
/// `Config/Local.xcconfig`; a blank value means the app runs unconfigured.
struct BackendConfig: Equatable, Sendable {
    /// M10: the user's self-hosted Appwrite behind the Cloudflare Tunnel (backend/appwrite/appwrite.config.json).
    static let endpoint = URL(string: "https://api.mybaupilot.app/v1")!
    static let defaultApnsProviderId = "apns"

    let projectId: String?
    let apnsProviderId: String
    /// M9 W18: the deployed reset page (`backend/appwrite/sites/reset`); `nil` when not set.
    var resetURL: URL?
    /// M10 S1: the deployed invitation page (`backend/appwrite/sites/invite`); `nil` when not set.
    var inviteURL: URL?
    /// The e-mail verification page (`backend/appwrite/sites/verify`) sits next to the reset page on the same host,
    /// so it follows from `resetURL` (`…/reset/` → `…/verify/`); `nil` without a reset page.
    var verifyURL: URL? { resetURL.flatMap(Self.verifyURL(forReset:)) }
    /// UX-1: „Mit Apple anmelden“ shows only with `BAUPILOT_APPLE_SIGNIN = YES`; the 412 check stays the second guard.
    var appleSignIn = false

    /// The flag of the running app.
    static let appleSignInEnabled = fromInfoPlist().appleSignIn

    /// The reset page URL (`…/reset/`) → the verify page beside it (`…/verify/`); any other URL → `nil`.
    /// (No host here: `BackendConfigTests.testNoOtherAppwriteHost` allows only the API host in sources.)
    static func verifyURL(forReset reset: URL) -> URL? {
        let text = reset.absoluteString
        guard let range = text.range(of: "/reset/?$", options: .regularExpression) else { return nil }
        return URL(string: text.replacingCharacters(in: range, with: "/verify/"))
    }

    static func fromInfoPlist(_ bundle: Bundle = .main) -> BackendConfig {
        from(info: bundle.infoDictionary ?? [:])
    }

    static func from(info: [String: Any]) -> BackendConfig {
        BackendConfig(
            projectId: value(info["BaupilotAppwriteProjectId"]),
            apnsProviderId: value(info["BaupilotApnsProviderId"]) ?? defaultApnsProviderId,
            resetURL: value(info["BaupilotAppwriteResetUrl"]).flatMap(URL.init(string:)),
            inviteURL: value(info["BaupilotAppwriteInviteUrl"]).flatMap(URL.init(string:)),
            appleSignIn: ["YES", "TRUE", "1"].contains(value(info["BaupilotAppleSignIn"])?.uppercased() ?? "")
        )
    }

    /// Blank and unexpanded `$(…)` build settings count as missing.
    private static func value(_ raw: Any?) -> String? {
        guard let text = (raw as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty, !text.hasPrefix("$(") else { return nil }
        return text
    }
}
