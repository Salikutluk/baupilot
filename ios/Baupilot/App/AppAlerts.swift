import Foundation

/// The fixed German alert texts of the app (D15, §5.10). The raw value is the German text; `text` looks it up in
/// Localizable.xcstrings (P9: key = German text).
enum AppAlert: String, CaseIterable, Sendable {
    case loginInvalidCredentials = "Anmeldung fehlgeschlagen. E-Mail und Passwort prüfen."
    /// docs/ux-review-feedback.md FB-18d: a missing network, a silent server (408, 5xx), a 403 and an expired session,
    /// wherever such a failure used to show a general message (`FailureTexts`). The login uses the first two too.
    case offline = "Keine Internetverbindung. Prüfen Sie Ihr Netz und versuchen Sie es erneut."
    case serverDown = "Der Server antwortet gerade nicht. Versuchen Sie es in ein paar Minuten erneut."
    case forbidden = "Dafür fehlt Ihnen die Berechtigung. Fragen Sie den Bauherrn."
    case sessionExpired = "Ihre Anmeldung ist abgelaufen. Bitte melden Sie sich erneut an."
    case loginRateLimited = "Zu viele Versuche. Bitte später erneut versuchen."
    case loginNotConfigured = "Backend nicht eingerichtet."
    case loginUnknown = "Anmeldung fehlgeschlagen."
    case signOffNeedsSignature = "Bitte zuerst unterschreiben."
    case importNotPDF = "Nur PDF-Dateien können importiert werden."
    case importTooLarge = "Die Datei ist größer als 50 MB."
    /// Storage error, unknown project, discarded draft, purged project and picker failure.
    case saveFailed = "Speichern fehlgeschlagen."
    /// M9 W5/W7/W8 (not in the prototype, like the M8 texts).
    case noFirmEmail = "Für diese Firma ist keine E-Mail-Adresse hinterlegt."
    case reminderQueued = "Die Erinnerung an die Firma wird gesendet."
    case awardQueued = "Die Auftragsmitteilung an die Firma wird gesendet."
    case noMailApp = "Kein E-Mail-Programm gefunden."
    case noFile = "Zu diesem Dokument gibt es keine PDF-Datei."
    case noProtocol = "Für dieses Gewerk liegt noch kein unterschriebenes Protokoll vor."
    case downloadFailed = "Die PDF-Datei konnte nicht geladen werden."
    case resetSent = "Wenn es ein Konto zu dieser E-Mail gibt, kommt gleich ein Link zum Zurücksetzen."
    case resetFailed = "Der Link konnte nicht angefordert werden."
    /// docs/willkommen-und-bestaetigung.md WB-3 „Erneut senden“ (Android `RootToasts`).
    case verifySent = "Die E-Mail ist unterwegs."
    case verifyLater = "Bitte später erneut versuchen."
    /// M10 S1: projects and invitations (not in the prototypes; Android `RootToasts`).
    case projectNameMissing = "Bitte einen Namen eingeben."
    case projectCreateFailed = "Das Bauvorhaben konnte nicht angelegt werden. Das Anlegen braucht Internet."
    case projectCreateForbidden = "Nur ein Bauherr kann ein Bauvorhaben anlegen."
    case inviteEmailInvalid = "Bitte eine gültige E-Mail-Adresse eingeben."
    case inviteFailed = "Die Einladung konnte nicht gesendet werden. Das Einladen braucht Internet."
    case inviteForbidden = "Einladen kann nur, wer das Bauvorhaben angelegt hat."
    case inviteSent = "Die Einladung ist gesendet."
    case inviteCancelled = "Die Einladung ist zurückgezogen."
    case inviteCancelFailed = "Die Einladung konnte nicht zurückgezogen werden. Das Zurückziehen braucht Internet."
    case inviteOtherAccount = "Die Einladung gilt für ein anderes Konto. Bitte abmelden und den Link erneut öffnen."
    case inviteAccepted = "Sie sind dem Bauvorhaben beigetreten."
    case inviteAcceptFailed = "Die Einladung konnte nicht angenommen werden. Der Link ist abgelaufen, wurde schon benutzt oder zurückgezogen."
    /// M10 A-P2/A-P6 (Android `RootToasts`).
    case profileSaved = "Profil gesichert."
    case tradeDeletePhase = "Das Gewerk der aktuellen Bauphase kann nicht gelöscht werden."
    case tradeDeleteForbidden = "Gewerke löschen können Bauherr und Bauleitung."
    /// docs/gewerke-verwalten.md (Android `RootToasts`, GV-A3).
    case tradeAddForbidden = "Gewerke hinzufügen können Bauherr und Bauleitung."
    case tradeDuplicate = "Ein Gewerk mit diesem Namen gibt es in diesem Bauvorhaben schon."
    case tradeAdded = "Gewerk hinzugefügt."
    case tradeRestored = "Gewerk mit allen Daten zurückgeholt."
    case tradeEditForbidden = "Gewerke ändern können Bauherr und Bauleitung."
    /// docs/haus-fragen.md: the Gewerk-Menü row „Als optional markieren“ / „Fest einplanen“.
    case tradeOptionalForbidden = "Optionale Gewerke festlegen können Bauherr und Bauleitung."
    case tradeOptional = "Als optional markiert."
    case tradeFixed = "Fest eingeplant."
    case tradeDone = "Als erledigt markiert"
    case planShifted = "Plan angepasst"
    case offerForbidden = "Das Dokument ist zugeordnet. Angebote mit Preis eintragen können Bauherr und Bauleitung."
    case firmSaved = "Firma gesichert."
    /// M10 data (decision 2, 6; Android `RootToasts`).
    case datesInvalid = "Bitte Daten als TT.MM.JJJJ eingeben."
    case datesSaved = "Termine gesichert."
    case templateSaved = "Vorlage gesichert."
    case accountDeleteFailed = "Das Konto konnte nicht gelöscht werden. Das Löschen braucht Internet."
    case photoSaved = "Foto gesichert."
    case photoInvalid = "Bitte ein JPG- oder PNG-Bild bis 5 MB wählen."
    case photoUploadFailed = "Das Foto ist auf diesem Gerät gesichert, aber noch nicht hochgeladen."
    case exportFailed = "Das ZIP konnte nicht erstellt werden."
    /// „Konto erstellen“ (Android `RootToasts`).
    case providerDisabled = "Diese Anmeldung ist noch nicht eingerichtet. Bitte mit E-Mail und Passwort anmelden oder ein Konto erstellen."
    case registerPasswordShort = "Das Passwort braucht mindestens 8 Zeichen."
    case emailTaken = "Zu dieser E-Mail gibt es schon ein Konto. Bitte anmelden."
    case registrationInvalid = "Das Konto konnte so nicht angelegt werden. Bitte ein anderes Passwort wählen."
    case passwordTooShort = "Das neue Passwort braucht mindestens 8 Zeichen."
    case passwordChanged = "Passwort geändert."
    case passwordFailed = "Das Passwort konnte nicht geändert werden. Aktuelles Passwort und Verbindung prüfen."

