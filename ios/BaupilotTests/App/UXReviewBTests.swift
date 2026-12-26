import XCTest
@testable import Baupilot

/// docs/ux-review-fixes/ios.md phase B: toast vs. alert, date texts, typed stepper values.
final class UXReviewBTests: XCTestCase {
    /// UX-4: success messages are toasts; errors and must-read messages stay alerts.
    func testSuccessMessagesAreToastsAndErrorsStayAlerts() {
        for toast: AppAlert in [.datesSaved, .expenseSaved, .paymentDeleted, .tradeOptional, .tradeFixed, .inviteSent, .reminderQueued] {
            XCTAssertTrue(toast.isToast, toast.text)
        }
        for alert: AppAlert in [.saveFailed, .resetSent, .datesInvalid, .expenseDateInvalid, .loginNotConfigured, .tradeDeletePhase, .noFirmEmail] {
            XCTAssertFalse(alert.isToast, alert.text)
        }
    }

    /// UX-5: TT.MM.JJJJ and „Mai 2027“ round-trip; unreadable text has no date.
    func testDateEntryTexts() throws {
        let day = DateEntry.day(removable: false)
        let date = try XCTUnwrap(day.date("05.03.2027"))
        XCTAssertEqual(day.text(date), "05.03.2027")
        XCTAssertNil(day.date("31.02.2027"))
        XCTAssertNil(day.date(""))
        let month = DateEntry.month(removable: true)
        XCTAssertEqual(month.text(try XCTUnwrap(month.date("Mai 2027"))), "Mai 2027")
        XCTAssertEqual(month.text(try XCTUnwrap(month.date("Mär 2026"))), "März 2026")
        XCTAssertEqual(month.text(DateEntry.firstOf(month: 12, year: 2027)), "Dezember 2027")
        XCTAssertEqual(RealProject.month(month.text(DateEntry.firstOf(month: 7, year: 2028))), 2028 * 12 + 6)
    }

    /// UX-12: typed numbers parse with comma or point, clamp to the stepper range, and unreadable text is `nil`.
    func testStepperEntryParsesAndClamps() {
        XCTAssertEqual(StepperEntry.whole(" 12 "), 12)
        XCTAssertNil(StepperEntry.whole("1,5"))
        XCTAssertNil(StepperEntry.whole("abc"))
        XCTAssertEqual(StepperEntry.tenths("1,5"), 15)
        XCTAssertEqual(StepperEntry.tenths("1.25"), 13)
        XCTAssertEqual(StepperEntry.tenths("2"), 20)
        XCTAssertNil(StepperEntry.tenths("1,5 m"))
        XCTAssertNil(StepperEntry.tenths(""))
        XCTAssertEqual(StepperEntry.tenthsText(25), "2,5")

        var flatness = FlatnessViewModel(
            limitDefault: 4, limitMin: 1, limitMax: 15, gap: 3, points: [], gapMin: 0, gapMax: 20, gapStep: 1,
            labels: .init(within: "", outside: "", none: "", point: "", pluralSuffix: "", overLimit: ""))
        flatness.setGap(99)
        XCTAssertEqual(flatness.gap, 20)
        flatness.setGap(-3)
        XCTAssertEqual(flatness.gap, 0)

        var slope = SlopeViewModel(
            sollDefault: 1, sollMin: 0.5, sollMax: 3, lenDm: 20, dropMm: 25,
            lengthRange: .init(min: 5, max: 100, step: 5), dropRange: .init(min: 0, max: 300, step: 5),
            labels: .init(sufficient: "", tooFlat: "", sollPrefix: ""))
        slope.setLength(1)
        slope.setDrop(999)
        XCTAssertEqual(slope.lengthText, "0,5 m")
        XCTAssertEqual(slope.dropText, "30,0 cm")

        var measure = MeasureViewModel(
            target: .init(width: 1010, height: 1385), actual: .init(width: 1005, height: 1395), step: 5,
            toleranceDefault: 12, toleranceMin: 1, toleranceMax: 30, unit: "mm")
        measure.setValue(.width, 1012)
        measure.setValue(.height, -4)
        XCTAssertEqual(measure.valueText(.width), "1012")
        XCTAssertEqual(measure.valueText(.height), "0")
    }
}
