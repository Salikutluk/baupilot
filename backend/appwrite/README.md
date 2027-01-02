# Baupilot · Appwrite-Backend

Gemeinsames Backend für die Apps (Android zuerst, iOS kann es mitnutzen). Alles liegt als Code in diesem Ordner. Server: selbst gehostetes Appwrite 2.7 (Proxmox-VM) hinter dem Cloudflare Tunnel, Endpunkt `https://api.mybaupilot.app/v1`. Deployt wird über den Workflow **Backend deploy** (`.github/workflows/backend-deploy.yml`, Skript `deploy/deploy.sh`), siehe „Deployment“.

## Inhalt

| Datei | Zweck |
|---|---|
| `appwrite.config.json` | Appwrite-CLI-Konfiguration (geprüft mit CLI 28.19): Endpunkt `https://api.mybaupilot.app/v1`, Projekt-ID `baupilot`, Datenbank `baupilot` mit 19 Tabellen (M10: `templates`; Kosten: `expenses`, `budget`; Abschläge: `payments`; Finanzierung: `funding`), drei Buckets (M10: `avatars`), drei Teams, E-Mail-Anmeldung, Rechte, acht Functions |
| `functions/deadline-reminders/` | täglich 06:00 UTC: Push „Fristen-Erinnerung“ über Appwrite Messaging (FCM/APNs) |
| `functions/project-cleanup/` | beim Löschen einer `projects`-Zeile: entfernt alle Zeilen und Dateien des Projekts |
| `functions/firm-mail/` | bei jeder neuen/geänderten `outgoing`-Zeile: Mangel-Erinnerung, Angebots-Erinnerung oder Auftragsmitteilung als E-Mail an die Firma; idempotent je Zeilen-ID, setzt `sentAt` |
| `functions/welcome-mail/` | bei jedem neuen Konto (`users.*.create`): eine Willkommens-E-Mail über Appwrite Messaging; idempotent je Nutzer, nicht für Firmen-Mail-Nutzer (`firm-…`) und Eingeladene ohne Passwort (`docs/willkommen-und-bestaetigung.md`) |
| `functions/merge-row/` | von den Apps ausgeführt (`{ table, rowId, row }`): vergleicht die Feld-Stempel auf dem Server und schreibt das Ergebnis (R8) mit den Zeilenrechten des Projekt-Teams; prüft Mitgliedschaft und Rolle im Projekt-Team (S1) |
| `functions/account/` | von den Apps ausgeführt (M10): `delete` löscht das eigene Konto, vorher allein verwaltete Bauvorhaben; aus anderen tritt der Nutzer aus |
| `functions/offer-analysis/` | bei neuen/geänderten `offers`- und `documents`-Zeilen: liest das Angebots-PDF mit Claude (`offers.analysis`) und vergleicht ab zwei Angeboten die eines Gewerks (`trades.offerComparison`); braucht das Secret `ANTHROPIC_API_KEY` |
| `functions/projects/` | von den Apps ausgeführt (S1): `create` legt Team `p-<projectId>` und Projektzeile an (jeder angemeldete Nutzer, der dadurch `bauherr` wird; S1-D13), `joined` trägt einen eingeladenen Nutzer nach der Annahme in sein Rollen-Team ein |
| `deploy/migrate-s1/` | einmalige, idempotente Migration auf S1 (Teams, Mitglieder, Zeilen- und Dateirechte); Ablauf in `docs/m10-s1.md` |
| `sites/invite/` | statische Seite für den Einladungslink: gibt die Parameter an die App weiter (`baupilot://invite?…`); online als `https://links.mybaupilot.app/invite/` (Cloudflare Pages, Root `backend/appwrite/sites`) |
| `deploy/deploy.sh` | legt das Projekt beim ersten Lauf an und gleicht es bei jedem Lauf ab (siehe „Deployment“) |
| `sites/verify/` | statische Seite „E-Mail bestätigen“ für den Link aus Appwrites Bestätigungs-Mail (`updateVerification`, ohne Anmeldung); online als `https://links.mybaupilot.app/verify/`. Die Apps fordern die Mail direkt nach „Konto erstellen“ an |
| `sites/reset/` | statische Seite „Neues Passwort“ für den Recovery-Link (`updateRecovery`); online als `https://links.mybaupilot.app/reset/` |
| `test/` | `node --test`-Tests für Konfiguration und die reine Logik der Functions |

