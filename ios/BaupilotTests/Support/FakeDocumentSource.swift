import Foundation
@testable import Baupilot

/// A `DocumentSource` that returns a fixed result and counts the calls.
@MainActor
final class FakeDocumentSource: DocumentSource {
    var result: PickedDocument?
    private(set) var pickCount = 0
    private(set) var titles: [String] = []

    init(result: PickedDocument?) {
        self.result = result
    }

    func pick(title: String) async -> PickedDocument? {
        pickCount += 1
        titles.append(title)
        return result
    }
}
