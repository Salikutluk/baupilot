import Foundation
@testable import Baupilot

/// A `PushRegistrar` that records its calls.
final class FakePushRegistrar: PushRegistrar, @unchecked Sendable {
    let log: CallLog

    init(log: CallLog = CallLog()) { self.log = log }

    func register(token: Data) async { log.add("push.register") }
    func unregister() async {
        log.add("push.unregister")
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            let resumeNow = lock.withLock { () -> Bool in
                guard holdUnregister else { return true }
                gate = continuation
                return false
            }
            if resumeNow { continuation.resume() }
        }
    }

    private let lock = NSLock()
    private var holdUnregister = false
    private var gate: CheckedContinuation<Void, Never>?

    /// The next `unregister` suspends until `releaseUnregister`.
    func holdNextUnregister() { lock.withLock { holdUnregister = true } }

    func releaseUnregister() {
        let waiting = lock.withLock { () -> CheckedContinuation<Void, Never>? in
            holdUnregister = false
            defer { gate = nil }
            return gate
        }
        waiting?.resume()
    }

    var isHoldingUnregister: Bool { lock.withLock { gate != nil } }
}
