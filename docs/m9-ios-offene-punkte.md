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

## PR 2b · Aktionen W9–W11 (Dokumente, Protokoll-PDF)

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M9i-D14 | W9: neue Route `AppRoute.pdf(source:id:)` (`PdfSource.document` mit Dokument-ID, `.signedProtocol` mit der Gewerk-ID der Abnahme). Eine Dokumentzeile (Dokumente, Gewerk, Vergleich) verlinkt die gezeichnete Seite, wenn das Fixture einen Viewer hat, sonst die echte PDF, wenn der Record eine Datei nennt (`BackendRepository.documentFiles()`, Vorgabe leer), sonst nichts. Die Aktionen `openDocument` tragen dafür die Route statt der ID. | Wie Android M9-D29. |
| M9i-D15 | `PdfCache`: die Datei auf dem Gerät gilt, wenn ihr SHA-256 zum Record passt; sonst `RemoteGateway.downloadFile` (`GET /storage/buckets/pdfs/files/<id>/download`), Prüfung auf `%PDF-` und SHA-256, Ablage am Ort, den der Orphan-Sweep kennt. Ohne Backend nur lokale Dateien. | Wie Android M9-D30. |
| M9i-D16 | `PdfScreen`: Zurück-Leiste mit Teilen-Symbol (`pdf.share`), Titel 22 pt, darunter PDFKit (`PDFView`, Einzelseiten fortlaufend) auf `well`. Lade- und Fehlertext („PDF wird geladen …“, „Die PDF-Datei kann nicht angezeigt werden.“) stehen nicht im Prototyp. Kein neues Design-System-Teil. | Wie Android M9-D31; der Prototyp hat keinen Viewer für echte PDFs. |
| M9i-D17 | Teilen: `UIActivityViewController` über dem obersten View-Controller. Auf dem gezeichneten Fixture-Dokument ohne Datei der Hinweis „Zu diesem Dokument gibt es keine PDF-Datei.“; ein fehlgeschlagener Download „Die PDF-Datei konnte nicht geladen werden.“. Die Probe zeigt kein Teilen-Menü und protokolliert `share <datei>`. | Wie Android M9-D32. |
| M9i-D18 | W10: „PDF“ auf Erdarbeiten/Zimmerer öffnet das neueste `protocols`-Record mit `inspectionId` = Gewerk; ohne eins „Für dieses Gewerk liegt noch kein unterschriebenes Protokoll vor.“. `ProtocolTemplate` liest `live` aus der Umgebung. | Wie Android M9-D33. |
| M9i-D19 | W11: die Faktenzeilen „Gewerk“ (0) und „Typ“ (1) öffnen je einen `confirmationDialog` mit den Gewerknamen (alphabetisch) bzw. den Chip-Bezeichnungen ohne Zahl; geschrieben wird `documents.tradeId` bzw. `kind`. Die Zeile „Betrag“ bleibt Platzhalter (`ph.DokViewer.fact.2`). | „Die Faktenzeilen ändern Gewerk oder Dokumentart über eine Systemauswahl.“ |
| M9i-D20 | Fehler aus M8 behoben: nach einem Import warf `AppData.load` (`screens.Dokumente.ios.filters`), weil die Chip-Zahl nicht mehr dem Prototyp-Text entsprach; der Screen blieb auf dem alten Stand. Die Chips zeigen jetzt die Bezeichnung des Prototyps mit der Live-Zahl; geprüft wird nur die Bezeichnung. Mit dem Fixture sind die Texte gleich. | Ohne Behebung erscheint ein importiertes Dokument nie in der Liste (W9). |

### Offene Punkte

