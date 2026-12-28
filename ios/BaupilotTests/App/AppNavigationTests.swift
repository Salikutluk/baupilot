import XCTest
@testable import Baupilot

final class AppNavigationTests: XCTestCase {
    private func loggedIn() -> AppNavigation {
        var nav = AppNavigation()
        nav.logIn()
        return nav
    }

    func testStartsLoggedOutOnHome() {
        let nav = AppNavigation()
        XCTAssertFalse(nav.isLoggedIn)
        XCTAssertEqual(nav.selectedTab, .home)
        XCTAssertTrue(nav.paths.isEmpty)
        for tab in AppTab.allCases { XCTAssertEqual(nav.path(for: tab), []) }
        XCTAssertTrue(nav.showsTabBar)
    }

    func testLogInSelectsHomeAndClearsStacks() {
        var nav = loggedIn()
        nav.select(.schedule)
        nav.push(.trade(id: "screed"))
        nav.logIn()
        XCTAssertTrue(nav.isLoggedIn)
        XCTAssertEqual(nav.selectedTab, .home)
        XCTAssertTrue(nav.paths.isEmpty)
        for tab in AppTab.allCases { XCTAssertEqual(nav.path(for: tab), []) }
    }

    func testSelectSwitchesWithoutTouchingStacks() {
        var nav = loggedIn()
        nav.push(.notifications)
        nav.select(.schedule)
        nav.push(.trade(id: "screed"))
        let before = nav.paths
        nav.select(.costs)
        XCTAssertEqual(nav.selectedTab, .costs)
        XCTAssertEqual(nav.paths, before)
        nav.select(.home)
        XCTAssertEqual(nav.paths, before)
        XCTAssertEqual(nav.path(for: .home), [.notifications])
        XCTAssertEqual(nav.path(for: .schedule), [.trade(id: "screed")])
    }

    func testPushOnlyAffectsSelectedTab() {
        var nav = loggedIn()
        nav.select(.schedule)
        nav.push(.trade(id: "screed"))
        nav.push(.notifications)
        XCTAssertEqual(nav.path(for: .schedule), [.trade(id: "screed"), .notifications])
        for tab in AppTab.allCases where tab != .schedule {
            XCTAssertEqual(nav.path(for: tab), [], "\(tab)")
        }
        nav.pop()
        XCTAssertEqual(nav.path(for: .schedule), [.trade(id: "screed")])
    }

    func testReselectPopsToRoot() {
        var nav = loggedIn()
        nav.push(.notifications)
        nav.select(.schedule)
        nav.push(.trade(id: "screed"))
        nav.select(.schedule)
        XCTAssertEqual(nav.selectedTab, .schedule)
        XCTAssertEqual(nav.path(for: .schedule), [])
        XCTAssertEqual(nav.path(for: .home), [.notifications])
    }

    func testPopOnEmptyIsNoOp() {
        var nav = loggedIn()
        let before = nav
        nav.pop()
        XCTAssertEqual(nav, before)
    }

    func testShowsTabBarOnlyAtRoot() {
        var nav = loggedIn()
        XCTAssertTrue(nav.showsTabBar)
        nav.push(.notifications)
        XCTAssertFalse(nav.showsTabBar)
        nav.select(.schedule)
        XCTAssertTrue(nav.showsTabBar)
        nav.select(.home)
        XCTAssertFalse(nav.showsTabBar)
        nav.pop()
        XCTAssertTrue(nav.showsTabBar)
    }

    func testPushWhileLoggedOutIsNoOp() {
        var nav = AppNavigation()
        let before = nav
        nav.push(.notifications)
        XCTAssertEqual(nav, before)
        nav.pop()
        XCTAssertEqual(nav, before)
    }

    func testSetPathReplacesOnlyThatTab() {
        var nav = loggedIn()
        nav.push(.notifications)
        nav.setPath([.trade(id: "tiles")], for: .schedule)
        XCTAssertEqual(nav.path(for: .schedule), [.trade(id: "tiles")])
        XCTAssertEqual(nav.path(for: .home), [.notifications])
        XCTAssertEqual(nav.selectedTab, .home)
        nav.setPath([], for: .schedule)
        XCTAssertEqual(nav.path(for: .schedule), [])
        XCTAssertEqual(nav.path(for: .home), [.notifications])

        var out = AppNavigation()
        let before = out
        out.setPath([.notifications], for: .home)
        XCTAssertEqual(out, before)
    }

