import XCTest
@testable import Baupilot

final class AppAlertTests: XCTestCase {
    func testEveryTextIsByteEqualToTheTable() {
        let expected: [(AppAlert, String)] = [
            (.loginInvalidCredentials, "Anmeldung fehlgeschlagen. E-Mail und Passwort prüfen."),
            (.loginOffline, "Keine Verbindung. Die Anmeldung braucht Internet."),
            (.loginRateLimited, "Zu viele Versuche. Bitte später erneut versuchen."),
            (.loginNotConfigured, "Backend nicht eingerichtet."),
            (.loginUnknown, "Anmeldung fehlgeschlagen."),
            (.signOffNeedsSignature, "Bitte zuerst unterschreiben."),
            (.importNotPDF, "Nur PDF-Dateien können importiert werden."),
            (.importTooLarge, "Die Datei ist größer als 50 MB."),
            (.noCamera, "Keine Kamera verfügbar."),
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
        ]
        XCTAssertEqual(Set(expected.map(\.0)), Set(AppAlert.allCases))
        for (alert, text) in expected {
            XCTAssertEqual(Array(alert.rawValue.utf8), Array(text.utf8), "\(alert)")
            XCTAssertEqual(alert.text, text)
        }
    }

    func testLoginErrorsMapToTheirAlert() {
        XCTAssertEqual(AppAlert.login(.invalidCredentials), .loginInvalidCredentials)
        XCTAssertEqual(AppAlert.login(.offline), .loginOffline)
        XCTAssertEqual(AppAlert.login(.rateLimited), .loginRateLimited)
        XCTAssertEqual(AppAlert.login(.notConfigured), .loginNotConfigured)
        XCTAssertEqual(AppAlert.login(.unknown), .loginUnknown)
        XCTAssertNil(AppAlert.login(.cancelled), "a cancelled Apple login shows no alert")
    }
}
