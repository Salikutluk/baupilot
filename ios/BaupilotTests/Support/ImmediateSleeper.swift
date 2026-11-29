import Foundation
import os
@testable import Baupilot

/// Returns at once and records the requested durations, so backoff runs without real time.
final class ImmediateSleeper: Sleeper, @unchecked Sendable {
    private let log = OSAllocatedUnfairLock<[TimeInterval]>(initialState: [])

    var durations: [TimeInterval] { log.withLock { $0 } }

    func sleep(seconds: TimeInterval) async throws {
        try Task.checkCancellation()
        log.withLock { $0.append(seconds) }
    }
}

/// Holds every sleep until the test releases it; a cancelled sleep throws like `Task.sleep`.
final class ManualSleeper: Sleeper, @unchecked Sendable {
    private struct State {
        var waiters: [UUID: CheckedContinuation<Void, Error>] = [:]
        var durations: [TimeInterval] = []
    }

    private let state = OSAllocatedUnfairLock(initialState: State())

    var waitingCount: Int { state.withLock { $0.waiters.count } }
    var durations: [TimeInterval] { state.withLock { $0.durations } }

    func sleep(seconds: TimeInterval) async throws {
        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                let cancelled = state.withLock { state -> Bool in
                    if Task.isCancelled { return true }
                    state.durations.append(seconds)
                    state.waiters[id] = continuation
                    return false
                }
                if cancelled { continuation.resume(throwing: CancellationError()) }
            }
        } onCancel: {
            let continuation = state.withLock { $0.waiters.removeValue(forKey: id) }
            continuation?.resume(throwing: CancellationError())
        }
    }

    func releaseAll() {
        let continuations = state.withLock { state -> [CheckedContinuation<Void, Error>] in
            defer { state.waiters = [:] }
            return Array(state.waiters.values)
        }
        for continuation in continuations { continuation.resume() }
    }
}
