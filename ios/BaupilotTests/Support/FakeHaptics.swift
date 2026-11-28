import Foundation
@testable import Baupilot

/// `Haptics` that counts the success ticks.
@MainActor
final class FakeHaptics: Haptics {
    private(set) var successCount = 0

    func success() { successCount += 1 }
}
