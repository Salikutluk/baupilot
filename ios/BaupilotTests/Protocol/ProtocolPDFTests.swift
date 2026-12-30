import CryptoKit
import XCTest
@testable import Baupilot

final class ProtocolPDFTests: XCTestCase {
    private let owner = SignatureBlock(
        role: "owner", name: "Familie Berger", label: "Bauherr", strokes: StrokesDTO(
            w: 100, h: 40, strokes: [[0, 0, 50, 20, 100, 40], [10, 10]]),
        signedAt: "26.11.2026 10:15")
    private let craftsman = SignatureBlock(
        role: "craftsman", name: "Max Mustermann", label: "Handwerker", strokes: nil, signedAt: nil)

    private func doc(defectCount: Int = 2, title: String = "Abnahmeprotokoll Elektro",
                     signatures: [SignatureBlock]? = nil) -> ProtocolDocument {
        ProtocolDocument(
            protocolId: "p1", projectId: "pr1", address: "Hauptstr. 1 (Haus)", tradeId: "t1", tradeName: "Elektro",
            title: title, stats: ["12 Punkte geprüft", "≥ 3 Mängel · Δ 2"],
            defects: (1...defectCount).map {
                "Mangel \($0): Steckdose im Flur sitzt schief und ist nicht bündig"
            },
            reservation: "Vorbehalt: 500 € bis zur Nachbesserung", signatures: signatures ?? [owner, craftsman],
            createdAt: "2026-11-26T09:30:00Z", createdLocal: "26.11.2026 10:30")
    }

