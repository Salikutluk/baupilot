import CryptoKit
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// docs/eigene-pruefpunkte.md: a photo of an own point as a PDF image (`DCTDecode`): an RGB JPEG of at most 360 px.
struct ProtocolImage: Equatable, Sendable {
    let jpeg: Data
    let width: Int
    let height: Int

    static func thumbnail(of data: Data, maxPixels: Int = 360, quality: Double = 0.7) -> ProtocolImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                  kCGImageSourceCreateThumbnailFromImageAlways: true,
                  kCGImageSourceCreateThumbnailWithTransform: true,
                  kCGImageSourceThumbnailMaxPixelSize: maxPixels,
              ] as CFDictionary),
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                  data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
        else { return nil }
        // Drawn into an sRGB bitmap: the PDF declares `/DeviceRGB`, whatever the source's colour model.
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        guard let rgb = context.makeImage() else { return nil }
        let out = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(out, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, rgb, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return ProtocolImage(jpeg: out as Data, width: rgb.width, height: rgb.height)
    }
}

/// Encodes text as Windows-1252 (PDF `WinAnsiEncoding`). Characters outside it use a documented fallback.
/// Port of Android `protocol/WinAnsi.kt`.
enum WinAnsi {
    private static let extra: [UInt32: UInt8] = [
        0x20AC: 0x80, 0x201A: 0x82, 0x0192: 0x83, 0x201E: 0x84, 0x2026: 0x85, 0x2020: 0x86,
        0x2021: 0x87, 0x02C6: 0x88, 0x2030: 0x89, 0x0160: 0x8A, 0x2039: 0x8B, 0x0152: 0x8C,
        0x017D: 0x8E, 0x2018: 0x91, 0x2019: 0x92, 0x201C: 0x93, 0x201D: 0x94, 0x2022: 0x95,
        0x2013: 0x96, 0x2014: 0x97, 0x02DC: 0x98, 0x2122: 0x99, 0x0161: 0x9A, 0x203A: 0x9B,
        0x0153: 0x9C, 0x017E: 0x9E, 0x0178: 0x9F,
    ]

    private static let fallbacks: [UInt32: String] = [
        0x2265: ">=", 0x2264: "<=", 0x0394: "Delta", 0x2192: "->",
    ]

    /// The WinAnsi byte for `codePoint`, or nil when it has no byte.
    static func byte(for codePoint: UInt32) -> UInt8? {
        switch codePoint {
        case 0x20...0x7E, 0xA0...0xFF: return UInt8(codePoint)
        default: return extra[codePoint]
        }
    }

    static func encode(_ text: String) -> [UInt8] {
        var out: [UInt8] = []
        for scalar in text.unicodeScalars {
            if let byte = byte(for: scalar.value) {
                out.append(byte)
            } else {
                out.append(contentsOf: Array((fallbacks[scalar.value] ?? "?").utf8))
            }
        }
        return out
    }
}

/// Standard Helvetica advance widths (1000 units per em) for printable ASCII 0x20..0x7E.
private enum HelveticaWidths {
    static let regular: [Int] = [
        278, 278, 355, 556, 556, 889, 667, 191, 333, 333, 389, 584, 278, 333, 278, 278,
        556, 556, 556, 556, 556, 556, 556, 556, 556, 556, 278, 278, 584, 584, 584, 556,
        1015, 667, 667, 722, 722, 667, 611, 778, 722, 278, 500, 667, 556, 833, 722, 778,
        667, 778, 722, 667, 611, 722, 667, 944, 667, 667, 611, 278, 278, 278, 469, 556,
        333, 556, 556, 500, 556, 556, 278, 556, 556, 222, 222, 500, 222, 833, 556, 556,
        556, 556, 333, 500, 278, 556, 500, 722, 500, 500, 500, 334, 260, 334, 584,
    ]
    static let bold: [Int] = [
        278, 333, 474, 556, 556, 889, 722, 238, 333, 333, 389, 584, 278, 333, 278, 278,
        556, 556, 556, 556, 556, 556, 556, 556, 556, 556, 333, 333, 584, 584, 584, 611,
        975, 722, 722, 722, 722, 667, 611, 778, 722, 278, 556, 722, 611, 833, 722, 778,
        667, 778, 722, 667, 611, 722, 667, 944, 667, 667, 611, 333, 278, 333, 584, 556,
        333, 556, 611, 556, 611, 556, 333, 611, 611, 278, 278, 556, 278, 889, 611, 611,
        611, 611, 389, 556, 333, 611, 556, 778, 556, 556, 500, 389, 280, 389, 584,
    ]

