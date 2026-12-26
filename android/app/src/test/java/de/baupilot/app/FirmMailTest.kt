package de.baupilot.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/**
 * MA-23c: exactly the texts `composeMail` gives for the data of backend/appwrite/test/firm-mail.test.mjs
 * (firm „Fensterbau Weber GmbH“, defect „Drehstellung: …“ with „Frist 15.01.2027“, offer „9.850 €“, „Musterweg 12“).
 */
class FirmMailTest {
    private val firm = "Fensterbau Weber GmbH"
    private val bye = "Mit freundlichen Grüßen\nIhr Bauherr über Baupilot"

    @Test
    fun theThreeKindsMatchComposeMail() {
        assertEquals(
            FirmMail(
                "Erinnerung: Mangel „Drehstellung: Flügel bleibt nicht stehen“",
                "Guten Tag Fensterbau Weber GmbH,\n\nwir erinnern an den offenen Mangel „Drehstellung: Flügel bleibt nicht stehen“ " +
                    "am Bauvorhaben (Musterweg 12). Frist 15.01.2027. Bitte melden Sie sich zur Behebung.\n\n$bye",
            ),
            FirmMail.compose("defect-reminder", firm, "Musterweg 12", "Drehstellung: Flügel bleibt nicht stehen", "Frist 15.01.2027"),
        )
        assertEquals(
            FirmMail(
                "Erinnerung: Angebot",
                "Guten Tag Fensterbau Weber GmbH,\n\nwir warten noch auf Ihr Angebot für das Bauvorhaben (Musterweg 12). " +
                    "Bitte senden Sie es uns zu.\n\n$bye",
            ),
            FirmMail.compose("offer-reminder", firm, "Musterweg 12", price = "9.850 €"),
        )
        assertEquals(
            FirmMail(
                "Auftragserteilung",
                "Guten Tag Fensterbau Weber GmbH,\n\nwir beauftragen Sie auf Grundlage Ihres Angebots über 9.850 € " +
                    "für das Bauvorhaben (Musterweg 12). Die schriftliche Bestätigung folgt.\n\n$bye",
            ),
            FirmMail.compose("award", firm, "Musterweg 12", price = "9.850 €"),
        )
    }

    @Test
    fun missingPartsAreLeftOutAndUnknownKindsGiveNothing() {
        assertEquals(
            "Guten Tag Fensterbau Weber GmbH,\n\nwir erinnern an den offenen Mangel „X“ am Bauvorhaben. Bitte melden Sie sich zur Behebung.\n\n$bye",
            FirmMail.compose("defect-reminder", firm, null, "X")!!.content,
        )
        assertEquals(
            "Guten Tag Fensterbau Weber GmbH,\n\nwir beauftragen Sie auf Grundlage Ihres Angebots für das Bauvorhaben. Die schriftliche Bestätigung folgt.\n\n$bye",
            FirmMail.compose("award", firm, null)!!.content,
        )
        assertNull(FirmMail.compose("spam", firm, "Musterweg 12"))
    }

    @Test
    fun thePreviewRouteSurvivesTheSaver() {
        val preview = MailPreview(
            FirmMail.DEFECT_REMINDER, "defect-window-f2", "firm-weber", "Fensterbau Weber GmbH", "weber@example.com",
            FirmMail.compose(FirmMail.DEFECT_REMINDER, firm, "Musterweg 12", "F2 · Flügel fällt zu", "Frist 15.01.2027")!!,
        )
        val state = AppNavigationState().logIn().select(AppTab.Inspections).open(AppRoute.Mail(preview))
        val saved = with(AppNavigationState.Saver) { androidx.compose.runtime.saveable.SaverScope { true }.save(state) }
        assertEquals(state, AppNavigationState.Saver.restore(saved!!))
    }
}
