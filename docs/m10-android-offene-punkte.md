# M10 · Android · Offene Punkte

Laufprotokoll zu `docs/milestones/M10-android.md`. Design, Vorlagen-PNGs und die Snapshot-Regel für die neuen Screens: `docs/m10-design.md` (M10-D1 bis D6). Kleine, umkehrbare Entscheidungen trifft Claude selbst und hält sie hier fest (Nutzer, 06.12.2026); kritische warten auf den Nutzer.

## PR · N4 Profil-Bereich

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M10A-D1 | Neue Routen `AppRoute.ProfileEdit` und `AppRoute.Settings(page)` (`SettingsPage`: Konto, Benachrichtigungen, Daten exportieren, Hilfe), gespeichert als `profile/edit` bzw. `settings:<Page>`. | Wie die übrigen Routen; wiederherstellbar. |
| M10A-D2 | Einstiege nach dem Vorschlag, den der Nutzer bestätigt hat („keep the proposal“, 06.12.2026): „Bearbeiten“ (`ph.Profil.card`) → Profil bearbeiten; dessen Hinweis „Die E-Mail-Adresse ändern Sie unter Konto.“ → Konto (48 dp Tippfläche, Text an der Stelle des Prototyps). | Keine Änderung an bestehenden Screens. |
| M10A-D3 | Profil bearbeiten: Vor- und Nachname aus dem Profilnamen geteilt, Telefon aus `ScreenCopy` (Prototyp-Text), E-Mail schreibgeschützt in `muted` (`BaupilotOutlinedTextField.textColor`, neu, Vorgabe `text`). „Sichern“ und „Foto ändern“ sind noch ohne Wirkung. `AvatarSize.S96` neu. | Das Fixture hat keine Profildaten außer Name und E-Mail. |
| M10A-D4 | Die vier Einstellungsseiten als ein Composable `SettingsScreen(page)`; Texte wörtlich aus den Prototypen in `ScreenCopy.Einstellungen`. Schalter auf Benachrichtigungen sind lokaler Zustand. | Gleicher Aufbau; ein Ort für Abstände. |
| M10A-D5 | Goldens (M10-D5) gegen die Vorlage: Profil bearbeiten 0,62/0,60 %, Konto 0,59/0,58 %, Benachrichtigungen 1,25/1,24 %, Daten exportieren 1,31/1,30 %, Hilfe 0,54/0,53 % (hell/dunkel; Grenze 1,5 %; `M10DesignCheckTest`). Rest bei Benachrichtigungen: der Zeilenumbruch „Android-|Einstellungen“ fällt in Compose eine Silbe früher. | Dokumentierte Prüfung nach M10-D5. |
| M10A-D6 | Die Galerie-Goldens `GalleryIcons_*` neu aufgenommen: die Icon-Seite zeigt die 9 neuen Icons (M10-D6). | Design-System zuerst, mit Galerie-Snapshot. |

### Offene Punkte

