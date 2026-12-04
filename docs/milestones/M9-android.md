# M9 · Android · Live-Daten & Aktionen

**Ziel:** Erfasste Ergebnisse erscheinen sofort in der Android-App, und die vorhandenen Platzhalter-Steuerelemente bekommen echte Funktionen.

**Voraussetzung:** M8 · Android abgeschlossen. Operator-Schritte 4 bis 7 und 9, 10 aus `docs/operator-checkliste.md` erledigt (Appwrite-Projekt Frankfurt, Projekt-ID lokal eingetragen, Testnutzer in Teams, FCM), sonst lassen sich die Aufgaben nicht Ende zu Ende prüfen. M9 · iOS ist keine Voraussetzung; dieser Plan läuft für sich. M10 · Android darf parallel laufen.

**Umfang:** `android/`, das gemeinsame Appwrite-Backend (nur anlegen oder erweitern, nie Bestehendes brechen), `scripts/link-coverage.json` (nur Einträge verschieben, siehe Regeln), `CLAUDE.md` (eine Zeile) und `docs/m9-android-offene-punkte.md`. Nichts unter `ios/` ändern.

**Grundlage:** Screen-Audit und Plan vom 01.12.2026 (Docs „Baupilot screen audit“ und „Baupilot: plan for the open functions“, Phasen 1, 2 und 4). Entscheidungen des Nutzers vom 01.12.2026: Die Platzhalter-Regel ist für die hier verdrahteten Steuerelemente aufgehoben; für die offenen Fragen Q1 bis Q8 gelten die Standardantworten.

## Regeln für diesen Milestone

- Snapshots rendern weiter aus `MockRepository` mit `meta.now` = 18.12.2026. Live-Verhalten darf sich ändern, die 68 Referenzbilder nicht.
- Jede neue Aktion läuft nur über `RootActions`. Mit `AppActions.None` (Snapshots, Galerie, Demo, Platzhalter-Tests) bleibt jedes Steuerelement ohne Aktion.
- Jedes verdrahtete Steuerelement wandert in `scripts/link-coverage.json` von `placeholders` nach `links`, mit dem Android-UI-Test, der die Aktion belegt. `PlaceholderUiTest` ändert sich nur durch diese Verschiebung.
- Schreiben nur über `CaptureRepository` in den lokalen Speicher und die Outbox; kein Screen spricht direkt mit Appwrite.

## Aufgaben

### Regeln und Backend (gemeinsam mit iOS; überspringen, was schon besteht)

- [ ] `CLAUDE.md`: Die Ausnahme-Zeile (M8, Android D24 / iOS D6) um M9 erweitern: Die in M9 verdrahteten Steuerelemente handeln über `RootActions`.
- [ ] Tabelle `defects`: Spalten `status` (`open` | `resolved`, Vorgabe `open`), `resolvedAt`, `resolvedBy`.
- [ ] Tabelle `offers`: Spalten `state` (`pending` | `awarded` | `declined`), `awardedAt`, `firmId`.
- [ ] Neue Tabelle `firms` (`id`, `name`, `email`, `phone`, Sync-Spalten wie die übrigen Tabellen); `defects.responsible` und `offers.firmId` verweisen darauf. Fixture um Firmenkontakte ergänzen (Beispieladressen unter `example.com`).
- [ ] Tabelle `notifications`: Spalte `readAt`; `unread` bleibt für alte Clients lesbar.
- [ ] Appwrite Function `firm-mail` (Appwrite Messaging, E-Mail): Mangel-Erinnerung, Angebots-Erinnerung und Auftragsmitteilung an die Firma. Auslöser ist eine Zeile in der neuen Tabelle `outgoing` (`kind`, `refId`, `firmId`, `createdBy`), die der Client über die Outbox schreibt; idempotent je Zeilen-ID; Versand protokolliert `sentAt`. Tests unter `backend/appwrite/test/`.
- [ ] `deadline-reminders` beachtet die Benachrichtigungs-Einstellungen aus den Nutzer-Prefs (W2).
- [ ] Passwort-Reset-Seite auf Appwrite Sites (`backend/appwrite/sites/reset/`): Formular für das neue Passwort, ruft `updateRecovery`. Operator: Seite deployen und die URL als Plattform zulassen.
- [ ] Serverseitiges Zusammenführen (R8): Function `merge-row`, die Feld-Stamps auf dem Server vergleicht und schreibt; der Sync nutzt sie statt `getRow` + `upsertRow`. Alter Weg bleibt als Fallback, bis beide Plattformen umgestellt sind.

