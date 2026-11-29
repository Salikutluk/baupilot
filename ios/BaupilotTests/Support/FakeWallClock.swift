import Foundation
@testable import Baupilot

/// A settable `WallClock` for tests.
final class FakeWallClock: @unchecked Sendable {
    private let lock = NSLock()
    private var millis: Int64

    init(millis: Int64) {
        self.millis = millis
    }

    func set(millis: Int64) {
        lock.lock(); defer { lock.unlock() }
        self.millis = millis
    }

    func advance(by delta: Int64) {
        lock.lock(); defer { lock.unlock() }
        millis += delta
    }

    var wallClock: WallClock {
        { [self] in
            lock.lock(); defer { lock.unlock() }
            return Date(timeIntervalSince1970: Double(millis) / 1000)
        }
    }
}