- **A-P1:** Android-Profil hat keinen Einstieg zu Benachrichtigungen und Daten exportieren; der Vorschlag nannte die Kopfleiste von Mitteilungen, die würde aber den freigegebenen Mitteilungen-Screen ändern. Bis zur Entscheidung des Nutzers sind beide Seiten nur über ihre Route erreichbar (Snapshot, Tests). Hilfe folgt mit der Anleitung (N7).
- **A-P2:** ~~„Sichern“~~ (M10A-D25); „Foto ändern“, Passwort ändern, Konto löschen und der ZIP-Export (N4) sind noch ohne Wirkung (siehe unten).
- **A-P3:** „Design“ im Profil soll eine Systemauswahl Hell/Dunkel/System öffnen (Vorschlag); folgt in diesem Bereich.

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` (auf main nach #39) | `BUILD SUCCESSFUL in 25m 54s`: 1065 Tests, 0 Fehler; Release-Kompilierung erfolgreich |
| Neue Tests | `M10LightSnapshotTest`/`M10DarkSnapshotTest` (je 5 Screens gegen Goldens), `M10DesignCheckTest` (≤ 1,5 % gegen die Vorlage), `M10ProfileUiTest` (2), `ScreenCatalogTest.m10NamesAreScreensMdRows`; `TouchTargetTest` und `AccessibilityAuditTest` laufen auch über die M10-Screens |
| `cd scripts && node --test test/` | 151/151 |
| iOS `GallerySnapshotTests` (Icon-Seite neu aufgenommen, Icons-Schritt) | `TEST SUCCEEDED` |
| Seite-an-Seite-Bilder für den Nutzer | https://claude.ai/artifact/YN8rdeX2xuPGAYuvWjv8iA |

## PR · N3/S4 Projekte und Leerzustand (Oberfläche)

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M10A-D7 | Neue Routen `Projects`, `ProjectNew`, `Invite`, `NoProject` (`projects`, `project/new`, `project/invite`, `empty`). Profil-Zeile 0 (Bauvorhaben) → Bauvorhaben wechseln, Zeile 1 (Beteiligte) → Beteiligte einladen; „Neues Bauvorhaben anlegen“ und „Bauvorhaben anlegen“ (Leerzustand) → Bauvorhaben anlegen; „Abmelden“ im Leerzustand meldet ab wie Profil. | Vorschlag des Nutzers (06.12.2026). |
| M10A-D8 | Inhalte der Projekt-Screens (Projektliste, Einladung, Beteiligte) vorerst wörtlich aus den Prototypen (`ScreenCopy.Projekte`). „Anlegen“, „Senden“ und „Annehmen“ sind noch ohne Wirkung. | Projekte anlegen und einladen brauchen S1 (Team je Projekt, `rowSecurity`) – eine Sicherheits- und Schemaänderung, die auf den Nutzer wartet. |
| M10A-D9 | Der Leerzustand ist eine eigene Route; die App zeigt ihn noch nicht von selbst, wenn kein Projekt da ist. | Braucht die Projektliste aus S1; bis dahin hat jede Installation das Fixture-Projekt. |
| M10A-D10 | Design-System: `ListItemHeight.H40` und `BaupilotListItem.subtitleLineHeight` (Vorgabe ungesetzt) für die M10-Zeilen (Inhalt 40 plus Innenabstand 8, Untertitel mit `line-height: 1.35`); `FilterChip` mit `checkIcon`, `checkSize`, `checkPadding` (Vorgaben wie bisher). Bestehende Screens und Galerie bleiben unverändert (Galerie-Snapshots grün). | Abstände 1:1 aus den M10-Prototypen. |
| M10A-D11 | Goldens gegen die Vorlage (hell/dunkel): Bauvorhaben anlegen 1,00/0,94 %, wechseln 1,09/1,06 %, Beteiligte einladen 1,04/1,02 %, Leerzustand 0,43/0,41 %. Mit D10 neu aufgenommen: Konto 0,53/0,53 %, Benachrichtigungen 1,18/1,18 %, Daten exportieren 1,25/1,26 %, Hilfe 0,55/0,54 %, Profil bearbeiten unverändert. | Dokumentierte Prüfung nach M10-D5. |

### Offene Punkte

- **A-P4 (S1):** Projekt-Isolation, Projekt anlegen und Einladung per E-Mail brauchen das Backend-Paket S1 (Teams je Projekt, Zeilenrechte, Migration). Vom Nutzer am 06.12.2026 freigegeben („S1 yes wire it up“); kommt als eigener PR.

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | `BUILD SUCCESSFUL in 18m 59s`: 1087 Tests, 0 Fehler; Release-Kompilierung erfolgreich |
| `cd scripts && node --test test/` | 151/151 |
| Neue Tests | `M10ProjectsUiTest` (2), M10-Snapshots und Designprüfung für die 4 Screens |

## PR · N5–N9 Vorlagen, Behobene Mängel, Anleitung, Nach Gewerk, Gewerk-Menü

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M10A-D12 | Neue Routen `Templates`, `ResolvedDefects`, `Guide(trade)`, `DocumentsByTrade`, `TradeMenu(trade)`, `TradeDates(trade)`, `TradeFirm(trade)`. Einstiege an bestehenden Steuerelementen ohne sichtbare Änderung: „Vorlagen“ (Gewerke- und Mängel-Ansicht), „Behobene Mängel“, das Hilfe-Icon in Fenster – Elemente, „Nach Gewerk“ in Dokumente, „…“ im Gewerk. | N5–N9 des Plans. |
| M10A-D13 | Das Gewerk-Menü ist eine eigene Route über dem Gewerk-Screen (Scrim, Menü rechts oben); eine Wahl ersetzt das Menü durch die Form, „Zurück“ führt aufs Gewerk. „Gewerk löschen“ ist noch ohne Wirkung (Systembestätigung folgt mit dem Schreiben, A-P6). | Einfach zu testen und wiederherzustellen. |
| M10A-D14 | Inhalte vorerst aus den Prototypen (`ScreenCopy.M10Lists`). Die Vorlagen-Suche filtert lokal. Die Anleitung zeigt den Hinweis „fachlich geprüft am …“; die Prüfinhalte N1 folgen und brauchen die fachliche Prüfung des Nutzers. | Q1/Q7 des Plans. |
| M10A-D15 | Neues Token `scrim` (Android `#00000052`, iOS `#00000066`) in `scripts/tokens-supplement.json`, Quelle die Gewerk-Menü-Prototypen. | Keine Farbwerte in Screens (`lint-hex`). |
| M10A-D16 | `BaupilotListItem` mit `subtitleLineHeight` zeichnet den Untertitel 1 dp tiefer (ohne Layoutänderung): so sitzt er wie in den Chrome-Vorlagen (gemessen an Konto, Anleitung, Vorlagen). Danach alle 16 Goldens neu: 0,41–1,38 % gegen die Vorlage (Vorlagen 1,38 %, Daten exportieren 1,12 %, Benachrichtigungen 1,02 %, übrige ≤ 1,0 %). | M10-D5, Grenze 1,5 %. |

### Offene Punkte

