import XCTest

/// M1 §3 (D14, R11): `TouchTargetUITests` measures reported frames; these tests tap and assert a state change. Each
/// tap lands inside the enlarged hit band (or in a transparent part of the control), where only the `contentShape`
/// takes it. The reported frame of a control includes its `MinimumHitShape` growth, so the drawn edge is derived from
/// the frame and the growth `(44 − drawn) / 2` of the component's own metrics. The helpers are copied per class like
/// in the other UI-test classes (project convention).
@MainActor
final class TouchBandUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    // MARK: Helpers

    private func launch(_ arguments: [String], file: StaticString = #filePath, line: UInt = #line) {
        if app.state != .notRunning { app.terminate() }
        app.launchArguments = arguments
        app.launch()
        XCTAssertTrue(
            app.wait(for: .runningForeground, timeout: 10), arguments.joined(separator: " "), file: file, line: line)
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func existing(
        _ identifier: String, file: StaticString = #filePath, line: UInt = #line
    ) -> XCUIElement {
        let target = element(identifier)
        XCTAssertTrue(target.waitForExistence(timeout: 10), identifier, file: file, line: line)
        return target
    }

    /// Taps an absolute point of the screen (the app frame starts at 0, 0).
    private func tap(x: CGFloat, y: CGFloat) {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)).tap()
    }

    // MARK: SanBad ✕ / ✓ (ObjectCheckRow)

    /// The unfilled ✕ draws a clear 44 × 44 box with an 18 pt glyph and a 1 pt stroke. (0.12, 0.12) of the 44 pt box
    /// is 5.3 pt from both edges: inside the r12 corner arc, away from the glyph (13…31) and from the stroke.
    func testObjectCheckRowCornerTapRecords() throws {
        launch(["-BaupilotProbe", "-BaupilotScreen", "SanBad"])
        let defect = existing("object.check.0.defect")
        defect.coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: 0.12)).tap()
        let probeLog = existing("probe.log")
        let matching = NSPredicate(format: "label MATCHES %@", "(?s).*step [^ ]*object/0 defect.*")
        let met = XCTNSPredicateExpectation(predicate: matching, object: probeLog)
        XCTAssertEqual(
            XCTWaiter().wait(for: [met], timeout: 10), .completed,
            "probe.log '\(probeLog.label)' has no defect record for object/0")
    }

    // MARK: Segmented control (AbnGewerke: two compact segments, 34 pt drawn)

    /// The drawn container is the padded HStack (padding 2); the two segments share its inner width equally. Tapping
    /// 2 pt inside segment 0's drawn right edge must stay on segment 0: the view stays "trades". A hit shape that
    /// also grew sideways would hand the tap to the later neighbour and switch to "defects".
    func testSegmentEdgeTapSelectsOwnSegment() throws {
        launch(["-BaupilotScreen", "AbnGewerke"])
        let first = existing("inspections.segment.trades")
        let container = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Ansicht'")).firstMatch
        XCTAssertTrue(container.waitForExistence(timeout: 10), "segment container")
        let frame = container.frame
        let segmentWidth = (frame.width - 4) / 2
        tap(x: frame.minX + 2 + segmentWidth - 2, y: frame.midY)
        XCTAssertFalse(
            element("inspections.view.defects").waitForExistence(timeout: 2), "the tap selected the neighbour segment")
        XCTAssertTrue(element("inspections.view.trades").exists)
        XCTAssertTrue(first.isSelected)
    }

    /// The compact segment draws 34 tall and grows to 44, so the band is 5 pt. 3 pt above the drawn top edge is
    /// `frame.minY + 5 − 3`.
    func testSegmentBandTapSelects() throws {
        launch(["-BaupilotScreen", "AbnGewerke"])
        let second = existing("inspections.segment.defects")
        let frame = second.frame
        XCTAssertEqual(frame.height, 44, accuracy: 0.01)
        tap(x: frame.midX, y: frame.minY + (44 - 34) / 2 - 3)
        XCTAssertTrue(element("inspections.view.defects").waitForExistence(timeout: 5), "the band tap did not select")
    }

    // MARK: Filter chips (Dokumente)

    /// The chip draws 36 tall inside a 44 hit shape: a 4 pt band. 2 pt above the drawn top edge is `frame.minY + 4 − 2`.
    func testFilterChipBandTapSelects() throws {
        launch(["-BaupilotScreen", "Dokumente"])
        _ = existing("screen.documents")
        let chips = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH 'documents.filter.'"))
        XCTAssertTrue(chips.firstMatch.waitForExistence(timeout: 10))
        let chip = chips.element(boundBy: 1)
        XCTAssertFalse(chip.isSelected, "chip 1 must start unselected")
        let frame = chip.frame
        XCTAssertEqual(frame.height, 44, accuracy: 0.01)
        tap(x: frame.midX, y: frame.minY + (44 - 36) / 2 - 2)
        let selected = NSPredicate(format: "isSelected == true")
        let met = XCTNSPredicateExpectation(predicate: selected, object: chip)
        XCTAssertEqual(XCTWaiter().wait(for: [met], timeout: 5), .completed, "the band tap did not select the chip")
    }

    // MARK: Switch (Profil)

    /// The track draws 51 × 31 in a 44 tall hit shape: a 6.5 pt band. 3 pt above the drawn top edge.
    func testToggleBandTapSwitches() throws {
        launch(["-BaupilotScreen", "Profil"])
        let toggle = app.switches["Wochenrückblick"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        if !toggle.isHittable { app.swipeUp() }
        let before = toggle.value as? String
        let frame = toggle.frame
        XCTAssertEqual(frame.height, 44, accuracy: 0.01)
        tap(x: frame.midX, y: frame.minY + (44 - 31) / 2 - 3)
        let flipped = NSPredicate(format: "value != %@", before ?? "")
        let met = XCTNSPredicateExpectation(predicate: flipped, object: toggle)
        XCTAssertEqual(XCTWaiter().wait(for: [met], timeout: 5), .completed, "the band tap did not flip the switch")
    }

    // MARK: Stepper (RohbauMasse)

    /// The "+" button draws 40 × 40 with a 44 hit shape: a 2 pt band. 1 pt above the drawn top edge.
    func testStepperBandTapChangesValue() throws {
        launch(["-BaupilotScreen", "RohbauMasse"])
        let diff = existing("measure.height.diff")
        let before = diff.label
        let plus = existing("measure.height.increment")
        let frame = plus.frame
        XCTAssertEqual(frame.height, 44, accuracy: 0.01)
        tap(x: frame.midX, y: frame.minY + (44 - 40) / 2 - 1)
        let changed = NSPredicate(format: "label != %@", before)
        let met = XCTNSPredicateExpectation(predicate: changed, object: diff)
        XCTAssertEqual(XCTWaiter().wait(for: [met], timeout: 5), .completed, "the band tap did not step the value")
    }
}