- **P4 (W11):** wie Android P12: die gezeichnete Seite und die Fakten im Viewer kommen aus dem Fixture; nach W11 folgen Liste und Filter, die Faktenwerte nicht.
- **P5 (W10):** der UI-Test belegt den Hinweis ohne Protokoll; das Öffnen eines unterschriebenen Protokolls belegen `CaptureRepositoryTests.testPdfCacheFindsTheProtocolOfTheTrade` und der Viewer-Test aus W9.

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `xcodebuild test -project ios/Baupilot.xcodeproj -scheme Baupilot -destination 'platform=iOS Simulator,name=iPhone 15'` (alle Ziele) | `BaupilotTests`: 893 Tests, nur die 68 bekannten `ScreenSnapshotTests` rot; `BaupilotUITests`: 10 Klassen grün (darunter `M9DocumentsUITests` 5/5, `M9ActionsUITests`, `LinkCoverageUITests`); der Lauf brach danach ab |
| Nachlauf `-only-testing:` `PlaceholderUITests`, `TouchTargetUITests`, `TradeFlowUITests` | `TEST SUCCEEDED`: 43 UI-Tests, 0 Fehler |
| `cd scripts && node --test test/` | 148 grün; `link-coverage.json`: `ph.DokViewer.share`, `pdf.share`, `ph.Erd.pdf`, `ph.Zimmerer.pdf`, `ph.DokViewer.fact.<n>` auf iOS als Aktionslinks; Platzhalter nur noch `ph.DokViewer.fact.2` |
| Neue Tests | `M9DocumentsUITests` (5): W9 Import → Viewer → Teilen, W9 Hinweis ohne Datei, W10 Erd/Zimmerer ohne Protokoll, W11 Gewerk und Typ; `CaptureRepositoryTests` (+4: `updateDocument`, `PdfCache` lokal, Download mit Prüfung, Protokoll des Gewerks) |
## PR 2c · Aktionen W3, W12–W15, W17, W18, W20

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M9i-D21 | Werte am Schritt: `recordStep` mischt `values` Schlüssel für Schlüssel in die gespeicherten (vorher ersetzt). `LiveValues` legt sie als reine Funktionen über die Prüf-Modelle; ohne Werte bleibt jedes Modell gleich dem Fixture. Die Probe-Zeile `step …` nennt die geschriebenen Wert-Schlüssel. | Wie Android M9-D35; W12 speichert Start und Endwert getrennt. |
| M9i-D22 | W12: beim ersten Öffnen mit `live` wird `startedAt` gespeichert; mit gespeichertem Start zählt der Ring sekündlich (`TimelineView`), Prüfdauer 30 Minuten (`LiveValues.pressureTimer`). Ring, Restzeit, Uhrzeit in „Start (hh:mm)“ und die Ring-Beschriftung ersetzen nur Zahlen und Uhrzeit des Fixture-Texts. Der Endwert wird beim Abschluss der Eingabe gespeichert (`endBar`). | Wie Android M9-D36. |
| M9i-D23 | W13: `TileGrid` bekommt ein optionales `onToggle`; mit `live` ist jede Fliese ein eigener Knopf (`tiles.tile.<id>`, ausgewählt = hohl), ohne bleibt das Raster ein Element (M7 D8). Gespeichert wird `hollow` (IDs); die Ergebniszeile zählt („1 Fliese klingt hohl“, „3 Fliesen klingen hohl“), die Ortsangabe des Fixtures entfällt, sobald die Auswahl abweicht. Galerie unverändert (Vorgabe `nil`). | Wie Android M9-D37. |
| M9i-D24 | W14: mit `live` sind die Wandchips Knöpfe und speichern `wall`; die Wand wird „jetzt“, eine erledigte bleibt erledigt. „In Ordnung“ speichert den Schritt (`ok`). | Plan: „`MaRaumScreen.swift` hat `action: nil`“. |
| M9i-D25 | W15: Systemdialog (`alert` mit Zahlenfeld) mit dem Knopftext als Titel („Tag 6 eintragen“) und Hinweis „Vorlauf in °C“; gespeichert `days` (Tag → °C, mit den schon gespeicherten). Gespeicherte Tage werden als erfasste Balken mit eigener Höhe gezeichnet, der Knopf nennt den nächsten Tag. | Wie Android M9-D39. |
| M9i-D26 | W3: der Schalter speichert `reminder`; eingeschaltet plant `UNUserNotificationCenter` die lokale Mitteilung ein Jahr nach heute (F1) um 09:00 Berlin (fragt beim ersten Mal nach der Erlaubnis), ausgeschaltet wird sie entfernt. Titel und Text aus dem Fixture. Die Probe plant nichts und protokolliert `reminderAt <Tag>`. `RootActions` nutzt in den Testmodi die Uhr des Entwurfstags (wie M9i-D1a). | Wie Android M9-D40, ohne Exact-Alarm-Sonderfall. |
| M9i-D27 | W17: „Alle 6“ klappt das Geschoss auf und zeigt dessen übrige Elemente (EG F1–F6, OG F7–F12) mit Status aus dem Fortschritt (`LiveStatus.floorMore`); der Prototyp hat für sie weder Raum noch Typ, die Zeile zeigt die ID. Ein zweiter Tipp klappt zu. | Wie Android M9-D42; iOS hat keine Filter-Chips. |
| M9i-D28 | W18: Systemdialog „Passwort vergessen?“ mit E-Mail-Feld, dann `POST /account/recovery` mit der URL der Reset-Seite aus `BAUPILOT_APPWRITE_RESET_URL` (Info.plist `BaupilotAppwriteResetUrl`). Ohne URL oder Backend: „Backend nicht eingerichtet.“; sonst „Wenn es ein Konto zu dieser E-Mail gibt, kommt gleich ein Link zum Zurücksetzen.“ bzw. „Der Link konnte nicht angefordert werden.“ | Wie Android M9-D43. |
| M9i-D29 | W20: die Angebotszeilen nutzen den Weg aus W9 (Viewer, sonst Datei). Hahn und Lorenz haben im Fixture weder Viewer noch Datei und bleiben ohne Aktion (`trade.offer.offer-hahn` bleibt iOS-Platzhalter). Der Weg ist derselbe wie in den Dokumentzeilen (`documentTarget`), belegt durch `M9DocumentsUITests.testW9AnImportedPdfOpensInTheViewerAndShares`. | „sobald das Fixture sie verknüpft“. |