    /// Widths of non-ASCII WinAnsi characters as (regular, bold); accented letters follow their base letter.
    static let special: [UInt32: (Int, Int)] = [
        0xDF: (611, 611), 0x20AC: (556, 556), 0x2013: (556, 556), 0x2014: (1000, 1000),
        0xB7: (278, 278), 0x201E: (333, 500), 0x201C: (333, 500),
        0x201D: (333, 500), 0x2018: (222, 278), 0x2019: (222, 278), 0x2022: (350, 350),
        0x2026: (1000, 1000), 0xC6: (1000, 1000), 0xE6: (889, 889), 0xD8: (778, 778),
        0xF8: (611, 611), 0xD7: (584, 584), 0xF7: (584, 584), 0xA0: (278, 278),
    ]

    static func width(_ codePoint: UInt32, bold isBold: Bool) -> Int {
        if (0x20...0x7E).contains(codePoint) { return (isBold ? bold : regular)[Int(codePoint - 0x20)] }
        if let pair = special[codePoint] { return isBold ? pair.1 : pair.0 }
        if let scalar = Unicode.Scalar(codePoint),
           let base = String(Character(scalar)).decomposedStringWithCanonicalMapping.unicodeScalars.first?.value,
           (0x20...0x7E).contains(base) {
            return width(base, bold: isBold)
        }
        return isBold ? 611 : 556
    }
}

/// What one page draws, as content-stream bytes.
private struct PageContent {
    var bytes: [UInt8] = []

    private mutating func put(_ s: String) { bytes.append(contentsOf: Array(s.utf8)) }

    private static func num(_ d: Double) -> String { ProtocolPDFWriter.num(d) }

    /// Draws `text` with its baseline starting at (`x`, `y`), in points from the bottom left.
    mutating func text(x: Double, y: Double, size: Double, _ text: String, bold: Bool = false) {
        put("BT /\(bold ? "F2" : "F1") \(Self.num(size)) Tf \(Self.num(x)) \(Self.num(y)) Td (")
        for byte in WinAnsi.encode(text) {
            if byte == UInt8(ascii: "(") || byte == UInt8(ascii: ")") || byte == UInt8(ascii: "\\") {
                bytes.append(UInt8(ascii: "\\"))
            }
            bytes.append(byte)
        }
        put(") Tj ET\n")
    }

    /// Draws image XObject `name` into the box (`x`, `y`) – (`x + w`, `y + h`).
    mutating func image(_ name: String, x: Double, y: Double, w: Double, h: Double) {
        put("q \(Self.num(w)) 0 0 \(Self.num(h)) \(Self.num(x)) \(Self.num(y)) cm /\(name) Do Q\n")
    }

    mutating func rect(x: Double, y: Double, w: Double, h: Double, lineWidth: Double = 0.5) {
        put("\(Self.num(lineWidth)) w \(Self.num(x)) \(Self.num(y)) \(Self.num(w)) \(Self.num(h)) re S\n")
    }

    /// Strokes the open path through `points` (`m`, then `l` for each further point).
    mutating func polyline(_ points: [(Double, Double)], lineWidth: Double = 1.0) {
        guard let first = points.first else { return }
        let pts = points.count == 1 ? [first, first] : points
        put("1 J 1 j \(Self.num(lineWidth)) w\n")
        put("\(Self.num(pts[0].0)) \(Self.num(pts[0].1)) m\n")
        for p in pts.dropFirst() { put("\(Self.num(p.0)) \(Self.num(p.1)) l\n") }
        put("S\n")
    }
}

