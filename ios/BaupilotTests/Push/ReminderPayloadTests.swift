import XCTest
@testable import Baupilot

final class ReminderPayloadTests: XCTestCase {
    private func info(
        title: String? = "T", body: String? = "B", data: [String: String] = [:], nested: Bool = false
    ) -> [AnyHashable: Any] {
        var alert: [String: String] = [:]
        if let title { alert["title"] = title }
        if let body { alert["body"] = body }
        var result: [AnyHashable: Any] = alert.isEmpty ? [:] : ["aps": ["alert": alert]]
        if nested { result["data"] = data } else { for (key, value) in data { result[key] = value } }
        return result
    }

    func testParsesDataAndNotificationText() {
        let payload = ReminderPayload.parse(info(
            title: "Fristen-Erinnerung", body: "2 Mängel mit Frist bis 20.12.2026",
            data: ["target": "defects", "projectId": "p1"]))
        XCTAssertEqual(
            payload,
            ReminderPayload(
                title: "Fristen-Erinnerung", body: "2 Mängel mit Frist bis 20.12.2026", target: "defects",
                projectId: "p1"))
    }

    func testMissingTargetFallsBackToDefects() {
        XCTAssertEqual(ReminderPayload.parse(info(data: ["projectId": "p1"]))?.target, "defects")
    }

    func testTargetOutsideAllowListBecomesDefects() {
        XCTAssertEqual(ReminderPayload.parse(info(data: ["target": "trade/windows"]))?.target, "defects")
    }

    func testUnknownKeysAreIgnored() {
        let payload = ReminderPayload.parse(info(
            data: ["target": "defects", "defectTitle": "Riss", "address": "Musterweg 1"]))
        XCTAssertEqual(payload, ReminderPayload(title: "T", body: "B", target: "defects", projectId: nil))
    }

    func testTitleAndBodyFallBackToDataKeys() {
        let flat = ReminderPayload.parse(info(title: nil, body: nil, data: ["title": "DT", "body": "DB"]))
        XCTAssertEqual(flat?.title, "DT")
        XCTAssertEqual(flat?.body, "DB")
        let nested = ReminderPayload.parse(
            info(title: nil, body: nil, data: ["title": "NT", "body": "NB", "projectId": "p2"], nested: true))
        XCTAssertEqual(nested, ReminderPayload(title: "NT", body: "NB", target: "defects", projectId: "p2"))
    }

    func testBlankProjectIdIsNil() {
        XCTAssertNil(ReminderPayload.parse(info(data: ["projectId": " "]))?.projectId)
    }

    func testMissingTextYieldsNil() {
        XCTAssertNil(ReminderPayload.parse(info(title: nil)))
        XCTAssertNil(ReminderPayload.parse(info(body: "")))
        XCTAssertNil(ReminderPayload.parse([:]))
    }
}
