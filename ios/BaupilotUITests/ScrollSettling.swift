import XCTest

extension XCUIApplication {
    /// Swipes up and waits until `element` stops moving. A tap while the scroll view still decelerates only stops the
    /// scroll and is not delivered to the control, so a tap right after a swipe was flaky on the slower CI runner
    /// (e.g. `InspectionFlowUITests.testCancelDefectReturnsToStep`, `M8ActionsUITests.testSignOutReturnsToLogin`).
    func swipeUpAndSettle(_ element: XCUIElement) {
        swipeUp()
        var last = element.frame
        for _ in 0..<20 {
            Thread.sleep(forTimeInterval: 0.15)
            let now = element.frame
            if now == last { return }
            last = now
        }
    }
}

extension XCUIApplication {
    /// Scrolls up about half a screen and waits until two screenshots 0.2 s apart are equal (at most 4 s). For the audit and the XL test,
    /// which measure the pixels: an element in a fixed header stops "moving" at once while the list still decelerates.
    /// The scroll is a held drag (no fling), so it ends at the same offset every run.
    func swipeUpAndSettleScreen() {
        coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)).press(
            forDuration: 0.05, thenDragTo: coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)),
            withVelocity: .slow, thenHoldForDuration: 0.3)
        var last = screenshot().pngRepresentation
        for _ in 0..<20 {
            Thread.sleep(forTimeInterval: 0.2)
            let now = screenshot().pngRepresentation
            if now == last { return }
            last = now
        }
    }
}
