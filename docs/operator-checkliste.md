# Operator-Checkliste

Braucht Konten, Geräte oder Push-Rechte des Nutzers; in Agentenläufen nicht ausgeführt.

Stand 29.11.2026. Jeder Schritt steht genau einmal hier; die älteren Abschnitte in den Berichten bleiben als Laufprotokoll und verweisen hierher. Spalte „Schließt“ nennt das Abnahmekriterium, das der Schritt belegt.

D24 (Android) und D6 (iOS) sind **kein** Operator-Schritt mehr (übernommen, `docs/m8-abschluss-offene-punkte.md` D-P2). Einspruch gegen D-P2 → Rücknahme R31 (nur `RootActions` und die Parameter mit Vorgabewert; `docs/m8-android-offene-punkte.md`). Stand 30.11.2026: vom Nutzer bestätigt (Klarstellung „d24-confirmation“: D24 bleibt übernommen, die Ausnahme in CLAUDE.md bleibt), siehe `docs/m8-abschluss-nachpruefung.md`.

## Repo & CI

| # | Schritt | Quelle | Schließt |
|---|---|---|---|
| 1 | Branch und Tag pushen: `git push origin design-v1`; prüfen mit `git ls-remote --tags origin design-v1`. `design-v1` ist ein annotiertes Tag-Objekt `e147ec2`, das auf den Commit `609b7f2` zeigt; am 29.11.2026 lieferte `git ls-remote` nichts. | `docs/m0-offene-punkte.md` Punkt 6 | M0 Punkt 6 |
| 2 | Den CI-Lauf von `.github/workflows/ci.yml` beobachten (Jobs `scripts`, `ios`, `android`). Erwartet: `scripts` grün; `ios` mit den bekannten 68 roten `ScreenSnapshotTests`; `android` ohne roten Snapshot. | `.github/workflows/ci.yml`, `docs/m0-offene-punkte.md` | M0 CI |
| 3 | Beim ersten CI-Vergleich M0 Punkt 10 beachten (Intel- gegen arm64-Rendering): kleine Pixelabweichungen können von der Runner-Architektur kommen. | `docs/m0-offene-punkte.md` Punkt 10 | M0 Punkt 10 |

## Backend (Appwrite selbst gehostet, `https://api.mybaupilot.app/v1`)

| # | Schritt | Quelle | Schließt |
|---|---|---|---|
| 4 | GitHub-Secrets `APPWRITE_EMAIL` und `APPWRITE_PASSWORD` (Konsolen-Konto ohne MFA) setzen; optional Variable `APPWRITE_ORGANIZATION_ID`. Details: `backend/appwrite/README.md` „Deployment“. | `docs/m8-android-offene-punkte.md:171`, `docs/m8-ios-offene-punkte.md:162`, `backend/appwrite/README.md:35,43` | A3a |
| 5 | Workflow **Backend deploy** (`.github/workflows/backend-deploy.yml`) ausführen: legt das Projekt `baupilot` mit Android- (`de.baupilot`) und iOS-Plattform (`de.baupilot.app`) an und pusht Einstellungen, Tabellen, Buckets, Teams und Functions. Danach läuft er bei jedem Push auf `main` unter `backend/appwrite/`. | `docs/m8-android-offene-punkte.md:172`, `backend/appwrite/README.md:36` | A3a, T1 |
| 6 | Apple-OAuth-Anbieter in der Konsole eintragen (gemeinsam für beide Plattformen); das iOS-Rückruf-Schema `appwrite-callback-<projectId>` zulassen. | `docs/m8-android-offene-punkte.md:174`, `docs/m8-ios-offene-punkte.md:164`, `backend/appwrite/README.md:38` | T1 |
| 7 | Testnutzer den Teams `bauherr`, `architekt` oder `handwerker` hinzufügen. | `docs/m8-android-offene-punkte.md:175`, `backend/appwrite/README.md:39` | A2, A3b |
| 8 | `deadline-reminders` einmal manuell in der Konsole ausführen; die Benachrichtigung kommt auf dem Gerät an, ein Tipp darauf öffnet die Mängelansicht. (Der Push adressiert nur Nutzer, daher erreicht er FCM- und APNs-Ziele; die Function bleibt unverändert.) | `docs/m8-android-offene-punkte.md:183`, `docs/m8-ios-offene-punkte.md:167`, `backend/appwrite/README.md:45` | T5 |

## Android

