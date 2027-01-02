import XCTest
@testable import Baupilot

final class BackendConfigTests: XCTestCase {
    func testEndpointIsTheSelfHostedServer() throws {
        XCTAssertEqual(BackendConfig.endpoint.absoluteString, "https://api.mybaupilot.app/v1")
        // The backend is deployed to the same endpoint.
        let config = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("backend/appwrite/appwrite.config.json")
        let text = try String(contentsOf: config, encoding: .utf8)
        XCTAssertTrue(text.contains(#""endpoint": "https://api.mybaupilot.app/v1""#))
    }

    func testNoOtherAppwriteHost() throws {
        let sources = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Baupilot")
        let enumerator = try XCTUnwrap(FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil))
        // An e-mail address (UX-2: „hilfe@mybaupilot.app“) is no host.
        let pattern = try NSRegularExpression(pattern: #"(?<![@A-Za-z0-9.-])[A-Za-z0-9.-]*(appwrite\.io|mybaupilot\.app)"#)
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
        XCTAssertEqual(hosts, ["api.mybaupilot.app"])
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

    func testAppleSignInFlag() {
        XCTAssertFalse(BackendConfig.from(info: [:]).appleSignIn)
        XCTAssertFalse(BackendConfig.from(info: ["BaupilotAppleSignIn": "$(BAUPILOT_APPLE_SIGNIN)"]).appleSignIn)
        XCTAssertFalse(BackendConfig.from(info: ["BaupilotAppleSignIn": "NO"]).appleSignIn)
        XCTAssertTrue(BackendConfig.from(info: ["BaupilotAppleSignIn": "YES"]).appleSignIn)
        XCTAssertTrue(BackendConfig.from(info: ["BaupilotAppleSignIn": "yes"]).appleSignIn)
    }

    func testVerifyPageSitsNextToTheResetPage() {
        let verify = URL(string: "https://links.mybaupilot.app/verify/")
        XCTAssertEqual(BackendConfig.verifyURL(forReset: URL(string: "https://links.mybaupilot.app/reset/")!), verify)
        XCTAssertEqual(BackendConfig.verifyURL(forReset: URL(string: "https://links.mybaupilot.app/reset")!), verify)
        XCTAssertNil(BackendConfig.verifyURL(forReset: URL(string: "https://example.com/other/")!))
        XCTAssertEqual(BackendConfig.from(info: ["BaupilotAppwriteResetUrl": "https://links.mybaupilot.app/reset/"]).verifyURL, verify)
        XCTAssertNil(BackendConfig.from(info: [:]).verifyURL)
    }

    func testFromInfoPlistReadsBundle() {
        let config = BackendConfig.fromInfoPlist(Bundle(for: BackendConfigTests.self))
        XCTAssertEqual(config.apnsProviderId, "apns")
    }
}
