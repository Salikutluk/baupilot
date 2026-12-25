package de.baupilot.app

import kotlinx.serialization.Serializable

/**
 * docs/ux-review-rollen.md MA-23c: subject and text of a firm e-mail, the same template as `composeMail` in
 * backend/appwrite/functions/firm-mail/src/mail.js (FirmMailTest pins the texts of firm-mail.test.mjs).
 */
@Serializable
data class FirmMail(val subject: String, val content: String) {
    companion object {
        const val DEFECT_REMINDER = "defect-reminder"
        const val OFFER_REMINDER = "offer-reminder"
        const val AWARD = "award"

        /** [title]/[deadlineLabel] of a defect, [price] of an offer; null or blank leaves the part out, as `composeMail`. */
        fun compose(
            kind: String,
            firmName: String,
            address: String?,
            title: String? = null,
            deadlineLabel: String? = null,
            price: String? = null,
        ): FirmMail? {
            val at = if (address.isNullOrEmpty()) "" else " ($address)"
            val hello = "Guten Tag $firmName,"
            val bye = "Mit freundlichen Grüßen\nIhr Bauherr über Baupilot"
            return when (kind) {
                DEFECT_REMINDER -> FirmMail(
                    "Erinnerung: Mangel „$title“",
                    "$hello\n\nwir erinnern an den offenen Mangel „$title“ am Bauvorhaben$at. " +
                        "${if (deadlineLabel.isNullOrEmpty()) "" else "$deadlineLabel. "}Bitte melden Sie sich zur Behebung.\n\n$bye",
                )
                OFFER_REMINDER -> FirmMail(
                    "Erinnerung: Angebot",
                    "$hello\n\nwir warten noch auf Ihr Angebot für das Bauvorhaben$at. Bitte senden Sie es uns zu.\n\n$bye",
                )
                AWARD -> FirmMail(
                    "Auftragserteilung",
                    "$hello\n\nwir beauftragen Sie auf Grundlage Ihres Angebots${if (price.isNullOrEmpty()) "" else " über $price"} " +
                        "für das Bauvorhaben$at. Die schriftliche Bestätigung folgt.\n\n$bye",
                )
                else -> null
            }
        }
    }
}

/** MA-23a: what „E-Mail-Vorschau“ (screen 70) shows; [kind]/[refId] are the `outgoing` row „Senden“ writes. */
@Serializable
data class MailPreview(
    val kind: String,
    val refId: String,
    val firmId: String,
    val firmName: String,
    val email: String,
    val mail: FirmMail,
)
