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