    func testOpenAppendsNewRoute() {
        var nav = loggedIn()
        nav.open(.trade(id: "screed"))
        nav.open(.compare(tradeId: "screed"))
        XCTAssertEqual(nav.path(for: .home), [.trade(id: "screed"), .compare(tradeId: "screed")])
    }

    func testOpenExistingRoutePopsBackToIt() {
        var nav = loggedIn()
        nav.open(.trade(id: "screed"))
        nav.open(.compare(tradeId: "screed"))
        nav.open(.document(id: "d1"))
        nav.open(.trade(id: "screed"))
        XCTAssertEqual(nav.path(for: .home), [.trade(id: "screed")])
    }

    func testOpenNeverDuplicates() {
        var nav = loggedIn()
        nav.open(.trade(id: "screed"))
        nav.open(.compare(tradeId: "screed"))
        nav.open(.document(id: "d1"))
        nav.open(.compare(tradeId: "screed"))
        XCTAssertEqual(nav.path(for: .home), [.trade(id: "screed"), .compare(tradeId: "screed")])
    }

    func testOpenWhileLoggedOutIsNoOp() {
        var nav = AppNavigation()
        let before = nav
        nav.open(.notifications)
        XCTAssertEqual(nav, before)
    }

    func testGoTabSelectsWithoutTouchingStacks() {
        var nav = loggedIn()
        nav.open(.notifications)
        nav.go(.tab(.documents))
        XCTAssertEqual(nav.selectedTab, .documents)
        XCTAssertEqual(nav.path(for: .home), [.notifications])
        XCTAssertEqual(nav.path(for: .documents), [])
    }

    func testGoPushOpensOnSelectedTab() {
        var nav = loggedIn()
        nav.select(.documents)
        nav.go(.push(.document(id: "d1")))
        XCTAssertEqual(nav.path(for: .documents), [.document(id: "d1")])
        XCTAssertEqual(nav.path(for: .home), [])
    }

    // MARK: Inspections (M4)

    func testShowDefectsSelectsInspectionsRootWithDefectsView() {
        var nav = loggedIn()
        nav.showDefects()
        XCTAssertEqual(nav.selectedTab, .inspections)
        XCTAssertEqual(nav.inspectionsView, .defects)
        XCTAssertEqual(nav.path(for: .inspections), [])
        XCTAssertTrue(nav.showsTabBar)
    }

    func testShowDefectsClearsOnlyInspectionsStack() {
        var nav = loggedIn()
        nav.open(.notifications)
        nav.select(.inspections)
        nav.open(.inspection(tradeId: "windows"))
        nav.open(.newDefect)
        nav.select(.schedule)
        nav.push(.trade(id: "screed"))
        nav.showDefects()
        XCTAssertEqual(nav.selectedTab, .inspections)
        XCTAssertEqual(nav.path(for: .inspections), [])
        XCTAssertEqual(nav.path(for: .home), [.notifications])
        XCTAssertEqual(nav.path(for: .schedule), [.trade(id: "screed")])
    }

    func testGoDefectsCallsShowDefects() {
        var viaGo = loggedIn()
        viaGo.open(.notifications)
        var direct = viaGo
        viaGo.go(.defects)
        direct.showDefects()
        XCTAssertEqual(viaGo, direct)
        XCTAssertEqual(viaGo.inspectionsView, .defects)
    }

    func testSelectInspectionsViewKeepsPathsAndTab() {
        var nav = loggedIn()
        nav.select(.inspections)
        nav.open(.inspection(tradeId: "windows"))
        let before = nav
        nav.selectInspectionsView(.defects)
        XCTAssertEqual(nav.inspectionsView, .defects)
        XCTAssertEqual(nav.paths, before.paths)
        XCTAssertEqual(nav.selectedTab, before.selectedTab)
        nav.selectInspectionsView(.trades)
        XCTAssertEqual(nav, before)

        nav.selectInspectionsView(.defects)
        nav.select(.inspections)
        XCTAssertEqual(nav.inspectionsView, .defects, "re-tap keeps the view")
        nav.select(.home)
        nav.select(.inspections)
        XCTAssertEqual(nav.inspectionsView, .defects, "tab round trip keeps the view")
    }

    func testLogInResetsInspectionsView() {
        var nav = loggedIn()
        nav.showDefects()
        nav.logIn()
        XCTAssertEqual(nav.inspectionsView, .trades)
        XCTAssertEqual(nav.selectedTab, .home)
    }

