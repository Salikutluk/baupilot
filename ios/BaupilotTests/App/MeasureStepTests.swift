import XCTest
@testable import Baupilot

/// docs/ux-review-2-messschritte.md MS-1–MS-6, MS-D1/D2 (Android: MeasureStepTest).
final class MeasureStepTests: XCTestCase {
    func testExactlyTheSevenMeasuredStepsHaveAMeasure() throws {
        let lists = try ProjectChecklists.bundled()
        let measured = lists.trades.flatMap { trade, checks in
            checks.flatMap { check in
                check.steps.enumerated().compactMap { index, step in step.measure.map { "\(trade)/\(check.id)/\(index + 1) \($0.kind.rawValue) \($0.unit)" } }
            }
        }.sorted()
        XCTAssertEqual(measured, [
            "plumbing/pressure/2 value bar", "plumbing/pressure/3 value bar", "plumbing/slope/1 value %",
            "screed/flatness/1 value mm", "screed/heating/2 days °C", "shell/dimensions/1 value mm", "shell/dimensions/2 value mm",
        ])
    }

    func testTheFormatCheck() {
        for (text, decimals, stored) in [("1,4", 1, "1.4"), ("1.4", 1, "1.4"), (" 12 ", 0, "12"), ("0", 0, "0"), ("1005", 0, "1005")] {
            XCTAssertEqual(MeasureInput.parse(text, decimals: decimals), .value(stored), text)
        }
        XCTAssertEqual(MeasureInput.parse("", decimals: 1), .empty)
        XCTAssertEqual(MeasureInput.parse("1,45", decimals: 1), .error("Höchstens 1 Nachkommastelle."))
        XCTAssertEqual(MeasureInput.parse("1,5", decimals: 0), .error("Bitte eine ganze Zahl eingeben."))
        for text in ["-1", "1,2,3", "abc", "1234567"] {
            XCTAssertEqual(MeasureInput.parse(text, decimals: 1), .error("Bitte eine Zahl eingeben."), text)
        }
    }

    func testValuesAreSetClearedAndSummarised() {
        let set = StoredMeasure.values(measured: "1.4", target: "1", unit: "%", before: .none)
        XCTAssertEqual(set, ["measured": .string("1.4"), "target": .string("1"), "unit": .string("%")])
        XCTAssertEqual(StoredMeasure.values(measured: nil, target: nil, unit: "%", before: .none), [:])
        let before = StoredMeasure(set)
        XCTAssertEqual(StoredMeasure.values(measured: nil, target: nil, unit: "%", before: before),
                       ["measured": .null, "target": .null, "unit": .null])
        XCTAssertEqual(before.summary("%"), "1,4 %")
        XCTAssertEqual(before.protocolText("%"), "1,4 % · Soll 1 %")
        let days = StoredMeasure(["days": .object(["2": .int(24), "1": .int(25), "3": .int(25)])])
        XCTAssertEqual(days.summary("°C"), "3 Tage")
        XCTAssertEqual(days.protocolText("°C"), "Tag 1: 25 °C · Tag 2: 24 °C · Tag 3: 25 °C")
        XCTAssertNil(StoredMeasure.none.summary("%"))
    }

    func testAProtocolShowsItsMeasurementsAndOneWithoutKeepsItsContent() {
        var doc = ProtocolDocument(
            protocolId: "p1", projectId: "pr1", address: "Weg 1", tradeId: "plumbing", tradeName: "Sanitär & Heizung",
            title: "Abnahmeprotokoll", stats: [], defects: [], reservation: nil, signatures: [],
            createdAt: "2026-12-28T09:30:00Z", createdLocal: "28.12.2026 10:30")
        let plain = CanonicalJSON.encode(doc.wire())
        XCTAssertFalse(plain.contains("measurements"))
        doc.measurements = [ProtocolMeasurement(step: "Gefälle Abwasser · Gefälle jeder Leitung messen", value: "1,4 % · Soll 1 %")]
        XCTAssertTrue(CanonicalJSON.encode(doc.wire()).contains("\"measurements\":[{\"step\""))
        let pdf = String(data: ProtocolPDFWriter.render(doc, contentSha256: "x"), encoding: .isoLatin1) ?? ""
        XCTAssertTrue(pdf.contains("(Messwerte)"))
        XCTAssertTrue(pdf.contains("\u{96} Gefälle Abwasser \u{B7} Gefälle jeder Leitung messen: 1,4 % \u{B7} Soll 1 %"))
    }
}
