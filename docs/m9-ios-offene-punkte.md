# M9 iOS · Offene Punkte

Laufprotokoll zu `docs/milestones/M9-ios.md`. Gleiche Schritte wie Android (`docs/m9-android-offene-punkte.md`), je ein PR vom Branch `claude/project-thread-t18rga`, gestapelt nach jedem Merge. „Regeln und Backend“ sind mit M9 · Android schon erledigt (#27, #28, #30: `CLAUDE.md`, Spalten, Tabellen, `firm-mail`, `merge-row`, Prefs in `deadline-reminders`, Reset-Seite, iOS-Schema); dieser Plan überspringt sie.

Bekannte Basis: `xcodebuild test … -only-testing:BaupilotTests` hat 68 rote `ScreenSnapshotTests` (M7-iOS R1/R17). Jeder PR darf keine weiteren roten Tests haben.

## PR 1 · Live-Daten (F1–F4)

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M9i-D1 | F1: `LocalRepository.now()` ist der Tagesbeginn in Europe/Berlin der injizierten Uhr (`clock`, Vorgabe `Date()`); `designNow()` ist `meta.now` und erkennt die feste Vorgabe-Frist im Mängelformular. `LocalRepository.defects()` rechnet `dueLabel`/`urgency` aus `deadline` und heute; `saveDefect` zählt die Tage ab heute (statt `DueLabels.now`). `BackendRepository.designNow()`/`steps()` haben Vorgaben in einer Protokoll-Erweiterung; `MockRepository` bleibt unverändert. | Wie Android M9-D1/D2. Am 18.12.2026 ergibt die Rechnung genau das Fixture (`testDefectDueTextsCountFromToday`). |
| M9i-D1a | Die DEBUG-Testmodi (Probe und der In-Memory-Speicher der UI-Tests, `-BaupilotStore memory`) nutzen für `LocalRepository` und das Erfassen den Entwurfstag 18.12.2026, 10:00 Berlin; sonst gilt die Wanduhr. | Sonst hängen späte Mängel und Fristtexte in den UI-Tests vom Datum des Simulators ab (am 05.12.2026 wäre der überfällige Mangel noch „noch 10 Tage“, und `InspectionFlowUITests.testDefectFormControls` erwartet „+ 14 Tage“ = „Fr, 01.01.2027“). |
| M9i-D2 | F2: `LiveStep` (Schlüssel, Gewerk, Status, Erfassungstag in Berlin, Fotos, Werte) aus `LocalStore.liveSteps()`; `LiveStatus` ist eine Portierung von Android `LiveStatus.kt` (Elemente, Prüfschritte, „Abnahmen je Gewerk“, Übersichts- und Elektro-Badges). iOS-Texte: Zähler „7 von 12 Elementen geprüft“, Legende „n in Ordnung / n Mangel(Mängel) / n offen“, „Weiter prüfen: F8 · Schlafen“, Zeile „… · 7 von 12“. Die betroffenen Modellfelder sind `var` statt `let`. | Gleiche Regeln wie Android (M9-D4, D8, D9); ohne Erfassungen ist jedes Modell gleich dem Fixture (`testWithoutStepsEveryModelIsTheFixture`, `testRestatingTheFixtureGivesTheFixture`). |
| M9i-D3 | F2: erledigte Schrittzeilen zeigen auf iOS wie im Fixture die Fotoanzahl („1 Foto“); ohne Foto den erfassten Status („In Ordnung“/„Mangel“), offen „Offen“. | Die iOS-Zeile des Prototyps trägt nur die Fotoanzahl. |
| M9i-D4 | F3: `RootView` prüft, solange die App aktiv ist, einmal je Sekunde `dataVersion` (`AppServices.reloadIfChanged`) und lädt bei einer neuen Version neu; die gezeigten Daten bleiben bis zum fertigen Laden. | Ein Lesevorgang des Zustands je Sekunde; deckt eigene Erfassungen und Pulls ohne Benachrichtigungs-Kanal aus dem `LocalStore`-Actor ab. |
| M9i-D5 | F4: neue Protokoll-Anforderung `AppActions.passStep(route:) -> Bool` mit Vorgabe (nur `recordStep`, `false`); `RootActions` gibt `true` nach dem Speichern. `AppShellRouting.passStep` ersetzt dann den Schritt durch `nextOpen` oder kehrt zur Elementliste zurück. `inspectionSteps` hat einen Screen je Schritt von F8 (1–6), Titel aus derselben Datei (iOS-Langtexte), leerer Erklärtext, Fotobeschriftungen von Schritt 3; `RouteTitles.stepTitles` für alle sechs. | Wie Android M9-D5/D6; `NoAppActions` und Test-Doubles navigieren nicht (Platzhalter-Regel). |

### Offene Punkte

- **P1 (F2):** wie Android P1: Prüf-Screens mit einem Schlüssel je Screen leiten keine Schrittzeilen ab.
- **P2 (F4):** wie Android P3/P4: Schritte 1, 2, 4–6 ohne Prototyp-Erklärtext; „nächster offener Schritt“ sucht nur nach vorn.
- **P3 (F3):** kein UI-Test für das Neuladen ohne Vordergrundwechsel (XCUITest sieht die Datenversion nicht); belegt durch `reloadIfChanged` und die Schleife in `RootView`.

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `xcodegen generate` (neue Dateien `LiveStatus.swift`, `LiveStatusTests.swift`), dann `xcodebuild test -project ios/Baupilot.xcodeproj -scheme Baupilot -destination 'platform=iOS Simulator,name=iPhone 15' -only-testing:BaupilotTests` | 885 Tests, 68 Fehler, alle `ScreenSnapshotTests` (bekannt); keine weiteren roten Tests, Exit 65 |
| dasselbe mit `-skip-testing:BaupilotTests/ScreenSnapshotTests` | `TEST SUCCEEDED`: 817 Tests, 0 Fehler |
| `xcodebuild test … -only-testing:BaupilotUITests/M8ActionsUITests -only-testing:BaupilotUITests/PlaceholderUITests` | `TEST SUCCEEDED`: 38 Tests, 0 Fehler (neu `testStepOkOpensTheNextOpenStep`; `ProbeActions.passStep` leitet weiter, Protokollzeile wie `recordStep`) |
| Neue/geänderte Tests | `LiveStatusTests` (11), `AppShellActionTests` (+3, F4), `LocalRepositoryTests.testDefectDueTextsCountFromToday`, `testNowIsTheClockDayInBerlin` (ersetzt `testNowIsFixtureDate`), `CaptureRepositoryTests.testDueLabelsCountFromToday` (ersetzt `testDueLabelsUseFixtureDate`), `AppDataTests.testLoadsStepModel` (6 Schritt-Screens) |

Nichts unter `android/`.

### Nachtrag · CI-Zeitabhängigkeiten der UI-Tests (05.12.2026)

| # | Ursache | Behebung |
|---|---|---|
| M9i-D6 | `InspectionFlowUITests.testDefectFormControls` (CI, beide Läufe auf #33): mit F1 rechnete der In-Memory-Speicher der UI-Tests mit dem Simulator-Datum; der Chip „+ 14 Tage“ zeigte heute + 14 statt „Fr, 01.01.2027“. | M9i-D1a: Probe und In-Memory-Speicher nutzen den Entwurfstag. Lokal: alle Unit- und UI-Tests 918 grün, nur die 68 bekannten `ScreenSnapshotTests` rot. |
| M9i-D7 | `testCancelDefectReturnsToStep`, `testSignOutReturnsToLogin` (CI, schon vor M9 · iOS): die Tests tippen direkt nach `swipeUp()`. Ein Tipp in eine noch abbremsende Liste stoppt nur das Scrollen und erreicht das Steuerelement nicht; auf dem langsameren CI-Runner häufiger. | `XCUIApplication.swipeUpAndSettle(_:)` wartet, bis das Ziel stillsteht; ersetzt die 18 Stellen „wischen, dann tippen“ in 8 UI-Test-Klassen (Audit-, Touch- und Großschrift-Tests wischen nur vor einem Audit und bleiben). |
| – | `AccessibilityAuditUITests` „Audit failed to complete in time“ (CI, einmal) | Zeitlimit von Xcode auf dem Runner; nicht geändert. |

## PR 2a · Aktionen W1, W2, W4–W8

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M9i-D8 | `AppActions` bekommt `live` (Vorgabe `false`) und je W ein Verb mit leerer Vorgabe (`setPreference`, `resolveDefect`, `remindDefect`, `remindOffer`, `awardOffer`, `askOffer`, `markNotificationRead`, `markAllNotificationsRead`). Die Screens schalten die Aktion nur bei `live` frei; mit `NoAppActions` bleiben die Platzhalter ohne Aktion. | Platzhalter-Regel aus `CLAUDE.md`; Snapshots und Galerie unverändert; wie Android M9-D18. |
| M9i-D9 | W1: die Suche filtert lokal nach Titel, Firma und Meta (ohne Groß-/Kleinschreibung); `documents.search` als Kennung. | Wie Android M9-D20. |
| M9i-D10 | W2: Schalter speichern `pref:<key>` im lokalen Zustand (`notifyDeadlines`, `notifyDocuments`, `weeklyDigest`) und, wenn angemeldet, über `AppwriteAuth.updatePrefs` (GET, dann PATCH mit den übrigen Prefs). | Wie Android M9-D21 (Schlüssel M9-D15); `deadline-reminders` liest dieselben Schlüssel. |
| M9i-D11 | W4/W5/W7: `CaptureRepository` erhält `resolveDefect`, `queueMail` (Arten `defect-reminder`, `offer-reminder`, `award` → Tabelle `outgoing`, versendet von `firm-mail`), `markNotificationsRead`, `awardOffer` (Angebot vergeben, übrige Angebote des Gewerks abgelehnt, Gewerk „Beauftragt“). Ohne Firmen-E-Mail zeigt `RootActions` den Hinweis `noFirmEmail` statt einer Mail. Behobene Mängel verlassen die Liste und zählen zu „behoben“. | Wie Android M9-D22, D23, D25; gleiche Tabellen und Arten. |
| M9i-D12 | W6: einzelne Mitteilung beim Antippen gelesen, „Alle gelesen“ markiert alle sichtbaren; die Glocke auf Home folgt der Zahl ungelesener. | Wie Android M9-D24. |
| M9i-D13 | W7 fragt vor dem Vergeben per `confirmationDialog` nach (Bestätigen-Knopf `compare.award.confirm`); W8 öffnet `mailto:` an die Firma, ohne Mail-App Hinweis `noMailApp`. | Wie Android M9-D25/D26. |

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `xcodebuild test … -only-testing:BaupilotTests/CaptureRepositoryTests` | 36 Tests grün (+4: Beheben, Mail-Warteschlange, Gelesen, Vergeben) |
| `xcodebuild test … -only-testing:BaupilotUITests/M9ActionsUITests` | 8 Tests grün (`testW1`–`testW8`, Probe-Protokoll) |
| `xcodebuild test -project ios/Baupilot.xcodeproj -scheme Baupilot -destination 'platform=iOS Simulator,name=iPhone 15'` (alle Ziele) | `BaupilotTests`: 889 Tests, nur die 68 bekannten `ScreenSnapshotTests` rot (dazu 2 veraltete Erwartungen, behoben: `AppAlertTests` mit den 4 neuen Hinweisen, `AppDataTests.testCompareTextsAndPendingRow` mit `offerId`); `BaupilotUITests`: 10 Klassen grün, der Lauf brach danach ab |
| Nachlauf: `-only-testing:` `AppAlertTests`, `AppDataTests`, `TouchTargetUITests`, `TradeFlowUITests` | `TEST SUCCEEDED`: 116 Unit-Tests, 23 UI-Tests, 0 Fehler |
| `cd scripts && node --test test/` | 148 grün; `link-coverage.json`: W1, W2, W4–W8 auf iOS als Aktionslinks, 7 iOS-Platzhalter entfernt |

Nichts unter `android/`.