    func testOpenAboveBuildsAnchorThenRoute() {
        var nav = loggedIn()
        nav.select(.inspections)
        nav.open(.inspection(tradeId: "windows"))
        nav.open(.inspectionStep(tradeId: "windows", elementId: "F8", step: 3))
        nav.open(.newDefect)
        nav.open(.signOff(inspectionId: "windows"), above: .inspection(tradeId: "windows"))
        XCTAssertEqual(
            nav.path(for: .inspections),
            [.inspection(tradeId: "windows"), .signOff(inspectionId: "windows")])

        var fresh = loggedIn()
        fresh.select(.inspections)
        fresh.open(.signOff(inspectionId: "windows"), above: .inspection(tradeId: "windows"))
        XCTAssertEqual(
            fresh.path(for: .inspections),
            [.inspection(tradeId: "windows"), .signOff(inspectionId: "windows")])
    }

    func testOpenAboveNeverDuplicates() {
        var nav = loggedIn()
        nav.select(.inspections)
        let anchor = AppRoute.inspection(tradeId: "windows")
        let route = AppRoute.signOff(inspectionId: "windows")
        nav.open(route, above: anchor)
        nav.open(route, above: anchor)
        XCTAssertEqual(nav.path(for: .inspections), [anchor, route])
    }

    func testNewOpsAreNoOpsWhenLoggedOut() {
        var nav = AppNavigation()
        let before = nav
        nav.showDefects()
        XCTAssertEqual(nav, before)
        nav.selectInspectionsView(.defects)
        XCTAssertEqual(nav, before)
        nav.open(.newDefect, above: .inspection(tradeId: "windows"))
        XCTAssertEqual(nav, before)
        nav.go(.defects)
        XCTAssertEqual(nav, before)
    }

    private func inspectionsNav(_ path: [AppRoute]) -> AppNavigation {
        var nav = loggedIn()
        nav.select(.inspections)
        for route in path { nav.push(route) }
        return nav
    }

    func testSaveDefectFromWindowsKeepsM4Flow() {
        let step = AppRoute.inspectionStep(tradeId: "windows", elementId: "F8", step: 3)
        var nav = inspectionsNav([.inspection(tradeId: "windows"), step, .newDefect])
        nav.saveDefect(formTradeId: "windows", hasSignOff: true)
        XCTAssertEqual(
            nav.path(for: .inspections), [.inspection(tradeId: "windows"), .signOff(inspectionId: "windows")])

        var without = inspectionsNav([.inspection(tradeId: "windows"), step, .newDefect])
        without.saveDefect(formTradeId: "windows", hasSignOff: false)
        XCTAssertEqual(without.path(for: .inspections), [.inspection(tradeId: "windows")])
    }

    func testSaveDefectFromElementRowKeepsM4Flow() {
        var nav = inspectionsNav([.inspection(tradeId: "windows"), .newDefect])
        nav.saveDefect(formTradeId: "windows", hasSignOff: true)
        XCTAssertEqual(
            nav.path(for: .inspections), [.inspection(tradeId: "windows"), .signOff(inspectionId: "windows")])
    }

    func testSaveDefectFromShellMeasurePops() {
        let shell = AppRoute.inspection(tradeId: "shell")
        let check = AppRoute.inspectionCheck(tradeId: "shell", check: "measure")
        var nav = inspectionsNav([shell, check, .newDefect])
        nav.saveDefect(formTradeId: "shell", hasSignOff: false)
        XCTAssertEqual(nav.path(for: .inspections), [shell, check])
    }

    func testSaveDefectFromElectricalRoomPops() {
        let electrical = AppRoute.inspection(tradeId: "electrical")
        let room = AppRoute.inspectionRoom(tradeId: "electrical", roomId: "kitchen")
        var nav = inspectionsNav([electrical, room, .newDefect])
        nav.saveDefect(formTradeId: "electrical", hasSignOff: true)
        XCTAssertEqual(nav.path(for: .inspections), [electrical, room])

        var alone = inspectionsNav([.newDefect])
        alone.saveDefect(formTradeId: "windows", hasSignOff: true)
        XCTAssertEqual(alone.path(for: .inspections), [])
    }

