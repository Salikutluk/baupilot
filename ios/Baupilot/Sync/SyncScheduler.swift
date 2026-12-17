import BackgroundTasks
import Foundation
import Network
import OSLog

/// What the scheduler needs of the sync engine; tests inject a fake.
protocol DrainingEngine: Sendable {
    func drain() async -> DrainOutcome
}

extension SyncEngine: DrainingEngine {}

/// Connectivity as a stream: `true` while a route to the network exists.
protocol NetworkPath: Sendable {
    func statuses() -> AsyncStream<Bool>
}

protocol Sleeper: Sendable {
    func sleep(seconds: TimeInterval) async throws
}

struct TaskSleeper: Sleeper {
    func sleep(seconds: TimeInterval) async throws {
        try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }
}

/// `NWPathMonitor` behind `NetworkPath`; it reports the current path first, then every change.
struct SystemNetworkPath: NetworkPath {
    func statuses() -> AsyncStream<Bool> {
        AsyncStream { continuation in
            let monitor = NWPathMonitor()
            monitor.pathUpdateHandler = { continuation.yield($0.status == .satisfied) }
            continuation.onTermination = { _ in monitor.cancel() }
            monitor.start(queue: DispatchQueue(label: "de.baupilot.network-path"))
        }
    }
}

/// Decides when the engine drains. iOS has no WorkManager, so the triggers are: an outbox write (debounced), the
/// network becoming reachable, the app coming to the foreground, a login and a `BGAppRefreshTask`. Drains run one at
/// a time; a request during a drain runs one more drain afterwards. A `.retry` is repeated after 30 s, doubling up
/// to 15 min, while the process lives. `.authRequired` is not retried: the next login triggers a drain.
/// With a backend (`polls`), a foreground app also drains every `pollSeconds`, so a second open device sees changes
/// within a minute; a tick while a drain runs is dropped.
actor SyncScheduler {
    static let backgroundTaskId = "de.baupilot.sync"
    static let debounceSeconds: TimeInterval = 1
    static let firstRetrySeconds: TimeInterval = 30
    static let maxRetrySeconds: TimeInterval = 900
    static let refreshIntervalSeconds: TimeInterval = 6 * 3600
    static let pollSeconds: TimeInterval = 60

    private static let log = Logger(subsystem: "de.baupilot", category: "sync")

    private let engine: DrainingEngine
    private let path: NetworkPath
    private let sleeper: Sleeper
    private let polls: Bool

    private var debounceTask: Task<Void, Never>?
    private var retryTask: Task<Void, Never>?
    private var monitorTask: Task<Void, Never>?
    private var pollTask: Task<Void, Never>?
    private var retryDelay = SyncScheduler.firstRetrySeconds
    private var reachable = false
    private var busy = false
    private var waiters: [CheckedContinuation<Void, Never>] = []
    private var loopActive = false
    private var rerunRequested = false

    /// The delay of the retry waiting to fire, or nil when none is scheduled.
    private(set) var pendingRetryDelay: TimeInterval?

    init(engine: DrainingEngine, path: NetworkPath, sleeper: Sleeper, polls: Bool = false) {
        self.engine = engine
        self.path = path
        self.sleeper = sleeper
        self.polls = polls
    }

    var isPolling: Bool { pollTask != nil }

    // MARK: - triggers

    /// After an outbox write: one drain once writes have been quiet for a second.
    func requestSync() {
        debounceTask?.cancel()
        debounceTask = Task { [sleeper] in
            do { try await sleeper.sleep(seconds: Self.debounceSeconds) } catch { return }
            if Task.isCancelled { return }
            self.debounceFired()
        }
    }

    /// `scenePhase` became `.active`: one drain now, then one every `pollSeconds` until `background()`.
    func foreground() {
        trigger()
        guard polls, pollTask == nil else { return }
        pollTask = Task { [sleeper] in
            while true {
                do { try await sleeper.sleep(seconds: Self.pollSeconds) } catch { return }
                if Task.isCancelled { return }
                self.pollFired()
            }
        }
    }

    /// `scenePhase` left `.active`.
    func background() {
        pollTask?.cancel()
        pollTask = nil
    }

    /// A login succeeded: whatever stopped on `.authRequired` may run again.
    func loginCompleted() {
        trigger()
    }

    func start() {
        guard monitorTask == nil else { return }
        let statuses = path.statuses()
        monitorTask = Task {
            for await satisfied in statuses {
                self.pathChanged(satisfied: satisfied)
            }
        }
    }

    func stop() {
        monitorTask?.cancel()
        monitorTask = nil
        debounceTask?.cancel()
        debounceTask = nil
        cancelRetry()
        background()
        rerunRequested = false
        reachable = false
    }

    /// Asks iOS for a background refresh in about 6 h. The handler lives in the AppDelegate, which calls `drainOnce()`.
    func scheduleBackgroundRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: Self.backgroundTaskId)
        request.earliestBeginDate = Date(timeIntervalSinceNow: Self.refreshIntervalSeconds)
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            Self.log.info("Background refresh not scheduled: \(String(describing: error), privacy: .public)")
        }
    }

    /// One drain, in turn with the others; the outcome also steers the retries.
    func drainOnce() async -> DrainOutcome {
        await acquire()
        defer { release() }
        cancelRetry()
        let outcome = await engine.drain()
        handle(outcome)
        return outcome
    }

    // MARK: - internals

    private func debounceFired() {
        debounceTask = nil
        trigger()
    }

    private func pollFired() {
        if !loopActive { trigger() }
    }

    private func pathChanged(satisfied: Bool) {
        let wasReachable = reachable
        reachable = satisfied
        if satisfied && !wasReachable { trigger() }
    }

    private func trigger() {
        if loopActive {
            rerunRequested = true
            return
        }
        loopActive = true
        Task { await self.runLoop() }
    }

    private func runLoop() async {
        repeat {
            rerunRequested = false
            _ = await drainOnce()
        } while rerunRequested
        loopActive = false
    }

    private func handle(_ outcome: DrainOutcome) {
        switch outcome {
        case .retry:
            scheduleRetry()
        case .done:
            retryDelay = Self.firstRetrySeconds
        case .authRequired, .notConfigured, .notLoggedIn:
            break
        }
    }

    private func scheduleRetry() {
        let delay = retryDelay
        retryDelay = min(retryDelay * 2, Self.maxRetrySeconds)
        pendingRetryDelay = delay
        retryTask = Task { [sleeper] in
            do { try await sleeper.sleep(seconds: delay) } catch { return }
            if Task.isCancelled { return }
            self.retryFired()
        }
    }

    private func retryFired() {
        retryTask = nil
        pendingRetryDelay = nil
        trigger()
    }

    private func cancelRetry() {
        retryTask?.cancel()
        retryTask = nil
        pendingRetryDelay = nil
    }

    private func acquire() async {
        if !busy {
            busy = true
            return
        }
        await withCheckedContinuation { waiters.append($0) }
    }

    private func release() {
        if waiters.isEmpty {
            busy = false
        } else {
            waiters.removeFirst().resume()
        }
    }
}
