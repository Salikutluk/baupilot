import ImageIO
import SwiftUI

/// Photo, scene, guide, icon or add tile of the inspection flows (IosAbnPruefung:50-52, IosAbnMangel:40-41).
/// The tile is as wide as its container and a fixed 84 pt or 76 pt tall.
public struct PhotoTile: View {
    public enum Kind {
        case photo(Image, caption: String?, checked: Bool)
        /// A drawn scene filling the tile (IosAbnPruefung:51), with the same badge and caption as `.photo`.
        case scene(AnyView, caption: String?, checked: Bool)
        case guide(title: String, illustration: AnyView)
        /// Centred 22 pt `muted` icon on the tile fill; `fill` defaults to the tile's `chip`.
        case icon(BaupilotIcon, fill: ColorToken? = nil)
        /// Dashed camera tile; `nil` draws the camera only.
        case add(label: String?)
        /// docs/eigene-pruefpunkte.md: a taken photo, downsampled from its file (the `chip` fill while it loads).
        case file(URL)
    }

    /// The tick badge of a checked photo or scene tile (IosAbnPruefung:51): 20 pt, 6 pt from the top-right corner.
    struct Badge: View {
        static let size: CGFloat = 20
        static let inset: CGFloat = 6

        var body: some View {
            Icon(.checkW35, size: 11, color: Tokens.onPhoto.color)
                .frame(width: Self.size, height: Self.size)
                .background(Tokens.photoBadge.color, in: Circle())
        }
    }

    public enum Height: CGFloat {
        case h84 = 84
        case h76 = 76
    }

    private let kind: Kind
    private let height: Height
    private let accessibilityLabel: String?
    private let chip: ColorToken
    private let identifier: String?
    private let action: (() -> Void)?

    /// `chip` is the guide tile's background; it varies per screen (IosAbnMangel:41).
    /// `accessibilityLabel` overrides the spoken label, for a guide tile without visible title
    /// whose illustration carries the `role=img` label.
    /// `identifier` and `action` apply to the `.add` tile, and (docs/ux-review-3.md UX3-11) to a taken photo (`.file`, or
    /// `.icon` / `.scene` standing in for one whose file is missing), which then opens screen 76; the other kinds are not tappable.
    public init(
        kind: Kind, height: Height, chip: ColorToken = Tokens.chip.core,
        accessibilityLabel: String? = nil, identifier: String? = nil, action: (() -> Void)? = nil
    ) {
        self.chip = chip
        self.kind = kind
        self.height = height
        self.accessibilityLabel = accessibilityLabel
        self.identifier = identifier
        self.action = action
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 10)
    }

    public var body: some View {
        content
            .frame(maxWidth: .infinity)
            .frame(height: height.rawValue)
    }

    @ViewBuilder
    private var content: some View {
        switch kind {
        case .photo(let image, let caption, let checked):
            photo(image, caption: caption, checked: checked)
        case .scene(let scene, let caption, let checked):
            opening(photo(scene, caption: caption, checked: checked))
        case .guide(let title, let illustration):
            guide(title: title, illustration: illustration)
        case .icon(let icon, let fill):
            opening(iconTile(icon, fill: fill ?? chip))
        case .add(let label):
            add(label: label)
        case .file(let url):
            opening(photo(AnyView(FileThumbnail(url: url, fill: chip)), caption: nil, checked: false))
        }
    }

    /// UX3-11: a photo tile with an action opens the photo (a button for VoiceOver).
    @ViewBuilder
    private func opening(_ tile: some View) -> some View {
        if let action {
            tile
                .contentShape(shape)
                .onTapGesture(perform: action)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .optionalIdentifier(identifier)
        } else {
            tile
        }
    }

    private func photo(_ image: Image, caption: String?, checked: Bool) -> some View {
        photo(
            AnyView(image.resizable().scaledToFill()), caption: caption, checked: checked)
    }

    private func photo(_ content: AnyView, caption: String?, checked: Bool) -> some View {
        Color.clear
            .overlay { content }
            .overlay(alignment: .topTrailing) {
                if checked {
                    Badge()
                        .padding(.top, Badge.inset)
                        .padding(.trailing, Badge.inset)
                }
            }
            .overlay(alignment: .bottom) {
                if let caption {
                    Text(caption)
                        .interText(11, .semibold)
                        .foregroundStyle(Tokens.onPhoto.color)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .background(Tokens.photoCaption.color)
                }
            }
            .clipShape(shape)
            .accessibilityHidden(true)
            .overlay {
                Color.clear
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(accessibilityLabel ?? caption ?? "")
                    .accessibilityAddTraits(.isImage)
            }
    }

    private func guide(title: String, illustration: AnyView) -> some View {
        VStack(spacing: 4) {
            illustration
            if !title.isEmpty {
                Text(title)
                    .interText(11, .semibold)
                    .foregroundStyle(Tokens.muted.color)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(chip.color, in: shape)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel ?? title)
        .accessibilityAddTraits(.isImage)
    }

    private func iconTile(_ icon: BaupilotIcon, fill: ColorToken) -> some View {
        Icon(icon, size: 22, color: Tokens.muted.color)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(fill.color, in: shape)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityLabel ?? "")
            .accessibilityAddTraits(.isImage)
    }

    private func add(label: String?) -> some View {
        VStack(spacing: 4) {
            Icon(.camera, size: 22, color: Tokens.accent.color)
            if let label {
                Text(label)
                    .interText(12, .semibold)
                    .foregroundStyle(Tokens.accent.color)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay {
            shape.strokeBorder(
                Tokens.accent.color,
                style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
        }
        .contentShape(shape)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel ?? label ?? "")
        .accessibilityAddTraits(.isButton)
        .optionalIdentifier(identifier)
        .optionalTap(action)
    }
}

private extension View {
    @ViewBuilder
    func optionalTap(_ action: (() -> Void)?) -> some View {
        if let action { onTapGesture(perform: action) } else { self }
    }
}

/// A photo file drawn small: ImageIO decodes a thumbnail of at most 300 px (a 120 pt tile at 2–3×), off the main thread.
struct FileThumbnail: View {
    let url: URL
    var fill: ColorToken = Tokens.chip.core
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                fill.color
            }
        }
        .task(id: url) {
            let url = url
            image = await Task.detached(priority: .utility) { Self.thumbnail(url) }.value
        }
    }

    nonisolated static func thumbnail(_ url: URL, maxPixels: Int = 300) -> UIImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                  kCGImageSourceCreateThumbnailFromImageAlways: true,
                  kCGImageSourceCreateThumbnailWithTransform: true,
                  kCGImageSourceThumbnailMaxPixelSize: maxPixels,
              ] as CFDictionary)
        else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