### Live-Daten

- [ ] **F1 Echtes „Heute“ (R21):** `LocalRepository.now()` liefert das Gerätedatum in Europe/Berlin; `MockRepository` bleibt beim 18.12.2026. Fristlabels, Tageszähler und der Chip „+4 Wochen“ rechnen damit.
- [ ] **F2 Status aus Erfassungen (R22):** Schrittzeilen, Elementstatus, Status-Badges der Gewerk-Übersichten, Fortschrittsbalken, Zähler auf der Übersicht und die Liste „Abnahmen je Gewerk“ werden aus den `steps`-Records abgeleitet. Je Lesemodell eine reine Funktion mit Unit-Tests (Fixture plus synthetische Schritte). Ohne Records ergibt sie genau das Fixture.
- [ ] **F3 Aktualisierung in der Sitzung:** `AppData` lädt neu, sobald sich `dataVersion` des lokalen Speichers ändert (nach eigenem Speichern oder einem Pull), nicht nur beim Aktivieren der App. Aktueller Screen und Scrollposition bleiben.
- [ ] **F4 Nächster Schritt:** Nach „In Ordnung“ öffnet der Prüfschritt den nächsten offenen Schritt des Elements; nach dem letzten geht es zurück zur Elementliste.

### Aktionen auf vorhandenen Steuerelementen

