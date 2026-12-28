import AVFoundation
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
        while presenter.step != .choose { await Task.yield() }
        presenter.chooseFile()
        presenter.finish(document)
        presenter.finish(nil)
        let picked = await task.value
        XCTAssertEqual(picked, document)
        XCTAssertFalse(presenter.isPresented)
    }

    func testDocumentPresenterRefusesSecondPickWhilePending() async {
        let presenter = DocumentPresenter()
        let first = Task { await presenter.pick() }
        while presenter.step != .choose { await Task.yield() }
        presenter.chooseFile()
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
        while presenter.step != .choose { await Task.yield() }
        presenter.chooseFile()
        presenter.isPresented = false
        presenter.sheetDismissed()
        presenter.finish(document)
        let picked = await task.value
        XCTAssertEqual(picked, document)
    }

    func testDocumentPresenterEndsPickWhenDismissedWithoutDocument() async {
        let presenter = DocumentPresenter()
        let task = Task { await presenter.pick() }
        while presenter.step != .choose { await Task.yield() }
        presenter.chooseFile()
        presenter.isPresented = false
        presenter.sheetDismissed(grace: .milliseconds(10))
        let picked = await task.value
        XCTAssertNil(picked)
    }

    func testFakesReturnTheirResult() async {
        let photo = FakePhotoSource(result: Data([9]))
        let document = FakeDocumentSource(result: PickedDocument(name: "a.pdf", data: Data()))
        let capturedPhoto = await photo.capture()
        let pickedDocument = await document.pick(title: "")
        XCTAssertEqual(capturedPhoto, Data([9]))
        XCTAssertEqual(pickedDocument?.name, "a.pdf")
        XCTAssertEqual(photo.captureCount, 1)
        XCTAssertEqual(document.pickCount, 1)
    }

    // MARK: - photo source (docs/eigene-pruefpunkte.md screen 60)

    private func camera(hasCamera: Bool, access: AVAuthorizationStatus, grants: Bool = true) -> CameraPresenter {
        let presenter = CameraPresenter()
        presenter.hasCamera = { hasCamera }
        presenter.cameraAccess = { access }
        presenter.requestCameraAccess = { grants }
        return presenter
    }

    func testWithoutCameraTheLibraryOpensAtOnce() async {
        let presenter = camera(hasCamera: false, access: .authorized)
        let task = Task { await presenter.capture() }
        while presenter.step == nil { await Task.yield() }
        XCTAssertEqual(presenter.step, .library)
        presenter.finish(Data([1]))
        let photo = await task.value
        XCTAssertEqual(photo, Data([1]))
        XCTAssertNil(presenter.step)
    }

    func testSheetChoosesCameraOrLibraryOrCancels() async {
        let presenter = camera(hasCamera: true, access: .authorized)
        var task = Task { await presenter.capture() }
        while presenter.step == nil { await Task.yield() }
        XCTAssertEqual(presenter.step, .choose)
        await presenter.chooseCamera()
        XCTAssertEqual(presenter.step, .camera)
        presenter.finish(Data([2]))
        var photo = await task.value
        XCTAssertEqual(photo, Data([2]))

        task = Task { await presenter.capture() }
        while presenter.step == nil { await Task.yield() }
        presenter.chooseLibrary()
        XCTAssertEqual(presenter.step, .library)
        presenter.finish(nil)
        photo = await task.value
        XCTAssertNil(photo)

        task = Task { await presenter.capture() }
        while presenter.step == nil { await Task.yield() }
        presenter.finish(nil)
        photo = await task.value
        XCTAssertNil(photo)
    }

    func testRefusedCameraShowsTheSettingsHint() async {
        for status in [AVAuthorizationStatus.denied, .restricted] {
            let presenter = camera(hasCamera: true, access: status)
            let task = Task { await presenter.capture() }
            while presenter.step == nil { await Task.yield() }
            await presenter.chooseCamera()
            let photo = await task.value
            XCTAssertNil(photo)
            XCTAssertTrue(presenter.cameraDenied)
            XCTAssertNil(presenter.step)
        }
    }

    func testFirstCameraUseAsksForAccess() async {
        let granted = camera(hasCamera: true, access: .notDetermined, grants: true)
        let first = Task { await granted.capture() }
        while granted.step == nil { await Task.yield() }
        await granted.chooseCamera()
        XCTAssertEqual(granted.step, .camera)
        granted.finish(nil)
        _ = await first.value

        let refused = camera(hasCamera: true, access: .notDetermined, grants: false)
        let second = Task { await refused.capture() }
        while refused.step == nil { await Task.yield() }
        await refused.chooseCamera()
        let photo = await second.value
        XCTAssertNil(photo)
        XCTAssertFalse(refused.cameraDenied)
    }
}