/// Lays a `ProtocolDocument` out on A4 pages and writes a deterministic PDF 1.4: Helvetica (`F1`) and
/// Helvetica-Bold (`F2`), WinAnsi, uncompressed streams, vector signature strokes, `/ID` derived from the
/// content hash. Port of Android `protocol/ProtocolPdf.kt` and `PdfWriter.kt`. `UIGraphicsPDFRenderer` embeds
/// random ids and dates and is not used (D21).
enum ProtocolPDFWriter {
    private static let pageH = 842.0
    private static let margin = 56.0
    private static let contentW = 595.0 - 2 * margin
    private static let bottom = 64.0
    private static let signatureW = 240.0
    private static let signatureH = 80.0
    /// docs/ux-review-4.md UX4-C (approved by the user on 30.12.2026; a lawyer should read it before launch).
    static let recordNote = String(localized: "Dieses Protokoll dokumentiert die gemeinsame Pr\u{FC}fung. Es ist keine Abnahmeerkl\u{E4}rung.")
    private static let noSignatureNote = String(localized: "(keine Unterschrift auf diesem Ger\u{E4}t erfasst)")

    private static let photoW = 114.0
    private static let photoGap = 9.0
    private static let photosPerPoint = 4

    private struct Layout {
        let header: String
        var pages: [PageContent]
        var y = pageH - 84
        /// The SHA-256 of each drawn image, in the order of their names `Im1`, `Im2`, …
        var imageOrder: [String] = []

        init(header: String) {
            self.header = header
            pages = [Layout.newPage(header)]
        }

        private static func newPage(_ header: String) -> PageContent {
            var page = PageContent()
            page.text(x: margin, y: pageH - 40, size: 8, header)
            return page
        }

        mutating func ensure(_ height: Double) {
            if y - height < bottom {
                pages.append(Layout.newPage(header))
                y = pageH - 84
            }
        }

        mutating func text(_ text: String, size: Double, bold: Bool = false, x: Double = margin, gapAfter: Double = 0) {
            for line in wrap(text, size: size, bold: bold, maxWidth: contentW - (x - margin)) {
                ensure(size * 1.35)
                y -= size * 1.35
                pages[pages.count - 1].text(x: x, y: y, size: size, line, bold: bold)
            }
            y -= gapAfter
        }

        /// docs/eigene-pruefpunkte.md: bold title and result, the wrapped text, then up to 4 photos in a row (114 pt
        /// wide, aspect kept); photos without an image are left out.
        mutating func ownPoint(_ point: ProtocolOwnPoint, images: [String: ProtocolImage]) {
            text("\(point.title) \u{B7} \(point.result)", size: 11, bold: true)
            if !point.text.isEmpty { text(point.text, size: 11) }
            photos(point.photos, images: images)
            y -= 10
        }

        /// Up to 4 photos in a row (114 pt wide, aspect kept); keys without an image are left out.
        mutating func photos(_ keys: [String], images: [String: ProtocolImage]) {
            let shown = keys.filter { images[$0] != nil }.prefix(photosPerPoint)
            if !shown.isEmpty {
                let sizes = shown.map { sha -> (String, Double) in
                    let image = images[sha]!
                    return (sha, photoW * Double(image.height) / Double(max(image.width, 1)))
                }
                let rowH = sizes.map(\.1).max() ?? 0
                y -= 4
                ensure(rowH)
                for (index, (sha, h)) in sizes.enumerated() {
                    if !imageOrder.contains(sha) { imageOrder.append(sha) }
                    let name = "Im\((imageOrder.firstIndex(of: sha) ?? 0) + 1)"
                    pages[pages.count - 1].image(
                        name, x: margin + Double(index) * (photoW + photoGap), y: y - h, w: photoW, h: h)
                }
                y -= rowH
            }
        }