### Offene Punkte

- **P6 (W3):** ein Tipp auf die Erinnerung öffnet nur die App, nicht die Rauchwarnmelder-Prüfung.
- **P7 (W18):** ohne deployte Reset-Seite und `BAUPILOT_APPWRITE_RESET_URL` zeigt der Dialog nur den Hinweis (Operator).
- **P8 (W17):** die zusätzlichen Elemente zeigen nur ID und Status und haben keinen Prüfschritt (wie Android P17).

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `xcodebuild test -project ios/Baupilot.xcodeproj -scheme Baupilot -destination 'platform=iOS Simulator,name=iPhone 15'` (alle Ziele) | `BaupilotTests`: 902 Tests, nur die 68 bekannten `ScreenSnapshotTests` rot; `BaupilotUITests`: 88 Tests, 2 rot mit alten M7-Erwartungen (`EarlyTradesUITests.testSmokeReminderToggles`: der Schalter wird jetzt gespeichert; `LaterTradesUITests.testTilesAndPaintingLinks`: Fliesen sind jetzt Knöpfe) – beide an W3/W13 angepasst |
| Nachlauf `-only-testing:` die zwei Tests und `M9StepsUITests` | `TEST SUCCEEDED`: 9 Tests, 0 Fehler |
| `cd scripts && node --test test/` | 148 grün; W3, W12–W15, W17, W18 und MaRaum „In Ordnung“ auf iOS als Aktionslinks |
| Neue Tests | `M9StepsUITests` (7), `LiveValuesTests` (8), `CaptureRepositoryTests.testStepValuesAreMergedKeyByKey` |

Der In-Memory-Speicher der UI-Tests plant keine Mitteilung (keine Erlaubnis-Abfrage im Lauf).
## PR 3 · S2 (merge-row im Sync) und S3 (Löschen beim Abmelden)

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M9i-D30 | S2: `RemoteGateway.mergeRow` (Vorgabe `nil`); `AppwriteGateway` führt die Function `merge-row` synchron aus (`POST /functions/merge-row/executions`, Körper `{ table, rowId, row }` in gespeicherter Form) und nimmt die Zeile nur bei Status 200 und `{ ok: true, row }` (`AppwriteGateway.mergedRow`). `SyncEngine.pushUpsert` übernimmt sie; ohne Function (nicht deployt, abgelehnt, andere Antwort) bleibt `getRow` + `FieldMerge` + `upsertRow`. Netzfehler und abgelaufene Sitzung werfen wie bisher. | Wie Android M9-D47; „alter Weg bleibt als Fallback“. |
| M9i-D31 | S3: vor dem Abmelden zählt die App die Outbox. Leer: Abmelden wie bisher, danach `LocalStore.wipe` (alle Records, Outbox, Sync-Zustand, `pref:*`; behalten: Geräte-ID, Stempel-Uhr, Outbox-Folge, Datenversion) und `FileStore.deleteAll`; das Fixture wird neu gesät. Nicht leer: Systemdialog „Nicht übertragene Erfassungen verwerfen?“ mit der Zahl, „Verwerfen und abmelden“ oder „Abbrechen“ (Sitzung und Daten bleiben). | Wie Android M9-D48; R25 geschlossen, ersetzt D22. |

### Offene Punkte

- **P9 (S2):** wirkt erst mit deployter Function `merge-row` (Operator); bis dahin läuft der alte Weg.
- **P10 (S3):** wie Android P19: die Geräte-Schalter (`pref:*`) gehen mit; die Benachrichtigungs-Schalter bleiben in den Nutzer-Prefs bei Appwrite.

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `xcodebuild test -project ios/Baupilot.xcodeproj -scheme Baupilot -destination 'platform=iOS Simulator,name=iPhone 15'` (alle Ziele) | `BaupilotTests`: 905 Tests, nur die 68 bekannten `ScreenSnapshotTests` rot; `BaupilotUITests`: 123 Tests, 0 Fehler (15 Klassen, neu `M9SignOutUITests`) |
| Neue Tests | `SyncEngineTests.testPushUsesTheServerMergeWhenAvailable`, `testMergeRowAnswerIsCheckedBeforeUse`; `CaptureRepositoryTests.testWipeRemovesEveryCaptureAndSeedsTheFixtureAgain`; `M9SignOutUITests` (2: mit und ohne nicht übertragene Erfassungen) |

Die Frage beim Abmelden ist ein `alert` (zwei Knöpfe immer sichtbar); ein Aktionsblatt zeigte auf dem iPhone kein „Abbrechen“.
