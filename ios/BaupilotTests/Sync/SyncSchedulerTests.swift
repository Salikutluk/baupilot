import XCTest
import os
@testable import Baupilot

/// Answers drains from a script (the last entry repeats) and can hold a drain open until released.
final class DrainingEngineFake: DrainingEngine, @unchecked Sendable {
    private struct State {
        var script: [DrainOutcome]
        var calls = 0
        var inFlight = 0
        var maxInFlight = 0
        var gate: CheckedContinuation<Void, Never>?
        var holdFirst = false
    }

    private let state: OSAllocatedUnfairLock<State>

    init(_ script: [DrainOutcome], holdFirst: Bool = false) {
        state = OSAllocatedUnfairLock(initialState: State(script: script, holdFirst: holdFirst))
    }

    var calls: Int { state.withLock { $0.calls } }
    var maxInFlight: Int { state.withLock { $0.maxInFlight } }

    func release() {
        let gate = state.withLock { state -> CheckedContinuation<Void, Never>? in
            state.holdFirst = false
            defer { state.gate = nil }
            return state.gate
        }
        gate?.resume()
    }

    func drain() async -> DrainOutcome {
        let (index, hold) = state.withLock { state -> (Int, Bool) in
            state.calls += 1
            state.inFlight += 1
            state.maxInFlight = max(state.maxInFlight, state.inFlight)
            return (state.calls - 1, state.holdFirst && state.calls == 1)
        }
        if hold {
            await withCheckedContinuation { continuation in
                let resumeNow = state.withLock { state -> Bool in
                    if !state.holdFirst { return true }
                    state.gate = continuation
                    return false
                }
                if resumeNow { continuation.resume() }
            }
        }
        return state.withLock { state in
            state.inFlight -= 1
            return state.script[min(index, state.script.count - 1)]
        }
    }
}

final class SyncSchedulerTests: XCTestCase {
    private let done = DrainOutcome.done(pushed: 0, pulled: 0, failed: 0, parked: 0)

    /// Lets the scheduler's tasks run until `condition` holds; no clock involved.
    private func eventually(_ condition: () -> Bool, file: StaticString = #filePath, line: UInt = #line) async {
        for _ in 0..<200_000 {
            if condition() { return }
            await Task.yield()
        }
        XCTFail("condition not reached", file: file, line: line)
    }

    private func make(_ engine: DrainingEngine, sleeper: Sleeper = ImmediateSleeper(), path: NetworkPath = FakeNetworkPath()) -> SyncScheduler {
        SyncScheduler(engine: engine, path: path, sleeper: sleeper)
    }

    func testRequestsInARowDebounceToOneDrain() async {
        let engine = DrainingEngineFake([done])
        let sleeper = ManualSleeper()
        let scheduler = make(engine, sleeper: sleeper)
        await scheduler.requestSync()
        await scheduler.requestSync()
        await scheduler.requestSync()
        await eventually { sleeper.waitingCount == 1 }
        XCTAssertEqual(engine.calls, 0)
        XCTAssertEqual(Set(sleeper.durations), [1])
        sleeper.releaseAll()
        await eventually { engine.calls == 1 }
        for _ in 0..<1000 { await Task.yield() }
        XCTAssertEqual(engine.calls, 1)
    }

    func testDrainsWhenPathBecomesSatisfied() async {
        let engine = DrainingEngineFake([done])
        let path = FakeNetworkPath()
        let scheduler = make(engine, path: path)
        await scheduler.start()
        path.send(satisfied: false)
        for _ in 0..<1000 { await Task.yield() }
        XCTAssertEqual(engine.calls, 0)
        path.send(satisfied: true)
        await eventually { engine.calls == 1 }
        await scheduler.stop()
    }

    func testStaysQuietWhileThePathStaysSatisfied() async {
        let engine = DrainingEngineFake([done])
        let path = FakeNetworkPath()
        let scheduler = make(engine, path: path)
        await scheduler.start()
        path.send(satisfied: true)
        path.send(satisfied: true)
        await eventually { engine.calls >= 1 }
        for _ in 0..<1000 { await Task.yield() }
        XCTAssertEqual(engine.calls, 1)
        await scheduler.stop()
    }

    func testForegroundAndLoginDrain() async {
        let engine = DrainingEngineFake([done])
        let scheduler = make(engine)
        await scheduler.foreground()
        await eventually { engine.calls == 1 }
        for _ in 0..<1000 { await Task.yield() }
        await scheduler.loginCompleted()
        await eventually { engine.calls == 2 }
    }

    func testRetryBacksOffFrom30SecondsTo15Minutes() async {
        let engine = DrainingEngineFake([.retry, .retry, .retry, .retry, .retry, .retry, .retry, .retry, done])
        let sleeper = ImmediateSleeper()
        let scheduler = make(engine, sleeper: sleeper)
        await scheduler.foreground()
        await eventually { engine.calls == 9 }
        XCTAssertEqual(sleeper.durations, [30, 60, 120, 240, 480, 900, 900, 900])
    }

    func testBackoffRestartsAfterASuccessfulDrain() async {
        let engine = DrainingEngineFake([.retry, .retry, done, .retry, done])
        let sleeper = ImmediateSleeper()
        let scheduler = make(engine, sleeper: sleeper)
        await scheduler.foreground()
        await eventually { engine.calls == 3 }
        for _ in 0..<1000 { await Task.yield() }
        await scheduler.foreground()
        await eventually { engine.calls == 5 }
        XCTAssertEqual(sleeper.durations, [30, 60, 30])
    }