Tests (ohne Netzwerk, ohne Abhängigkeiten): `cd backend/appwrite && npm test` (`node --test`; ein Verzeichnis als Argument scheitert ab Node 22).

## Deployment

Workflow `.github/workflows/backend-deploy.yml` auf `k3s-runners`: läuft bei jedem Push auf `main`, der `backend/appwrite/**` ändert, und manuell („Run workflow“). Zuerst die Tests, dann `deploy/deploy.sh` (Appwrite-CLI 28.19.0, fest gepinnt). Das Skript ist idempotent:

1. Anmeldung an der Konsole mit dem Betreiberkonto (E-Mail + Passwort; selbst gehostet geht das ohne Browser).
2. Projekt `baupilot` („Baupilot“) anlegen, falls es fehlt; sonst nichts.
3. Plattformen anlegen bzw. aktualisieren: Android `de.baupilot` (ID `android`), Apple `de.baupilot.app` (ID `ios`).
4. `push settings` (Dienste, E-Mail-Anmeldung), `push table`, `push bucket`, `push team`, `push function` (wartet auf die Builds).
5. Optional Messaging-Anbieter `fcm` und `apns`, wenn die Geheimnisse gesetzt sind.

Anmeldemethoden: nur E-Mail + Passwort (dazu Einladungen und JWT); Magic-URL, E-Mail-OTP, Telefon und anonym sind aus. Meldet die CLI für eine einzelne Ressource `✗ Error` (sie endet dabei trotzdem mit 0), bricht das Skript ab.

Gelöscht wird nie etwas (kein `--prune`): Spalten oder Tabellen, die aus der Konfiguration verschwinden, bleiben auf dem Server.

GitHub-Einstellungen (Settings → Secrets and variables → Actions, Umgebung `appwrite-production` wird beim ersten Lauf angelegt):

| Name | Art | Pflicht | Inhalt |
|---|---|---|---|
| `APPWRITE_EMAIL` | Secret | ja | E-Mail des Konsolen-Kontos (ohne MFA, sonst scheitert die Anmeldung im CI) |
| `APPWRITE_PASSWORD` | Secret | ja | Passwort dazu |
| `APPWRITE_ORGANIZATION_ID` | Variable | nein | Organisation für das neue Projekt; leer = die erste des Kontos |
| `FCM_SERVICE_ACCOUNT_JSON` | Secret | nein | Firebase-Service-Account-JSON → Anbieter `fcm` |
| `APNS_AUTH_KEY` | Secret | nein | Inhalt der `.p8`-Datei → Anbieter `apns` |
| `APNS_AUTH_KEY_ID`, `APNS_TEAM_ID` | Secret | nein | Schlüssel-ID und Team-ID |
| `ANTHROPIC_API_KEY` | Secret | nein | Schlüssel für `offer-analysis`; ohne ihn bleibt die Function untätig |
| `SMTP_USERNAME`, `SMTP_PASSWORD` | Secret | nein | SMTP-Zugang (z. B. Brevo) → E-Mail-Anbieter `smtp` in Messaging (`firm-mail`, `welcome-mail`) und Projekt-SMTP (Einladung, Bestätigung, Passwort); ohne ihn verschicken `firm-mail` und `welcome-mail` nichts, und Appwrites eigene Mails laufen über `_APP_SMTP_*` |
| `SMTP_HOST`, `SMTP_PORT`, `SMTP_FROM_EMAIL` | Variable | nein | Vorgabe `smtp-relay.brevo.com`, `587` (STARTTLS), `invite@mybaupilot.app` |
| `APNS_SANDBOX` | Variable | nein | `true` (Vorgabe, Debug-Builds) oder `false` |

Lokal ohne Netzwerk prüfen, welche Befehle laufen würden: `APPWRITE_EMAIL=x APPWRITE_PASSWORD=x DRY_RUN=1 deploy/deploy.sh`.

Die Konfiguration enthält weder `vars` noch Schlüssel oder Geheimnisse und darf keine enthalten. Der Apple-OAuth-Anbieter steht nicht in der Datei; er wird in der Konsole angelegt. Die Functions bekommen ihren API-Schlüssel zur Laufzeit über den dynamischen Schlüssel (`x-appwrite-key`) mit den Bereichen aus der Konfiguration.

