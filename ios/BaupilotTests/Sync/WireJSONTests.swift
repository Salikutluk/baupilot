import XCTest
@testable import Baupilot

final class WireJSONTests: XCTestCase {
    func testInitFromDataKeepsNumberKinds() throws {
        let value = try WireJSON(data: Data(#"{"i":7,"d":7.0,"f":1.5,"b":true,"n":null,"s":"x","e":1.0E7,"neg":-3}"#.utf8))
        XCTAssertEqual(value, .object([
            "i": .int(7), "d": .double(7), "f": .double(1.5), "b": .bool(true),
            "n": .null, "s": .string("x"), "e": .double(1e7), "neg": .int(-3),
        ]))
    }

    func testBoolIsNotAnInt() throws {
        XCTAssertEqual(try WireJSON(data: Data("[true,false,1,0]".utf8)), .array([.bool(true), .bool(false), .int(1), .int(0)]))
    }

    func testFragmentsAreAllowed() throws {
        XCTAssertEqual(try WireJSON(data: Data("42".utf8)), .int(42))
        XCTAssertEqual(try WireJSON(data: Data("\"hi\"".utf8)), .string("hi"))
    }

    func testInvalidDataThrows() {
        XCTAssertThrowsError(try WireJSON(data: Data("{".utf8)))
    }

    func testDataIsCanonicalAndRoundTrips() throws {
        let value = WireJSON.object([
            "z": .array([.int(1), .double(2), .null]), "a": .string("é/\n"), "m": .object(["k": .bool(true)]),
        ])
        let data = value.data()
        XCTAssertEqual(String(decoding: data, as: UTF8.self), CanonicalJSON.encode(value))
        XCTAssertEqual(try WireJSON(data: data), value)
    }

    func testCodableRoundTrip() throws {
        let value = WireJSON.object([
            "a": .array([.int(1), .double(1.5), .null, .bool(false), .string("x")]),
            "big": .int(9_007_199_254_740_993),
        ])
        let encoded = try JSONEncoder().encode(value)
        XCTAssertEqual(try JSONDecoder().decode(WireJSON.self, from: encoded), value)
    }

    func testCodableDecodesBoolBeforeNumber() throws {
        XCTAssertEqual(try JSONDecoder().decode(WireJSON.self, from: Data("[true,1]".utf8)), .array([.bool(true), .int(1)]))
    }
}
