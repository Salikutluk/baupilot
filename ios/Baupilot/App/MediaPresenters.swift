import AVFoundation
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import VisionKit

/// What `RootView` presents on top of the app: the camera or the PDF picker (D19, D20).
enum MediaRequest: Equatable, Sendable {
    case camera
    case documentPicker(tradeId: String?, kind: String)
}

/// A document the user picked; `data` is the file content, copied out of the picker's temporary file.
struct PickedDocument: Equatable, Sendable {
    let name: String
    let data: Data
}

/// docs/ux-review-2-scannen.md SC-4/SC-D1: what „Sichern“ of „Ausgabe“ does with its receipt.
enum ReceiptChange: Equatable, Sendable {
    case keep
    /// „Beleg entfernen“ of a saved receipt: `documentId` empty, the document stays.
    case remove
    case add(PickedDocument)
}

/// Takes a photo. The result is JPEG bytes, `nil` on cancel or when the device has no camera.
@MainActor
protocol PhotoSource {
    func capture() async -> Data?
}

/// Picks a PDF. The result is `nil` on cancel or when the picker fails. `title` heads the source sheet
/// (docs/ux-review-2-scannen.md SC-1: „Dokument hinzufügen“, or „Beleg hinzufügen“ for a receipt).
@MainActor
protocol DocumentSource {
    func pick(title: String) async -> PickedDocument?
}

/// The success tick after a completed action.
@MainActor
protocol Haptics {
    func success()
}

struct SystemHaptics: Haptics {
    func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

/// Holds the one pending result of a presented picker and hands it out exactly once.
@MainActor
private final class PendingResult<Value: Sendable> {
    private var continuation: CheckedContinuation<Value?, Never>?

    var isPending: Bool { continuation != nil }

    func wait(whilePresenting present: () -> Void) async -> Value? {
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            present()
        }
    }

    func finish(_ value: Value?) {
        guard let continuation else { return }
        self.continuation = nil
        continuation.resume(returning: value)
    }
}

/// docs/eigene-pruefpunkte.md screen 60: `capture()` first asks for the source („Foto aufnehmen“ / „Aus Fotos wählen“),
/// straight to the photo library when the device has no camera (simulator). The camera asks for access the first time;
/// a refused access shows the hint with „Einstellungen“ and ends without a photo. `RootView` shows the dialog, the
/// camera cover and the photo picker by `step`.
@MainActor
final class CameraPresenter: ObservableObject, PhotoSource {
    enum Step: Equatable { case choose, camera, library }

    @Published var step: Step?
    /// The camera access is refused (or restricted): `RootView` shows the hint.
    @Published var cameraDenied = false
    private let pending = PendingResult<Data>()
    /// Tests replace the system's camera access.
    var cameraAccess: () -> AVAuthorizationStatus = { AVCaptureDevice.authorizationStatus(for: .video) }
    var requestCameraAccess: () async -> Bool = { await AVCaptureDevice.requestAccess(for: .video) }
    var hasCamera: () -> Bool = { CameraPresenter.isCameraAvailable }

    static var isCameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    /// The camera or the library stays visible only while `step` names it.
    var isCameraPresented: Bool {
        get { step == .camera }
        set { if !newValue, step == .camera { finish(nil) } }
    }

    func capture() async -> Data? {
        guard !pending.isPending else { return nil }
        return await pending.wait { step = hasCamera() ? .choose : .library }
    }

    /// „Foto aufnehmen“.
    func chooseCamera() async {
        switch cameraAccess() {
        case .authorized:
            step = .camera
        case .notDetermined:
            step = nil  // the sheet closes while the system asks
            if await requestCameraAccess() { step = .camera } else { finish(nil) }
        default:
            finish(nil)
            cameraDenied = true
        }
    }

    /// „Aus Fotos wählen“.
    func chooseLibrary() {
        step = .library
    }

    /// The library closed: unless a picked photo is loading (`loading`, asked after `grace`), no photo.
    func libraryDismissed(grace: Duration = .milliseconds(600), loading: @escaping @MainActor () -> Bool) {
        Task {
            try? await Task.sleep(for: grace)
            if step == .library, !loading() { finish(nil) }
        }
    }

    /// Ends the pending capture; calling it again, or after the cover is gone, does nothing.
    func finish(_ data: Data?) {
        step = nil
        pending.finish(data)
    }
}

/// `UIImagePickerController(sourceType: .camera)` for the `fullScreenCover`.
struct CameraPicker: UIViewControllerRepresentable {
    let presenter: CameraPresenter

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(presenter: presenter) }

    @MainActor
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        private let presenter: CameraPresenter

        init(presenter: CameraPresenter) {
            self.presenter = presenter
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            let image = info[.originalImage] as? UIImage
            presenter.finish(image.flatMap { try? ImageSanitizer.jpeg(from: $0) })
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            presenter.finish(nil)
        }
    }
}

/// docs/ux-review-2-scannen.md SC-1–SC-3: `pick(title:)` first shows screen 74 („Dokument scannen“ only where VisionKit
/// can scan, „Aus Fotos wählen“, „Datei wählen“). A scan or a photo comes back as a PDF of its JPEG pages, named
/// „Scan TT.MM.JJJJ“ / „Foto TT.MM.JJJJ“; „Datei wählen“ is the PDF picker as before. `RootView` presents by `step`
/// and `isPresented`; `notice` is the hint after a failed scan or photo.
@MainActor
final class DocumentPresenter: ObservableObject, DocumentSource {
    enum Step: Equatable { case choose, scan, library }

