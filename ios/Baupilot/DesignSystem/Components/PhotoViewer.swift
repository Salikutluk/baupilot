import ImageIO
import SwiftUI
import UIKit

/// docs/ux-review-3.md UX3-11: what screen 76 „Foto ansehen“ shows – the photos of one item (a defect, a resolution, a
/// step, an own check point), the one tapped, and the item's title and the photo's kind with the trade.
struct PhotoViewerContent: Identifiable {
    enum Photo: Equatable {
        case file(URL)
        /// A photo held in memory (screen 73 before „Als behoben markieren“).
        case data(Data)
        /// The file is not on this device (not loaded yet, the demo fixture): the image symbol (FE-8).
        case missing
    }

    let id = UUID()
    let photos: [Photo]
    let index: Int
    let title: String
    let sub: String

    init(photos: [Photo], index: Int, title: String, sub: String) {
        self.photos = photos
        self.index = min(max(index, 0), max(photos.count - 1, 0))
        self.title = title
        self.sub = sub
    }

    /// The tiles' files (`nil`: not on this device).
    init(files: [URL?], index: Int, title: String, sub: String) {
        self.init(photos: files.map { $0.map(Photo.file) ?? .missing }, index: index, title: title, sub: sub)
    }
}

/// UX3-11 texts.
enum PhotoViewerCopy {
    static let done = String(localized: "Fertig")
    static let next = String(localized: "Nächstes Foto")
    static let previous = String(localized: "Vorheriges Foto")
    static func counter(_ index: Int, _ count: Int) -> String { String(localized: "Foto \(index) von \(count)") }
    static func label(_ index: Int, _ count: Int, _ title: String) -> String { "\(counter(index, count)): \(title)" }
    static func defect(_ trade: String) -> String { String(localized: "Foto vom Mangel · \(trade)") }
    static func resolution(_ trade: String) -> String { String(localized: "Foto der Behebung · \(trade)") }
    static func step(_ trade: String) -> String { String(localized: "Foto zum Prüfschritt · \(trade)") }
    static func ownPoint(_ trade: String) -> String { String(localized: "Foto zum Prüfpunkt · \(trade)") }

    /// The photo after a swipe or a VoiceOver adjustment by `by` (±1), kept within the item's photos.
    static func step(_ index: Int, by delta: Int, count: Int) -> Int { min(max(index + delta, 0), max(count - 1, 0)) }
}

/// Screen 76 (IosFotoAnsicht.dc.html): `bg`; from 50 pt a 44 pt header (padding 0 20) with „Foto i von n“ 17/600 in the
/// middle and „Fertig“ 17/600 `accent` on the right; 10 pt below the photo across the whole width, 560 pt high on `well`,
/// fitted; the dots (8 pt, gap 8, active `accent`, else `off`) in a 28 pt row, then (padding 6 20 0) the title 17/600
/// and 4 pt below the line 14 `muted`. Swipe between the photos, pinch 1–4×, double tap 1× ↔ 2.5×; zoomed, a drag moves
/// the photo; a page change resets the zoom. VoiceOver: one adjustable image.
struct PhotoViewer: View {
    let content: PhotoViewerContent
    var onClose: () -> Void = {}
    @State private var current: Int?

    init(content: PhotoViewerContent, onClose: @escaping () -> Void = {}) {
        self.content = content
        self.onClose = onClose
        _current = State(initialValue: content.index)
    }

    private var index: Int { current ?? content.index }
    private var count: Int { content.photos.count }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Color.clear.frame(width: 64, height: 1)
                Text(PhotoViewerCopy.counter(index + 1, count))
                    .interText(17, .semibold)
                    .foregroundStyle(Tokens.text.color)
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
                Button(action: onClose) {
                    Text(PhotoViewerCopy.done)
                        .interText(17, .semibold)
                        .foregroundStyle(Tokens.accent.color)
                        .frame(width: 64, alignment: .trailing)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("photo.viewer.close")
            }
            .padding(.horizontal, 20)
            .frame(height: 44)
            .padding(.top, 50)
            pager
                .frame(height: 560)
                .padding(.top, 10)
            HStack(spacing: 8) {
                if count > 1 {
                    ForEach(0..<count, id: \.self) { dot in
                        Circle()
                            .fill((dot == index ? Tokens.accent : Tokens.off).color)
                            .frame(width: 8, height: 8)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 28)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(content.title).interText(17, .semibold).foregroundStyle(Tokens.text.color)
                Text(content.sub).interText(14, .regular).foregroundStyle(Tokens.muted.color)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 6)
            .padding(.horizontal, 20)
            Spacer(minLength: 0)
        }
        .background(Tokens.bg.color)
        .ignoresSafeArea()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("photo.viewer")
    }

    private var pager: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(Array(content.photos.enumerated()), id: \.offset) { page, photo in
                    PhotoPage(photo: photo, isCurrent: page == index)
                        .containerRelativeFrame(.horizontal)
                        .id(page)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $current)
        .scrollIndicators(.hidden)
        .scrollDisabled(count < 2)
        .background(Tokens.well.color)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(PhotoViewerCopy.label(index + 1, count, content.title))
        .accessibilityAddTraits(.isImage)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: current = PhotoViewerCopy.step(index, by: 1, count: count)
            case .decrement: current = PhotoViewerCopy.step(index, by: -1, count: count)
            @unknown default: break
            }
        }
        .accessibilityIdentifier("photo.viewer.image")
    }
}

