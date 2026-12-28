import Foundation

/// docs/ux-review-rollen.md MA-23c: subject and text of a firm e-mail, the same template as `composeMail` in
/// backend/appwrite/functions/firm-mail/src/mail.js (`FirmMailTests` pins the texts of firm-mail.test.mjs).
/// Android: `app/FirmMail.kt`.
struct FirmMail: Equatable, Sendable {
    static let defectReminder = "defect-reminder"
    static let offerReminder = "offer-reminder"
    static let award = "award"

    let subject: String
    let content: String

    /// `title`/`deadlineLabel` of a defect, `price` of an offer; nil or empty leaves the part out, as `composeMail`.
    static func compose(
        kind: String, firmName: String, address: String?,
        title: String? = nil, deadlineLabel: String? = nil, price: String? = nil
    ) -> FirmMail? {
        let at = (address ?? "").isEmpty ? "" : " (\(address ?? ""))"
        let hello = String(localized: "Guten Tag \(firmName),")
        let bye = String(localized: "Mit freundlichen Grüßen\nIhr Bauherr über Baupilot")
        switch kind {
        case defectReminder:
            let deadline = (deadlineLabel ?? "").isEmpty ? "" : "\(deadlineLabel ?? ""). "
            return FirmMail(
                subject: String(localized: "Erinnerung: Mangel „\(title ?? "")“"),
                content: String(localized: "\(hello)\n\nwir erinnern an den offenen Mangel „\(title ?? "")“ am Bauvorhaben\(at). ")
                    + String(localized: "\(deadline)Bitte melden Sie sich zur Behebung.\n\n\(bye)"))
        case offerReminder:
            return FirmMail(
                subject: String(localized: "Erinnerung: Angebot"),
                content: String(localized: "\(hello)\n\nwir warten noch auf Ihr Angebot für das Bauvorhaben\(at). Bitte senden Sie es uns zu.\n\n\(bye)"))
        case award:
            let over = (price ?? "").isEmpty ? "" : String(localized: " über \(price ?? "")")
            return FirmMail(
                subject: String(localized: "Auftragserteilung"),
                content: String(localized: "\(hello)\n\nwir beauftragen Sie auf Grundlage Ihres Angebots\(over) ")
                    + String(localized: "für das Bauvorhaben\(at). Die schriftliche Bestätigung folgt.\n\n\(bye)"))
        default:
            return nil
        }
    }
}

/// MA-23a: what „E-Mail-Vorschau“ (screen 70) shows; `kind`/`refId` are the `outgoing` row „Senden“ writes.
struct MailPreview: Equatable, Identifiable, Sendable {
    let kind: String
    let refId: String
    let firmId: String
    let firmName: String
    let email: String
    let mail: FirmMail

    var id: String { "\(kind):\(refId)" }
}
