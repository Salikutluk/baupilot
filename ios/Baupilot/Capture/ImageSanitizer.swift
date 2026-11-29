import UIKit

enum ImageSanitizerError: Error, Equatable {
    case encodingFailed
}

/// Re-encodes a photo as JPEG. `UIImage.jpegData` writes pixels only, so the result carries no EXIF or GPS metadata (D19).
enum ImageSanitizer {
    static let compressionQuality: CGFloat = 0.8

    static func jpeg(from image: UIImage) throws -> Data {
        guard let data = image.jpegData(compressionQuality: compressionQuality) else {
            throw ImageSanitizerError.encodingFailed
        }
        return data
    }
}