| # | Schritt | Quelle | Schließt |
|---|---|---|---|
| 9 | Firebase-Projekt: Android-App `de.baupilot` hinzufügen. Die vier Werte als `baupilot.fcm.applicationId`, `.apiKey`, `.projectId`, `.senderId` in `android/local.properties` eintragen (nicht committen). Die Service-Account-JSON als GitHub-Secret `FCM_SERVICE_ACCOUNT_JSON` setzen; der nächste Deploy legt den Anbieter **`fcm`** an. | `docs/m8-android-offene-punkte.md:173`, `backend/appwrite/README.md:37` | T5 |
| 10 | `baupilot.appwrite.projectId` in `android/local.properties` setzen; den Debug-Build auf `Medium_Phone_API_36.1` oder einem Gerät installieren. | `docs/m8-android-offene-punkte.md:176`, `backend/appwrite/README.md:40` | Voraussetzung für 11, 12 |
| 11 | **Flugmodus-Test (A2):** online anmelden; Flugmodus an; auf dem Fensterschritt F8 „In Ordnung“ mit Foto und eine Messung speichern; App beenden; Flugmodus aus. Binnen weniger Minuten erscheinen die Zeilen in `steps` und `photos` und die Datei im Bucket, und die Outbox ist leer (`adb shell run-as de.baupilot sqlite3 databases/baupilot.db 'select count(*) from outbox'`). | `docs/m8-android-offene-punkte.md:177`, `backend/appwrite/README.md:41` | A2 |
| 12 | **Lösch-Ende-zu-Ende (A3b):** `deleteProject` über einen reinen Debug-Pfad auslösen (optional ein `adb shell am broadcast`-Empfänger in `src/debug`) oder die `projects`-Zeile in der Konsole löschen. Danach sind alle Zeilen des Projekts und alle Dateien unter `<projectId>/` in beiden Buckets weg. | `docs/m8-android-offene-punkte.md:184`, `backend/appwrite/README.md:42` | A3b |

## iOS

| # | Schritt | Quelle | Schließt |
|---|---|---|---|
| 13 | APNs-Anbieter **`apns`**: GitHub-Secrets `APNS_AUTH_KEY` (`.p8`-Inhalt), `APNS_AUTH_KEY_ID`, `APNS_TEAM_ID` setzen (Sandbox ist Vorgabe, Variable `APNS_SANDBOX=false` für Produktion), dann den Deploy erneut ausführen. | `docs/m8-ios-offene-punkte.md:163`, `backend/appwrite/README.md:43` | T5 |
| 14 | In `ios/Config/Local.xcconfig` `BAUPILOT_APPWRITE_PROJECT_ID`, `BAUPILOT_APNS_PROVIDER_ID` und `DEVELOPMENT_TEAM` setzen; die Push-Capability für die App-ID aktivieren. | `docs/m8-ios-offene-punkte.md:165` | Voraussetzung für 15 bis 17 |
| 15 | **Gerätetest A2:** einen Schritt und ein Foto im Flugmodus erfassen; Flugmodus aus; die Zeilen und die Datei in der Konsole prüfen. | `docs/m8-ios-offene-punkte.md:166` | A2 |
| 16 | **Lösch-Ende-zu-Ende A3b:** das Projekt als `bauherr` löschen; die Zeilen und die Bucket-Dateien sind weg, das zweite Gerät bereinigt. | `docs/m8-ios-offene-punkte.md:167` | A3b |
| 17 | **Pushtest:** im Simulator `xcrun simctl push booted de.baupilot.app payload.apns` (Nutzlast mit `target: "defects"` und `projectId`); auf einem Gerät `deadline-reminders` manuell ausführen (siehe 8) und die APNs-Zustellung prüfen. | `docs/m8-ios-offene-punkte.md:168`, `backend/appwrite/README.md:44` | T5 |

## Barrierefreiheit (manuell)

| # | Schritt | Quelle | Schließt |
|---|---|---|---|
| 18 | **Android Accessibility Scanner** (R20): Debug-App auf Gerät oder Emulator mit API 26+ installieren; Scanner aktivieren; alle 34 Screens in der Reihenfolge von `design/screens.md`, je hell und dunkel, prüfen. Je Befund Screen, Modus, Element, Kategorie und Scanner-Text notieren; Kontrast-Befunde mit `design/tokens.json` vergleichen; Befunde nur zu Platzhalter-Links oder den FlBad-Fliesen (35,25 × 44 dp) mit dieser Begründung vermerken; Befunde in `docs/m7-android-offene-punkte.md` unter R4 eintragen. Ein Token-Paar-Befund ist eine eigene Aufgabe, nicht Teil dieses Laufs. Zusätzlich mit TalkBack den Login-Screen prüfen: jedes Feld ein Halt (D-R7). | `docs/m7-android-offene-punkte.md:392-402` | R4, R20 |
| 19 | **iOS Accessibility Inspector** (R16): `xcodegen generate`, Debug-Build auf iPhone 15 (Simulator); Screens mit `xcrun simctl launch booted <bundle-id> -BaupilotScreen <Name>` öffnen; je Screen hell und dunkel Audit, Fokusreihenfolge, Labels und Touch-Ziele (≥ 44 pt) prüfen; die besonderen Fokus-Stopps (Gefälle-Karte, Kachelraster, Zeitplan-Diagramm, Unterschriftsfeld, Vorschau, Vergleichstabelle) und die XL-Prüfung (Stichprobe xxxL: AbnGewerke, Home, Zeitplan, SanBad) nach `docs/m7-ios-offene-punkte.md:629-649`. | `docs/m7-ios-offene-punkte.md:629-649` | R16 |
| 20 | **iOS M7 AC3, Entscheidung:** Token-Paar `ok`/`okInk` (dunkel) in `design/tokens.json` ändern bzw. die Suchfeld-Goldens neu freigeben; beides ist eine Entscheidung des Nutzers, bis dahin bleiben zwei Einträge in der `AuditAllowlist`. | `docs/m7-ios-offene-punkte.md:306,496` | M7 AC3 |

