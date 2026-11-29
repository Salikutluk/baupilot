import Foundation
import Observation

/// A tapped reminder waiting for the root view. The AppDelegate posts it; the root view calls `open(in:)` whenever
/// the reminder or the login state changes. Logged in, it opens the open-defects view; logged out, it stays
/// pending until the next login. Demo mode ignores reminders.
@MainActor @Observable
final class PendingReminder {
    private(set) var payload: ReminderPayload?
    /// Set by `AppServices` to the current mode; a reminder posted in demo mode is dropped. The reminder is created
    /// before any service (a cold launch from a tap posts first), so entering demo mode also drops a buffered one.
    var isDemo: Bool {
        didSet { if isDemo { payload = nil } }
    }

    init(isDemo: Bool = false) {
        self.isDemo = isDemo
    }

    func post(_ reminder: ReminderPayload) {
        guard !isDemo else { return }
        payload = reminder
    }

    /// Opens the defects view and clears the reminder when `navigation` is logged in; returns whether it did.
    @discardableResult
    func open(in navigation: inout AppNavigation) -> Bool {
        guard payload != nil, navigation.isLoggedIn else { return false }
        navigation.go(.defects)
        payload = nil
        return true
    }
}