    @Published var step: Step?
    /// The PDF picker („Datei wählen“) is shown.
    @Published var isPresented = false
    @Published var title = DocumentSourceCopy.title
    @Published var cameraDenied = false
    @Published var notice: String?
    private let pending = PendingResult<PickedDocument>()
    /// Tests replace the system's camera access and the scanner's availability.
    var cameraAccess: () -> AVAuthorizationStatus = { AVCaptureDevice.authorizationStatus(for: .video) }
    var requestCameraAccess: () async -> Bool = { await AVCaptureDevice.requestAccess(for: .video) }
    var canScan: () -> Bool = { VNDocumentCameraViewController.isSupported && CameraPresenter.isCameraAvailable }
    var now: () -> Date = Date.init

    func pick(title: String = DocumentSourceCopy.title) async -> PickedDocument? {
        guard !pending.isPending else { return nil }
        self.title = title
        return await pending.wait { step = .choose }
    }

    /// „Dokument scannen“: the camera access first, as „Foto aufnehmen“ (screen 60).
    func chooseScan() async {
        switch cameraAccess() {
        case .authorized:
            step = .scan
        case .notDetermined:
            step = nil
            if await requestCameraAccess() { step = .scan } else { finish(nil) }
        default:
            finish(nil)
            cameraDenied = true
        }
    }

    func chooseLibrary() { step = .library }

    func chooseFile() {
        step = nil
        isPresented = true
    }

    /// The scanner's pages (JPEG each, in its order) or the one photo, as a PDF; `nil` pages: the scanner failed.
    func finishScan(_ pages: [Data]?) {
        guard let pages else {
            finish(nil)
            notice = DocumentSourceCopy.scannerFailed
            return
        }
        finishImages(pages, prefix: DocumentSourceCopy.scanPrefix, failure: DocumentSourceCopy.scannerFailed)
    }

    func finishPhoto(_ data: Data?) {
        finishImages(data.map { [$0] } ?? [], prefix: DocumentSourceCopy.photoPrefix, failure: DocumentSourceCopy.photoFailed)
    }

    private func finishImages(_ images: [Data], prefix: String, failure: String) {
        let pages = images.compactMap { ProtocolImage.thumbnail(of: $0, maxPixels: 3000, quality: ImageSanitizer.compressionQuality) }
        guard !images.isEmpty, pages.count == images.count else {
            finish(nil)
            notice = failure
            return
        }
        let name = prefix + " " + LocalCaptureRepository.berlinDay(now())
        finish(PickedDocument(name: name, data: ProtocolPDFWriter.imageDocument(pages, title: name)))
    }

    /// Ends the pending pick; calling it again, or after the sheet is gone, does nothing.
    func finish(_ document: PickedDocument?) {
        step = nil
        isPresented = false
        pending.finish(document)
    }

    /// The library closed: unless a picked photo is loading (`loading`, asked after `grace`), nothing.
    func libraryDismissed(grace: Duration = .milliseconds(600), loading: @escaping @MainActor () -> Bool) {
        Task {
            try? await Task.sleep(for: grace)
            if step == .library, !loading() { finish(nil) }
        }
    }

    /// The picker closes its own sheet, and the sheet's `onDismiss` runs just before the delegate delivers the picked
    /// file. So a dismissal counts as a cancel only when no result follows within `grace`.
    func sheetDismissed(grace: Duration = .seconds(1)) {
        Task {
            try? await Task.sleep(for: grace)
            if !isPresented, step == nil { finish(nil) }
        }
    }
}

/// `VNDocumentCameraViewController` for the `fullScreenCover`: every page as JPEG (re-encoded, no metadata).
struct DocumentScanner: UIViewControllerRepresentable {
    let presenter: DocumentPresenter

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let scanner = VNDocumentCameraViewController()
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ uiViewController: VNDocumentCameraViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(presenter: presenter) }

    @MainActor
    final class Coordinator: NSObject, @preconcurrency VNDocumentCameraViewControllerDelegate {
        private let presenter: DocumentPresenter

        init(presenter: DocumentPresenter) {
            self.presenter = presenter
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            let pages = (0..<scan.pageCount).compactMap { try? ImageSanitizer.jpeg(from: scan.imageOfPage(at: $0)) }
            presenter.finishScan(pages.count == scan.pageCount ? pages : nil)
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            presenter.finish(nil)
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            presenter.finishScan(nil)
        }
    }
}

/// `UIDocumentPickerViewController(forOpeningContentTypes: [.pdf], asCopy: true)`.
struct DocumentPicker: UIViewControllerRepresentable {
    let presenter: DocumentPresenter

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.pdf], asCopy: true)
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(presenter: presenter) }

    @MainActor
    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        private let presenter: DocumentPresenter

        init(presenter: DocumentPresenter) {
            self.presenter = presenter
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first, let data = try? Data(contentsOf: url) else {
                presenter.finish(nil)
                return
            }
            presenter.finish(PickedDocument(name: url.lastPathComponent, data: data))
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            presenter.finish(nil)
        }
    }
}