    private func sha(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private func contentSha(_ d: ProtocolDocument) -> String {
        sha(Data(CanonicalJSON.encode(d.wire()).utf8))
    }

    private func render(_ d: ProtocolDocument? = nil) -> Data {
        let d = d ?? doc()
        return ProtocolPDFWriter.render(d, contentSha256: contentSha(d))
    }

    private func latin1(_ data: Data) -> String { String(data: data, encoding: .isoLatin1)! }

    private func matches(_ pattern: String, in text: String) -> Bool {
        text.range(of: pattern, options: .regularExpression) != nil
    }

    func testCanonicalVectorSortsKeysAndEscapes() {
        let value = WireJSON.object([
            "b": .string("a\"b\\c\nd\u{1}é"),
            "a": .array([.int(1), .null, .bool(true), .double(1.5)]),
            "c": .object(["z": .int(0), "y": .string("x")]),
        ])
        XCTAssertEqual(CanonicalJSON.encode(value),
                       "{\"a\":[1,null,true,1.5],\"b\":\"a\\\"b\\\\c\\nd\\u0001é\",\"c\":{\"y\":\"x\",\"z\":0}}")
    }

    func testDocumentWireWritesEveryKeyNullsIncluded() {
        let d = doc().with(reservation: nil, signatures: [craftsman])
        let json = CanonicalJSON.encode(d.wire())
        XCTAssertEqual(
            json,
            "{\"address\":\"Hauptstr. 1 (Haus)\",\"createdAt\":\"2026-11-26T09:30:00Z\"," +
            "\"createdLocal\":\"26.11.2026 10:30\"," +
            "\"defects\":[\"Mangel 1: Steckdose im Flur sitzt schief und ist nicht bündig\"," +
            "\"Mangel 2: Steckdose im Flur sitzt schief und ist nicht bündig\"],\"projectId\":\"pr1\"," +
            "\"protocolId\":\"p1\",\"reservation\":null," +
            "\"signatures\":[{\"label\":\"Handwerker\",\"name\":\"Max Mustermann\",\"role\":\"craftsman\"," +
            "\"signedAt\":null,\"strokes\":null}],\"stats\":[\"12 Punkte geprüft\",\"≥ 3 Mängel · Δ 2\"]," +
            "\"title\":\"Abnahmeprotokoll Elektro\",\"tradeId\":\"t1\",\"tradeName\":\"Elektro\"}")
        XCTAssertTrue(CanonicalJSON.encode(owner.wire()).contains("\"strokes\":{\"h\":40.0,\"strokes\":[[0.0,0.0,50.0,20.0,100.0,40.0],[10.0,10.0]],\"w\":100.0}"))
    }

    func testContentHashMatchesIndependentDigest() {
        let d = doc()
        let json = CanonicalJSON.encode(d.wire())
        XCTAssertTrue(json.hasPrefix("{\"address\":"))
        XCTAssertFalse(json.contains(" \"") || json.contains("\n"))
        let expected = sha(Data(json.utf8))
        XCTAssertEqual(expected.count, 64)
        XCTAssertEqual(contentSha(d), expected)
    }

    func testWinAnsiMapsGermanAndFallbacks() {
        let expected: [(String, UInt8)] = [
            ("ä", 0xE4), ("ö", 0xF6), ("ü", 0xFC), ("ß", 0xDF), ("€", 0x80), ("–", 0x96), ("·", 0xB7),
            ("„", 0x84), ("“", 0x93),
        ]
        for (text, byte) in expected { XCTAssertEqual(WinAnsi.encode(text), [byte], text) }
        XCTAssertEqual(WinAnsi.encode("≥"), Array(">=".utf8))
        XCTAssertEqual(WinAnsi.encode("≤"), Array("<=".utf8))
        XCTAssertEqual(WinAnsi.encode("Δ"), Array("Delta".utf8))
        XCTAssertEqual(WinAnsi.encode("→"), Array("->".utf8))
        XCTAssertEqual(WinAnsi.encode("字"), Array("?".utf8))
        XCTAssertEqual(WinAnsi.encode("😀"), Array("?".utf8))
    }

    func testPDFHasValidXrefAndTrailer() throws {
        let text = latin1(render())
        XCTAssertTrue(text.hasPrefix("%PDF-1.4"))
        XCTAssertTrue(text.hasSuffix("%%EOF\n"))
        let tail = try XCTUnwrap(text.range(of: #"startxref\n(\d+)\n%%EOF\n$"#, options: .regularExpression))
        let startxref = try XCTUnwrap(Int(text[tail].split(separator: "\n")[1]))
        let bytes = Array(text.unicodeScalars)
        let fromXref = String(String.UnicodeScalarView(bytes[startxref...]))
        XCTAssertTrue(fromXref.hasPrefix("xref\n"))
        let lines = fromXref.components(separatedBy: "\n")
        let count = try XCTUnwrap(Int(lines[1].split(separator: " ")[1]))
        XCTAssertEqual(lines[2], "0000000000 65535 f ")
        for n in 1..<count {
            let entry = lines[2 + n]
            XCTAssertEqual(entry.count, 19)
            XCTAssertTrue(entry.hasSuffix(" 00000 n "))
            let offset = try XCTUnwrap(Int(entry.prefix(10)))
            let object = String(String.UnicodeScalarView(bytes[offset...]))
            XCTAssertTrue(object.hasPrefix("\(n) 0 obj\n"), "object \(n)")
        }
        XCTAssertTrue(text.contains("/Size \(count)"))
        XCTAssertTrue(text.contains("/CreationDate (D:20261126093000Z)"))
        XCTAssertTrue(text.contains("/Title <FEFF"))
        let id = sha(Data(contentSha(doc()).utf8)).prefix(32)
        XCTAssertTrue(text.contains("/ID [<\(id)> <\(id)>]"))
    }

    func testPDFContainsTitleTimestampAndHashOnEveryPage() throws {
        let d = doc(defectCount: 60)
        let hash = contentSha(d)
        let text = latin1(ProtocolPDFWriter.render(d, contentSha256: hash))
        let pageCount = text.components(separatedBy: "/Type /Page /").count - 1
        XCTAssertGreaterThanOrEqual(pageCount, 2)
        XCTAssertTrue(text.contains("/Count \(pageCount)"))
        let streams = text.components(separatedBy: ">>\nstream\n").dropFirst().map { $0.components(separatedBy: "endstream")[0] }
        XCTAssertEqual(streams.count, pageCount)
        for (i, stream) in streams.enumerated() {
            XCTAssertTrue(stream.contains("(Abnahmeprotokoll Elektro \u{B7} 26.11.2026 10:30)"))
            XCTAssertTrue(stream.contains("(Seite \(i + 1)/\(pageCount) \u{B7} SHA-256 Inhalt: \(hash))"))
        }
    }

    func testOwnerSignatureDrawnAsPaths() {
        let text = latin1(render())
        XCTAssertTrue(matches(#"\d+(\.\d+)? \d+(\.\d+)? m\n"#, in: text))
        XCTAssertTrue(matches(#"\d+(\.\d+)? \d+(\.\d+)? l\n"#, in: text))
        XCTAssertTrue(text.contains("0.5 w 56 "))
        XCTAssertTrue(text.contains(" 240 80 re S"))
        XCTAssertTrue(text.contains("(Unterschrieben: 26.11.2026 10:15)"))
    }

    func testCraftsmanTextOnly() {
        let text = latin1(render(doc(signatures: [craftsman])))
        XCTAssertTrue(text.contains("(Handwerker)"))
        XCTAssertTrue(text.contains("(Max Mustermann)"))
        XCTAssertTrue(text.contains("(\\(keine Unterschrift auf diesem Ger\u{E4}t erfasst\\))"))
        XCTAssertFalse(matches(#" m\n"#, in: text))
        XCTAssertFalse(matches(#" l\n"#, in: text))
        XCTAssertFalse(text.contains(" re S"))
    }

    /// docs/ux-review-4.md UX4-C: one 11 pt line right before the signatures, from one catalog string.
    func testTheRecordNoteStandsRightBeforeTheSignatures() throws {
        XCTAssertEqual(ProtocolPDFWriter.recordNote, "Dieses Protokoll dokumentiert die gemeinsame Prüfung. Es ist keine Abnahmeerklärung.")
        XCTAssertEqual(
            Bundle.main.localizedString(forKey: ProtocolPDFWriter.recordNote, value: "<missing>", table: nil), ProtocolPDFWriter.recordNote)
        let text = latin1(render())
        let line = "/F1 11 Tf 56 "
        let note = try XCTUnwrap(text.range(of: "(\(ProtocolPDFWriter.recordNote))"), "one line")
        XCTAssertTrue(text[text.index(note.lowerBound, offsetBy: -40)..<note.lowerBound].contains(line), "11 pt at the margin")
        let reservation = try XCTUnwrap(text.range(of: "(Vorbehalt: 500 € bis zur Nachbesserung)".replacingOccurrences(of: "€", with: "\u{80}")))
        let signer = try XCTUnwrap(text.range(of: "(Familie Berger)"))
        XCTAssertLessThan(reservation.upperBound, note.lowerBound)
        XCTAssertLessThan(note.upperBound, signer.lowerBound)
        XCTAssertEqual(text.components(separatedBy: ProtocolPDFWriter.recordNote).count, 2)
        // Not in „Behobene Mängel“.
        let report = ResolvedReport.make(tradeId: "tiles", tradeName: "Fliesen", address: "", rows: [], now: Date())
        XCTAssertFalse(latin1(ProtocolPDFWriter.resolvedReport(report)).contains("Abnahmeerkl"))
    }

    func testBytesAreDeterministic() {
        XCTAssertEqual(render(), render())
        XCTAssertFalse(latin1(render()).contains("2026-11-26T"))
        XCTAssertNotEqual(render(), render(doc(title: "Anderer Titel")))
    }

    func testNumbersUseTwoDecimalsAndPosixSeparator() {
        XCTAssertEqual(ProtocolPDFWriter.num(12.3456), "12.35")
        XCTAssertEqual(ProtocolPDFWriter.num(-0.001), "0")
        XCTAssertEqual(ProtocolPDFWriter.num(5), "5")
        XCTAssertEqual(ProtocolPDFWriter.num(0.5), "0.5")
    }

    func testWrapBreaksGreedilyWithinWidth() {
        let sentence = "Dies ist ein längerer Satz der umbrochen werden muss"
        let lines = ProtocolPDFWriter.wrap(sentence, size: 11, bold: false, maxWidth: 100)
        XCTAssertGreaterThan(lines.count, 1)
        for line in lines { XCTAssertLessThanOrEqual(ProtocolPDFWriter.textWidth(line, size: 11, bold: false), 100) }
        XCTAssertEqual(lines.joined(separator: " "), sentence)
    }
}

private extension ProtocolDocument {
    func with(reservation: String?, signatures: [SignatureBlock]) -> ProtocolDocument {
        ProtocolDocument(
            protocolId: protocolId, projectId: projectId, address: address, tradeId: tradeId, tradeName: tradeName,
            title: title, stats: stats, defects: defects, reservation: reservation, signatures: signatures,
            createdAt: createdAt, createdLocal: createdLocal)
    }
}
