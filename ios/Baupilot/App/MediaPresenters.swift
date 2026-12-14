import SwiftUI
import UIKit
import UniformTypeIdentifiers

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

/// Takes a photo. The result is JPEG bytes, `nil` on cancel or when the device has no camera.
@MainActor
protocol PhotoSource {
    func capture() async -> Data?
}

/// Picks a PDF. The result is `nil` on cancel or when the picker fails.
@MainActor
protocol DocumentSource {
    func pick() async -> PickedDocument?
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

/// Drives the camera cover: `capture()` raises `isPresented` and returns when the picker finishes.
/// `RootView` shows `CameraPicker` while `isPresented` is true.
@MainActor
final class CameraPresenter: ObservableObject, PhotoSource {
    @Published var isPresented = false
    private let pending = PendingResult<Data>()

    static var isCameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    func capture() async -> Data? {
        guard Self.isCameraAvailable, !pending.isPending else { return nil }
        return await pending.wait { isPresented = true }
    }

    /// Ends the pending capture; calling it again, or after the cover is gone, does nothing.
    func finish(_ data: Data?) {
        isPresented = false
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

/// Drives the document picker: `pick()` raises `isPresented` and returns when the picker finishes.
/// `RootView` shows `DocumentPicker` while `isPresented` is true and calls `sheetDismissed()` when the sheet is gone.
@MainActor
final class DocumentPresenter: ObservableObject, DocumentSource {
    @Published var isPresented = false
    private let pending = PendingResult<PickedDocument>()

    func pick() async -> PickedDocument? {
        guard !pending.isPending else { return nil }
        return await pending.wait { isPresented = true }
    }

    /// Ends the pending pick; calling it again, or after the sheet is gone, does nothing.
    func finish(_ document: PickedDocument?) {
        isPresented = false
        pending.finish(document)
    }

    /// The picker closes its own sheet, and the sheet's `onDismiss` runs just before the delegate delivers the picked
    /// file. So a dismissal counts as a cancel only when no result follows within `grace`.
    func sheetDismissed(grace: Duration = .seconds(1)) {
        Task {
            try? await Task.sleep(for: grace)
            if !isPresented { finish(nil) }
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
