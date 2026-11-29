import Foundation
@testable import Baupilot

/// A `PhotoSource` that returns a fixed result and counts the calls.
@MainActor
final class FakePhotoSource: PhotoSource {
    var result: Data?
    private(set) var captureCount = 0

    init(result: Data?) {
        self.result = result
    }

    func capture() async -> Data? {
        captureCount += 1
        return result
    }
}
