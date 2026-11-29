import XCTest
@testable import Baupilot

final class RoleResolutionTests: XCTestCase {
    func testHighestRoleWinsRegardlessOfOrder() {
        XCTAssertEqual(RoleResolution.resolve(teamIds: ["handwerker", "architekt"]), .architekt)
        XCTAssertEqual(RoleResolution.resolve(teamIds: ["architekt", "handwerker"]), .architekt)
        XCTAssertEqual(RoleResolution.resolve(teamIds: ["handwerker", "bauherr", "architekt"]), .bauherr)
        XCTAssertEqual(RoleResolution.resolve(teamIds: ["handwerker"]), .handwerker)
    }

    func testUnknownOrEmptyIdsGiveNil() {
        XCTAssertNil(RoleResolution.resolve(teamIds: []))
        XCTAssertNil(RoleResolution.resolve(teamIds: ["p-haus-1", "team-7"]))
    }

    func testIdsAreCaseSensitive() {
        XCTAssertNil(RoleResolution.resolve(teamIds: ["Bauherr", "ARCHITEKT", " handwerker"]))
        XCTAssertEqual(RoleResolution.resolve(teamIds: ["Bauherr", "handwerker"]), .handwerker)
    }
}
