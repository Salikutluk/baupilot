import ImageIO
import UIKit
import UniformTypeIdentifiers
import XCTest
@testable import Baupilot

final class ImageSanitizerTests: XCTestCase {
    private func jpegWithGPS() throws -> Data {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 16, height: 16))
        let cgImage = try XCTUnwrap(renderer.image { ctx in
            ctx.cgContext.setFillColor(gray: 0.5, alpha: 1)
            ctx.fill(CGRect(x: 0, y: 0, width: 16, height: 16))
        }.cgImage)
        let out = NSMutableData()
        let destination = try XCTUnwrap(
            CGImageDestinationCreateWithData(out, UTType.jpeg.identifier as CFString, 1, nil))
        let gps: [CFString: Any] = [
            kCGImagePropertyGPSLatitude: 52.52,
            kCGImagePropertyGPSLatitudeRef: "N",
            kCGImagePropertyGPSLongitude: 13.405,
            kCGImagePropertyGPSLongitudeRef: "E",
        ]
        CGImageDestinationAddImage(destination, cgImage, [kCGImagePropertyGPSDictionary: gps] as CFDictionary)
        XCTAssertTrue(CGImageDestinationFinalize(destination))
        return out as Data
    }

    private func properties(_ data: Data) throws -> [CFString: Any] {
        let source = try XCTUnwrap(CGImageSourceCreateWithData(data as CFData, nil))
        return try XCTUnwrap(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
    }

    func testFixtureCarriesGPS() throws {
        XCTAssertNotNil(try properties(jpegWithGPS())[kCGImagePropertyGPSDictionary])
    }

    func testSanitisedJPEGHasNoGPS() throws {
        let image = try XCTUnwrap(UIImage(data: jpegWithGPS()))
        let clean = try ImageSanitizer.jpeg(from: image)
        let props = try properties(clean)
        XCTAssertNil(props[kCGImagePropertyGPSDictionary])
        let exif = props[kCGImagePropertyExifDictionary] as? [CFString: Any]
        XCTAssertNil(exif?[kCGImagePropertyExifDateTimeOriginal])
        XCTAssertEqual(Array(clean.prefix(2)), [0xFF, 0xD8])
    }

    func testImageWithoutPixelsThrows() {
        XCTAssertThrowsError(try ImageSanitizer.jpeg(from: UIImage())) {
            XCTAssertEqual($0 as? ImageSanitizerError, .encodingFailed)
        }
    }
}