Voraussetzungen auf dem Server: Laufzeit `node-22` in `_APP_FUNCTIONS_RUNTIMES` freigeschaltet; für `firm-mail` und `welcome-mail` ein E-Mail-Anbieter in Messaging (legt `deploy.sh` aus `SMTP_*` an). Appwrites eigene Mails (Einladung, Passwort, Bestätigung) nutzen dasselbe SMTP-Konto: `deploy.sh` setzt es aus `SMTP_*` als Projekt-SMTP (`project update-smtp`); nur ohne `SMTP_*` greift `_APP_SMTP_*` aus der Server-`.env`.

## Zugriffsmodell

S1 (M10, `docs/m10-s1.md`): ein Team je Projekt, Zeilen- und Dateisicherheit.

- Projekt-Team `p-<projectId>` mit den Mitgliedsrollen `bauherr`, `architekt`, `handwerker` (Anleger zusätzlich `owner`). Drei Rollen-Teams `bauherr`, `architekt`, `handwerker` für die Rollenrechte: `merge-row` ausführen und Dateien hochladen (alle drei).
- Alle Tabellen `rowSecurity: true` ohne Tabellenrechte. Jede Zeile: Lesen für das Projekt-Team; Ändern für die schreibenden Rollen im Projekt-Team – `steps`, `photos`, `signatures`, `protocols`, `defects`, `documents`, `members`, `inspections`, `outgoing` alle drei, `projects`, `trades`, `offers`, `notifications`, `firms`, `expenses`, `budget`, `payments`, `funding` nur `bauherr` und `architekt` (`expenses`, `budget`, `payments` und `funding` lesen auch nur diese beiden); Löschen der `projects`-Zeile nur `bauherr`.
- Geschrieben wird über `merge-row` (setzt die Rechte); Projekte legt nur `projects` an, ohne Projektzeile schreibt `merge-row` nichts.
- `outgoing` (M9): alle drei Teams legen Zeilen an (`kind` = `defect-reminder` | `offer-reminder` | `award`, `refId`, `firmId`, `createdBy`); nur `firm-mail` setzt `sentAt` bzw. `error` (`no-firm`, `no-email`, `no-ref`).
- Buckets `photos` (jpg/jpeg, 20 MB) und `pdfs` (pdf, 50 MB): Verschlüsselung und Virenscan an, `fileSecurity: true`; Anlegen für die drei Rollen-Teams, jede Datei trägt Lesen für ihr Projekt-Team; kein Löschen durch Clients.
- `members`-Zeilen adressieren weiter die Pushes; die Rechte kommen aus dem Projekt-Team.
- Der Push enthält nur eine Anzahl und ein Datum („2 Mängel mit Frist bis 20.12.2026“) und die Daten `{target: "defects", projectId}`, keinen Mangeltitel, keine Adresse, keine Namen.

## Betreiber-Checkliste

Konsolidiert in `docs/operator-checkliste.md`.

Das braucht Ihre Konten und wird nicht vom Entwicklungsteam ausgeführt.

