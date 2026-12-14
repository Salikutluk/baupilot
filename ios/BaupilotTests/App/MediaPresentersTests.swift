import XCTest
@testable import Baupilot

@MainActor
final class MediaPresentersTests: XCTestCase {
    func testMediaRequestEquality() {
        XCTAssertEqual(MediaRequest.camera, .camera)
        XCTAssertEqual(MediaRequest.documentPicker(tradeId: "t1", kind: "plan"), .documentPicker(tradeId: "t1", kind: "plan"))
        XCTAssertNotEqual(MediaRequest.documentPicker(tradeId: nil, kind: "plan"), .documentPicker(tradeId: "t1", kind: "plan"))
        XCTAssertNotEqual(MediaRequest.camera, .documentPicker(tradeId: nil, kind: "plan"))
    }

    func testDocumentPresenterReturnsFinishedDocumentOnce() async {
        let presenter = DocumentPresenter()
        let document = PickedDocument(name: "plan.pdf", data: Data([1, 2, 3]))
        let task = Task { await presenter.pick() }
        while !presenter.isPresented { await Task.yield() }
        presenter.finish(document)
        presenter.finish(nil)
        let picked = await task.value
        XCTAssertEqual(picked, document)
        XCTAssertFalse(presenter.isPresented)
    }

    func testDocumentPresenterRefusesSecondPickWhilePending() async {
        let presenter = DocumentPresenter()
        let first = Task { await presenter.pick() }
        while !presenter.isPresented { await Task.yield() }
        let second = await presenter.pick()
        XCTAssertNil(second)
        presenter.finish(nil)
        let firstResult = await first.value
        XCTAssertNil(firstResult)
    }

    /// iOS dismisses the sheet before the picker's delegate delivers the file; the file must not be lost.
    func testDocumentPresenterKeepsDocumentDeliveredAfterDismissal() async {
        let presenter = DocumentPresenter()
        let document = PickedDocument(name: "plan.pdf", data: Data([1, 2, 3]))
        let task = Task { await presenter.pick() }
        while !presenter.isPresented { await Task.yield() }
        presenter.isPresented = false
        presenter.sheetDismissed()
        presenter.finish(document)
        let picked = await task.value
        XCTAssertEqual(picked, document)
    }

    func testDocumentPresenterEndsPickWhenDismissedWithoutDocument() async {
        let presenter = DocumentPresenter()
        let task = Task { await presenter.pick() }
        while !presenter.isPresented { await Task.yield() }
        presenter.isPresented = false
        presenter.sheetDismissed(grace: .milliseconds(10))
        let picked = await task.value
        XCTAssertNil(picked)
    }

    func testFakesReturnTheirResult() async {
        let photo = FakePhotoSource(result: Data([9]))
        let document = FakeDocumentSource(result: PickedDocument(name: "a.pdf", data: Data()))
        let capturedPhoto = await photo.capture()
        let pickedDocument = await document.pick()
        XCTAssertEqual(capturedPhoto, Data([9]))
        XCTAssertEqual(pickedDocument?.name, "a.pdf")
        XCTAssertEqual(photo.captureCount, 1)
        XCTAssertEqual(document.pickCount, 1)
    }
}
