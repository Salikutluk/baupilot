import XCTest
@testable import Baupilot

final class CanonicalJSONTests: XCTestCase {
    func testAndroidProtocolVector() {
        let value = WireJSON.object([
            "b": .string("a\"b\\c\nd\u{1}é"),
            "a": .array([.int(1), .null, .bool(true), .double(1.5)]),
            "c": .object(["z": .int(0), "y": .string("x")]),
        ])
        XCTAssertEqual(
            CanonicalJSON.encode(value),
            "{\"a\":[1,null,true,1.5],\"b\":\"a\\\"b\\\\c\\nd\\u0001é\",\"c\":{\"y\":\"x\",\"z\":0}}"
        )
    }

    func testKeysSortByUTF16CodeUnits() {
        // é (U+00E9) sorts after z (U+007A).
        XCTAssertEqual(
            CanonicalJSON.encode(.object(["é": .int(1), "z": .int(2)])),
            "{\"z\":2,\"é\":1}"
        )
        // U+1F600 is the surrogate pair D83D DE00, which sorts before U+FF61,
        // although its scalar value is larger.
        XCTAssertEqual(
            CanonicalJSON.encode(.object(["\u{FF61}": .int(1), "\u{1F600}": .int(2)])),
            "{\"\u{1F600}\":2,\"\u{FF61}\":1}"
        )
    }

    func testIntAndDoubleStayApart() throws {
        XCTAssertEqual(CanonicalJSON.encode(.int(2)), "2")
        XCTAssertEqual(CanonicalJSON.encode(.double(2)), "2.0")
        XCTAssertEqual(CanonicalJSON.encode(.int(-9_223_372_036_854_775_808)), "-9223372036854775808")
        let parsed = try WireJSON(data: Data("[2,2.0]".utf8))
        XCTAssertEqual(parsed, .array([.int(2), .double(2)]))
        XCTAssertEqual(CanonicalJSON.encode(parsed), "[2,2.0]")
    }

    func testDoublesPrintLikeJVM() {
        let cases: [(Double, String)] = [
            (240, "240.0"), (12.3, "12.3"), (-0.0, "-0.0"), (0, "0.0"),
            (0.001, "0.001"), (9_999_999, "9999999.0"),
            (1e7, "1.0E7"), (1.5e7, "1.5E7"), (12_345_678, "1.2345678E7"),
            (1e-4, "1.0E-4"), (-2.5e-5, "-2.5E-5"), (1e22, "1.0E22"), (1.7976931348623157e308, "1.7976931348623157E308"),
        ]
        for (value, expected) in cases {
            XCTAssertEqual(CanonicalJSON.encode(.double(value)), expected, "\(value)")
        }
    }

    func testSlashAndNonAsciiStayRaw() {
        XCTAssertEqual(CanonicalJSON.encode(.string("a/b\u{7F}€")), "\"a/b\u{7F}€\"")
    }

    func testControlCharacterEscapes() {
        XCTAssertEqual(
            CanonicalJSON.encode(.string("\u{8}\u{C}\n\r\t\u{1F}\u{0}")),
            "\"\\b\\f\\n\\r\\t\\u001f\\u0000\""
        )
    }

    func testEmptyContainersAndScalars() {
        XCTAssertEqual(CanonicalJSON.encode(.object([:])), "{}")
        XCTAssertEqual(CanonicalJSON.encode(.array([])), "[]")
        XCTAssertEqual(CanonicalJSON.encode(.bool(false)), "false")
        XCTAssertEqual(CanonicalJSON.encode(.null), "null")
    }
}