    func testAuthRequiredIsNotRetried() async {
        let engine = DrainingEngineFake([.authRequired, done])
        let sleeper = ManualSleeper()
        let scheduler = make(engine, sleeper: sleeper)
        let outcome = await scheduler.drainOnce()
        XCTAssertEqual(outcome, .authRequired)
        let pending = await scheduler.pendingRetryDelay
        XCTAssertNil(pending)
        for _ in 0..<1000 { await Task.yield() }
        XCTAssertEqual(sleeper.durations, [])
        XCTAssertEqual(engine.calls, 1)

        await scheduler.loginCompleted()
        await eventually { engine.calls == 2 }
    }

    func testRetryPendingIsVisibleUntilItFires() async {
        let engine = DrainingEngineFake([.retry, done])
        let sleeper = ManualSleeper()
        let scheduler = make(engine, sleeper: sleeper)
        _ = await scheduler.drainOnce()
        let pending = await scheduler.pendingRetryDelay
        XCTAssertEqual(pending, 30)
        await scheduler.stop()
        let afterStop = await scheduler.pendingRetryDelay
        XCTAssertNil(afterStop)
    }

    func testDrainsAreSerialisedAndARequestDuringADrainRerunsOnce() async {
        let engine = DrainingEngineFake([done], holdFirst: true)
        let scheduler = make(engine)
        await scheduler.foreground()
        await eventually { engine.calls == 1 }
        await scheduler.foreground()
        await scheduler.foreground()
        for _ in 0..<1000 { await Task.yield() }
        XCTAssertEqual(engine.calls, 1)
        engine.release()
        await eventually { engine.calls == 2 }
        for _ in 0..<1000 { await Task.yield() }
        XCTAssertEqual(engine.calls, 2)
        XCTAssertEqual(engine.maxInFlight, 1)
    }

    func testDrainOnceWaitsForTheDrainInFlight() async {
        let engine = DrainingEngineFake([done], holdFirst: true)
        let scheduler = make(engine)
        let first = Task { await scheduler.drainOnce() }
        await eventually { engine.calls == 1 }
        let second = Task { await scheduler.drainOnce() }
        for _ in 0..<1000 { await Task.yield() }
        XCTAssertEqual(engine.calls, 1)
        engine.release()
        _ = await first.value
        _ = await second.value
        XCTAssertEqual(engine.calls, 2)
        XCTAssertEqual(engine.maxInFlight, 1)
    }

    // MARK: - foreground poll

    func testForegroundDrainsNowThenEverySixtySeconds() async {
        let engine = DrainingEngineFake([done])
        let sleeper = ManualSleeper()
        let scheduler = SyncScheduler(engine: engine, path: FakeNetworkPath(), sleeper: sleeper, polls: true)
        await scheduler.foreground()
        await eventually { engine.calls == 1 && sleeper.waitingCount == 1 }
        XCTAssertEqual(sleeper.durations, [SyncScheduler.pollSeconds])
        sleeper.releaseAll()
        await eventually { engine.calls == 2 && sleeper.waitingCount == 1 }
        sleeper.releaseAll()
        await eventually { engine.calls == 3 && sleeper.waitingCount == 1 }
        XCTAssertEqual(SyncScheduler.pollSeconds, 60)
    }

    func testSecondForegroundStartsNoSecondPoll() async {
        let engine = DrainingEngineFake([done])
        let sleeper = ManualSleeper()
        let scheduler = SyncScheduler(engine: engine, path: FakeNetworkPath(), sleeper: sleeper, polls: true)
        await scheduler.foreground()
        await scheduler.foreground()
        await eventually { engine.calls >= 1 && sleeper.waitingCount == 1 }
        for _ in 0..<1000 { await Task.yield() }
        XCTAssertEqual(sleeper.waitingCount, 1)
    }

    func testBackgroundStopsThePoll() async {
        let engine = DrainingEngineFake([done])
        let sleeper = ManualSleeper()
        let scheduler = SyncScheduler(engine: engine, path: FakeNetworkPath(), sleeper: sleeper, polls: true)
        await scheduler.foreground()
        await eventually { engine.calls == 1 && sleeper.waitingCount == 1 }
        await scheduler.background()
        await eventually { sleeper.waitingCount == 0 }
        let polling = await scheduler.isPolling
        XCTAssertFalse(polling)
        for _ in 0..<1000 { await Task.yield() }
        XCTAssertEqual(engine.calls, 1)
    }

    func testTickDuringADrainIsDropped() async {
        let engine = DrainingEngineFake([done], holdFirst: true)
        let sleeper = ManualSleeper()
        let scheduler = SyncScheduler(engine: engine, path: FakeNetworkPath(), sleeper: sleeper, polls: true)
        await scheduler.foreground()
        await eventually { engine.calls == 1 && sleeper.waitingCount == 1 }
        sleeper.releaseAll()
        await eventually { sleeper.waitingCount == 1 }
        engine.release()
        for _ in 0..<1000 { await Task.yield() }
        XCTAssertEqual(engine.calls, 1)
        XCTAssertEqual(engine.maxInFlight, 1)
    }

    func testWithoutBackendForegroundDoesNotPoll() async {
        let engine = DrainingEngineFake([.notConfigured])
        let sleeper = ManualSleeper()
        let scheduler = make(engine, sleeper: sleeper)
        await scheduler.foreground()
        await eventually { engine.calls == 1 }
        for _ in 0..<1000 { await Task.yield() }
        XCTAssertEqual(sleeper.waitingCount, 0)
        let polling = await scheduler.isPolling
        XCTAssertFalse(polling)
    }
}
