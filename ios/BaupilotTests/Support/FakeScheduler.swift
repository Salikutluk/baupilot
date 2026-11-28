import Foundation
@testable import Baupilot

/// A `SyncTriggering` that records the calls it gets, in order; a push registrar records into the same log.
final class CallLog: @unchecked Sendable {
    private let lock = NSLock()
    private var entries: [String] = []

    func add(_ entry: String) { lock.withLock { entries.append(entry) } }
    var all: [String] { lock.withLock { entries } }
}

final class FakeScheduler: SyncTriggering, @unchecked Sendable {
    let log: CallLog

    init(log: CallLog = CallLog()) { self.log = log }

    func start() async { log.add("sync.start") }
    func stop() async { log.add("sync.stop") }
    func requestSync() async { log.add("sync.request") }
}