- **A-P5:** Dokumente-Hinweiskarte → Rechnungen (N8, zweiter Teil) und „Alle n“ in Nach Gewerk sind noch ohne Ziel.
- **A-P6:** Schreiben fehlt noch: Vorlagen anlegen/einsetzen (Tabelle `templates`, Backend), Termine und Firma sichern, Gewerk löschen mit Systembestätigung, Behobene Mängel aus den echten Datensätzen (W4).

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | `BUILD SUCCESSFUL in 21m` (nach #41 neu auf main): 1127 Tests, 0 Fehler; Release-Kompilierung erfolgreich |
| `cd scripts && node --test test/` | 151/151 |
| iOS `TokensTests`, `GallerySnapshotTests`, `DebugScreensTests` (gemeinsames Token `scrim`) | `TEST SUCCEEDED` |
| Neue Tests | `M10ListsUiTest` (5); M10-Snapshots, Designprüfung, Touch- und Barrierefreiheits-Audit jetzt über alle 16 Screens |

## PR · S1 Projekte anlegen, wechseln, einladen (App)

Backend: `docs/m10-s1.md`. Freigabe des Nutzers am 06.12.2026 („S1 yes wire it up“).

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M10A-D17 | Ein neues Bauvorhaben beginnt mit den 11 Standard-Gewerken des Fixtures als Plan: alle „geplant“, ohne Status-Text, Detail, Angebote, Mängel und Dokumente; Phase 1 von 11 (Erdarbeiten). Die Gewerk-Zeilen heißen `<projectId>.<tradeId>`, weil Zeilen-IDs je Tabelle eindeutig sind. | Entscheidung (a), als kleine, umkehrbare Vorgabe übernommen (Koordinator, 06.12.2026); zur Prüfung durch den Nutzer. |
| M10A-D18 | „Bauvorhaben anlegen“ geht erst an den Server (Function `projects`, nur bauherr), dann aufs Gerät; offline gibt es einen Hinweis statt einer lokalen Anlage. Projekt-IDs: `p` + 16 Hex-Zeichen. | Ohne Projektzeile auf dem Server schreibt `merge-row` nichts (S1-D2); ein nur lokales Projekt würde nie übertragen. |
| M10A-D19 | Neue Spalten `projects.name` (128) und `projects.construction` (32) für „Name“ und „Bauweise“; der Titel in „Bauvorhaben wechseln“ ist `name`, sonst `buildingType` + `address` (Fixture: „Einfamilienhaus Musterweg 12“). iOS führt die Spalten im Schema mit (Drift-Test). | Die freigegebenen Formulare haben beide Felder; die bisherigen Spalten passen nicht. |
| M10A-D20 | Aktives Bauvorhaben im Sync-Zustand (`activeProject`); alle Lesemodelle filtern wie bisher nach ihm. Fehlt es (gelöscht, entfernt), gilt das erste. Der Sync holt neu sichtbare Projekte (`listProjects`, Zeilensicherheit) und zieht sie im selben Lauf; ein auf dem Gerät gelöschtes Projekt kommt nicht zurück. | N3: „Alle Lesemodelle filtern nach dem aktiven Projekt“. |
| M10A-D21 | Einladen: `Teams.createMembership` als Team-Owner mit der Einladungs-URL `baupilot.appwrite.inviteUrl` (wie `resetUrl`); Rollen-Chips Bauherr/Bauleitung/Handwerker = `bauherr`/`architekt`/`handwerker`. Annehmen: `baupilot://invite?…` (Intent-Filter), `updateMembershipStatus`, Function `projects` `joined`, dann übernimmt die App die Sitzung wie eine Anmeldung; ein anderes angemeldetes Konto wird abgewiesen. | S1-D3, S1-D4. |
| M10A-D22 | Dateien bekommen beim Hochladen `read("team:p-<projectId>")` (Projekt aus dem Dateinamen `<projectId>/…`). | `fileSecurity` (S1). |
| M10A-D24 | Endpunkt beider Apps `https://api.mybaupilot.app/v1` (selbst gehostetes Appwrite, TLS über den Cloudflare Tunnel) statt `fra.cloud.appwrite.io`; die Projekt-ID bleibt eine lokale Einstellung (`baupilot.appwrite.projectId` = `baupilot`), so bleiben Debug-, Test- und Snapshot-Läufe ohne Backend. | Entscheidung des Nutzers, 06.12.2026 („switch both apps to api.mybaupilot.app“). |
| M10A-D23 | Live-Inhalte: „Bauvorhaben wechseln“ zeigt die Projekte des Geräts mit Rolle und Baubeginn, ohne Einladungs-Abschnitt (Einladungen kommen per E-Mail); „Beteiligte einladen“ zeigt die Team-Mitglieder vom Server, Offene mit Chip „Offen“; die Formulare starten leer. Ohne Live-Aktionen (Snapshots, Galerie) bleibt der Prototyp-Inhalt. | Goldens unverändert. |

### Offene Punkte

- **A-P7:** Das Fixture-Projekt „Musterweg 12“ wird bei jeder Installation weiter angelegt (Demo). Für Nutzer, die nicht Mitglied sind, scheitert seine Übertragung (403, „no project“) still. Entfernen oder ausblenden, sobald echte Projekte der Normalfall sind – Entscheidung des Nutzers.
- ~~**A-P8:**~~ Zeitplan, Dokument-Kategorien und Bildschirmtexte (Home, Zeitplan) kommen weiter aus dem Fixture, auch für neue Projekte. – erledigt (M10A-D55 … D59).
- ~~**A-P9:** Endpunkt~~ – umgestellt auf `https://api.mybaupilot.app/v1` (M10A-D24).
- **A-P10:** Leerzustand von selbst, wenn kein Projekt mehr da ist (D9): nach dem Löschen aller Projekte; folgt mit A-P7.

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | `BUILD SUCCESSFUL in 21m 18s`: 1137 Tests, 0 Fehler; Release-Kompilierung erfolgreich |
| iOS `SyncSchemaTests` (neue Spalten `projects.name`, `construction`) | `TEST SUCCEEDED` |
| `cd backend/appwrite && npm test` | 61/61 |
| Neue Tests | `ProjectsTest` (4), `ProjectDiscoveryTest` (3), `InvitationTest` (3); M10-Goldens unverändert |

## PR · Offene Punkte A-P2/A-P6: Schreiben in den M10-Screens

Auftrag vom 06.12.2026 (Koordinator, Regel des Nutzers für kleine Punkte): sichtbare, noch wirkungslose Steuerelemente verdrahten, ohne freigegebene Screens oder Goldens zu ändern.

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M10A-D25 | „Sichern“ in Profil bearbeiten speichert Vor- und Nachname und Telefon auf dem Gerät (Sync-Zustand `profile:name`, `profile:phone`); Profil zeigt danach diesen Namen und die Initialen. Online gehen Name (`Account.updateName`) und Telefon (Prefs `phone`) an Appwrite. Ohne Live-Aktionen bleibt die Telefonnummer des Prototyps. | Kein neues Schema; der Projekt-`owner` bleibt, weil er der Bauherr des Projekts ist, nicht jeder Nutzer. |
| M10A-D26 | „Gewerk löschen“: Systembestätigung („Gewerk löschen?“), dann wird der Datensatz des Gewerks im aktiven Projekt zum Tombstone und übertragen; zurück zur Liste. Das Gewerk der aktuellen Bauphase wird nie gelöscht (Hinweis), weil es nach I17 als Ersatz zurückkäme. Bekannte andere Rollen als Bauherr/Bauleitung bekommen einen Hinweis; der Server prüft ohnehin (`trades` ist eine `lead`-Tabelle). | A-P6; I17 bleibt unverändert. |
| M10A-D27 | „Sichern“ in Firma hinzufügen legt eine Firma im aktiven Projekt an (Name, E-Mail, Telefon; Tabelle `firms`); die Form startet live leer. Ansprechpartner und Gewerk werden noch nicht gespeichert (keine Spalten, A-P11). | Ohne Schemaänderung; die Firma steht danach für Erinnerungen und Auftragsmitteilungen bereit (W5/W7). |
| M10A-D28 | „Vorlage einsetzen“: ein Tipp auf eine Vorlage öffnet einen neuen Mangel mit ihrem Text als Beschreibung. | A-P6; die Vorlagenliste bleibt der Prototyp-Inhalt (Q7). |

### Offene Punkte

- **A-P1 (Einstiege Benachrichtigungen und Daten exportieren)** – braucht eine sichtbare Änderung am freigegebenen Profil-Screen; Optionen für den Nutzer:
  1. **Empfohlen:** im Android-Profil die Gruppe „App“ um die Zeile „Daten exportieren“ ergänzen (wie iOS) und der Gruppe „Benachrichtigungen“ rechts einen Link „Alle“ geben (öffnet Benachrichtigungen). Folgen: `AndProfil`-Prototyp und Vorlagen-PNGs neu, Golden `Profil` neu (nur mit Freigabe des Nutzers, wie bei M10-D3).
  2. Ohne Änderung am Profil: beide Seiten in „Konto“ verlinken (zwei Zeilen am Ende). Ändert eine freigegebene M10-Vorlage (Konto), ist aber weniger sichtbar als 1.
  3. So lassen: die drei Schalter stehen schon im Profil; Daten exportieren nur auf iOS bis zum ZIP-Export (A-P2). Kein Aufwand, aber die Android-Seiten bleiben ohne Einstieg.
- **A-P2 (Rest):** „Foto ändern“ braucht einen Speicherort für Profilbilder (neuer Bucket `avatars` mit Dateirechten pro Nutzer) und eine Avatar-Darstellung mit Bild – Backend-Änderung, Entscheidung des Nutzers. Passwort ändern, Konto löschen und ZIP-Export folgen mit dem Backend-Schritt.
- **A-P6 (Rest):** „Termine bearbeiten → Sichern“ braucht Spalten für echte Daten am Gewerk (Beginn, Ende, Abnahme, Im Zeitplan, Erinnerung), z. B. `trades.startDate`, `endDate`, `acceptanceDate`, `showInSchedule`, `remind` – additive Schemaänderung, Entscheidung des Nutzers; der Zeitplan kommt ohnehin noch aus dem Fixture (A-P8). „Vorlage anlegen“ braucht die Tabelle `templates` (Backend).
- **A-P11:** Ansprechpartner und Gewerk einer Firma: zwei optionale Spalten `firms.contact`, `firms.tradeId` – zusammen mit A-P6 entscheiden.

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | `BUILD SUCCESSFUL in 20m 20s`: 1142 Tests, 0 Fehler; Release-Kompilierung erfolgreich |
| `cd scripts && node --test test/`; `node scripts/lint-hex.mjs` | 151/151; ohne Befund |
| Neue Tests | `M10WritesUiTest` (5): Profil sichern, Gewerk löschen mit Bestätigung, Phasen-Gewerk bleibt, Firma sichern, Vorlage einsetzen; Goldens unverändert |

## PR · A-P1 Einstiege Benachrichtigungen und Daten exportieren

| # | Entscheidung | Begründung |
|---|---|---|
| M10A-D29 | Android-Profil: die Gruppe „Benachrichtigungen“ bekommt rechts den Link „Alle“ (öffnet Benachrichtigungen), die Gruppe „App“ die Zeile „Daten exportieren“ zwischen Design und Abmelden (öffnet Daten exportieren, Icon `ic_archive`). Der Link hat einen 48-dp-Tippbereich ohne die Kopfzeile zu erhöhen (`margin: -12px 0` im Prototyp). Prototyp `AndProfil.dc.html` und Fixture (`link` der Gruppe, neue Zeile) angepasst; Manifest `design-v1.sha256` und Icon-Quellen nachgeführt. Abmelden ist jetzt Zeile 7 (`ph.Profil.row.7`). | Entscheidung des Nutzers vom 06.12.2026: Option 1 (Entscheidungskarte). |
| M10A-D30 | Die Vorlagen `design/reference/android/Profil_light.png` und `Profil_dark.png` bleiben unverändert; der Snapshot-Test gegen sie bleibt grün (Abweichung unter 0,5 %). Messung gegen den neu gerenderten Prototyp (Chrome): 2,76 % hell, 2,75 % dunkel; der unveränderte Screen liegt bei 0,93 % gegen dieselbe Chrome-Darstellung. | Entscheidung des Nutzers vom 06.12.2026 („keep the old Profil reference“). |

- ~~**A-P1**~~ – erledigt (M10A-D29).

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | `BUILD SUCCESSFUL in 24m 22s`: 1143 Tests, 0 Fehler; Release-Kompilierung erfolgreich |
| `cd scripts && node --test test/` | 151/151 (Manifest, Icon-Quellen, renderVals-Abdeckung) |
| Neue Tests | `M10ProfileUiTest#notificationsAllAndExportRowOpenTheirPages`; Abmelden-Tag `ph.Profil.row.7` in den bestehenden Tests |
## PR · Offene Punkte ohne Schema- und Bildänderung

| # | Entscheidung | Begründung |
|---|---|---|
| M10A-D31 | A-P5: Die Rechnungs-Hinweiskarte in Dokumente öffnet ihre Rechnung, wenn sie einen Viewer oder eine Datei hat; sonst wählt sie den Filter „Rechnungen“ (Fixture-Rechnung ohne Viewer). Nur mit Live-Aktionen. | N8, zweiter Teil; Inhalt aus `screens.Dokumente.banner.documentId`. |
| M10A-D32 | N6/W4: „Behobene Mängel“ zeigt live zuerst die in der App behobenen Mängel (neueste zuerst, „behoben dd.MM.“, Gewerk · zuständig), danach so viele Prototyp-Zeilen, wie das Fixture frühere behobene Mängel zählt; Untertitel „<Anzahl> behoben · <gezeigt> neueste“. | A-P6 (Rest); ohne Live-Aktionen bleibt der Prototyp. |
| M10A-D33 | A-P3: Profil → „Design“ fragt per Systemdialog Systemstandard/Hell/Dunkel; die Wahl liegt auf dem Gerät (`appearance`) und gilt für alle Screens (die Tokens lesen den Hell/Dunkel-Modus aus der Konfiguration); die Zeile nennt „Hell“ oder „Dunkel“, sonst den Fixture-Text „Systemstandard“. | Vorschlag A-P3. |
| M10A-D34 | A-P2: Konto → „Passwort ändern“ fragt in zwei Systemdialogen (verdeckte Eingabe) das aktuelle und das neue Passwort (mindestens 8 Zeichen) und setzt es über `Account.updatePassword`; nichts wird gespeichert oder protokolliert. | Ohne Backend-Änderung (Appwrite-Konto). |

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | `BUILD SUCCESSFUL in 20m 7s`: 1147 Tests, 0 Fehler; Release-Kompilierung erfolgreich |
| Neue Tests | `M10OpenPointsUiTest` (4): Rechnungs-Hinweis, Behobene Mängel live, Design, Passwort ändern |

### Noch offen (Entscheidung oder Backend nötig)

- Konto löschen (braucht eine Function mit Server-Schlüssel), ZIP-Export, „Foto ändern“ (Bucket `avatars`), Termine sichern (Spalten an `trades`), „Vorlage anlegen“ (Tabelle `templates`), Ansprechpartner/Gewerk einer Firma (A-P11), Leerzustand von selbst (A-P10, mit A-P7), Demo-Projekt (A-P7), Zeitplan/Texte aus dem Fixture (A-P8).

## PR · Daten aus dem M10-Schema (Entscheidungen des Nutzers vom 06.12.2026)

| # | Entscheidung | Begründung |
|---|---|---|
| M10A-D35 | Gewerk → „Termine“ zeigt Beginn, Ende und Abnahme (TT.MM.JJJJ) vorbefüllt aus dem Gewerk und speichert sie als ISO-Datum in `trades.startDate/endDate/acceptanceDate` samt `showInSchedule`/`remind`; ein leeres Feld löscht den Termin, ein ungültiges Datum wird mit Hinweis abgelehnt. | Schema-Punkt 2 („All five“). |
| M10A-D36 | „Firma hinzufügen“ speichert Ansprechpartner (`contact`) und das Gewerk, aus dem es geöffnet wurde (`tradeId`). | Schema-Punkt 2. |
| M10A-D37 | „Vorlagen“ zeigt eigene Vorlagen (Tabelle `templates`, je Bauvorhaben) vor den mitgelieferten; „Hinzufügen“ fragt Titel und Text per Systemdialog. | Schema-Punkt 2. |
| M10A-D38 | Konto → „Konto löschen“ fragt per Systemdialog nach und ruft die Funktion `account`; danach wird wie beim Abmelden alles Lokale gelöscht. Ohne Backend scheitert es mit Hinweis und bleibt auf dem Screen. | Schema-Punkt 2 (Kontolöschung). |
| M10A-D39 | Mit Backend legt die App kein Demo-Bauvorhaben mehr an; ohne Bauvorhaben zeigt sie den leeren Zustand, „Bauvorhaben anlegen“ öffnet das Formular. Ohne Backend (Demo/Tests) bleibt das Fixture-Bauvorhaben. | Entscheidung 3 („Hide it“). |
| M10A-D40 | „Foto ändern“ öffnet die Dokumentauswahl für JPG/PNG; nur JPG oder PNG (am Inhalt erkannt) bis 5 MB. Das Foto liegt zuerst auf dem Gerät (Profil und Profil bearbeiten zeigen es statt der Initialen, rund zugeschnitten) und wird dann unter der Nutzer-ID in `avatars` hochgeladen (Lesen: angemeldete Nutzer; Ändern/Löschen: Eigentümer). Scheitert das Hochladen, bleibt es lokal mit Hinweis. Abmelden löscht es. Fotos anderer Beteiligter und das Wiederherstellen nach Neuinstallation folgen später. | Schema-Punkt 2 (Bucket `avatars`, S1-D10). |
| M10A-D41 | „ZIP erstellen und teilen“ schreibt ein ZIP des aktiven Bauvorhabens (`daten/<Tabelle>.json`, `maengel.csv` mit Semikolon, `fotos/`, `dokumente/`, `protokolle/`, nicht übertragene Erfassungen eingeschlossen) und öffnet das Teilen-Menü. Die Zeilen „Im Export“ bleiben die Fixture-Texte (echte Zahlen mit A-P8). | Entscheidung 6 („The app“). |

### Verifikation (gezielt)

| Befehl | Ergebnis |
|---|---|
| `./gradlew --offline :app:testDebugUnitTest --tests M10DataUiTest --tests M10WritesUiTest --tests M10ListsUiTest --tests SyncSchemaTest` | `BUILD SUCCESSFUL`; neu: `M10DataUiTest` (6 Tests) |
| `./gradlew --offline :app:testDebugUnitTest --tests M10PhotoExportTest --tests ProjectExportTest --tests RootActionsGuardTest --tests FileStoreTest` | `BUILD SUCCESSFUL`; neu: `M10PhotoExportTest` (3), `ProjectExportTest` (1) |

## PR · Konto erstellen (Screen 51)

Entscheidung des Nutzers vom 06.12.2026: Registrierung mit E-Mail und Passwort über einen eigenen Screen, Entwurf zuerst („Proper screen, design first“); der Entwurf wurde freigegeben („design looks good, implement it“), mit Datenschutz-Häkchen.

| # | Entscheidung | Begründung |
|---|---|---|
| M10A-D42 | Neuer Screen 51 „Konto erstellen“ (`design/prototype/AndRegistrieren.dc.html`, Vorlage `design/reference/android/Registrieren_*.png`, Route `register`): Vorname, Nachname, E-Mail, Passwort (verdeckt, Hinweis „Mindestens 8 Zeichen“), Häkchen „Ich habe die Datenschutzerklärung gelesen …“, „Konto erstellen“, „Schon ein Konto? Anmelden“. | Freigegebener Entwurf. |
| M10A-D43 | **Platzhalter-Regel, Ausnahme:** Der Login-Link „Neues Bauvorhaben anlegen“ (`ph.Login.create`) öffnet live „Konto erstellen“; ohne Live-Aktionen (Snapshots, Galerie, Platzhalter-Tests) bleibt er ohne Aktion. | Wie die M8/M9-Ausnahmen; Entscheidung des Nutzers vom 06.12.2026. |
| M10A-D44 | „Konto erstellen“ prüft zuerst lokal (Name, E-Mail-Form, Passwort ≥ 8 Zeichen), legt dann das Appwrite-Konto an (`Account.create`) und meldet an wie der Login. Hinweise: „Zu dieser E-Mail gibt es schon ein Konto. Bitte anmelden.“ (409), „Das Konto konnte so nicht angelegt werden. Bitte ein anderes Passwort wählen.“ (400), Netz/Backend wie beim Login. Mit Backend folgt der Leerzustand (M10A-D39). Ohne Häkchen tut die Schaltfläche nichts. | Nutzerwunsch (Registrierung ohne Apple/Google). |
| M10A-D45 | „Datenschutzerklärung“ ist ein Platzhalter-Link, bis es eine Datenschutz-URL gibt. | Entscheidung des Nutzers vom 06.12.2026. |
| M10A-D46 | Neue Komponente `BaupilotCheckbox` (18er Kasten, Radius 2, 48er Tippfläche; angehakt `primary` mit Häkchen `ic_check_w22` in 14) mit Galerie-Seite `GalleryCheckbox`; dafür zeichnet der Prototyp das Häkchen mit Strichstärke 2,2 wie die übrigen Häkchen. | Design-System zuerst (CLAUDE.md). |
| M10A-D47 | Golden `Registrieren_{light,dark}.png` gegen die Vorlage: 0,91 % / 0,87 % (Grenze 1,5 %, `M10DesignCheckTest`). Der Navigationszustand `registering` wird nicht gespeichert (nach einer Neuerstellung zurück zum Login). | Dokumentierte Prüfung nach M10-D5. |
| M10A-D48 | „Mit Google anmelden“ fragt vor dem Browser die OAuth-Start-URL ab (ohne Weiterleitung): 412 (Anbieter auf dem Server aus) zeigt „Diese Anmeldung ist noch nicht eingerichtet. Bitte mit E-Mail und Passwort anmelden oder ein Konto erstellen.“ statt einer JSON-Fehlerseite. Login und Registrierung mit E-Mail und Passwort hängen nicht von Google oder Apple ab. | Nutzer am 06.12.2026: Apple/Google vorerst nicht verfügbar. |

## PR · N1 Prüfinhalte (vorläufig, Android)

Entscheidung des Nutzers vom 06.12.2026: eigene Datei, vorläufig. Grundlage ist der Entwurf `docs/m10-n1/` (Branch `local/n1`); die fachliche Prüfung steht aus.

| # | Entscheidung | Begründung |
|---|---|---|
| M10A-D49 | Die N1-Inhalte liegen in `fixtures/n1-content.json` mit `review.status` „Entwurf – fachliche Prüfung ausstehend“ und `review.checkedOn = null`. Android bündelt sie wie das Fixture (das Verzeichnis `fixtures/` ist Asset-Quelle, auch im Testpfad) und legt sie in `LocalRepository.inspections()` über das Fixture (`N1Content`): die Checks ergänzen `byTrade.<trade>.checks` (ein Fixture-Schlüssel wird nie ersetzt), und das neue Feld `fixtureRow` eines Eintrags in `inspectionGuides` setzt dessen Route nur dort, wo das Fixture ausdrücklich `"route": null` hat. Ein Formfehler ist ein Ladefehler mit N1-Pfad. Ohne die Datei ist alles wie vorher. | Entscheidung des Nutzers; die strikten Fixture-DTOs (`ignoreUnknownKeys = false`) bleiben unverändert, `fixtures/baupilot.json`, Prototypen, Referenzen und Goldens bleiben unberührt. Snapshots, Galerie und `PlaceholderUiTest` laden das Fixture über `MockRepository` ohne N1, ihre Pixel und Platzhalter bleiben gleich. |
| M10A-D50 | Ein generischer Prüfschritt: Jeder Check mit `screen: "AbnPruefung"` öffnet den bestehenden Prüfschritt-Screen (`InspectionStepScreen`). Fenster F1–F7 und F9 kommen aus N1, `stepF8` weiter unverändert aus dem Fixture. Die 18 Checks der anderen Gewerke laufen unter `inspection/<trade>/<check>/step/<n>` statt der Entwurfsroute `inspection/<trade>/<check>`. Ein Fenster-Titel darf ohne Raum stehen („F4“). Ein einzelner Foto-Text beschriftet beide Kacheln (das Fixture-F8 braucht weiter genau zwei). | Mit der Schritt-Route greifen Erfassen, Fotos und „In Ordnung → nächster offener Schritt“ ohne neuen Screen-Zweig. Die StepKeys `<trade>/element/<check>/step/<n>` kollidieren nicht mit `<trade>/check/<check>` oder `<trade>/room/<id>`. Die Live-Badges der Übersichten zählen alle Schritte eines Checks. |
| M10A-D51 | F4–F6 (nur hinter „Alle 6“, ohne Fixture-Zeile) öffnen ihren Schritt 1, wenn N1 ihn liefert. Raum und Typ fehlen dort weiter; der Titel ist nur „F4“ usw. | M9 W17 zeigt F4–F6 live. |
| M10A-D52 | Gestrichen: die vier Routen `inspection/plumbing/room/bathUpper/<WC\|Dusche\|Heizkörper\|Lüfter>`. Sie sind nicht parsebar (fünf Segmente, Umlaute verletzen die Id-Regel), und die Objekte sind Chips im Screen SanBad ohne Aktion (D12), keine Zeilen. Ihre Inhalte und die Objekt-Varianten von „Gäste-WC & Küche“ bleiben ohne Route in der Datei. Der Patch `screed.checks.readiness.cm[2].meta` („– CM-% · Grenzwert 1,8“) ist nur als Vorschlag eingetragen (`status: Vorschlag – nicht angewendet`). Dachdecker (`inspections.overview.rows[3]`) bleibt ohne Ziel. | Der Patch würde einen Fixture-Text und damit einen Live-Screen ändern; der Grenzwert hängt von der Estrichart ab. Dachdecker liegt außerhalb des Auftrags. |
| M10A-D53 | `design/screens.md` bekommt den Abschnitt „N1-Routen (vorläufig)“, und `scripts/design-v1.sha256` ist neu geschrieben. `scripts/link-coverage.json` hat 36 Android-Links (33 Zeilen sowie F4–F6) auf `N1InspectionUiTest#everyN1RowOpensItsCheck`. Die Platzhalter-Einträge dieser Zeilen bleiben, weil sie ohne N1 weiter ohne Aktion sind und iOS unverändert ist. | Kein Skript prüft `fixtures/*.json` pauschal; `fixture.test.mjs` liest nur `fixtures/baupilot.json`, die N1-Datei fällt also nicht unter dessen Routen-, Text- und CHECKS-Prüfungen. |

### Offene Punkte

- Fachliche Prüfung aller Inhalte durch den Nutzer (`review.checkedOn` setzen); unsichere Werte stehen in `docs/m10-n1/n1-review.md` (Branch `local/n1`).
- Die Texte je Schritt (Text, Grenzwert, Quelle) aus `inspectionGuides` zeigt Android noch nicht. Nur der aktuelle Schritt 1 hat einen Text, die Folgeschritte zeigen wie bei F8 nur ihren Titel. Auch die Anleitung (N7) zeigt N1 noch nicht.
- „Mangel“ im Prüfschritt öffnet bei jedem Gewerk das Mangel-Formular des Prototyps (Kontext „F2 · Wohnen · Schritt 1“), und die Hilfe-Kachel zeigt die Fenster-Skizze.
- iOS folgt getrennt.

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | `BUILD SUCCESSFUL in 32m 19s`: 1168 Tests, 0 Fehler; Release-Kompilierung erfolgreich. Snapshots (68 Screens), M10- und Galerie-Goldens unverändert grün. |
| `cd scripts && node --test test/` | 151/151 |
| Neue Tests | `N1ContentTest` (7): Datei vorläufig markiert, jede Route parst und öffnet ihren Screen, 33 Zeilen mit Ziel, F8 und Fixture-Zeilen unverändert, Erfassen je Schritt, Fehler bei belegter Zeile. `N1InspectionUiTest` (4): Rohbau-Zeile → Prüfschritt (und „In Ordnung“ → Schritt 2), Fenster F1 → Schritt 1, Elektro-Raum → ElRaum, alle 36 neuen Ziele. |
| Angepasste Tests | `EarlyTradesUiTest#shellLinks`/`#electricalLinks`, `LaterTradesUiTest#plumbingLinks`/`#screedLinks`: Die bisherigen Platzhalter-Zeilen öffnen jetzt ihre N1-Prüfung. `BaupilotRootLoadTest#loadsFromLocalRepository` vergleicht mit dem Fixture plus N1. |

## PR · S1-P3 Kein Schreiben mehr ohne `merge-row`

| # | Entscheidung | Begründung |
|---|---|---|
| M10A-D54 | Das Hochladen geänderter Zeilen läuft nur noch über die Function `merge-row`; der Rückfallweg (Zeile lesen, auf dem Gerät mergen, direkt schreiben) und `RemoteGateway.upsertRow` sind entfernt. Eine Absage (403 → geparkt), ein fehlerhafter Auftrag oder eine fehlende Function (4xx → Dead Letter) und ein Ausfall (5xx/offline → erneut) werden wie jeder andere Remote-Fehler behandelt. Folge: ein neuerer `deleted`-Stempel einer Projektzeile bleibt auf dem Server (Merge dort); das Gerät verwirft ihn wie bisher (I17). | S1: Clients haben keine Tabellen-Schreibrechte mehr; der Rückfallweg konnte nur noch scheitern. |

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` auf main mit N1 | `BUILD SUCCESSFUL`: 1176 Tests, 0 Fehler |
| `cd scripts && node --test test/` | 151/151 |

## PR · A-P8 Echte Daten statt Demo-Daten (Android)

Fehlerbild (Fatih, 07.12.2026): Ein neu angelegtes Bauvorhaben zeigt Demo-Daten. Ursache wie auf iOS (I-D51): `LocalRepository` und `AppData` füllen alles, was der Datensatz nicht hat, aus dem Fixture-Projekt „Musterweg 12“ auf. Das betrifft Texte, Zeitplan, Zähler, Ersatzzeilen, Hinweiskarte, Vergleich und Eigentümer.

| # | Entscheidung | Begründung |
|---|---|---|
| M10A-D55 | Ein echtes Projekt ist jedes, dessen id nicht die des Fixture-Projekts ist (`BackendRepository.isDemoProject()`). `LocalRepository` lässt für ein echtes Projekt alles weg, was aus dem Fixture käme: Ersatz-Gewerk, Phasen-Ersatz, Anfragen, Vergleich und Ersatz-Abnahmezeilen. Die Dokument-Zähler zählen nur die eigenen Dokumente (`counts.trades` = Gewerke), „Behoben“ nur die in der App behobenen Mängel. Protokolle gibt es nur für Gewerke mit Abnahmezeile. | A-P8. Demo, Snapshots, Galerie und Goldens bleiben unverändert. |
| M10A-D56 | Home eines echten Projekts: „<Typ> · <Adresse>“, Phase „n / m“, „Einzug geplant <…>“ (leer ohne Einzug), Dokument-Kacheln aus den Kategorien. Ohne Anfragen zeigt die Karte eine graue Zeile „Noch nichts angefragt“ (`BaupilotListItem`, 48 dp). Android-Home hat keine Baubeginn-Zeile, daher keine neue. | Wie I-D52. |
| M10A-D57 | Zeitplan eines echten Projekts: Die Achse beginnt beim Baubeginn, „Heute“ zählt von dort (Berlin). Liegt der Tag außerhalb der Achse, fehlen Linie und „Heute“ (`ScheduleLayout.showsToday`). Die Anfrage-Karte fehlt ohne Anfragen; aria „Zeitplan aller Gewerke“. | Wie I-D53. |
| M10A-D58 | Dokumente: Zähler und Filter aus den eigenen Dokumenten, keine Rechnungs-Hinweiskarte (`banner` = null). Profil → Bauvorhaben: Zeile = Projekt-Label mit „Baubeginn <…>“, Beteiligte ohne Untertitel. | Wie I-D54, in der Form der Android-Zeilen. |
| M10A-D59 | Eigentümer eines neu angelegten Projekts ist das angemeldete Konto (`account.get()`: Name, sonst E-Mail; Rolle „Bauherr“); ohne Konto der alte Weg. | Wie I-D55. |

### Offene Punkte

- Ein schon vorher angelegtes Projekt behält den kopierten Eigentümer bis „Profil bearbeiten → Sichern“.
- Die Prüf-Screens der Gewerke bleiben Prototyp-Inhalt; in einem echten Projekt sind sie erst über eine Abnahmezeile erreichbar.

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | `BUILD SUCCESSFUL`: 1177 Tests, 0 Fehler |
| Neuer Test | `ProjectsTest.aNewProjectShowsNoDemoData`: angelegtes Projekt ohne Demo-Daten (Home, Zeitplan, Dokumente, Abnahmen, Profil, Eigentümer); zurück auf die Demo, und alles ist wie vorher. |

## PR · Dokumente, Angebote und Abnahmen im eigenen Bauvorhaben (Android)

Auftrag des Nutzers vom 14.12.2026: „alles was im Demo projekt geht soll auch im eigenen Projekt gehen“. Gegenstück zu I-D56…I-D66 (iOS). Das Demo-Projekt und alle Vorlagen bleiben unverändert.

| # | Entscheidung | Begründung |
|---|---|---|
| M10A-D60 | „Zuordnen“ (`AppRoute.DocumentDetails`): Typ, Gewerk, bei Angeboten Firma und Preis. Öffnet sich nach dem Import und im PDF über die Zeile „… Ändern“. Nicht im Prototyp, gebaut aus den M10-Formularteilen. | Wie I-D56…I-D58; Datensatz in `offers`, Preise nur durch Bauherr und Bauleitung. |
| M10A-D61 | Vergleich, Gewerk-Screen, „Als Nächstes benötigt“, Anfragen im Zeitplan und „Nach Gewerk“ kommen im eigenen Projekt aus den eigenen Daten. Ersetzt M10A-D55…D57, soweit sie Anfragen, Vergleich und Abnahmen ausschließen. | Wie I-D59…I-D61. |
| M10A-D62 | Das Beauftragen sucht die Gewerk-Zeile mit `<projekt>.<gewerk>`; Protokoll-PDFs werden nur im aktiven Projekt gesucht. | Vorher blieb der Status des Gewerks im eigenen Projekt stehen, und das PDF konnte aus einem anderen Projekt kommen. |
| M10A-D63 | Abnahmen aus `fixtures/project-checklists.json`, dieselbe Datei wie iOS. Prüfschritt, Mangel, Unterschrift und PDF nutzen die vorhandenen Screens ohne Beispielinhalt. | Wie I-D63…I-D66. |

### Offene Punkte

- Die Prüflisten sind fachlich noch nicht geprüft.
- „Eigenes Datum“ im Mangel-Formular ist weiter ohne Funktion, wie in der Demo.
- Einen schon erledigten Prüfschritt kann man nicht gezielt wieder öffnen.

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --continue :app:testDebugUnitTest)` | `BUILD SUCCESSFUL`: 1181 Tests, 0 Fehler (alle Snapshots und Goldens unverändert) |
| Neue Tests | `OwnProjectUiTest`: Prüfen, Mangel, Unterschrift, Protokoll-PDF; zwei Angebote zuordnen, vergleichen, beauftragen; Dokument ist kein Angebot mehr; Beträge lesen. |
| Sichtprüfung | Liste, Übersicht, Prüfschritt, Mangel, Unterschrift und „Zuordnen“ hell und dunkel angesehen. |

## Angebot im Vergleich selbst auswählen

M10A-D64 bis M10A-D66 stehen zusammen mit iOS (I-D71 bis I-D73) in `docs/m10-ios-offene-punkte.md`.
