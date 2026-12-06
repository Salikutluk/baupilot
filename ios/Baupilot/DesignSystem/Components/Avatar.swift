import SwiftUI

/// Initials in an accent circle (Profil card, IosProfil:24).
public struct Avatar: View {
    public enum Size {
        case s48

        var side: CGFloat { 48 }
        var fontSize: CGFloat { 17 }
    }

    private let initials: String
    private let size: Size
    private let photo: UIImage?

    /// M10 „Foto ändern“: a `photo` fills the circle instead of the initials (cropped to the centre).
    public init(initials: String, size: Size, photo: UIImage? = nil) {
        self.initials = initials
        self.size = size
        self.photo = photo
    }

    public var body: some View {
        if let photo {
            Image(uiImage: photo).resizable().scaledToFill()
                .frame(width: size.side, height: size.side)
                .clipShape(Circle())
                .accessibilityIdentifier("avatar.photo")
        } else {
            initialsView
        }
    }

    private var initialsView: some View {
        Text(initials)
            .interText(size.fontSize, .bold)
            .foregroundStyle(Tokens.onAccent.color)
            .lineLimit(1)
            .frame(width: size.side, height: size.side)
            .background(Tokens.accent.color, in: Circle())
    }
}
