import CoreGraphics
import Foundation
import PDFKit
import Vision

/// The text of an imported PDF, on the device (docs/angebot-auslesen.md): every page's own text layer (as printed
/// rows), plus text recognition on the rendered first page (letterheads are often an image) and on scanned pages among
/// the first two and the last three. Rows are rebuilt from the recognised lines' positions, so a label and its amount in two columns
/// end up on one line, as `OfferTextReader` expects. Pages are separated by `OfferTextReader.pageBreak`.
enum DocumentTextExtractor {
    static func text(of data: Data) async -> String {
        await Task.detached(priority: .userInitiated) { extract(data) }.value
    }

    private static func extract(_ data: Data) -> String {
        guard let document = PDFDocument(data: data), document.pageCount > 0 else { return "" }
        let count = document.pageCount
        let scanned: Set<Int> = [1, count - 3, count - 2, count - 1]
        let indexes = Set(0..<min(count, maxPages)).union(scanned.filter { $0 >= 0 && $0 < count }).sorted()
        return indexes.compactMap { index -> String? in
            guard let page = document.page(at: index) else { return nil }
            let own = layoutText(page)
            let hasText = own.trimmingCharacters(in: .whitespacesAndNewlines).count >= 20
            if index == 0 { return hasText ? own + "\n" + recognise(page) : recognise(page) }
            return hasText ? own : scanned.contains(index) ? recognise(page) : ""
        }.joined(separator: String(OfferTextReader.pageBreak))
    }

    /// Text layers read from the start; the last three pages are always read.
    private static let maxPages = 40

    /// The page's own text as printed rows: `page.string` follows the PDF's drawing order, which can list a table's
    /// labels before all of its amounts („Summe Netto … Summe Brutto“ then „30.000,00 … 35.700,00“).
    private static func layoutText(_ page: PDFPage) -> String {
        let bounds = page.bounds(for: .mediaBox)
        guard let selection = page.selection(for: bounds) else { return "" }
        let lines = selection.selectionsByLine().compactMap { line -> TextLine? in
            guard let text = line.string?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
            let box = line.bounds(for: page) // PDF space, origin bottom left
            return TextLine(text: text, top: bounds.maxY - box.maxY, bottom: bounds.maxY - box.minY, left: box.minX)
        }
        return TextLine.rows(lines)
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
