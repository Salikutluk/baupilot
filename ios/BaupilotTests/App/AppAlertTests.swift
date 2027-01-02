import XCTest
@testable import Baupilot

final class AppAlertTests: XCTestCase {
    func testEveryTextIsByteEqualToTheTable() {
        let expected: [(AppAlert, String)] = [
            (.loginInvalidCredentials, "Anmeldung fehlgeschlagen. E-Mail und Passwort prüfen."),
            (.offline, "Keine Internetverbindung. Prüfen Sie Ihr Netz und versuchen Sie es erneut."),
            (.serverDown, "Der Server antwortet gerade nicht. Versuchen Sie es in ein paar Minuten erneut."),
            (.forbidden, "Dafür fehlt Ihnen die Berechtigung. Fragen Sie den Bauherrn."),
            (.sessionExpired, "Ihre Anmeldung ist abgelaufen. Bitte melden Sie sich erneut an."),
            (.loginRateLimited, "Zu viele Versuche. Bitte später erneut versuchen."),
            (.loginNotConfigured, "Backend nicht eingerichtet."),
            (.loginUnknown, "Anmeldung fehlgeschlagen."),
            (.signOffNeedsSignature, "Bitte zuerst unterschreiben."),
            (.importNotPDF, "Nur PDF-Dateien können importiert werden."),
            (.importTooLarge, "Die Datei ist größer als 50 MB."),
            (.saveFailed, "Speichern fehlgeschlagen."),
            (.noFirmEmail, "Für diese Firma ist keine E-Mail-Adresse hinterlegt."),
            (.reminderQueued, "Die Erinnerung an die Firma wird gesendet."),
            (.awardQueued, "Die Auftragsmitteilung an die Firma wird gesendet."),
            (.noMailApp, "Kein E-Mail-Programm gefunden."),
            (.noFile, "Zu diesem Dokument gibt es keine PDF-Datei."),
            (.noProtocol, "Für dieses Gewerk liegt noch kein unterschriebenes Protokoll vor."),
            (.downloadFailed, "Die PDF-Datei konnte nicht geladen werden."),
            (.resetSent, "Wenn es ein Konto zu dieser E-Mail gibt, kommt gleich ein Link zum Zurücksetzen."),
            (.resetFailed, "Der Link konnte nicht angefordert werden."),
            (.verifySent, "Die E-Mail ist unterwegs."),
            (.verifyLater, "Bitte später erneut versuchen."),
            (.projectNameMissing, "Bitte einen Namen eingeben."),
            (.projectCreateFailed, "Das Bauvorhaben konnte nicht angelegt werden. Das Anlegen braucht Internet."),
            (.projectCreateForbidden, "Nur ein Bauherr kann ein Bauvorhaben anlegen."),
            (.inviteEmailInvalid, "Bitte eine gültige E-Mail-Adresse eingeben."),
            (.inviteFailed, "Die Einladung konnte nicht gesendet werden. Das Einladen braucht Internet."),
            (.inviteForbidden, "Einladen kann nur, wer das Bauvorhaben angelegt hat."),
            (.inviteSent, "Die Einladung ist gesendet."),
            (.inviteCancelled, "Die Einladung ist zurückgezogen."),
            (.inviteCancelFailed, "Die Einladung konnte nicht zurückgezogen werden. Das Zurückziehen braucht Internet."),
            (.inviteOtherAccount, "Die Einladung gilt für ein anderes Konto. Bitte abmelden und den Link erneut öffnen."),
            (.inviteAccepted, "Sie sind dem Bauvorhaben beigetreten."),
            (.inviteAcceptFailed, "Die Einladung konnte nicht angenommen werden. Der Link ist abgelaufen, wurde schon benutzt oder zurückgezogen."),
            (.profileSaved, "Profil gesichert."),
            (.tradeDeletePhase, "Das Gewerk der aktuellen Bauphase kann nicht gelöscht werden."),
            (.tradeDeleteForbidden, "Gewerke löschen können Bauherr und Bauleitung."),
            (.tradeEditForbidden, "Gewerke ändern können Bauherr und Bauleitung."),
            (.tradeDone, "Als erledigt markiert"),
            (.planShifted, "Plan angepasst"),
            (.firmSaved, "Firma gesichert."),
            (.offerForbidden, "Das Dokument ist zugeordnet. Angebote mit Preis eintragen können Bauherr und Bauleitung."),
            (.passwordTooShort, "Das neue Passwort braucht mindestens 8 Zeichen."),
            (.passwordChanged, "Passwort geändert."),
            (.passwordFailed, "Das Passwort konnte nicht geändert werden. Aktuelles Passwort und Verbindung prüfen."),
            (.datesInvalid, "Bitte Daten als TT.MM.JJJJ eingeben."),
            (.datesSaved, "Termine gesichert."),
            (.templateSaved, "Vorlage gesichert."),
            (.accountDeleteFailed, "Das Konto konnte nicht gelöscht werden. Das Löschen braucht Internet."),
            (.photoSaved, "Foto gesichert."),
            (.photoInvalid, "Bitte ein JPG- oder PNG-Bild bis 5 MB wählen."),
            (.photoUploadFailed, "Das Foto ist auf diesem Gerät gesichert, aber noch nicht hochgeladen."),
            (.exportFailed, "Das ZIP konnte nicht erstellt werden."),
            (.providerDisabled, "Diese Anmeldung ist noch nicht eingerichtet. Bitte mit E-Mail und Passwort anmelden oder ein Konto erstellen."),
            (.registerPasswordShort, "Das Passwort braucht mindestens 8 Zeichen."),
            (.emailTaken, "Zu dieser E-Mail gibt es schon ein Konto. Bitte anmelden."),
            (.registrationInvalid, "Das Konto konnte so nicht angelegt werden. Bitte ein anderes Passwort wählen."),
            (.costsForbidden, "Kosten ändern können Bauherr und Bauleitung."),
            (.amountInvalid, "Bitte einen Betrag eingeben, z. B. 86,40 €."),
            (.expenseTitleMissing, "Bitte eintragen, was gekauft wurde."),
            (.expenseDateInvalid, "Bitte das Datum als TT.MM.JJJJ eingeben."),
            (.finalPriceSaved, "Endpreis gesichert."),
            (.expenseSaved, "Ausgabe gesichert."),
            (.expenseDeleted, "Ausgabe gelöscht."),
            (.selfSaved, "Eigenleistung gesichert."),
            (.selfRemoved, "Eigenleistung aufgehoben."),
            (.ownPointTitleMissing, "Bitte eingeben, was geprüft wurde."),
            (.paymentTitleMissing, "Bitte eintragen, wofür der Abschlag ist."),
            (.percentInvalid, "Bitte einen Anteil eingeben, z. B. 30 %."),
            (.paymentSaved, "Abschlag gesichert."),
            (.paymentDeleted, "Abschlag gelöscht."),
            (.fundingTitleMissing, "Bitte eine Bezeichnung eingeben, z. B. Sparkasse Baudarlehen."),
            (.interestInvalid, "Bitte einen Zinssatz eingeben, z. B. 3,45 %."),
            (.fundingSaved, "Geldquelle gesichert."),
            (.fundingDeleted, "Geldquelle gelöscht."),
            (.invoiceAmountInvalid, "Bitte den Rechnungsbetrag eingeben, z. B. 18.400 €."),
            (.invoiceNoTrade, "Bitte die Rechnung zuerst einem Gewerk zuordnen."),
            (.invoiceSaved, "Rechnung gesichert."),
            (.payUnbalanced, "Bitte den ganzen Betrag auf die Geldquellen verteilen."),
            (.paySaved, "Zahlung gesichert."),
            (.tradeAddForbidden, "Gewerke hinzufügen können Bauherr und Bauleitung."),
            (.tradeDuplicate, "Ein Gewerk mit diesem Namen gibt es in diesem Bauvorhaben schon."),
            (.tradeAdded, "Gewerk hinzugefügt."),
            (.tradeRestored, "Gewerk mit allen Daten zurückgeholt."),
            (.tradeOptionalForbidden, "Optionale Gewerke festlegen können Bauherr und Bauleitung."),
            (.tradeOptional, "Als optional markiert."),
            (.tradeFixed, "Fest eingeplant."),
        ]
        XCTAssertEqual(Set(expected.map(\.0)), Set(AppAlert.allCases))
        for (alert, text) in expected {
            XCTAssertEqual(Array(alert.rawValue.utf8), Array(text.utf8), "\(alert)")
            XCTAssertEqual(alert.text, text)
        }
    }

    func testLoginErrorsMapToTheirAlert() {
        XCTAssertEqual(AppAlert.login(.invalidCredentials), .loginInvalidCredentials)
        XCTAssertEqual(AppAlert.login(.offline), .offline)
        XCTAssertEqual(AppAlert.login(.serverDown), .serverDown)
        XCTAssertEqual(AppAlert.login(.rateLimited), .loginRateLimited)
        XCTAssertEqual(AppAlert.login(.notConfigured), .loginNotConfigured)
        XCTAssertEqual(AppAlert.login(.unknown), .loginUnknown)
        XCTAssertNil(AppAlert.login(.cancelled), "a cancelled Apple login shows no alert")
    }
}
