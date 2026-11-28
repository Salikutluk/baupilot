import XCTest
@testable import Baupilot

final class AppEnvironmentTests: XCTestCase {
    private let host = ["XCTestConfigurationFilePath": "/tmp/x.xctestconfiguration"]

    private func resolve(_ arguments: [String], _ environment: [String: String] = [:], debug: Bool = true) -> AppEnvironment {
        AppEnvironment.resolve(arguments: arguments, environment: environment, isDebug: debug)
    }

    func testNoArgumentsIsLive() {
        XCTAssertEqual(resolve([]), .live(inMemory: false))
        XCTAssertEqual(resolve([], debug: false), .live(inMemory: false))
    }

    func testXCTestHostIsDemoAndBeatsEveryArgument() {
        XCTAssertEqual(resolve([], host), .demo)
        XCTAssertEqual(resolve(["-BaupilotProbe"], host), .demo)
        XCTAssertEqual(resolve(["-BaupilotStore", "memory"], host), .demo)
        XCTAssertEqual(resolve(["-BaupilotProbe", "-BaupilotScreen", "Login"], host, debug: false), .demo)
    }

    func testProbeBeatsScreenAndStore() {
        XCTAssertEqual(resolve(["-BaupilotProbe"]), .probe)
        XCTAssertEqual(resolve(["-BaupilotProbe", "-BaupilotScreen", "Login"]), .probe)
        XCTAssertEqual(resolve(["-BaupilotScreen", "Login", "-BaupilotProbe", "-BaupilotStore", "memory"]), .probe)
    }

    func testScreenIsDemoAndBeatsStore() {
        XCTAssertEqual(resolve(["-BaupilotScreen", "Login"]), .demo)
        XCTAssertEqual(resolve(["-BaupilotScreen", "Login", "-BaupilotStore", "memory"]), .demo)
    }

    func testStoreMemoryIsLiveInMemory() {
        XCTAssertEqual(resolve(["-BaupilotStore", "memory"]), .live(inMemory: true))
    }

    func testStoreWithAnotherValueOrNoValueIsLive() {
        XCTAssertEqual(resolve(["-BaupilotStore", "disk"]), .live(inMemory: false))
        XCTAssertEqual(resolve(["-BaupilotStore"]), .live(inMemory: false))
        XCTAssertEqual(resolve(["memory"]), .live(inMemory: false))
    }

    func testReleaseIgnoresEveryDebugArgument() {
        XCTAssertEqual(resolve(["-BaupilotProbe"], debug: false), .live(inMemory: false))
        XCTAssertEqual(resolve(["-BaupilotScreen", "Login"], debug: false), .live(inMemory: false))
        XCTAssertEqual(resolve(["-BaupilotStore", "memory"], debug: false), .live(inMemory: false))
    }
}
