import XCTest
@testable import Baupilot

final class OfferAnalysisTests: XCTestCase {
    private let stored = """
    {"offerIds":["of_a","of_b","of_c"],"rows":[{"label":"Dicke","values":["65 mm","50 mm","60 mm"]},
    {"label":"kaputt","values":["x"]}],"differences":["Hahn heizt auf."],"watch":[{"firm":"Wagner","text":"Bedarfsposition"}]}
    """

    func testPicksTheColumnsOfTheShownOffers() throws {
        let result = try XCTUnwrap(OfferAnalysis.comparison(stored, ["of_c", "of_a"]))
        XCTAssertEqual(result.rows, [OfferAnalysis.Row(label: "Dicke", values: ["60 mm", "65 mm"])])
        XCTAssertEqual(result.note, "\n\n• Hahn heizt auf.\n\nDarauf achten:\n• Wagner: Bedarfsposition\n\n" + OfferAnalysis.disclaimer)
    }

    func testNothingWithoutAUsableComparison() {
        XCTAssertNil(OfferAnalysis.comparison(nil, ["of_a", "of_b"]))
        XCTAssertNil(OfferAnalysis.comparison("kein json", ["of_a", "of_b"]))
        XCTAssertNil(OfferAnalysis.comparison(stored, ["of_a", "of_x"]))
        XCTAssertNil(OfferAnalysis.comparison(#"{"offerIds":["of_a","of_b"],"error":"x"}"#, ["of_a", "of_b"]))
    }
}
