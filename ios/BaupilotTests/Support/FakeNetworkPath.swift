import Foundation
@testable import Baupilot

/// A `NetworkPath` the test drives by hand; updates sent before `statuses()` is read are kept.
final class FakeNetworkPath: NetworkPath, @unchecked Sendable {
    private let stream: AsyncStream<Bool>
    private let continuation: AsyncStream<Bool>.Continuation

    init() {
        (stream, continuation) = AsyncStream.makeStream(of: Bool.self)
    }

    func send(satisfied: Bool) { continuation.yield(satisfied) }

    func statuses() -> AsyncStream<Bool> { stream }
}
