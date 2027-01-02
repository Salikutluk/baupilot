# Willkommens-Mail und E-Mail-Bestätigung

Wunsch des Nutzers (02.01.2027): „The user should also get an Welcome Email after the first registration. As well as the email verification should be implemented.“

## Ablauf

1. „Konto erstellen“ (Screen 51) legt das Konto an und meldet an, wie bisher.
2. **Willkommens-Mail (Server):** Appwrite löst `users.*.create` aus; die Function `welcome-mail` schickt über Appwrite Messaging (Anbieter `smtp`) eine Mail „Willkommen bei Baupilot“. Idempotent je Nutzer (feste Message-ID `w<sha256>`).
3. **Bestätigung (App):** direkt nach der erfolgreichen Registrierung fordert die App im Hintergrund `POST /account/verification` mit der URL `https://links.mybaupilot.app/verify/` an. Appwrite schickt die Bestätigungs-Mail über `_APP_SMTP_*` (Brevo, wie Einladung und Passwort).
4. Der Link öffnet `backend/appwrite/sites/verify/` (Cloudflare Pages). Die Seite ruft sofort `PUT /account/verification` auf (öffentlich, ohne Anmeldung) und zeigt das Ergebnis; Appwrite setzt `emailVerification = true`.

## Entscheidungen (kleine, später änderbare Punkte, Claude nach Fatihs Regel vom 06.12.2026)

| # | Entscheidung |
|---|---|
| WB-D1 | Bestätigung ist vorerst **weich**: die App läuft ohne bestätigte Adresse weiter, es gibt keinen neuen Screen und keine Sperre. Eine Pflicht-Bestätigung würde freigegebene Screens ändern und braucht ein Design, daher Fatihs Entscheidung. |
| WB-D2 | Zwei getrennte Mails: die Willkommens-Mail verweist auf die Bestätigungs-Mail. Appwrite kann die Bestätigung nur selbst schicken (der Server-Schlüssel kann keinen Bestätigungslink erzeugen). |
| WB-D3 | Keine Willkommens-Mail für Firmen-Mail-Nutzer (`firm-…`, von `firm-mail` angelegt) und für Eingeladene ohne Passwort (sie haben schon die Einladungs-Mail). |
| WB-D4 | Die Bestätigungs-URL wird aus der Reset-URL abgeleitet (`…/reset/` → `…/verify/`), damit keine neue Einstellung in `Local.xcconfig` / `local.properties` nötig ist. Ohne Reset-URL wird keine Bestätigung angefordert. |
| WB-D5 | Beide Apps schicken `X-Appwrite-Locale: de`, damit Appwrites eigene Mails (Bestätigung, Passwort, Einladung) deutsch sind; ohne den Kopf nimmt der Server Englisch. Mit der Mehrsprachigkeit kann das später der App-Sprache folgen. |
| WB-D6 | Willkommens-Mail nur deutsch und als Klartext, wie die Firmen-Mails. |
| WB-D7 | Der Messaging-Anbieter `smtp` kommt aus GitHub-Secrets (`deploy.sh`), wie `fcm`/`apns`; er schaltet auch `firm-mail` frei. |

## WB-3 Hinweis in der App

Fatih wählte am 02.01.2027 (Karte) „Show a reminder in the app“ und gab das Design am selben Tag frei („yes looks good, implement“, Vorschau https://claude.ai/artifact/QavUBcnFWk64ZpuPE7tB7W).

- Neuer Zustand der Übersicht: `state = 'bestaetigen'` in `design/prototype/IosHome.dc.html` / `AndHome.dc.html`, Streifen oben wie ES-9, Töne `wSoft`/`wFg` (iOS) bzw. `warnBg`/`warnFg` (Android), Text „Bitte E-Mail-Adresse bestätigen.“, Knopf „Erneut senden“. Zustandsbilder `docs/ux-review-2/erster-start/zustaende/Home_Bestaetigen_<ios|android>_<light|dark>.png`; Snapshot `Home_Bestaetigen` wie `Home_SyncFehler` (App-Golden gegen das Zustandsbild). Gemessen Android 1,67 / 1,54 %, iOS 1,62 / 1,45 % (Versatz der Übersicht darunter, der Streifen deckt sich); Fatih gab am 02.01.2027 (Karte) eigene Grenzen frei: Android 1,70 %, iOS 1,65 %, wie bei `Home_SyncFehler` und `Home_Beispiel`.
- Nur auf der Übersicht (Tab-Wurzel Home), nur im echten Projekt mit Konto, nie im Beispiel- oder Demo-Modus. Ein Sync-Streifen hat Vorrang.
- Stand kommt aus `GET /account` (`emailVerification`), geprüft beim Start, nach der Anmeldung und bei jeder Rückkehr in die App; offline oder bei Fehlern kein Streifen.
- „Erneut senden“: `POST /account/verification` mit der Verify-URL; danach Hinweis „Die E-Mail ist unterwegs.“, bei 429 „Bitte später erneut versuchen.“, sonst der übliche Fehlertext.
- Kein Schließen; die App bleibt voll nutzbar.

## Offen

- Registrierung per Google/Apple (derzeit aus): solche Konten haben kein Passwort und bekämen mit WB-D3 keine Willkommens-Mail; beim Einschalten anpassen.