        mutating func signature(_ block: SignatureBlock) {
            let strokes = block.strokes
            ensure(strokes != nil ? signatureH + 70 : 70)
            text(block.label, size: 11, bold: true)
            text(block.name, size: 11)
            if let signedAt = block.signedAt { text(String(localized: "Unterschrieben: \(signedAt)"), size: 11) }
            guard let strokes else {
                text(noSignatureNote, size: 9, gapAfter: 12)
                return
            }
            y -= 6
            let top = y
            let low = top - signatureH
            pages[pages.count - 1].rect(x: margin, y: low, w: signatureW, h: signatureH, lineWidth: 0.5)
            if strokes.w > 0 && strokes.h > 0 {
                let scale = min(signatureW / strokes.w, signatureH / strokes.h)
                let offX = margin + (signatureW - strokes.w * scale) / 2
                let offY = top - (signatureH - strokes.h * scale) / 2
                for stroke in strokes.strokes {
                    var points: [(Double, Double)] = []
                    var i = 0
                    while i + 1 < stroke.count {
                        points.append((offX + stroke[i] * scale, offY - stroke[i + 1] * scale))
                        i += 2
                    }
                    pages[pages.count - 1].polyline(points, lineWidth: 1.0)
                }
            }
            y = low - 18
        }
    }

    /// The whole PDF. `contentSha256` seeds the trailer `/ID` and is printed in every page footer, so equal
    /// input gives equal bytes. A document without an owner signature still renders; the exporter refuses it.
    static func render(_ doc: ProtocolDocument, contentSha256: String, images: [String: ProtocolImage] = [:]) -> Data {
        var layout = Layout(header: "\(doc.title) \u{B7} \(doc.createdLocal)")
        layout.text(doc.title, size: 18, bold: true, gapAfter: 6)
        layout.text(String(localized: "Projekt: \(doc.address)"), size: 11)
        layout.text(String(localized: "Gewerk: \(doc.tradeName)"), size: 11)
        layout.text(String(localized: "Erstellt: \(doc.createdLocal)"), size: 11, gapAfter: 12)

        if !doc.stats.isEmpty {
            for stat in doc.stats { layout.text(stat, size: 11) }
            layout.y -= 12
        }
        if !doc.defects.isEmpty {
            layout.text(String(localized: "M\u{E4}ngel"), size: 13, bold: true, gapAfter: 2)
            for defect in doc.defects { layout.text("\u{2013} \(defect)", size: 11, x: margin + 8) }
            layout.y -= 12
        }
        // docs/ux-review-2-messschritte.md MS-D1: each measured value with its step.
        if !doc.measurements.isEmpty {
            layout.text(String(localized: "Messwerte"), size: 13, bold: true, gapAfter: 2)
            for item in doc.measurements { layout.text("\u{2013} \(item.step): \(item.value)", size: 11, x: margin + 8) }
            layout.y -= 12
        }
        if !doc.ownPoints.isEmpty {
            layout.text(String(localized: "Eigene Pr\u{FC}fpunkte"), size: 13, bold: true, gapAfter: 2)
            for point in doc.ownPoints { layout.ownPoint(point, images: images) }
            layout.y -= 2
        }
        if let reservation = doc.reservation,
           !reservation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            layout.text(String(localized: "Vorbehalt"), size: 13, bold: true, gapAfter: 2)
            layout.text(reservation, size: 11, gapAfter: 12)
        }
        // docs/ux-review-4.md UX4-C: the note right before the signatures (only in newly made protocols).
        layout.text(recordNote, size: 11, gapAfter: 12)
        for block in doc.signatures { layout.signature(block) }

