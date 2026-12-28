# M10 · iOS · Offene Punkte

Laufprotokoll zu `docs/milestones/M10-ios.md` (Stand: Arbeitszweig, noch nicht fertig). Design und Snapshot-Regel: `docs/m10-design.md`.

## Stand

- Die 16 M10-Screens als `M10ScreenView(screen:)` (`ios/Baupilot/Screens/M10/M10Screens.swift`), aus den gemeinsamen Teilen der M10-Prototypen (Karten mit 46er-Zeilen, 48er-Felder, Hinweise, Aktionsleiste); Goldens unter `ios/BaupilotTests/Snapshots/Goldens/<Name>_<mode>.png` (`M10SnapshotTests`).
- Abweichung der Goldens von der Vorlage (hell): Konto 0,54 %, Leerzustand 0,63 %, Hilfe 0,74 %, Profil bearbeiten 0,98 %, Benachrichtigungen 1,21 %, Daten exportieren 1,36 %, Termine bearbeiten 1,36 %, Bauvorhaben anlegen 1,38 %, Gewerk-Menü 1,49 %; noch über 1,5 %: Beteiligte einladen 1,77 %, Firma hinzufügen 1,82 %, Bauvorhaben wechseln 1,95 %, Behobene Mängel 2,53 %, Nach Gewerk 2,62 %, Vorlagen 2,87 %, Anleitung 2,95 %.

## Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| I-D1 | Sieben textreiche Screens weichen mehr als 1,5 % von der Vorlage ab (hell/dunkel): Bauvorhaben wechseln 1,95/1,77 %, Beteiligte einladen 1,77/1,65 %, Firma hinzufügen 1,82/1,74 %, Behobene Mängel 2,53/2,22 %, Nach Gewerk 2,62/2,43 %, Vorlagen 2,87/2,58 %, Anleitung 2,94/2,66 %. Der Nutzer hat sie am 06.12.2026 im Projekt-Thread angenommen („those small ui differences are fine“). `M10SnapshotTests.acceptedAbove` hält je Screen den gemessenen Wert (auf 0,1 % aufgerundet) als Grenze; für alle übrigen gilt 1,5 %. Die Toleranz gegen die App-Goldens bleibt unverändert. Beteiligte einladen: seit 27.12.2026 bis 1,9 % (Entscheidung des Nutzers F, docs/ux-review-2-demo.md DM-7: Rollen-Zeile RO-24f im Standardzustand). | Ausnahme nur für diese sieben Screens; Ursache I-P1. |
| I-D2 | Route `AppRoute.m10(M10Screen)`. Einstiege an bestehenden Steuerelementen ohne sichtbare Änderung: Profilkarte → Profil bearbeiten (dessen Hinweis → Konto), Profil-Zeilen Projekt → Bauvorhaben wechseln, Beteiligte → Beteiligte einladen, Daten exportieren → Daten exportieren; „Vorlagen“ (Gewerke und Mängel), „Behobene Mängel“, „Anleitung“ (Fenster – Elemente), „Nach Gewerk“ (Dokumente), „…“ (Gewerk) → Gewerk-Menü → Termine bearbeiten / Firma hinzufügen; Leerzustand → Bauvorhaben anlegen / Abmelden. | Wie Android (M10A-D1, D7, D12). |

## Offene Punkte

- **I-P1:** Zeilen mit Untertitel (13 pt, `line-height: 1.35`) liegen gegenüber Chrome um etwa 1 pt anders (Titel tiefer, Zeilenabstand je Zeile +0,3 pt); einfache Verschiebungen verbessern einige Screens und verschlechtern andere. Nächster Schritt: Geometrie von `interText(.block/.greedy)` für 13/16 pt gegen eine Chrome-Messung kalibrieren.
- **I-P2:** Benachrichtigungen und Hilfe haben auf iOS noch keinen Einstieg (wie Android A-P1); Schreiben (Sichern, Anlegen, Einladen, Löschen) folgt mit dem Backend-Schritt S1.

## Verifikation

| Befehl | Ergebnis |
|---|---|
| `xcodebuild test -scheme Baupilot -destination 'platform=iOS Simulator,name=iPhone 15'` | `BaupilotTests` 908 Tests, davon die 68 bekannten roten `ScreenSnapshotTests` (Operator-Checkliste 2, unverändert), sonst 0 Fehler; `BaupilotUITests` 128/128 |
| `cd scripts && node --test test/` | 151/151 (Link-Abdeckung mit den iOS-Einträgen) |
| Neue Tests | `M10SnapshotTests` (hell/dunkel, Designprüfung), `M10UITests` (5) |

## PR · S1 Projekte anlegen, wechseln, einladen (App)

