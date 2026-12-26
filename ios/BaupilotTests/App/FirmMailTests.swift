import XCTest
@testable import Baupilot

/// docs/ux-review-rollen.md MA-23c: the app's text is `composeMail` (backend/appwrite/functions/firm-mail/src/mail.js)
/// to the character; the expected strings are what it gives for the data of backend/appwrite/test/firm-mail.test.mjs.
final class FirmMailTests: XCTestCase {
    private let firm = "Fensterbau Weber GmbH"
    private let address = "Musterweg 12"

    func testDefectReminderIsComposeMail() {
        let mail = FirmMail.compose(
            kind: "defect-reminder", firmName: firm, address: address,
            title: "Drehstellung: Flügel bleibt nicht stehen", deadlineLabel: "Frist 15.01.2027")
        XCTAssertEqual(mail, FirmMail(
            subject: "Erinnerung: Mangel „Drehstellung: Flügel bleibt nicht stehen“",
            content: "Guten Tag Fensterbau Weber GmbH,\n\nwir erinnern an den offenen Mangel „Drehstellung: Flügel bleibt nicht stehen“ am Bauvorhaben (Musterweg 12). Frist 15.01.2027. Bitte melden Sie sich zur Behebung.\n\nMit freundlichen Grüßen\nIhr Bauherr über Baupilot"))
    }

    func testOfferReminderIsComposeMail() {
        XCTAssertEqual(FirmMail.compose(kind: "offer-reminder", firmName: firm, address: address, price: "9.850 €"), FirmMail(
            subject: "Erinnerung: Angebot",
            content: "Guten Tag Fensterbau Weber GmbH,\n\nwir warten noch auf Ihr Angebot für das Bauvorhaben (Musterweg 12). Bitte senden Sie es uns zu.\n\nMit freundlichen Grüßen\nIhr Bauherr über Baupilot"))
    }

    func testAwardIsComposeMail() {
        XCTAssertEqual(FirmMail.compose(kind: "award", firmName: firm, address: address, price: "9.850 €"), FirmMail(
            subject: "Auftragserteilung",
            content: "Guten Tag Fensterbau Weber GmbH,\n\nwir beauftragen Sie auf Grundlage Ihres Angebots über 9.850 € für das Bauvorhaben (Musterweg 12). Die schriftliche Bestätigung folgt.\n\nMit freundlichen Grüßen\nIhr Bauherr über Baupilot"))
    }

    /// Missing parts are left out like `composeMail` (no address, no deadline, no price); an unknown kind is nil.
    func testMissingPartsAndUnknownKind() {
        XCTAssertEqual(
            FirmMail.compose(kind: "defect-reminder", firmName: firm, address: nil, title: "X")?.content,
            "Guten Tag Fensterbau Weber GmbH,\n\nwir erinnern an den offenen Mangel „X“ am Bauvorhaben. Bitte melden Sie sich zur Behebung.\n\nMit freundlichen Grüßen\nIhr Bauherr über Baupilot")
        XCTAssertEqual(
            FirmMail.compose(kind: "award", firmName: firm, address: "")?.content,
            "Guten Tag Fensterbau Weber GmbH,\n\nwir beauftragen Sie auf Grundlage Ihres Angebots für das Bauvorhaben. Die schriftliche Bestätigung folgt.\n\nMit freundlichen Grüßen\nIhr Bauherr über Baupilot")
        XCTAssertNil(FirmMail.compose(kind: "spam", firmName: firm, address: address))
    }

    /// RO-24b: the line under the locked price is the second sentence of the alert after saving.
    func testLockedPriceLineIsTheOfferAlertsSecondSentence() {
        XCTAssertEqual(AppAlert.offerForbidden.rawValue, "Das Dokument ist zugeordnet. " + ScreenCopy.Roles.offerPrice)
    }
}
