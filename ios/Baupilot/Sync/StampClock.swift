import Foundation

/// Source of wall-clock time. Not named `Clock`, which would shadow `Swift.Clock`.
typealias WallClock = @Sendable () -> Date

/// Hybrid clock: strictly increasing per process and always past every stamp seen from the server.
actor StampClock {
    private let deviceId: String
    private let now: WallClock
    private var maxSeen: Int64
    private var last: Int64

    init(deviceId: String, now: @escaping WallClock, maxSeen: Int64, last: Int64) {
        self.deviceId = deviceId
        self.now = now
        self.maxSeen = maxSeen
        self.last = last
    }

    func next() -> FieldStamp {
        let wall = Int64((now().timeIntervalSince1970 * 1000).rounded(.down))
        let at = max(wall, maxSeen + 1, last + 1)
        last = at
        return FieldStamp(at: at, by: deviceId)
    }

    func observe(_ at: Int64) {
        maxSeen = max(maxSeen, at)
    }
}
