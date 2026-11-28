import Foundation
import OSLog

/// Registers this device's APNs token as an Appwrite push target. Ported from Android's `AppwritePushRegistrar.kt`.
protocol PushRegistrar: Sendable {
    func register(token: Data) async
    func unregister() async
}

/// Where the registrar keeps its target id and the last registered token (`push.targetId`, `push.token`).
protocol PushStateStore: Sendable {
    func state(_ key: String) async -> String?
    func setState(_ key: String, _ value: String?) async throws
}

/// `LocalStore` as a `PushStateStore`; the store itself stays untouched.
struct LocalStorePushState: PushStateStore {
    let store: LocalStore

    func state(_ key: String) async -> String? { await store.state(key) }
    func setState(_ key: String, _ value: String?) async throws { try await store.setState(key, value) }
}

actor AppwritePushRegistrar: PushRegistrar {
    static let targetKey = "push.targetId"
    static let tokenKey = "push.token"

    private static let log = Logger(subsystem: "de.baupilot", category: "push")

    private let http: AppwriteHTTP
    private let state: PushStateStore
    private let providerId: String
    private let newTargetId: @Sendable () -> String

    init(
        http: AppwriteHTTP,
        state: PushStateStore,
        providerId: String,
        newTargetId: @escaping @Sendable () -> String = { UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased() }
    ) {
        self.http = http
        self.state = state
        self.providerId = providerId
        self.newTargetId = newTargetId
    }

    /// Lowercase hex, the form Appwrite's APNs provider expects.
    static func hex(_ token: Data) -> String {
        token.map { String(format: "%02x", $0) }.joined()
    }

    /// Creates the target on first use and updates it when the token changed. A failure is logged and the next
    /// registration retries it: nothing is stored until the server accepted the call.
    func register(token: Data) async {
        let identifier = Self.hex(token)
        guard !identifier.isEmpty else { return }
        do {
            if let targetId = await state.state(Self.targetKey) {
                guard await state.state(Self.tokenKey) != identifier else { return }
                try await http.updatePushTarget(targetId: targetId, identifier: identifier)
                try await state.setState(Self.tokenKey, identifier)
            } else {
                let targetId = newTargetId()
                try await http.createPushTarget(targetId: targetId, identifier: identifier, providerId: providerId)
                try await state.setState(Self.targetKey, targetId)
                try await state.setState(Self.tokenKey, identifier)
            }
        } catch {
            Self.log.warning("Push registration failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// Deletes the target; the server's answer does not matter, the local record goes either way.
    func unregister() async {
        guard let targetId = await state.state(Self.targetKey) else { return }
        try? await http.deletePushTarget(targetId: targetId)
        try? await state.setState(Self.targetKey, nil)
        try? await state.setState(Self.tokenKey, nil)
    }
}
