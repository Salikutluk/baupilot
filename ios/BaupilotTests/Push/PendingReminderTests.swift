import XCTest
@testable import Baupilot

@MainActor
final class PendingReminderTests: XCTestCase {
    private let reminder = ReminderPayload(title: "T", body: "B", target: "defects", projectId: "p1")

    func testTapWhileLoggedInOpensDefects() {
        let pending = PendingReminder()
        var navigation = AppNavigation()
        navigation.logIn()
        pending.post(reminder)
        XCTAssertTrue(pending.open(in: &navigation))
        XCTAssertEqual(navigation.selectedTab, .inspections)
        XCTAssertEqual(navigation.inspectionsView, .defects)
        XCTAssertNil(pending.payload)
    }

    func testTapWhileLoggedOutOpensDefectsAfterLogin() {
        let pending = PendingReminder()
        var navigation = AppNavigation()
        pending.post(reminder)
        XCTAssertFalse(pending.open(in: &navigation))
        XCTAssertEqual(pending.payload, reminder)
        navigation.logIn()
        XCTAssertTrue(pending.open(in: &navigation))
        XCTAssertEqual(navigation.selectedTab, .inspections)
        XCTAssertEqual(navigation.inspectionsView, .defects)
    }

    func testTapBeforeServicesExistIsKeptAndOpensAfterStart() {
        let pending = PendingReminder()
        pending.post(reminder)
        pending.isDemo = false
        var navigation = AppNavigation()
        navigation.logIn()
        XCTAssertTrue(pending.open(in: &navigation))
        XCTAssertEqual(navigation.inspectionsView, .defects)
    }

    func testEnteringDemoModeDropsABufferedTap() {
        let pending = PendingReminder()
        pending.post(reminder)
        pending.isDemo = true
        XCTAssertNil(pending.payload)
    }

    func testDemoModeIgnoresReminder() {
        let pending = PendingReminder(isDemo: true)
        var navigation = AppNavigation()
        navigation.logIn()
        pending.post(reminder)
        XCTAssertNil(pending.payload)
        XCTAssertFalse(pending.open(in: &navigation))
        XCTAssertEqual(navigation.selectedTab, .home)
    }
}
