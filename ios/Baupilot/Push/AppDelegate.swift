import BackgroundTasks
import UIKit
import UserNotifications

/// Receives APNs: forwards the device token to the `PushRegistrar`, turns a tapped reminder into a
/// `PendingReminder` and runs the `de.baupilot.sync` background refresh.
///
/// The delegate is created by the system before any service exists, so the dependencies are set-once hooks:
/// `AppServices` assigns `registrar` and `scheduler` at start-up. Until then a token is dropped (iOS delivers it
/// again on the next launch). `pendingReminder` exists from the start, so a tap that launches the app is buffered
/// until the root view opens it.
@MainActor
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    static var registrar: PushRegistrar?
    static var scheduler: SyncScheduler?
    static let pendingReminder = PendingReminder()

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        // The handler runs on the main queue, so it never leaves the main actor; the non-Sendable task stays here.
        BGTaskScheduler.shared.register(forTaskWithIdentifier: SyncScheduler.backgroundTaskId, using: .main) { task in
            MainActor.assumeIsolated {
                guard let refresh = task as? BGAppRefreshTask else { task.setTaskCompleted(success: false); return }
                Self.run(refresh)
            }
        }
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        guard let registrar = Self.registrar else { return }
        Task { await registrar.register(token: deviceToken) }
    }

    private static func run(_ task: BGAppRefreshTask) {
        guard let scheduler else { task.setTaskCompleted(success: false); return }
        let work = Task { @MainActor in
            let outcome = await scheduler.drainOnce()
            if case .done = outcome { task.setTaskCompleted(success: true) } else { task.setTaskCompleted(success: false) }
        }
        task.expirationHandler = {
            work.cancel()
            Task { await scheduler.stop() }
        }
        Task { await scheduler.scheduleBackgroundRefresh() }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
    ) async {
        guard let reminder = ReminderPayload.parse(response.notification.request.content.userInfo) else { return }
        await MainActor.run { Self.pendingReminder.post(reminder) }
    }
}
