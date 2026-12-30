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
        settleScreen()
    }

    /// Waits until two screenshots 0.2 s apart are equal (at most 4 s), e.g. after an audit call that scrolled.
    func settleScreen() {
        var last = screenshot().pngRepresentation
        for _ in 0..<20 {
            Thread.sleep(forTimeInterval: 0.2)
            let now = screenshot().pngRepresentation
            if now == last { return }
            last = now
        }
    }

    /// After a scroll, no leaf element (text, button, image …) may be cut by the screen's top edge: the accessibility
    /// audit scrolls such an element into view by itself, in the middle of its checks, and then reports colours and
    /// texts measured at the old place (Home: „Contrast failed“ on chips of 7.3–9.2:1, docs/ux-review-2-farbe.md,
    /// 29.12.2026). Drags the content down until the cut element starts at the edge; elements above it end above it, so
    /// none of them is cut afterwards. At most four tries (a drag loses a few points to the touch slop).
    func alignTopEdge() {
        for _ in 0..<4 {
            guard let snapshot = try? snapshot() else { return }
            guard let cut = Self.cutAtTop(snapshot) else { return }
            let start = coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4))
            start.press(
                forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -cut + 1)),
                withVelocity: .slow, thenHoldForDuration: 0.3)
            settleScreen()
        }
    }

    /// The smallest `minY` (< 0) of a leaf element that reaches into the screen, or nil.
    private static func cutAtTop(_ root: XCUIElementSnapshot) -> CGFloat? {
        var lowest: CGFloat?
        var stack = [root]
        while let node = stack.popLast() {
            stack += node.children
            let frame = node.frame
            guard node.children.isEmpty, frame.height > 0, frame.minY < -0.5, frame.maxY > 0.5 else { continue }
            lowest = min(lowest ?? frame.minY, frame.minY)
        }
        return lowest
    }
}