    func testSaveDefectFromSlopePops() {
        let plumbing = AppRoute.inspection(tradeId: "plumbing")
        let slope = AppRoute.inspectionCheckItem(tradeId: "plumbing", check: "slope", item: "A3")
        var nav = inspectionsNav([plumbing, slope, .newDefect])
        nav.saveDefect(formTradeId: "plumbing", hasSignOff: false)
        XCTAssertEqual(nav.path(for: .inspections), [plumbing, slope])
    }

    func testSaveDefectFromTileRoomPops() {
        let tiles = AppRoute.inspection(tradeId: "tiles")
        let bath = AppRoute.inspectionRoom(tradeId: "tiles", roomId: "bath")
        var nav = inspectionsNav([tiles, bath, .newDefect])
        nav.saveDefect(formTradeId: "tiles", hasSignOff: true)
        XCTAssertEqual(nav.path(for: .inspections), [tiles, bath])
    }

    func testSaveDefectIsNoOpWhenLoggedOutOrNotOnTop() {
        var out = AppNavigation()
        let before = out
        out.saveDefect(formTradeId: "windows", hasSignOff: true)
        XCTAssertEqual(out, before)

        var notOnTop = inspectionsNav([.newDefect, .inspection(tradeId: "windows")])
        let pathBefore = notOnTop
        notOnTop.saveDefect(formTradeId: "windows", hasSignOff: true)
        XCTAssertEqual(notOnTop, pathBefore)

        var empty = inspectionsNav([])
        let emptyBefore = empty
        empty.saveDefect(formTradeId: "windows", hasSignOff: true)
        XCTAssertEqual(empty, emptyBefore)
    }

    func testLogOutResetsToInitialState() {
        var nav = loggedIn()
        nav.open(.notifications)
        nav.select(.inspections)
        nav.open(.inspection(tradeId: "windows"))
        nav.showDefects()
        nav.select(.schedule)
        nav.push(.trade(id: "screed"))
        nav.logOut()
        XCTAssertFalse(nav.isLoggedIn)
        XCTAssertTrue(nav.paths.isEmpty)
        for tab in AppTab.allCases { XCTAssertEqual(nav.path(for: tab), [], "\(tab)") }
        XCTAssertEqual(nav.selectedTab, AppNavigation().selectedTab)
        XCTAssertEqual(nav.inspectionsView, AppNavigation().inspectionsView)
        XCTAssertEqual(nav, AppNavigation())
    }

    // MARK: - docs/ux-review-2-navigation.md

    func testTabsAreTheFiveOfNV1() {
        XCTAssertEqual(AppTab.allCases.map(\.rawValue), ["home", "schedule", "costs", "inspections", "documents"])
        XCTAssertNil(AppTab(rawValue: "profile"), "a stored „profile“ is no tab (NV-13)")
    }

    func testProfileSheetHasItsOwnStack() {
        var nav = loggedIn()
        nav.open(.notifications)
        nav.go(.profile)
        XCTAssertTrue(nav.showsProfile)
        nav.open(.m10(.konto))
        nav.push(.m10(.hilfe))
        XCTAssertEqual(nav.profilePath, [.m10(.konto), .m10(.hilfe)])
        XCTAssertEqual(nav.path(for: .home), [.notifications], "the tab keeps its stack")
        nav.pop()
        XCTAssertEqual(nav.currentPath, [.m10(.konto)])
        nav.closeProfile()
        XCTAssertFalse(nav.showsProfile)
        XCTAssertEqual(nav.profilePath, [])
        XCTAssertEqual(nav.currentPath, [.notifications])
    }

    func testSelectAndDefectsCloseTheSheets() {
        var nav = loggedIn()
        nav.openProfile()
        nav.go(.projects)
        XCTAssertTrue(nav.showsProjects)
        XCTAssertTrue(nav.showsProfile, "NV-7b: Profil → Projekt opens the switcher over the Profil")
        nav.openProfile()
        nav.select(.costs)
        XCTAssertFalse(nav.showsProfile)
        XCTAssertFalse(nav.showsProjects)
        XCTAssertEqual(nav.selectedTab, .costs)
        nav.openProfile()
        nav.showDefects()
        XCTAssertFalse(nav.showsProfile)
        XCTAssertEqual(nav.selectedTab, .inspections)
    }

    func testSheetsNeedALogin() {
        var nav = AppNavigation()
        nav.openProfile()
        nav.openProjects()
        XCTAssertEqual(nav, AppNavigation())
        var logged = loggedIn()
        logged.openProjects()
        logged.logIn()
        XCTAssertFalse(logged.showsProjects)
    }
}
