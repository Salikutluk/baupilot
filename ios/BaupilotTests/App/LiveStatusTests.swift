import XCTest
@testable import Baupilot

/// M9 F2/F4: the read models laid over the captured steps, fixture plus synthetic steps (port of Android's tests).
final class LiveStatusTests: XCTestCase {
    private var data: AppData!
    private var elements: ElementsModel { data.inspectionElements["windows"]! }
    private var step3: StepModel { data.inspectionSteps[route(3)]! }
    private var labels: [String] { step3.done.map(\.label) + [step3.current.title] + step3.next.map(\.label) }
    private let today = CalendarDay(year: 2026, month: 12, day: 18)

    override func setUp() async throws {
        data = try await AppData.load(from: MockRepository.bundled())
    }

    private func route(_ n: Int, _ element: String = "F8") -> AppRoute {
        .inspectionStep(tradeId: "windows", elementId: element, step: n)
    }

    private func f(_ element: String, _ n: Int, _ status: StepStatus = .ok, photos: Int = 0) -> LiveStep {
        LiveStep(key: "windows/element/\(element)/step/\(n)", tradeId: "windows", status: status, capturedOn: today, photos: photos)
    }

    private func step(_ key: String, _ status: StepStatus?, on day: CalendarDay? = nil) -> LiveStep {
        LiveStep(key: key, tradeId: String(key.split(separator: "/")[0]), status: status, capturedOn: day ?? today)
    }

    private func live(_ steps: LiveStep...) -> ElementsModel {
        LiveStatus.elements(elements, steps: steps, total: 6, okLabel: "In Ordnung", openLabel: "Offen")
    }

    private func rows(_ model: ElementsModel) -> [String: ElementsModel.ElementRow] {
        Dictionary(uniqueKeysWithValues: model.floors.flatMap(\.items).map { ($0.id, $0) })
    }

    func testWithoutStepsEveryModelIsTheFixture() {
        XCTAssertEqual(live(), elements)
        XCTAssertEqual(LiveStatus.inspections(data.inspections, steps: [], elements: elements, today: today, todayLabel: "Heute"), data.inspections)
        for model in data.tradeOverviews.values {
            XCTAssertEqual(LiveStatus.overview(model, steps: [], tone: { _ in nil }), model)
        }
        let screens = LiveStatus.stepScreens(step3, elements: elements, steps: [], labels: labels, okLabel: "In Ordnung", openLabel: "Offen")
        var expected = step3
        expected.nextOpen = route(4)
        XCTAssertEqual(screens[route(3)], expected)
    }

    func testRestatingTheFixtureGivesTheFixture() {
        // F1 is in order already, F8 has passed steps 1 and 2: the recomputed counter and legend are the fixture's.
        XCTAssertEqual(live(f("F1", 1), f("F8", 1), f("F8", 2)), elements)
    }

    func testPassingTheCurrentStepMovesTheElementOn() {
        let model = live(f("F8", 3))
        let f8 = rows(model)["F8"]!
        XCTAssertEqual(f8.label, "Schritt 4/6")
        XCTAssertEqual(f8.status, .now)
        XCTAssertEqual(f8.target, route(4))
        XCTAssertEqual(model.nextTarget, route(4))
        XCTAssertEqual(model.counter, elements.counter)
    }

    func testPassingTheLastStepCountsTheElementAsChecked() {
        let model = live(f("F8", 3), f("F8", 4), f("F8", 5), f("F8", 6))
        XCTAssertEqual(rows(model)["F8"]!.label, "In Ordnung")
        XCTAssertEqual(model.progress[7], .ok)
        XCTAssertEqual(model.counter, "8 von 12 Elementen geprüft")
        XCTAssertEqual(model.legend.map(\.label), ["7 in Ordnung", "1 Mangel", "4 offen"])
    }

    func testADefectMarksTheElementAndCounts() {
        let model = live(f("F9", 1, .defect), f("F9", 2, .defect))
        let f9 = rows(model)["F9"]!
        XCTAssertEqual(f9.label, "2 Mängel")
        XCTAssertEqual(f9.status, .defect)
        XCTAssertEqual(f9.target, .newDefect)
        XCTAssertEqual(model.legend.map(\.label), ["6 in Ordnung", "2 Mängel", "4 offen"])
    }

    func testAnotherElementInProgressBecomesNext() {
        let model = live(f("F8", 3, .defect), f("F9", 1))
        XCTAssertEqual(model.nextTarget, route(2, "F9"))
        XCTAssertEqual(model.nextLabel, "Weiter prüfen: F9 · Bad")
    }

