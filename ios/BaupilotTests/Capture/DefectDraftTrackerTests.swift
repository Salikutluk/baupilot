import XCTest
@testable import Baupilot

final class DefectDraftTrackerTests: XCTestCase {
    private var counter = 0
    private func makeTracker() -> DefectDraftTracker {
        counter = 0
        return DefectDraftTracker(makeId: { [unowned self] in
            self.counter += 1
            return "df_" + String(repeating: String(self.counter), count: 32)
        })
    }

    private func inspectionsAt(_ routes: AppRoute...) -> AppNavigation {
        var nav = AppNavigation()
        nav.logIn()
        nav.select(.inspections)
        for route in routes { nav.push(route) }
        return nav
    }

    private let inspection = AppRoute.inspection(tradeId: "windows")
    private let draftId = "df_" + String(repeating: "1", count: 32)

    func testStartsWhenNewDefectAppears() {
        var tracker = makeTracker()
        XCTAssertEqual(tracker.update(paths: inspectionsAt(inspection).paths, saved: false), .none)
        XCTAssertEqual(tracker.update(paths: inspectionsAt(inspection, .newDefect).paths, saved: false), .started(draftId))
        XCTAssertEqual(tracker.draftId, draftId)
    }

    func testDiscardsWhenGoneWithoutSave() {
        var tracker = makeTracker()
        let form = inspectionsAt(inspection, .newDefect)
        _ = tracker.update(paths: form.paths, saved: false)
        var popped = form
        popped.pop()
        XCTAssertEqual(tracker.update(paths: popped.paths, saved: false), .discarded(draftId))
        XCTAssertNil(tracker.draftId)

        for leave in [
            { (nav: inout AppNavigation) in nav.select(.inspections) },
            { (nav: inout AppNavigation) in nav.open(AppRoute.inspection(tradeId: "windows")) },
            { (nav: inout AppNavigation) in nav.logIn() },
        ] {
            var t = makeTracker()
            _ = t.update(paths: form.paths, saved: false)
            var after = form
            leave(&after)
            XCTAssertEqual(t.update(paths: after.paths, saved: false), .discarded(draftId))
        }
    }

    func testSaveKeepsTheDraft() {
        var tracker = makeTracker()
        let form = inspectionsAt(inspection, .newDefect)
        _ = tracker.update(paths: form.paths, saved: false)
        var saved = form
        saved.saveDefect(formTradeId: "windows", hasSignOff: false)
        XCTAssertEqual(tracker.update(paths: saved.paths, saved: true), .none)
        XCTAssertNil(tracker.draftId)
    }

    func testOtherTabKeepsTheDraftAndNoChangeIsNone() {
        var tracker = makeTracker()
        let form = inspectionsAt(inspection, .newDefect)
        _ = tracker.update(paths: form.paths, saved: false)
        var other = form
        other.select(.home)
        XCTAssertEqual(tracker.update(paths: other.paths, saved: false), .none)
        XCTAssertEqual(tracker.update(paths: other.paths, saved: false), .none)
        XCTAssertEqual(tracker.draftId, draftId)
        // back to the form's tab: still the same draft
        XCTAssertEqual(tracker.update(paths: form.paths, saved: false), .none)
        XCTAssertEqual(tracker.draftId, draftId)
    }

    func testSecondDraftGetsFreshId() {
        var tracker = makeTracker()
        let form = inspectionsAt(inspection, .newDefect)
        _ = tracker.update(paths: form.paths, saved: false)
        _ = tracker.update(paths: inspectionsAt(inspection).paths, saved: false)
        XCTAssertEqual(
            tracker.update(paths: form.paths, saved: false),
            .started("df_" + String(repeating: "2", count: 32))
        )
    }
}
