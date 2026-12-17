import CoreGraphics
import Foundation
import PDFKit
import Vision

/// The text of an imported PDF, on the device: the PDF's own text layer, and for a scanned page (no text layer) text
/// recognition on the rendered page. Only the first two pages and the last one are read: the firm stands at the top,
/// the total at the end. Rows are rebuilt from the recognised lines' positions, so a label and its amount in two
/// columns end up on one line, as `OfferTextReader` expects.
enum DocumentTextExtractor {
    static func text(of data: Data) async -> String {
        await Task.detached(priority: .userInitiated) { extract(data) }.value
    }

    private static func extract(_ data: Data) -> String {
        guard let document = PDFDocument(data: data), document.pageCount > 0 else { return "" }
        let count = document.pageCount
        let indexes = Array(Set([0, 1, count - 1].filter { $0 >= 0 && $0 < count })).sorted()
        return indexes.compactMap { document.page(at: $0) }.map { page in
            let own = page.string ?? ""
            return own.trimmingCharacters(in: .whitespacesAndNewlines).count >= 20 ? own : recognise(page)
        }.joined(separator: "\n")
    }

    private static func recognise(_ page: PDFPage) -> String {
        let bounds = page.bounds(for: .mediaBox)
        let scale = 2000 / max(bounds.width, bounds.height, 1)
        let size = CGSize(width: bounds.width * scale, height: bounds.height * scale)
        let image = page.thumbnail(of: size, for: .mediaBox)
        guard let cgImage = image.cgImage else { return "" }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["de-DE"]
        request.usesLanguageCorrection = false
        do {
            try VNImageRequestHandler(cgImage: cgImage).perform([request])
        } catch {
            return ""
        }
        let lines = (request.results ?? []).compactMap { observation -> TextLine? in
            guard let text = observation.topCandidates(1).first?.string else { return nil }
            let box = observation.boundingBox // normalised, origin bottom left
            return TextLine(text: text, top: 1 - box.maxY, bottom: 1 - box.minY, left: box.minX)
        }
        return TextLine.rows(lines)
    }
}

/// One recognised line with its box (top-down coordinates of any unit).
struct TextLine: Equatable {
    let text: String
    let top: Double
    let bottom: Double
    let left: Double

    /// Lines whose vertical centres lie within half a line height of a row's first line join that row, left to right.
    static func rows(_ lines: [TextLine]) -> String {
        var rows: [[TextLine]] = []
        for line in lines.sorted(by: { ($0.top + $0.bottom) < ($1.top + $1.bottom) }) {
            let centre = (line.top + line.bottom) / 2
            if let first = rows.last?.first,
               abs(centre - (first.top + first.bottom) / 2) <= max(first.bottom - first.top, line.bottom - line.top) / 2 {
                rows[rows.count - 1].append(line)
            } else {
                rows.append([line])
            }
        }
        return rows.map { $0.sorted { $0.left < $1.left }.map(\.text).joined(separator: "  ") }.joined(separator: "\n")
    }
}