1. GitHub-Secrets `APPWRITE_EMAIL` und `APPWRITE_PASSWORD` setzen (siehe „Deployment“).
2. Workflow **Backend deploy** ausführen. Er legt das Projekt `baupilot` mit beiden Plattformen an und pusht Einstellungen, Tabellen, Buckets, Teams und Functions.
3. Firebase-Projekt: Android-App `de.baupilot` hinzufügen. Die vier Werte als `baupilot.fcm.*` in `android/local.properties` eintragen. Die Service-Account-JSON als Secret `FCM_SERVICE_ACCOUNT_JSON` hinterlegen; der nächste Deploy legt den Anbieter **`fcm`** an.
4. Apple-OAuth-Anbieter (gemeinsam mit iOS): Zugangsdaten in der Konsole eintragen. iOS nutzt das Rückruf-Schema `appwrite-callback-<projectId>`.
5. Testnutzer den Teams `bauherr`, `architekt` oder `handwerker` hinzufügen.
6. `baupilot.appwrite.projectId` in `android/local.properties` setzen, dann den Debug-Build auf `Medium_Phone_API_36.1` oder einem Gerät installieren.
7. **Flugmodus-Test (A2):** online anmelden; Flugmodus an; auf dem Fensterschritt F8 „In Ordnung“ mit Foto und eine Messung speichern; App beenden; Flugmodus aus. Binnen weniger Minuten erscheinen die Zeilen in `steps` und `photos` und die Datei im Bucket in der Konsole, und die Outbox ist leer (`adb shell run-as de.baupilot sqlite3 databases/baupilot.db 'select count(*) from outbox'`).
8. **Lösch-Test (A3b):** `deleteProject` über einen reinen Debug-Pfad auslösen (optional ein `adb shell am broadcast`-Empfänger in `src/debug`) oder die `projects`-Zeile in der Konsole löschen. Danach sind alle Zeilen des Projekts und alle Dateien unter `<projectId>/` in beiden Buckets weg.
9. **iOS (APNs):** Die iOS-Plattform `de.baupilot.app` legt der Deploy an. Für den Anbieter **`apns`** die Secrets `APNS_AUTH_KEY` (`.p8`-Inhalt), `APNS_AUTH_KEY_ID`, `APNS_TEAM_ID` setzen (Sandbox ist Vorgabe) und den Deploy erneut ausführen. `deadline-reminders` bleibt unverändert: Der Push adressiert nur Nutzer (`users`), daher erreicht er FCM- und APNs-Ziele.
10. **iOS-Pushtest:** im Simulator mit `xcrun simctl push booted de.baupilot.app payload.apns` (Nutzlast mit `target: "defects"` und `projectId`); auf einem Gerät `deadline-reminders` manuell ausführen.
11. `deadline-reminders` einmal manuell in der Konsole ausführen. Die Benachrichtigung kommt auf dem Gerät an; ein Tipp darauf öffnet die Mängelansicht.

## Hinweise zur Konfiguration

- M9-Spalten: `defects.status` (`open` | `resolved`, Vorgabe `open`), `resolvedAt`, `resolvedBy`; `offers.state` (`pending` | `awarded` | `declined`), `awardedAt`, `firmId`; `notifications.readAt` (`unread` bleibt für alte Clients). `defects.responsible` nennt die Firma mit ihrem Namen aus `firms`.
- UX-Review 2 (Entscheidung des Nutzers vom 27.12.2026): `payments.dueDate` (Fälligkeit eines Abschlags, `JJJJ-MM-TT`), `defects.resolvedPhotoId` (Foto zur Behebung: `fileId` einer `photos`-Zeile mit `ownerTable = defects`, `ownerId` = Mangel), `expenses.documentId` (Beleg einer Ausgabe, wie `payments.documentId`). Alle optional; der geplante Einzug steht schon in `projects.moveIn`.
- Nutzer-Prefs der Benachrichtigungs-Schalter (W2): `notifyDeadlines` („Fristen & Termine“), `notifyDocuments` („Neue Dokumente“), `weeklyDigest` („Wochenrückblick“). `deadline-reminders` lässt Mitglieder mit `notifyDeadlines: false` aus; fehlende Prefs gelten als an.
- `merge-row`: gleiche Regel wie die Apps (höherer Stempel `(at, by)` gewinnt, bei gleichem Stempel der größere kanonische JSON-Wert, `deleted` ist ein Feld). Gleichstand mit verschiedenem Wert vergleicht der Server die gespeicherte Form (JSON-Spalten als Text); das betrifft nur dasselbe Gerät mit derselben Millisekunde.

- Spaltentypen (Format seit CLI 13.3, mit CLI 28.19 geprüft): Text und JSON-Zeichenketten sind `varchar` mit Größe, große Nutzlasten (`stamps`, `detail`, `viewer`, `strokes`, `contentJson`) sind `longtext`. `required: true` verlangt in der CLI ausdrücklich `default: null`.
- Jede Tabelle hat den Index `idx_projectId`; `steps` und `members` zusätzlich einen eindeutigen Index auf (`projectId`, `stepKey`) bzw. (`projectId`, `userId`).
- `project-cleanup` hört auf das Ereignis `databases.baupilot.tables.projects.rows.*.delete` (TablesDB-Ereignisformat von Appwrite 1.8); der Konfigurationstest hält die Zeichenkette fest.
- Der Zeitplan `0 6 * * *` gilt in UTC (07:00 bzw. 08:00 Uhr in Berlin). Das „heute“ der Function wird in `Europe/Berlin` berechnet.
- Doppelte Ausführung ist ungefährlich: Die Nachrichten-ID ist je Tag und Projekt fest; ein bekannter Wert (409) zählt als übersprungen.
