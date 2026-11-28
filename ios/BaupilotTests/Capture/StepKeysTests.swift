import XCTest
@testable import Baupilot

final class StepKeysTests: XCTestCase {
    func testStepKeysPerRoute() {
        XCTAssertEqual(StepKeys.of(.inspectionStep(tradeId: "shell", elementId: "W1", step: 2)), "shell/element/W1/step/2")
        XCTAssertEqual(StepKeys.of(.inspectionCheck(tradeId: "plumbing", check: "slope")), "plumbing/check/slope")
        XCTAssertEqual(StepKeys.of(.inspectionRoom(tradeId: "tiles", roomId: "bath")), "tiles/room/bath")
        XCTAssertEqual(
            StepKeys.of(.inspectionCheckItem(tradeId: "painting", check: "walls", item: "w1")),
            "painting/check/walls/w1"
        )
        XCTAssertEqual(
            StepKeys.of(.inspectionCheck(tradeId: "plumbing", check: "slope"), part: "gefaelle"),
            "plumbing/check/slope/gefaelle"
        )
        XCTAssertEqual(
            StepKeys.of(.inspectionStep(tradeId: "shell", elementId: "W1", step: 2), part: "foto"),
            "shell/element/W1/step/2/foto"
        )
    }

    func testOtherRoutesHaveNoKey() {
        let routes: [AppRoute] = [
            .trade(id: "a"), .compare(tradeId: "a"), .document(id: "a"), .notifications,
            .inspection(tradeId: "a"), .newDefect, .signOff(inspectionId: "a"),
        ]
        for route in routes {
            XCTAssertNil(StepKeys.of(route), "\(route)")
            XCTAssertNil(StepKeys.of(route, part: "part"), "\(route)")
        }
    }

    func testRecordIdIsPinnedShapedAndProjectScoped() {
        let a = StepKeys.recordId(projectId: "musterweg-12", stepKey: "shell/element/W1/step/2")
        XCTAssertEqual(a, "st_effa47c4703274780bd088716134411f")
        XCTAssertEqual(a.count, 35)
        XCTAssertNotEqual(a, StepKeys.recordId(projectId: "other-project", stepKey: "shell/element/W1/step/2"))
        XCTAssertNotEqual(a, StepKeys.recordId(projectId: "musterweg-12", stepKey: "shell/element/W1/step/3"))
    }
}
