import Foundation

/// A deadline reminder as the backend sends it (`data: { target: 'defects', projectId }`, title `Fristen-Erinnerung`).
/// Ported from Android's `push/ReminderPayload.kt`.
struct ReminderPayload: Equatable, Sendable {
    static let targetDefects = "defects"

    let title: String
    let body: String
    let target: String
    let projectId: String?

    /// Title and body come from `aps.alert` (a string is the body only), else from the `title`/`body` data keys;
    /// `nil` when either is missing or blank. The target is always `defects`. A blank `projectId` becomes `nil`;
    /// unknown keys are ignored. Appwrite's APNs adapter puts the data keys at the top level of `userInfo`; a
    /// nested `data` dictionary is the fallback.
    static func parse(_ userInfo: [AnyHashable: Any]) -> ReminderPayload? {
        let nested = userInfo["data"] as? [AnyHashable: Any]
        func value(_ key: String) -> String? {
            (userInfo[key] as? String) ?? (nested?[key] as? String)
        }
        var alertTitle: String?
        var alertBody: String?
        if let aps = userInfo["aps"] as? [AnyHashable: Any] {
            if let alert = aps["alert"] as? [AnyHashable: Any] {
                alertTitle = alert["title"] as? String
                alertBody = alert["body"] as? String
            } else if let alert = aps["alert"] as? String {
                alertBody = alert
            }
        }
        guard let title = (alertTitle ?? value("title")).flatMap(nonBlank),
              let body = (alertBody ?? value("body")).flatMap(nonBlank)
        else { return nil }
        return ReminderPayload(
            title: title, body: body, target: targetDefects,
            projectId: value("projectId").flatMap(nonBlank))
    }

    private static func nonBlank(_ text: String) -> String? {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : text
    }
}