    /// docs/kosten-endpreis.md (Android `RootToasts`).
    case costsForbidden = "Kosten ändern können Bauherr und Bauleitung."
    case amountInvalid = "Bitte einen Betrag eingeben, z. B. 86,40 €."
    case expenseTitleMissing = "Bitte eintragen, was gekauft wurde."
    case expenseDateInvalid = "Bitte das Datum als TT.MM.JJJJ eingeben."
    case finalPriceSaved = "Endpreis gesichert."
    case expenseSaved = "Ausgabe gesichert."
    case expenseDeleted = "Ausgabe gelöscht."
    /// docs/eigenleistung.md (EL-A3).
    case selfSaved = "Eigenleistung gesichert."
    case selfRemoved = "Eigenleistung aufgehoben."
    /// docs/eigene-pruefpunkte.md (EP-I3).
    case ownPointTitleMissing = "Bitte eingeben, was geprüft wurde."
    /// docs/abschlagszahlungen.md (AZ-A4).
    case paymentTitleMissing = "Bitte eintragen, wofür der Abschlag ist."
    case percentInvalid = "Bitte einen Anteil eingeben, z. B. 30 %."
    case paymentSaved = "Abschlag gesichert."
    case paymentDeleted = "Abschlag gelöscht."
    /// docs/finanzierung.md.
    case fundingTitleMissing = "Bitte eine Bezeichnung eingeben, z. B. Sparkasse Baudarlehen."
    case interestInvalid = "Bitte einen Zinssatz eingeben, z. B. 3,45 %."
    case fundingSaved = "Geldquelle gesichert."
    case fundingDeleted = "Geldquelle gelöscht."
    /// docs/rechnungen.md (RE-I).
    case invoiceAmountInvalid = "Bitte den Rechnungsbetrag eingeben, z. B. 18.400 €."
    case invoiceNoTrade = "Bitte die Rechnung zuerst einem Gewerk zuordnen."
    case invoiceSaved = "Rechnung gesichert."
    case payUnbalanced = "Bitte den ganzen Betrag auf die Geldquellen verteilen."
    case paySaved = "Zahlung gesichert."

    var text: String { String(localized: String.LocalizationValue(rawValue)) }

    /// UX-4: success messages show as a toast for about 3 s (and are announced); errors and messages one must read stay
    /// alerts with „OK“.
    var isToast: Bool { Self.toasts.contains(self) }

    static let toasts: Set<AppAlert> = [
        .reminderQueued, .awardQueued, .inviteSent, .inviteAccepted, .profileSaved, .tradeAdded, .tradeRestored,
        .tradeOptional, .tradeFixed, .tradeDone, .planShifted, .firmSaved, .datesSaved, .templateSaved, .photoSaved,
        .passwordChanged, .finalPriceSaved, .expenseSaved, .expenseDeleted, .selfSaved, .selfRemoved,
        .paymentSaved, .paymentDeleted, .fundingSaved, .fundingDeleted,
    ]

    /// The alert of a refused login; a cancelled Apple login shows none.
    static func login(_ error: AuthError) -> AppAlert? {
        switch error {
        case .invalidCredentials: .loginInvalidCredentials
        case .offline: .offline
        case .serverDown: .serverDown
        case .rateLimited: .loginRateLimited
        case .notConfigured: .loginNotConfigured
        case .unknown: .loginUnknown
        case .cancelled: nil
        case .emailTaken: .emailTaken
        case .invalidRegistration: .registrationInvalid
        case .providerDisabled: .providerDisabled
        }
    }
}