## M9 (Live-Daten & Aktionen)

| # | Schritt | Quelle | Schließt |
|---|---|---|---|
| 21 | Backend neu pushen: erledigt der Workflow **Backend deploy** bei jedem Push auf `main` (neue Spalten in `defects`, `offers`, `notifications`; neue Tabellen `firms`, `outgoing`; Functions `firm-mail`, `merge-row`; `deadline-reminders` liest die Nutzer-Prefs). | `docs/m9-android-offene-punkte.md` (PR 2) | M9 Backend |
| 22 | E-Mail-Versand: in der Konsole einen Messaging-SMTP-Anbieter (oder Mailgun/Sendgrid) anlegen. `firm-mail` legt je Firma einen reinen Mail-Nutzer `firm-…` an und schreibt an ihn. Die Firmen-Adressen in `firms` pflegen (Fixture: `…@example.com`, nicht zustellbar). | `backend/appwrite/README.md` | W5, W7 |
| 23 | Reset-Seite: `backend/appwrite/sites/` als Cloudflare-Pages-Projekt (Git, Root `backend/appwrite/sites`, Build `exit 0`, Ausgabe `.`) mit Domain `links.mybaupilot.app` veröffentlichen; die Web-Plattform `links` legt `deploy/deploy.sh` an. Recovery-URL der Apps: `https://links.mybaupilot.app/reset/` (iOS `Local.xcconfig` `BAUPILOT_APPWRITE_RESET_URL`, Android `local.properties` `baupilot.appwrite.resetUrl`). Die Mails verschickt Appwrite über das Projekt-SMTP aus Schritt 28. | `backend/appwrite/README.md` | W18 |
| 24 | **Test „Erinnern“:** im Testprojekt eine Firma mit echter Adresse anlegen, in der App „Erinnern“ tippen; die E-Mail kommt an, die `outgoing`-Zeile trägt `sentAt`. | `docs/milestones/M9-android.md` (Abnahme) | M9 AC5 |

## M10 (S1 Isolation je Projekt)

| # | Schritt | Quelle | Schließt |
|---|---|---|---|
| 25 | API-Schlüssel (`rows.read`, `rows.write`, `teams.read`, `teams.write`, `files.read`, `files.write`) anlegen; `backend/appwrite/deploy/migrate-s1` mit `DRY_RUN=1`, dann ohne ausführen – **vor** dem Merge des S1-PRs. | `docs/m10-s1.md` „Reihenfolge“ | S1 |
| 26 | Nach dem Merge (Deploy schaltet die Zeilensicherheit ein) die Migration noch einmal ausführen. | `docs/m10-s1.md` | S1 |
| 27 | Einladungsseite: dasselbe Pages-Projekt wie Schritt 23; Einladungs-URL der Apps `https://links.mybaupilot.app/invite/` (iOS `BAUPILOT_APPWRITE_INVITE_URL`, Android `baupilot.appwrite.inviteUrl`). Die Einladungs-Mail verschickt Appwrite über das Projekt-SMTP aus Schritt 28. | `docs/m10-s1.md` | S1, N3 |

## Willkommens-Mail und E-Mail-Bestätigung

| # | Schritt | Quelle | Schließt |
|---|---|---|---|
| 28 | GitHub-Secrets `SMTP_USERNAME` und `SMTP_PASSWORD` setzen (Brevo-Zugangsdaten); optional Variablen `SMTP_HOST`, `SMTP_PORT`, `SMTP_FROM_EMAIL`. Danach **Backend deploy** ausführen: legt den Messaging-Anbieter `smtp` und die Function `welcome-mail` an und setzt dasselbe Konto als Projekt-SMTP für Einladung, Bestätigung und Passwort (`_APP_SMTP_*` in der Server-`.env` ist dann nicht mehr nötig). Ohne den Anbieter kommt keine Willkommens-Mail (und keine Firmen-Mail). | `docs/willkommen-und-bestaetigung.md` | WB-1 |
| 29 | Bestätigungsseite: nichts zu tun, sie liegt im selben Pages-Projekt wie Schritt 23 (`/verify/`) und geht mit dem Merge online. Die Apps leiten die URL aus der Reset-URL ab (`…/reset/` → `…/verify/`), keine neue Einstellung. | `docs/willkommen-und-bestaetigung.md` | WB-2 |
| 30 | **Test:** in der App ein neues Konto mit echter Adresse anlegen. Es kommen zwei Mails: „Willkommen bei Baupilot“ und die Bestätigungs-Mail; der Link öffnet `links.mybaupilot.app/verify/` mit „Ihre E-Mail-Adresse ist bestätigt.“ In der Konsole steht beim Nutzer „Verified“. | `docs/willkommen-und-bestaetigung.md` | WB-1, WB-2 |

## Erledigt-Protokoll

| Datum | Schritt | Ergebnis | Wer |
|---|---|---|---|
|  |  |  |  |