    func testStepScreensFollowTheStepsOfTheElement() {
        let screens = LiveStatus.stepScreens(
            step3, elements: elements, steps: [f("F8", 3, photos: 1)], labels: labels, okLabel: "In Ordnung", openLabel: "Offen")
        XCTAssertEqual(Set(screens.keys), Set((1...6).map { route($0) }))
        XCTAssertEqual(screens[route(3)]!.done, step3.done)
        let step4 = screens[route(4)]!
        XCTAssertEqual(step4.counter, "Schritt 4 von 6")
        XCTAssertEqual(step4.current.title, step3.next[0].label)
        XCTAssertEqual(step4.done.map(\.meta), ["1 Foto", "1 Foto", "1 Foto"])
        XCTAssertEqual(step4.nextOpen, route(5))
        XCTAssertNil(screens[route(6)]!.nextOpen)
    }

    func testNextOpenSkipsCapturedSteps() {
        let screens = LiveStatus.stepScreens(
            step3, elements: elements, steps: [f("F8", 4), f("F8", 6, .defect)], labels: labels, okLabel: "In Ordnung",
            openLabel: "Offen")
        XCTAssertEqual(screens[route(3)]!.nextOpen, route(5))
        XCTAssertNil(screens[route(5)]!.nextOpen)
        XCTAssertEqual(screens[route(5)]!.done.map(\.meta), ["1 Foto", "1 Foto", "Offen", "In Ordnung"])
    }

    func testInspectionsListFollowsTheSteps() {
        let steps = [f("F8", 3), f("F8", 4), f("F8", 5), f("F8", 6), step("electrical/room/kitchen", .ok)]
        let model = LiveStatus.inspections(
            data.inspections, steps: steps, elements: LiveStatus.elements(elements, steps: steps, total: 6, okLabel: "In Ordnung", openLabel: "Offen"),
            today: today, todayLabel: "Heute")
        let byTrade = Dictionary(uniqueKeysWithValues: model.rows.map { ($0.tradeId, $0) })
        XCTAssertEqual(byTrade["windows"]!.subtitle, "6 Prüfschritte je Element · 8 von 12")
        XCTAssertEqual(byTrade["electrical"]!.status, .today)
        XCTAssertEqual(byTrade["plumbing"]!.status, .planned)
        let yesterday = [step("electrical/room/kitchen", .ok, on: CalendarDay(year: 2026, month: 12, day: 17))]
        XCTAssertEqual(LiveStatus.inspections(data.inspections, steps: yesterday, elements: elements, today: today, todayLabel: "Heute").rows, data.inspections.rows)
    }

    func testOverviewBadgesFollowTheSteps() {
        let steps = [
            step("plumbing/check/pressure", nil),
            step("plumbing/room/bathUpper/object/1", .defect),
            step("plumbing/room/bathUpper/object/2", .defect),
        ]
        let plumbing = LiveStatus.overview(data.tradeOverviews["plumbing"]!, steps: steps, tone: ScreenCopy.TradeOverview.tone(statusLabel:))
        let byName = Dictionary(plumbing.groups.flatMap(\.rows).map { ($0.name, $0) }, uniquingKeysWith: { a, _ in a })
        XCTAssertEqual(byName["Druckprobe Trinkwasser"]!.statusLabel, "Läuft")
        XCTAssertEqual(byName["Druckprobe Trinkwasser"]!.tone, .running)
        XCTAssertEqual(byName["Bad OG"]!.statusLabel, "2 Mängel")
        XCTAssertEqual(byName["Bad OG"]!.tone, .defect)

        let electrical = LiveStatus.electrical(
            data.electricalOverviews["electrical"]!, steps: [step("electrical/room/kitchen", .defect)],
            tone: ScreenCopy.ElUebersicht.tone(statusLabel:))
        let kitchen = electrical.groups.flatMap(\.rows).first { $0.name == "Küche" }!
        XCTAssertEqual(kitchen.statusLabel, "1 Mangel")
        XCTAssertEqual(kitchen.tone, .missing)
    }

    func testWithNumbersReplacesInOrder() {
        XCTAssertEqual(LiveStatus.withNumbers("7 von 12 Elementen geprüft", 8, 12), "8 von 12 Elementen geprüft")
        XCTAssertEqual(LiveStatus.withNumbers("Schritt 3 von 6", 4), "Schritt 4 von 6")
    }
}
