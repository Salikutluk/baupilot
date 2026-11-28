import Foundation

/// Deterministic random-id source: `ph_1`, `ph_2`, `dc_1`, …
final class FakeIds: @unchecked Sendable {
    private let lock = NSLock()
    private var counts: [String: Int] = [:]

    func make(_ prefix: String) -> String {
        lock.lock(); defer { lock.unlock() }
        let next = (counts[prefix] ?? 0) + 1
        counts[prefix] = next
        return "\(prefix)\(next)"
    }

    var generator: @Sendable (String) -> String {
        { [self] prefix in make(prefix) }
    }
}