/// One photo, fitted; without its file the 48 pt image symbol in `muted`.
private struct PhotoPage: View {
    let photo: PhotoViewerContent.Photo
    let isCurrent: Bool

    var body: some View {
        switch photo {
        case .missing:
            Icon(.image, size: 48, color: Tokens.muted.color)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .file(url):
            ZoomableImage(source: .file(url), isCurrent: isCurrent)
        case let .data(data):
            ZoomableImage(source: .data(data), isCurrent: isCurrent)
        }
    }
}

/// A `UIScrollView` that zooms its image 1–4× (pinch) and 1× ↔ 2.5× (double tap). At 1× its content is its size, so a
/// horizontal drag goes to the pager; zoomed, the drag moves the image.
private struct ZoomableImage: UIViewRepresentable {
    enum Source: Equatable {
        case file(URL)
        case data(Data)
    }

    let source: Source
    let isCurrent: Bool

    func makeUIView(context: Context) -> ZoomView {
        let view = ZoomView()
        view.load(source)
        return view
    }

    func updateUIView(_ view: ZoomView, context: Context) {
        view.load(source)
        if !isCurrent, view.zoomScale != 1 { view.setZoomScale(1, animated: false) }
    }

    final class ZoomView: UIScrollView, UIScrollViewDelegate {
        private let imageView = UIImageView()
        private var loaded: Source?

        init() {
            super.init(frame: .zero)
            minimumZoomScale = 1
            maximumZoomScale = 4
            showsHorizontalScrollIndicator = false
            showsVerticalScrollIndicator = false
            contentInsetAdjustmentBehavior = .never
            delegate = self
            imageView.contentMode = .scaleAspectFit
            addSubview(imageView)
            let doubleTap = UITapGestureRecognizer(target: self, action: #selector(toggleZoom(_:)))
            doubleTap.numberOfTapsRequired = 2
            addGestureRecognizer(doubleTap)
        }

        required init?(coder: NSCoder) { nil }

        func load(_ source: Source) {
            guard loaded != source else { return }
            loaded = source
            switch source {
            case let .data(data):
                imageView.image = UIImage(data: data)
            case let .file(url):
                imageView.image = nil
                Task { @MainActor [weak self] in
                    let image = await Task.detached(priority: .userInitiated) { FileThumbnail.thumbnail(url, maxPixels: 2400) }.value
                    guard let self, self.loaded == .file(url) else { return }
                    self.imageView.image = image
                }
            }
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            if zoomScale == 1 {
                imageView.frame = bounds
                contentSize = bounds.size
            }
        }

        func viewForZooming(in scrollView: UIScrollView) -> UIView? { imageView }

        @objc private func toggleZoom(_ gesture: UITapGestureRecognizer) {
            if zoomScale > 1 {
                setZoomScale(1, animated: true)
            } else {
                let point = gesture.location(in: imageView)
                let size = CGSize(width: bounds.width / 2.5, height: bounds.height / 2.5)
                zoom(to: CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2, width: size.width, height: size.height), animated: true)
            }
        }
    }
}

/// UX3-11: what a tapped photo tile asks for; `AppShell` names the trade (`tradeName`, else by `tradeId`).
struct PhotoRequest {
    enum Kind {
        case defect, resolution, step, ownPoint

        func sub(_ trade: String) -> String {
            switch self {
            case .defect: PhotoViewerCopy.defect(trade)
            case .resolution: PhotoViewerCopy.resolution(trade)
            case .step: PhotoViewerCopy.step(trade)
            case .ownPoint: PhotoViewerCopy.ownPoint(trade)
            }
        }
    }

    let photos: [PhotoViewerContent.Photo]
    let index: Int
    let title: String
    let kind: Kind
    var tradeId: String?
    var tradeName: String?

    init(files: [URL?], index: Int, title: String, kind: Kind, tradeId: String? = nil, tradeName: String? = nil) {
        self.init(photos: files.map { $0.map(PhotoViewerContent.Photo.file) ?? .missing }, index: index, title: title, kind: kind,
                  tradeId: tradeId, tradeName: tradeName)
    }

    init(photos: [PhotoViewerContent.Photo], index: Int, title: String, kind: Kind, tradeId: String? = nil, tradeName: String? = nil) {
        self.photos = photos
        self.index = index
        self.title = title
        self.kind = kind
        self.tradeId = tradeId
        self.tradeName = tradeName
    }

    func content(tradeNames: [String: String]) -> PhotoViewerContent {
        let trade = tradeName ?? tradeId.map { tradeNames[$0] ?? $0 } ?? ""
        return PhotoViewerContent(photos: photos, index: index, title: title, sub: kind.sub(trade))
    }
}

/// UX3-11: how a photo tile asks for screen 76; `AppShell` presents it, `nil` (snapshots, gallery) keeps the tiles inert.
private struct ShowPhotosKey: EnvironmentKey {
    nonisolated(unsafe) static let defaultValue: ((PhotoRequest) -> Void)? = nil
}

extension EnvironmentValues {
    var showPhotos: ((PhotoRequest) -> Void)? {
        get { self[ShowPhotosKey.self] }
        set { self[ShowPhotosKey.self] = newValue }
    }
}
