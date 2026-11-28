import XCTest
@testable import Baupilot

final class BackendConfigTests: XCTestCase {
    func testEndpointIsFrankfurt() {
        XCTAssertEqual(BackendConfig.endpoint.absoluteString, "https://fra.cloud.appwrite.io/v1")
    }

    func testNoOtherAppwriteHost() throws {
        let sources = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Baupilot")
        let enumerator = try XCTUnwrap(FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil))
        let pattern = try NSRegularExpression(pattern: #"[A-Za-z0-9.-]*appwrite\.io"#)
        var hosts = Set<String>()
        var swiftFiles = 0
        for case let file as URL in enumerator where file.pathExtension == "swift" {
            swiftFiles += 1
            let text = try String(contentsOf: file, encoding: .utf8)
            let range = NSRange(text.startIndex..., in: text)
            for match in pattern.matches(in: text, range: range) {
                if let r = Range(match.range, in: text) { hosts.insert(String(text[r])) }
            }
        }
        XCTAssertGreaterThan(swiftFiles, 0)
        XCTAssertEqual(hosts, ["fra.cloud.appwrite.io"])
    }

    func testBlankProjectIdIsUnconfigured() {
        XCTAssertNil(BackendConfig.from(info: [:]).projectId)
        XCTAssertNil(BackendConfig.from(info: ["BaupilotAppwriteProjectId": ""]).projectId)
        XCTAssertNil(BackendConfig.from(info: ["BaupilotAppwriteProjectId": "  \n"]).projectId)
        XCTAssertNil(BackendConfig.from(info: ["BaupilotAppwriteProjectId": "$(BAUPILOT_APPWRITE_PROJECT_ID)"]).projectId)
    }

    func testProjectIdIsTrimmed() {
        XCTAssertEqual(BackendConfig.from(info: ["BaupilotAppwriteProjectId": " abc123 "]).projectId, "abc123")
    }

    func testApnsProviderIdDefaultsToApns() {
        XCTAssertEqual(BackendConfig.from(info: [:]).apnsProviderId, "apns")
        XCTAssertEqual(BackendConfig.from(info: ["BaupilotApnsProviderId": ""]).apnsProviderId, "apns")
        XCTAssertEqual(BackendConfig.from(info: ["BaupilotApnsProviderId": "$(BAUPILOT_APNS_PROVIDER_ID)"]).apnsProviderId, "apns")
        XCTAssertEqual(BackendConfig.from(info: ["BaupilotApnsProviderId": "my-apns"]).apnsProviderId, "my-apns")
    }

    func testFromInfoPlistReadsBundle() {
        let config = BackendConfig.fromInfoPlist(Bundle(for: BackendConfigTests.self))
        XCTAssertEqual(config.apnsProviderId, "apns")
    }
}
