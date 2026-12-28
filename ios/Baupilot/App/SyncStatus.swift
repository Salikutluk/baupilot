import Foundation
import Network

/// docs/ux-review-feedback.md FB-17: what the app shows of the sync, from what it already knows: the device's network,
/// the outbox's waiting changes and the time of the last completed drain. The protocol is unchanged (FB-17c).
struct SyncStatus: Equatable, Sendable {
    var offline: Bool
    var pending: Int
    var lastSyncAt: Date?
    /// docs/ux-review-2-erster-start.md ES-8: outbox entries that failed for good.
    var failed = 0

    var banner: String? { SyncText.banner(offline: offline, pending: pending, failed: failed) }
    /// ES-8: the banner names failed changes (online, nothing waiting).
    var showsFailed: Bool { !offline && pending == 0 && failed > 0 }
}

enum SyncText {
    static let never = String(localized: "Noch nicht synchronisiert")
    private static let last = String(localized: "Zuletzt synchronisiert")
    private static let whenOnline = String(localized: "sobald Sie wieder Netz haben.")

    private static func changes(_ count: Int) -> String {
        count == 1 ? String(localized: "1 Änderung wird gesendet") : String(localized: "\(count) Änderungen werden gesendet")
    }

    static let retry = String(localized: "Erneut senden")

    /// FB-17b, ES-8: the banner text, or `nil` when it is not shown (online, nothing waiting, nothing failed). Failed
    /// changes are named only online and when nothing waits.
    static func banner(offline: Bool, pending: Int, failed: Int = 0) -> String? {
        switch (offline, pending > 0) {
        case (true, true): String(localized: "Offline. \(changes(pending)), \(whenOnline)")
        case (true, false): String(localized: "Offline. Änderungen werden gesendet, \(whenOnline)")
        case (false, true): "\(changes(pending)) …"
        case (false, false):
            failed <= 0 ? nil
                : failed == 1 ? String(localized: "1 Änderung konnte nicht gesendet werden.") : String(localized: "\(failed) Änderungen konnten nicht gesendet werden.")
        }
    }

    /// FB-17a: „gerade eben“ under a minute, minutes under an hour, hours under a day, else day and time in `timeZone`.
    static func lastSync(_ at: Date?, now: Date, timeZone: TimeZone = .current) -> String {
        guard let at else { return never }
        let seconds = max(0, Int(now.timeIntervalSince(at)))
        switch seconds {
        case ..<60: return String(localized: "\(last) gerade eben")
        case ..<3600: return String(localized: "\(last) vor \(seconds / 60) Min.")
        case ..<86_400: return String(localized: "\(last) vor \(seconds / 3600) Std.")
        default:
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZone
            let p = calendar.dateComponents([.day, .month, .hour, .minute], from: at)
            return String(format: String(localized: "%@ am %02d.%02d. um %02d:%02d"), last, p.day ?? 0, p.month ?? 0, p.hour ?? 0, p.minute ?? 0)
        }
    }
}

/// The device's network as the platform reports it (`NWPathMonitor`), read when the status is asked for. Before the
/// first report it counts as online, so a start never flashes the offline banner.
final class NetworkState: @unchecked Sendable {
    private let monitor = NWPathMonitor()
    private let lock = NSLock()
    private var satisfied = true

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            guard let self else { return }
            lock.withLock { satisfied = path.status == .satisfied }
        }
        monitor.start(queue: DispatchQueue(label: "de.baupilot.network-state"))
    }

    deinit { monitor.cancel() }

    var online: Bool { lock.withLock { satisfied } }
}
