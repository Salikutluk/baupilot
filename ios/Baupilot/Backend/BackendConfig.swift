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
    /// UX-1: „Mit Apple anmelden“ shows only with `BAUPILOT_APPLE_SIGNIN = YES`; the 412 check stays the second guard.
    var appleSignIn = false

    /// The flag of the running app.
    static let appleSignInEnabled = fromInfoPlist().appleSignIn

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