Backend: `docs/m10-s1.md`; Android: `docs/m10-android-offene-punkte.md` M10A-D17…D23 (gleiche Entscheidungen).

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| I-D3 | Wie Android: neues Bauvorhaben zuerst auf dem Server (Function `projects`), dann auf dem Gerät mit den 11 Standard-Gewerken als Plan (`<projectId>.<tradeId>`), Mitgliedszeile, aktiv. `StateKey.activeProject` wählt das Projekt des Snapshots (`SnapshotAssembler.assemble(active:)`), sonst das erste. | M10A-D17, D18, D20. |
| I-D4 | Der Sync holt neu sichtbare Projekte über `PullQueryBuilder.projects` (alle lesbaren Projektzeilen) und zieht sie im selben Lauf; offline wird das übersprungen, ein auf dem Gerät gelöschtes Projekt kommt nicht zurück. | M10A-D20. |
| I-D5 | Einladen über `POST /teams/p-<id>/memberships` (Rolle, E-Mail, `BAUPILOT_APPWRITE_INVITE_URL`); Annehmen über `baupilot://invite?…` (`CFBundleURLTypes`, `onOpenURL`), `PATCH …/status` (setzt die Sitzung), `projects` `joined`, dann `AuthGateway.adoptSession`. Dateien gehen mit `permissions[] = read("team:p-<id>")` hoch. | M10A-D21, D22. |
| I-D7 | Endpunkt `https://api.mybaupilot.app/v1` (wie Android M10A-D24); Tests und Host-Prüfung (`BackendConfigTests`) folgen. | Entscheidung des Nutzers, 06.12.2026 („switch both apps to api.mybaupilot.app“). |
| I-D6 | Live-Inhalte (`M10ProjectsLive`): Projektliste mit Rolle und Baubeginn, tippbar; Beteiligte vom Server mit „Offen“; leere, editierbare Felder. Ohne Live-Aktionen (Snapshots, Demo) bleibt der Prototyp. Neue Hinweise in `AppAlert` (Texte wie Android; „Die Einladung ist gesendet.“ ohne Adresse, weil die Hinweise feste Texte sind). | Goldens unverändert. |

### Offene Punkte

- **I-P3:** wie Android A-P7…A-P10 (Fixture-Projekt als Demo, Zeitplan und Texte aus dem Fixture, Endpunkt, Leerzustand von selbst).

### Verifikation (S1)

