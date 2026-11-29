import Foundation

/// In-memory mirror of the cached user. Auth sets it; the sync engine reads it and clears it when the server
/// rejects the session.
final class SessionState: @unchecked Sendable {
    private let lock = NSLock()
    private var currentUserId: String?
    private var currentRole: String?

    init(userId: String? = nil, role: String? = nil) {
        currentUserId = userId
        currentRole = role
    }

    var userId: String? { locked { currentUserId } }
    var role: String? { locked { currentRole } }
    var hasSession: Bool { userId != nil }

    func set(userId: String?, role: String?) {
        locked {
            currentUserId = userId
            currentRole = role
        }
    }

    func clear() {
        set(userId: nil, role: nil)
    }

    private func locked<T>(_ body: () -> T) -> T {
        lock.lock()
        defer { lock.unlock() }
        return body()
    }
}