        let total = layout.pages.count
        var pages = layout.pages
        for index in pages.indices {
            pages[index].text(
                x: margin, y: 32, size: 8, String(localized: "Seite \(index + 1)/\(total) \u{B7} SHA-256 Inhalt: \(contentSha256)"))
        }
        return file(
            pages: pages.map(\.bytes), images: layout.imageOrder.compactMap { images[$0] }, title: doc.title,
            createdAt: doc.createdAt, id: contentSha256)
    }

    /// docs/ux-review-3.md UX3-2: the report „Behobene Mängel“ of one trade, laid out like the protocol (A4, Helvetica, page
    /// numbers) without a signature, checksum or any statement on the acceptance. `images` are keyed by photo id.
    static func resolvedReport(_ report: ResolvedReport, images: [String: ProtocolImage] = [:]) -> Data {
        var layout = Layout(header: "\(report.title) \u{B7} \(report.tradeName)")
        layout.text(report.title, size: 18, bold: true, gapAfter: 6)
        layout.text(report.subtitle, size: 11)
        layout.text(report.created, size: 11, gapAfter: 12)
        for item in report.items {
            layout.text(item.title, size: 11, bold: true)
            if !item.line.isEmpty { layout.text(item.line, size: 11) }
            if let reported = item.reported { layout.text(reported, size: 11) }
            layout.text(item.resolved, size: 11)
            if let photo = item.photo { layout.photos([photo], images: images) }
            layout.y -= 10
        }
        let total = layout.pages.count
        var pages = layout.pages
        for index in pages.indices {
            pages[index].text(x: margin, y: 32, size: 8, String(localized: "Seite \(index + 1)/\(total)"))
        }
        let digest = SHA256.hash(data: Data("\(report)".utf8)).map { String(format: "%02x", $0) }.joined()
        return file(
            pages: pages.map(\.bytes), images: layout.imageOrder.compactMap { images[$0] }, title: report.title,
            createdAt: report.createdAt, id: digest)
    }

    /// docs/ux-review-2-scannen.md SC-5: one page per image, A4 wide (595 pt) and as high as the image's aspect ratio.
    static func imageDocument(_ images: [ProtocolImage], title: String) -> Data {
        let boxes = images.map { (595.0, (595 * Double($0.height) / Double(max($0.width, 1)) * 100).rounded() / 100) }
        let pages = boxes.enumerated().map { i, box in
            Array("q 595 0 0 \(num(box.1)) 0 0 cm /Im\(i + 1) Do Q\n".utf8)
        }
        return file(pages: pages, images: images, title: title, createdAt: "", id: UUID().uuidString, boxes: boxes)
    }

    private static func file(
        pages: [[UInt8]], images: [ProtocolImage] = [], title: String, createdAt: String, id: String,
        boxes: [(Double, Double)]? = nil
    ) -> Data {
        var out: [UInt8] = []
        var offsets: [Int] = []
        func ascii(_ s: String) { out.append(contentsOf: Array(s.utf8)) }
        func obj(_ n: Int, _ body: () -> Void) {
            offsets.append(out.count)
            ascii("\(n) 0 obj\n")
            body()
            ascii("endobj\n")
        }

        ascii("%PDF-1.4\n")
        out.append(contentsOf: [UInt8(ascii: "%"), 0xE2, 0xE3, 0xCF, 0xD3, UInt8(ascii: "\n")])
        let firstPage = 6
        obj(1) { ascii("<< /Type /Catalog /Pages 2 0 R >>\n") }
        obj(2) {
            let kids = pages.indices.map { "\(firstPage + $0 * 2) 0 R" }.joined(separator: " ")
            ascii("<< /Type /Pages /Kids [\(kids)] /Count \(pages.count) >>\n")
        }
        obj(3) { ascii("<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>\n") }
        obj(4) { ascii("<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>\n") }
        obj(5) {
            ascii("<< /Title \(hexString(title))")
            if let date = pdfDate(createdAt) { ascii(" /CreationDate (\(date))") }
            ascii(" /Producer (Baupilot) >>\n")
        }
        // Images follow the pages; every page lists all of them (only the protocol's few own-point photos).
        let firstImage = firstPage + pages.count * 2
        let xObjects = images.isEmpty ? "" : " /XObject << " + images.indices.map {
            "/Im\($0 + 1) \(firstImage + $0) 0 R"
        }.joined(separator: " ") + " >>"
        for (i, content) in pages.enumerated() {
            let pageNo = firstPage + i * 2
            obj(pageNo) {
                ascii(
                    "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 \(boxes.map { num($0[i].0) + " " + num($0[i].1) } ?? "595 842")] " +
                    "/Resources << /Font << /F1 3 0 R /F2 4 0 R >>\(xObjects) >> /Contents \(pageNo + 1) 0 R >>\n")
            }
            obj(pageNo + 1) {
                ascii("<< /Length \(content.count) >>\nstream\n")
                out.append(contentsOf: content)
                ascii("endstream\n")
            }
        }

        for (i, image) in images.enumerated() {
            obj(firstImage + i) {
                ascii(
                    "<< /Type /XObject /Subtype /Image /Width \(image.width) /Height \(image.height) " +
                    "/ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode /Length \(image.jpeg.count) >>\nstream\n")
                out.append(contentsOf: [UInt8](image.jpeg))
                ascii("\nendstream\n")
            }
        }

        let xref = out.count
        ascii("xref\n0 \(offsets.count + 1)\n")
        ascii("0000000000 65535 f \n")
        for offset in offsets {
            let digits = String(offset)
            ascii(String(repeating: "0", count: max(0, 10 - digits.count)) + digits + " 00000 n \n")
        }
        let idHex = SHA256.hash(data: Data(id.utf8)).prefix(16).map { String(format: "%02x", $0) }.joined()
        ascii("trailer\n<< /Size \(offsets.count + 1) /Root 1 0 R /Info 5 0 R /ID [<\(idHex)> <\(idHex)>] >>\n")
        ascii("startxref\n\(xref)\n%%EOF\n")
        return Data(out)
    }

    /// `D:yyyyMMddHHmmssZ` in UTC for an ISO-8601 instant; nil when it does not parse.
    private static func pdfDate(_ iso: String) -> String? {
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let date = plain.date(from: iso) ?? fractional.date(from: iso) else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        func two(_ v: Int?) -> String { String(format: "%02d", v ?? 0) }
        return "D:" + String(format: "%04d", c.year ?? 0) + two(c.month) + two(c.day) + two(c.hour) + two(c.minute)
            + two(c.second) + "Z"
    }

    /// UTF-16BE hex string with BOM, the PDF text-string form for non-ASCII.
    private static func hexString(_ s: String) -> String {
        "<FEFF" + s.utf16.map { String(format: "%04X", $0) }.joined() + ">"
    }

    /// At most 2 decimals, no trailing zeros, always `.` as separator.
    static func num(_ d: Double) -> String {
        var s = String(format: "%.2f", locale: nil, d)
        if s.contains(".") {
            while s.hasSuffix("0") { s.removeLast() }
            if s.hasSuffix(".") { s.removeLast() }
        }
        return s == "-0" ? "0" : s
    }

    /// Width of `text` in points at `size`.
    static func textWidth(_ text: String, size: Double, bold: Bool) -> Double {
        var units = 0
        for scalar in text.unicodeScalars {
            if WinAnsi.byte(for: scalar.value) != nil {
                units += HelveticaWidths.width(scalar.value, bold: bold)
            } else {
                units += WinAnsi.encode(String(scalar)).reduce(0) { $0 + HelveticaWidths.width(UInt32($1), bold: bold) }
            }
        }
        return Double(units) * size / 1000
    }

    /// Greedy line breaking of `text` into lines no wider than `maxWidth`; honours `\n`.
    static func wrap(_ text: String, size: Double, bold: Bool, maxWidth: Double) -> [String] {
        var lines: [String] = []
        for paragraph in text.unicodeScalars.split(separator: "\n", omittingEmptySubsequences: false) {
            var line = ""
            for word in paragraph.split(separator: " ").map({ String(String.UnicodeScalarView($0)) }) {
                let candidate = line.isEmpty ? word : "\(line) \(word)"
                if line.isEmpty || textWidth(candidate, size: size, bold: bold) <= maxWidth {
                    line = candidate
                } else {
                    lines.append(line)
                    line = word
                }
            }
            lines.append(line)
        }
        return lines
    }
}