| Befehl | Ergebnis |
|---|---|
| `xcodebuild test -scheme Baupilot -destination 'platform=iOS Simulator,name=iPhone 15'` (auf `main` mit #44 und #46) | `BaupilotTests` 914 Tests, davon nur die 68 bekannten roten `ScreenSnapshotTests` (unverändert); `BaupilotUITests` 128/128 |
| Neue Tests | `ProjectsTests` (6): Einladungslink, Anlegen, Liste, Wechseln, Vorauswahl, Sync-Entdeckung; `AppwriteGatewayTests` (Dateirecht), `BackendConfigTests` (Endpunkt), `AppAlertTests` (neue Hinweise) |

## PR · Offene Punkte: Schreiben in den M10-Screens (iOS)

Wie Android M10A-D25…D28 (`docs/m10-android-offene-punkte.md`).

| # | Entscheidung | Begründung |
|---|---|---|
| I-D8 | Profil bearbeiten „Sichern“: Vor-, Nachname und Telefon auf dem Gerät (`profile:name`, `profile:phone`), Profil zeigt Name und Initialen; online `PATCH /account/name` und Prefs `phone`. Live editierbare Felder, vorbelegt mit dem aktuellen Profil. | M10A-D25. |
| I-D9 | „Gewerk löschen“ im Aktionsblatt löscht ohne zweite Rückfrage (das Aktionsblatt ist die Bestätigung, iOS-Muster); Tombstone, übertragen, zurück zur Liste. Das Gewerk der aktuellen Bauphase und das des Fixtures (I17) werden nie gelöscht; bekannte andere Rollen als Bauherr/Bauleitung bekommen einen Hinweis. | M10A-D26. |
| I-D10 | Firma hinzufügen „Sichern“: neue Firma (Name, E-Mail, Telefon) im aktiven Projekt; Formular live leer. Ansprechpartner und Gewerk noch nicht gespeichert (A-P11). | M10A-D27. |
| I-D11 | Vorlagen: ein Tipp öffnet einen neuen Mangel mit dem Text als Beschreibung (`DefectFormModel.description` ist dafür `var`). | M10A-D28. |

## PR · Offene Punkte ohne Schema- und Bildänderung (iOS)

Wie Android M10A-D31…D34.

| # | Entscheidung | Begründung |
|---|---|---|
| I-D12 | Dokumente: die Rechnungs-Hinweiskarte öffnet ihre Rechnung (Viewer oder Datei), sonst den Filter „Rechnungen“; nur live. | M10A-D31. |
| I-D13 | Behobene Mängel: live zuerst die in der App behobenen Mängel (neueste zuerst, „behoben dd.MM.“), dann so viele Prototyp-Zeilen, wie das Fixture frühere zählt; Untertitel mit Anzahl. | M10A-D32. |
| I-D14 | Profil → „Darstellung“ fragt per Systemauswahl System/Hell/Dunkel (`confirmationDialog`); gespeichert auf dem Gerät (`appearance`), angewendet mit `preferredColorScheme` im `RootView`; die Zeile nennt „Hell“ oder „Dunkel“. | M10A-D33. |
| I-D15 | Konto → „Passwort ändern“: Systemhinweis mit zwei verdeckten Feldern (aktuelles, neues Passwort ≥ 8 Zeichen), `PATCH /account/password`; Ergebnis als Hinweis. | M10A-D34. |

## PR · Daten aus dem M10-Schema (iOS; Entscheidungen des Nutzers vom 06.12.2026)

Wie Android M10A-D35…D41.

| # | Entscheidung | Begründung |
|---|---|---|
| I-D16 | Gewerk-Menü → „Termine bearbeiten“: Beginn, Ende, Abnahme als TT.MM.JJJJ, vorbefüllt aus dem Gewerk, gespeichert als ISO-Datum in `trades` samt beiden Schaltern; leer löscht, ungültig wird abgelehnt. | M10A-D35. |
| I-D17 | „Firma hinzufügen“ speichert Ansprechpartner und das Gewerk der Segmente (Estrich/Fliesen/Maler → `screed`/`tiles`/`painting`). | M10A-D36. |
| I-D18 | „Vorlagen“: eigene Vorlagen (`templates`) vor den mitgelieferten; „+“ fragt Titel und Text in einem Systemhinweis. | M10A-D37. |
| I-D19 | Konto → „Konto löschen“: Systemrückfrage, dann Funktion `account`, danach Abmelden mit Löschen aller lokalen Daten; ohne Backend ein Hinweis. | M10A-D38. |
| I-D20 | Mit Backend kein Demo-Bauvorhaben (auch nicht nach dem Abmelden); ohne Bauvorhaben zeigt die angemeldete App den Leerzustand, „Bauvorhaben anlegen“ öffnet das Formular, „Abmelden“ meldet ab. Demo, Probe und Builds ohne Backend behalten das Fixture. | M10A-D39. |
| I-D21 | „Foto ändern“ öffnet die Systemfotoauswahl; das Bild geht als JPEG (höchstens 1024 px) erst auf das Gerät (Profil und Profil bearbeiten zeigen es statt der Initialen), dann unter der Nutzer-ID in `avatars`. Hochladen gescheitert: lokal behalten, Hinweis. Abmelden löscht es. | M10A-D40. |
| I-D22 | „ZIP erstellen und teilen“: `daten/<Tabelle>.json`, `maengel.csv`, `fotos/`, `dokumente/`, `protokolle/`; das ZIP erzeugt das System (`NSFileCoordinator`, `.forUploading`), dann das Teilen-Menü. | M10A-D41. |

### Verifikation (gezielt)

| Befehl | Ergebnis |
|---|---|
| `xcodebuild test … -only-testing:BaupilotTests/{M10DataTests,M10WritesTests,M10OpenPointsTests,CaptureRepositoryTests,ProjectsTests}` (iPhone 16e) | `TEST SUCCEEDED`: 62 Tests, 0 Fehler; neu `M10DataTests` (8) |

## I-P2 Einstiege Benachrichtigungen und Hilfe (Entscheidung 5, Variante A)

| # | Entscheidung | Begründung |
|---|---|---|
| I-D23 | iOS-Profil: die Gruppe „Benachrichtigungen“ bekommt rechts den Link „Alle“ (13 pt, öffnet Benachrichtigungen), neben dem Titel „Profil“ steht der Link „Hilfe“ (15 pt, öffnet Hilfe). Beide haben 44-pt-Tippbereiche ohne die Zeilen zu erhöhen (`margin: -14px 0` bzw. `-12px 0` im Prototyp). Prototyp `IosProfil.dc.html` und Fixture (`link` der Gruppe) angepasst; `design-v1.sha256` und Icon-Quellen nachgeführt. | Entscheidung des Nutzers vom 06.12.2026 („5. Yes“), Variante A wie Android M10A-D29 (Koordinator). |
| I-D24 | Die Vorlagen `design/reference/ios/Profil_light.png` und `Profil_dark.png` bleiben unverändert. Messung: App vorher gegen nachher 0,092 % Pixel (hell und dunkel, nur die beiden Links); Übereinstimmung mit der Vorlage vorher 98,41/98,33 %, nachher 98,32/98,24 % (der lokale Profil-Snapshot gehört zu den 68 bekannten roten, unverändert). | Wie M10A-D30 („keep the old Profil reference“). |

- ~~**I-P2**~~ – erledigt (I-D23).

| Befehl | Ergebnis |
|---|---|
| `xcodebuild test … -only-testing:BaupilotUITests/M10UITests/{testProfileAllAndHelpOpenTheirPages,testProfileRowsOpenProjectsInviteAndExport,testProfileCardOpensEditAndTheNoteOpensAccount}` | 3/3 |
| `cd scripts && node --test test/` | 151/151 |

## PR · Konto erstellen (Screen 51, iOS)

Wie Android M10A-D42…D48; Entscheidung des Nutzers vom 06.12.2026 („design looks good, implement it“; Apple/Google vorerst nicht verfügbar).

| # | Entscheidung | Begründung |
|---|---|---|
| I-D25 | `M10Screen.registrieren` („Konto erstellen“, `IosRegistrieren.dc.html`): Vorname, Nachname, E-Mail, Passwort (`SecureField`, Hinweis „Mindestens 8 Zeichen“), Häkchen zur Datenschutzerklärung, „Konto erstellen“ und „Schon ein Konto? Anmelden“. Geöffnet über `AppNavigation.registering` vom Login aus. | Freigegebener Entwurf. |
| I-D26 | **Platzhalter-Regel, Ausnahme:** „Bauvorhaben anlegen“ im Login (`ph.Login.create`) öffnet live „Konto erstellen“; mit `NoAppActions` bleibt der Link ohne Aktion. | Wie M10A-D43. |
| I-D27 | Lokale Prüfung (Name, E-Mail, Passwort ≥ 8), dann `POST /account` und Anmeldung wie beim Login; Hinweise für vergebene E-Mail (409), abgelehntes Passwort (400), fehlendes Backend. Mit Backend folgt der Leerzustand (I-D20). Ohne Häkchen tut die Schaltfläche nichts. | Wie M10A-D44. |
| I-D28 | Neue Komponente `IosCheckbox` (24er Kasten, Radius 7, angehakt `accent` mit Häkchen `checkW22` in 16, 44er Tippfläche) mit Galerie-Seite `GalleryCheckbox`. | Design-System zuerst. |
| I-D29 | Golden `Registrieren_{light,dark}.png` gegen die Vorlage: 1,27 % / 1,17 % (Grenze 1,5 %). Die Häkchen-Zeile beginnt ohne die 2 pt `padding-top` des Prototyps, weil die vier Felder darüber hier je etwa 0,4 pt tiefer liegen als in Chrome (I-P1); mit den 2 pt lag die Abweichung bei 1,57 %. | Dokumentierte Prüfung nach M10-D5. |
| I-D30 | „Mit Apple anmelden“ fragt vor dem Browser die OAuth-Start-URL ab (ohne Weiterleitung); 412 zeigt „Diese Anmeldung ist noch nicht eingerichtet. Bitte mit E-Mail und Passwort anmelden oder ein Konto erstellen.“ statt einer JSON-Fehlerseite. Login und Registrierung mit E-Mail hängen nicht von Apple ab. | Wie M10A-D48. |
| I-D31 | iOS bietet auf diesem Formular ein starkes Passwort an („Starkes Passwort verwenden?“); das ist Systemverhalten. Der UI-Test übernimmt es; die lokalen Prüfungen decken `RootActionsTests` ab. | Testbarkeit. |

| Befehl | Ergebnis |
|---|---|
| `xcodebuild test … -only-testing:BaupilotTests/{M10SnapshotTests,GallerySnapshotTests,LoginActionTests,RootActionsTests,AppwriteAuthTests}` und `BaupilotUITests/M10UITests/testRegistrationWithoutBackendSaysSoAndAbbrechenReturns` (iPhone 16e) | grün |

## PR · N1 Prüfinhalte (vorläufig, iOS)

Entscheidung des Nutzers vom 06.12.2026: eigene Datei, vorläufig. iOS folgt Android (M10A-D49 … D53) mit derselben Datei `fixtures/n1-content.json`, denselben Überlagerungsregeln, Routen und Streichungen.

| # | Entscheidung | Begründung |
|---|---|---|
| I-D32 | Die App bündelt `fixtures/n1-content.json` (`project.yml`, Ressource wie das Fixture). Nur die Live-App legt sie über das Fixture: `AppServices` gibt sie `LocalRepository` mit (live und Probe), `LocalRepository.inspections()` ruft `N1Content.overlay` auf. Die Checks ergänzen `byTrade.<trade>.checks` (ein Fixture-Schlüssel gewinnt), `fixtureRow` eines `inspectionGuides`-Eintrags setzt dessen Route nur dort, wo das Fixture `"route": null` hat; sonst und bei jedem Formfehler ein Ladefehler mit N1-Pfad (`n1…`). Ohne die Datei ist alles wie vorher. | Wie M10A-D49. Snapshots, Galerie, Demo und `PlaceholderUITests` (`-BaupilotScreen`) laden das Fixture über `MockRepository` ohne N1; Pixel und Platzhalter bleiben gleich. |
| I-D33 | Ein generischer Prüfschritt: jeder Check mit `screen: "AbnPruefung"` öffnet `InspectionStepScreen`. Fenster F1–F7 und F9 kommen aus N1, `stepF8` unverändert aus dem Fixture. Die 18 Checks der anderen Gewerke laufen unter `inspection/<trade>/<check>/step/<n>`. Ein Fenster-Titel darf ohne Raum stehen („F4“); ein einzelner Foto-Text beschriftet beide Kacheln (F8 braucht weiter genau zwei). Zeilen-Routen auf Prüfschritte müssen beim Laden auflösen (`requireCheck`, wie D9). | Wie M10A-D50: Erfassen, Fotos und „In Ordnung → nächster offener Schritt“ ohne neuen Screen-Zweig. Die Live-Badges der Übersichten zählen alle Schritte eines Checks (`LiveStatus.rowLabel`). |
| I-D34 | F4–F6 (nur hinter „Alle 6“) öffnen ihren Schritt 1, wenn N1 ihn liefert (`LiveStatus.floorMore(stepRoutes:)`). | Wie M10A-D51. |
| I-D35 | Gestrichen wie M10A-D52: die Objekt-Routen `bathUpper/<Objekt>`, der Estrich-Patch (nur Vorschlag), Dachdecker ohne Ziel. | Wie Android. |
| I-D36 | `scripts/link-coverage.json`: die 36 N1-Links nennen jetzt beide Plattformen, iOS `N1InspectionUITests/testEveryN1RowOpensItsCheck`. Die Platzhalter-Einträge dieser Zeilen bleiben (ohne N1 weiter ohne Aktion). | Wie M10A-D53. |

### Offene Punkte

- Fachliche Prüfung aller Inhalte durch den Nutzer (`review.checkedOn`).
- Die Texte je Schritt aus `inspectionGuides` zeigt iOS noch nicht; Folgeschritte zeigen wie bei F8 nur ihren Titel. Die Anleitung (N7) zeigt N1 noch nicht.
- „Mangel“ im Prüfschritt öffnet bei jedem Gewerk das Mangel-Formular des Prototyps (Kontext „F2 · Wohnen · Schritt 1“); die Hilfe-Kachel zeigt die Fenster-Skizze.

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `xcodebuild test … -only-testing:BaupilotTests/{N1ContentTests,LiveStatusTests,AppDataTests,AppServicesTests,M5ConsistencyTests,M6ConsistencyTests,LocalRepositoryTests}` (iPhone 16e) | `TEST SUCCEEDED`: 182 Tests, 0 Fehler |
| `xcodebuild test … -only-testing:BaupilotUITests/{N1InspectionUITests,EarlyTradesUITests,LaterTradesUITests}` | `TEST SUCCEEDED`: 16 Tests, 0 Fehler |
| `cd scripts && node --test test/` | 151/151 |
| `node scripts/lint-hex.mjs` | sauber |
| Neue Tests | `N1ContentTests` (8): Datei vorläufig markiert, jede Route parst und öffnet ihren Screen, 33 Zeilen mit Ziel, F8 und Fixture-Zeilen unverändert, Erfassen je Schritt, Fehler bei belegter Zeile und kaputter Datei, Fixture-Checks gewinnen, `LocalRepository` legt N1 nur mit Datei über. `N1InspectionUITests` (4): Rohbau-Zeile → Prüfschritt („In Ordnung“ → Schritt 2), Fenster F1 → Schritt 1, Elektro-Raum → ElRaum, alle 36 neuen Ziele. |
| Angepasste Tests | `EarlyTradesUITests/testShellLinks`, `/testElectricalLinks`, `LaterTradesUITests/testPlumbingLinks`, `/testScreedLinks`: die bisherigen Platzhalter-Zeilen öffnen in der Live-App jetzt ihre N1-Prüfung. |
| `xcodebuild test -project Baupilot.xcodeproj -scheme Baupilot -destination 'platform=iOS Simulator,name=iPhone 16e'` (voll) | Unit: 939 Tests, 68 Fehler = die 68 bekannten `ScreenSnapshotTests`. UI: 134 Tests, 1 Fehler: `AccessibilityAuditUITests/testAuditAllScreens` mit drei Befunden auf EsBelegreife („Pflicht“ Kontrast, zweimal „Potentially inaccessible text“). Der Screen läuft dort über `-BaupilotScreen` (Demo, ohne N1); derselbe Lauf mit `AUDIT_SCREENS=EsBelegreife` zeigt dieselben Befunde auch auf dem Ausgangsstand d6a3fbc, also nicht durch diesen PR. |

## PR · S1-P3 Kein Schreiben mehr ohne `merge-row` (iOS)

| # | Entscheidung | Begründung |
|---|---|---|
| I-D50 | Wie Android M10A-D54: Zeilen gehen nur noch über `merge-row` hoch; `RemoteGateway.upsertRow` und der Rückfallweg sind entfernt, Absagen und Fehler werden wie andere Remote-Fehler eingeordnet. | S1: keine Tabellen-Schreibrechte für Clients. |

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `xcodebuild test -project Baupilot.xcodeproj -scheme Baupilot -destination 'platform=iOS Simulator,name=iPhone 15'` (voll, auf main mit N1) | Unit: 938 Tests, 68 Fehler = die 68 bekannten `ScreenSnapshotTests`. UI: 134 Tests, 0 Fehler (auch `AccessibilityAuditUITests`) |

## PR · A-P8 Echte Daten statt Demo-Daten (iOS)

Fehlerbild (Fatih, 07.12.2026): Ein neu angelegtes Bauvorhaben zeigt Demo-Daten. Ursache: Die Live-App setzt jeden Screen aus dem Fixture zusammen und legt nur die gespeicherten Datensätze darüber. Was der Datensatz nicht hat, kam für jedes Projekt aus „Musterweg 12“:
- Übersicht: alle Texte (Projekt, Phase, Termine, „Als Nächstes benötigt“, Dokument-Zahlen)
- Zeitplan: Achse, „Heute“, Anfrage-Karte, Zustände nach dem Fixture-Datum
- Dokumente: Zähler und Rechnungs-Hinweis
- Profil: Bauvorhaben-Zeilen und Eigentümer „Max Mustermann“
- Abnahmen: Ersatzzeilen Erdarbeiten, Rohbau und Zimmerer
- Mängel: „Behoben“-Zahl
- Vergleich

| # | Entscheidung | Begründung |
|---|---|---|
| I-D51 | Ein echtes Projekt ist jedes, dessen id nicht die des Fixture-Projekts ist (`BackendRepository.isDemoProject`). Für ein echtes Projekt nimmt `SnapshotAssembler` aus dem Fixture weder Ersatz-Gewerk noch Phasen-Ersatz, Ersatz-Abnahmezeilen, Vergleiche oder Anfragen. Die Dokument-Zähler zählen nur die eigenen Dokumente, „Behoben“ nur die in der App behobenen Mängel. | A-P8. Demo, Snapshots, Galerie und Goldens bleiben unverändert (Fixture-Projekt). |
| I-D52 | Die Übersicht eines echten Projekts baut ihre Texte aus dem Datensatz in der Schreibweise des Prototyps: „<Name> · <Adresse>“, „Phase n von m“, „Baubeginn <…>“, „Einzug geplant <…>“ (leer ohne Einzug), Dokument-Zahlen aus den Kategorien. Ohne Anfragen zeigt die Karte „Als Nächstes benötigt“ eine graue Zeile „Noch nichts angefragt“. | Es gibt keine Leerzustand-Komponente für Listen in Karten; eine Textzeile mit vorhandenen Tokens (muted, 15 pt, ≥ 44 pt hoch) ist die kleinste Lösung. |
| I-D53 | Zeitplan eines echten Projekts: Die Achse beginnt beim Baubeginn (Monatsname oder MM.JJJJ, gleiche Abstände wie im Prototyp, Jahr bei jedem 12. Monat). „Heute“ zählt vom Baubeginn bis zum heutigen Tag in Berlin; liegt es außerhalb der Achse, fehlen Linie und „Heute“. Es gibt keine Anfrage-Karte. Ein Baubeginn, der sich nicht lesen lässt, gibt keine Achsenbeschriftung und keine Linie. | Die Balken bleiben der Standardplan des Projekts (11 Gewerke). |
| I-D54 | Dokumente eines echten Projekts: Die Kopfzeile lautet „n Dokumente · m Gewerke“, es gibt keine Rechnungs-Hinweiskarte. Profil → Bauvorhaben: Projekt = Adresse (sonst Name), Baubeginn = Datensatz, Beteiligte leer. | Die Hinweiskarte gehört zur Demo-Rechnung. |
| I-D55 | Eigentümer eines neu angelegten Projekts ist das angemeldete Konto (`GET /account`: Name, sonst E-Mail; Rolle „Bauherr“), nicht mehr die Kopie des Fixture-Eigentümers. Offline oder ohne Konto bleibt der alte Weg. | Profil zeigte sonst „Max Mustermann“. |

### Offene Punkte

- Ein schon vor diesem PR angelegtes Projekt behält den kopierten Eigentümer „Max Mustermann“, bis man „Profil bearbeiten → Sichern“ nutzt.
- Ein geplantes Gewerk ohne Angaben zeigt auf dem Gewerk-Screen nur seinen Titel (wie vorher für geplante Gewerke der Demo).
- Die Prüf-Screens der Gewerke (Messwerte, Räume) sind weiter Prototyp-Inhalt. Sie sind in einem echten Projekt erst über eine Abnahmezeile erreichbar, und die gibt es dort noch nicht.

### Verifikation

| Lauf | Ergebnis |
|---|---|
| Unit-Tests (`BaupilotTests`, iPhone 15) | 939 Tests, 68 Fehler – genau die bekannten 68 `ScreenSnapshotTests` (Baseline, unverändert), sonst keine. |
| UI-Tests (`BaupilotUITests`) | 134 Tests, 0 Fehler. |
| Neuer Test | `ProjectsTests/testANewProjectShowsNoDemoData`: neues Projekt zeigt nur eigene Daten und Leerzustände; zurück auf „Musterweg 12“ ist die Demo unverändert. |

## Dokumente zuordnen und Angebote vergleichen im eigenen Bauvorhaben

Auftrag des Nutzers vom 14.12.2026: „alles was im Demo projekt geht soll auch im eigenen Projekt gehen“. Dieser Teil: Dokumente, Angebote, Vergleich, Gewerk-Screens. Das Demo-Projekt und alle Vorlagen bleiben unverändert.

| Nr. | Entscheidung | Grund |
|---|---|---|
| I-D56 | Nach dem Import und im geöffneten PDF („Bearbeiten“) öffnet sich „Zuordnen“: Typ, Gewerk, bei Angeboten Firma und Preis. Der Screen ist nicht im Prototyp. | Ohne Gewerk und Preis gibt es nichts zu vergleichen. |
| I-D57 | Ein Dokument vom Typ „Angebot“ mit Gewerk legt einen Datensatz in `offers` an (`documentId` zeigt auf das PDF). Ohne Preis steht dort „Preis fehlt“. Ist es kein Angebot mehr, wird `tradeId` leer. | Das Schema reicht, kein Backend-Umbau nötig. |
| I-D58 | Angebote mit Preis dürfen nur Bauherr und Bauleitung eintragen. Der Handwerker ordnet das Dokument zu und bekommt einen Hinweis. | `offers` ist im Backend auf diese Rollen beschränkt. |
| I-D59 | Der Vergleich zeigt im eigenen Projekt die zwei günstigsten Angebote mit Preis, Differenz, Eingang und Status. Weitere Angebote nennt der Hinweis darunter. „Bester Preis“ erst ab zwei Preisen. | Der Vergleichs-Screen der Vorlage hat genau zwei Spalten; Leistungen aus dem PDF kennt die App nicht. |
| I-D60 | Der Gewerk-Screen eines eigenen Projekts nennt Status, Termine und Angebote aus den Daten. Menü, Termine, Firma und Löschen gelten für das geöffnete Gewerk. | Vorher wirkten sie immer auf „Estrich“. |
| I-D61 | „Nach Gewerk“ zeigt die echten Gewerke mit ihren Dokumenten. Ersetzt I-D52/I-D53, soweit sie Angebote im eigenen Projekt ausschließen. | Auftrag des Nutzers. |
| I-D62 | PDF-Dateien, Firmen, Prüfschritte und Protokolle werden für das aktive Projekt gelesen, nicht für das erste der Liste. | Beim zweiten Projekt fehlten sonst die Links zu den PDFs. |
| I-D63 | Abnahmen im eigenen Projekt: Jedes Gewerk hat eine Prüfliste aus `fixtures/project-checklists.json` (Texte aus `baupilot.json` und `n1-content.json`; Dachdecker, Außenanlagen, Haustür und einzelne Schritte ergänzt). | Die Prüf-Screens der Demo zeigen feste Räume, Fenster und Messwerte von „Musterweg 12“. |
| I-D64 | Prüfschritt, Mangel, Unterschrift und PDF nutzen die vorhandenen Screens. Ohne Beispielinhalt: keine Skizze und kein Beispielfoto, leere Beschreibung, keine Unterschrift des Handwerkers. Fotos erscheinen als Kacheln. | Im eigenen Projekt darf nichts Erfundenes stehen, vor allem nicht im Protokoll. |
| I-D65 | Unterschreiben geht ab dem ersten geprüften Schritt. Das Protokoll nennt offene Mängel und die Zahl der nicht geprüften Schritte. | Nicht jeder Schritt passt zu jedem Haus. |
| I-D66 | Die Abnahmezeile (`inspections`, id `<projekt>.<gewerk>`) entsteht erst mit der Unterschrift. Danach gilt das Gewerk als „Abgenommen“; Phase und Fortschritt der Übersicht zählen die abgenommenen Gewerke. | Kein Backend-Umbau, keine leeren Zeilen. |

### Offene Punkte

- Die Prüflisten sind fachlich noch nicht geprüft.
- „Eigenes Datum“ im Mangel-Formular ist weiter ohne Funktion, wie in der Demo.
- Einen schon erledigten Prüfschritt kann man nicht gezielt wieder öffnen.
- Android: gleicher Umfang, siehe `docs/m10-android-offene-punkte.md` (M10A-D60…D63).

### Verifikation

| Lauf | Ergebnis |
|---|---|
| Unit-Tests (`BaupilotTests`, iPhone 17) | 944 Tests, 68 Fehler – genau die bekannten 68 `ScreenSnapshotTests`; ihre Bilder sind pixelgleich mit denen von `main`. |
| UI-Tests (`BaupilotUITests`) | 136 Tests, 1 Fehler: `testSignOutWithUnsentCapturesAsksFirst` erwartete nach dem Import den freien Profil-Tab, jetzt liegt „Zuordnen“ darüber. Test schließt das Formular, danach 2/2 in `M9SignOutUITests`. |
| Neue Tests | `OwnProjectUITests`: Gewerk prüfen und abnehmen; zwei Angebote zuordnen, vergleichen, beauftragen. |

## Angebote mit KI auswerten (iOS, Android, Backend)

Auftrag des Nutzers vom 15.12.2026: Angebote analysieren und die Unterschiede besser zeigen, „mach es mit KI“.

| Nr. | Entscheidung | Grund |
|---|---|---|
| I-D67 | Neue Function `offer-analysis` (Ereignisse auf `offers` und `documents`): Sie liest das PDF eines zugeordneten Angebots mit Claude (`claude-opus-5-5`, strukturierte Antwort) und speichert das Ergebnis in `offers.analysis`. Ab zwei ausgewerteten Angeboten eines Gewerks vergleicht sie diese und schreibt `trades.offerComparison`. Beide Spalten tragen einen Feldstempel (`by` = `offer-analysis`), die Apps holen sie wie jede andere Spalte. | Kein Aufruf aus den Apps, kein Schlüssel auf dem Gerät. |
| I-D68 | Jede Datei wird einmal gelesen (`fileSha256`), ein Vergleich nur bei neuer Angebotsmenge, neuem Preis oder neuer Auswertung. Ein Fehler wird gespeichert und für dieselbe Datei nicht wiederholt. | Kosten begrenzen, keine Schleife über das eigene Update-Ereignis. |
| I-D69 | Der Vergleich zeigt unter Preis und Differenz die Zeilen der KI und im Hinweis die wichtigsten Unterschiede, „Darauf achten“ und den Satz, dass die KI die PDFs gelesen hat. Ohne Auswertung bleibt er wie bisher. | Bestehender Screen, kein neues Layout. |
| I-D70 | Der Schlüssel kommt als GitHub-Secret `ANTHROPIC_API_KEY`; `deploy.sh` legt ihn als geheime Variable der Function an. Ohne Schlüssel tut die Function nichts. | Keine Geheimnisse im Repo. |

### Offene Punkte

- Die PDFs gehen dafür an Anthropic; das gehört in die Datenschutzerklärung.
- Eine fehlgeschlagene Auswertung lässt sich in der App nicht neu anstoßen.

## Angebot im Vergleich selbst auswählen (iOS, Android)

Auftrag des Nutzers vom 15.12.2026: Am Ende entscheidet der Nutzer, welches Angebot er nimmt. Seine Antworten: nur in eigenen Projekten, die anderen Angebote bleiben „Offen“.

| Nr. | Entscheidung | Grund |
|---|---|---|
| I-D71 / M10A-D64 | In einem eigenen Projekt zeigt der Vergleich alle Angebote mit Preis, das günstigste zuerst. Ab drei Angeboten scrollt die Tabelle seitlich, die Spaltenbreite bleibt gleich. Das Demo-Projekt bleibt wie im Prototyp. | Jedes Angebot muss wählbar sein. |
| I-D72 / M10A-D65 | Unter der Tabelle steht die Zeile „Auswahl“ mit einem Auswahlknopf je Angebot (≥ 44 pt / 48 dp). Vorausgewählt ist nichts: Der Knopf unten heißt „Angebot auswählen“ und tut nichts, bis ein Angebot gewählt ist. Danach heißt er „<Firma> beauftragen“, und die Rückfrage nennt Firma und Preis. „Rückfrage“ geht an das gewählte Angebot. | Der Nutzer entscheidet. |
| I-D73 / M10A-D66 | Eine Vergabe lehnt die anderen Angebote nicht mehr ab, das gilt auch im Demo-Projekt. Nur eine frühere Vergabe im selben Gewerk wird wieder „Offen“. Der Hinweis im Bestätigungsdialog sagt das. | Antwort des Nutzers; ersetzt die M9-Regel W7 „die anderen werden abgelehnt“. |

## Beauftragte Gewerke sichtbar (iOS, Android)

Auftrag des Nutzers vom 15.12.2026: Es soll sichtbar sein, welche Gewerke schon beauftragt sind. Der Nutzer hat alle drei vorgeschlagenen Stellen gewählt. Das gilt nur in eigenen Projekten, das Demo-Projekt bleibt wie im Prototyp.

| Nr. | Entscheidung | Grund |
|---|---|---|
| I-D74 / M10A-D67 | Übersicht: Unter „Als Nächstes benötigt“ folgen bis zu drei beauftragte, nicht abgenommene Gewerke mit grünem Badge „Beauftragt“ und dem Firmennamen. | Antwort des Nutzers. |
| I-D75 / M10A-D68 | Gewerk: Der Status-Chip heißt „Beauftragt: <Firma>“ und ist grün. Das beauftragte Angebot trägt statt „Günstigstes“ das Badge „Beauftragt“. | Antwort des Nutzers. |
| I-D76 / M10A-D69 | Zeitplan: Unter dem Diagramm steht die Karte „Beauftragte Firmen“ mit „✓ <Firma> · Start KW n“ je Gewerk. Ein Tipp öffnet das Gewerk. | Antwort des Nutzers. |