- [ ] **W1 Dokumente (6):** Die Suche filtert nach Titel, Firma und Meta, zusammen mit dem aktiven Filterchip.
- [ ] **W2 Profil (4):** Schalter werden lokal gespeichert; Benachrichtigungs-Schalter zusätzlich in den Appwrite-Nutzer-Prefs.
- [ ] **W3 Rauchwarnmelder (23):** Der Erinnerungs-Schalter wird am Schritt gespeichert; eingeschaltet plant er eine lokale Benachrichtigung zum jährlichen Prüftermin (F1).
- [ ] **W4 Offene Mängel (15):** „Behoben“ setzt den Mangel auf `resolved`; er verschwindet aus der Liste.
- [ ] **W5 Offene Mängel (15) und Vergleich (8):** „Erinnern“ schreibt eine `outgoing`-Zeile; `firm-mail` schickt die E-Mail an die Firma. Bestätigung als Hinweis; ohne Firmen-E-Mail ein Hinweis statt Versand.
- [ ] **W6 Mitteilungen (9):** Lesestatus je Zeile (Öffnen markiert gelesen) und „Alle gelesen“; der Zähler an der Glocke folgt.
- [ ] **W7 Vergleich (8):** „Wagner beauftragen“ setzt das Angebot auf `awarded`, die anderen auf `declined`, ändert den Gewerk-Status und schreibt eine Auftragsmitteilung an die Firma (`outgoing`, Art `award`). Vorher Bestätigungsdialog des Systems.
- [ ] **W8 Vergleich (8):** „Rückfrage“ öffnet das Mail-Programm des Geräts an die Firma, Betreff mit dem Angebot.
- [ ] **W9 Dokument ansehen (7):** Echte PDF-Anzeige (R24): Datei aus dem Bucket `pdfs` laden und lokal zwischenspeichern, Anzeige mit `PdfRenderer`; Teilen über das System-Teilen-Menü. Fixture-Dokumente ohne Datei zeigen weiter die gezeichnete Seite.
- [ ] **W10 Erdarbeiten (16) und Zimmerer (19):** „PDF“ öffnet das unterschriebene Protokoll im Viewer aus W9.
- [ ] **W11 Dokument ansehen (7):** „Gewerk oder Typ ändern“ ändern Gewerk oder Dokumentart über eine Systemauswahl.
- [ ] **W12 Druckprobe (26):** Startzeit und Endwert werden am Schritt gespeichert; der Timer zählt ab der gespeicherten Startzeit; „In Ordnung“ über den bestehenden Schritt-Weg.
- [ ] **W13 Raumprüfung Bad (32):** Tippen auf eine Fliese schaltet „hohl“ um; die Ergebnisse werden am Schritt gespeichert, die Ergebniszeile zählt sie.
- [ ] **W14 Raumprüfung Wohnen (34):** Wandchips wählen die Wand, zu der Foto und Ergebnis gehören; Wert `wall` am Schritt. „In Ordnung“ speichert auf Android schon.
- [ ] **W15 Belegreife (30):** „Tag 6 eintragen“ fragt den Messwert in einem Systemdialog ab und speichert ihn; das Diagramm zeichnet die gespeicherten Tage.
- [ ] **W16 Elektro-Prüfungen (21–23):** „Mangel“ speichert vor dem Öffnen des Formulars den Status `defect` am Schritt, wie iOS.
- [ ] **W17 Fenster – Elemente (11):** Filterchips filtern die Elemente nach Status (aus F2); „Alle 6“ klappt das Geschoss auf.
- [ ] **W18 Login (1):** „Passwort vergessen“ fragt die E-Mail in einem Dialog ab und ruft Appwrite `createRecovery` mit der URL der Reset-Seite auf.
- [ ] **W19 Login:** „Mit Google anmelden“ über Appwrite OAuth (Anbieter `google`), Ablauf wie Apple auf iOS; neue Methode `logInWithGoogle` in `AppActions`/`RootActions`. Operator: Google-OAuth-Client in der Appwrite-Konsole eintragen.
- [ ] **W20 Gewerk (5):** Die Angebote Lorenz und Hahn öffnen ihre Dokumente, sobald das Fixture sie verknüpft.

### Datenlücken

- [ ] **S3 Abmelden (R25):** Beim Abmelden werden lokale Daten und Dateien gelöscht, wenn die Outbox leer ist; sonst fragt ein Systemdialog, ob nicht übertragene Erfassungen verworfen werden sollen.

## Abnahmekriterien

- [ ] Alle 68 Android-Snapshots bleiben grün gegen das Fixture; Toleranzen unverändert; `scripts/diff-report --all --platform android` grün.
- [ ] Ein offline erfasster Prüfschritt ändert sofort Status und Fortschritt auf Element-, Gewerk- und Übersichtsscreen; nach Wiederverbindung erscheint er auf einem zweiten Gerät nach dem nächsten Pull.
- [ ] Fristen und Tageszähler rechnen mit dem echten Datum.
- [ ] Jedes Steuerelement aus W1 bis W20 steht in `scripts/link-coverage.json` unter `links` mit einem grünen Android-UI-Test; mit `AppActions.None` bleibt es ohne Aktion.
- [ ] `firm-mail` und `merge-row` haben grüne Tests unter `backend/appwrite/test/`; ein „Erinnern“ im Testprojekt kommt als E-Mail an (Operator).
- [ ] Volle Android-Suite grün; Bericht `docs/m9-android-offene-punkte.md` mit Entscheidungen und offenen Punkten.

## Auftrag an Claude Code

```text
Arbeite docs/milestones/M9-android.md ab. Ändere nichts unter ios/. Bestehende Screens dürfen sich gegen das Fixture nicht ändern; alle Android-Snapshots müssen grün bleiben.
```
