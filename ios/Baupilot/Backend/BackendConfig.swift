import Foundation

/// Backend settings read from Info.plist. The ids come from the git-ignored
/// `Config/Local.xcconfig`; a blank value means the app runs unconfigured.
struct BackendConfig: Equatable, Sendable {
    static let endpoint = URL(string: "https://fra.cloud.appwrite.io/v1")!
    static let defaultApnsProviderId = "apns"

    let projectId: String?
    let apnsProviderId: String
    /// M9 W18: the deployed reset page (`backend/appwrite/sites/reset`); `nil` when not set.
    var resetURL: URL?

    static func fromInfoPlist(_ bundle: Bundle = .main) -> BackendConfig {
        from(info: bundle.infoDictionary ?? [:])
    }

    static func from(info: [String: Any]) -> BackendConfig {
        BackendConfig(
            projectId: value(info["BaupilotAppwriteProjectId"]),
            apnsProviderId: value(info["BaupilotApnsProviderId"]) ?? defaultApnsProviderId,
            resetURL: value(info["BaupilotAppwriteResetUrl"]).flatMap(URL.init(string:))
        )
    }

    /// Blank and unexpanded `$(…)` build settings count as missing.
    private static func value(_ raw: Any?) -> String? {
        guard let text = (raw as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty, !text.hasPrefix("$(") else { return nil }
        return text
    }
}
