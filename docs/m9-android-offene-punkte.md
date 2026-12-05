# M9 Android · Offene Punkte

Laufprotokoll zu `docs/milestones/M9-android.md`. M9 kommt in vier PRs (alle vom Branch `claude/project-thread-t18rga`, nacheinander gestapelt): PR 1 Live-Daten F1–F4, PR 2 Regeln und Backend, PR 3 Verdrahtung W1–W20, PR 4 S2/S3. Jeder PR ergänzt diesen Bericht.

## PR 1 · Live-Daten (F1–F4)

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M9-D1 | `LocalRepository.now()` ist das Datum der injizierten `Clock` in Europe/Berlin. Die Fixture-Texte, die an `meta.now` hängen (Vorgabe-Frist „15.01.2027“ im Mängelformular), werden über die neue Lesemethode `designNow()` erkannt; `BackendRepository.designNow()` ist per Vorgabe `now()`, `MockRepository` bleibt unverändert. | R21/D4 sind damit abgelöst. Ohne `designNow()` würde `AppData.load` an jedem anderen Tag als dem 18.12.2026 mit `Decoding` scheitern, weil die Vorgabe-Frist dann zu keinem Chip mehr passt. |
| M9-D2 | `LocalRepository.defects()` rechnet `dueLabel` und `urgency` aus `deadline` und heute neu (`DueLabels`). Ein Mangel ohne lesbares `deadline` behält seine gespeicherten Texte. Die Chips „+ 14 Tage / + 4 Wochen / + 6 Wochen“ zählen schon seit M8 ab `deadlineBase = now()`. | „Fristlabels und Tageszähler rechnen mit dem echten Datum.“ Am 18.12.2026 ergibt die Rechnung genau das Fixture (`appDataEqualsMockAppData`). |
| M9-D3 | Lesemodelle aus Erfassungen: `BackendRepository.steps()` (Vorgabe leer, `MockRepository` unverändert) liefert `LiveStep` je `steps`-Record (Status, Erfassungstag in Berlin, Fotoanzahl). `LiveStatus` legt sie als reine Funktionen über die aus dem Fixture gebauten Modelle; ohne passende Erfassung kommt das Eingangsmodell unverändert zurück (`assertSame` in `LiveStatusTest`). | Die Fixture-Modelle bleiben die Basis, die Snapshots ändern sich per Konstruktion nicht. |
| M9-D4 | Fenster-Elemente: Ausgangslage je Element aus dem Fixture (In Ordnung = 6× ok; Mangel = Schritt 1 Mangel, Rest ok, wie „F2 · Wohnen · Schritt 1“; „Schritt k/6“ = Schritte 1…k−1 ok; Offen = nichts). Die Erfassungen überschreiben je Schritt. Status: ein Mangel → Mangel („1 Mangel“/„n Mängel“), alle ok → In Ordnung, sonst angefangen → „Schritt k/6“ mit Link auf Schritt k, sonst Offen. Fortschrittssegment i gehört zu Element F(i+1) (so ist das Fixture geordnet), auch für die nicht gelisteten F4–F6 und F10–F12. Zähler, Chips und „Weiter“ ersetzen nur die Zahlen bzw. Element und Raum im Fixture-Text. | Wenn man die Fixture-Lage als Erfassung wiederholt, kommt exakt das Fixture heraus (`restatingTheFixtureGivesTheFixture`): die Formeln reproduzieren „7 von 12 geprüft“, „Offen 5“, „Mängel 1“. |
| M9-D5 | F4: `AppData.inspectionSteps` hat jetzt einen Prüfschritt je Schritt von F8 (1–6). Schritt 3 bleibt das Fixture; die anderen nehmen den Android-Titel des Schritts aus derselben Datei, Zähler „n / 6“, erledigte Zeilen mit dem erfassten Status („In Ordnung · 1 Foto“), Fortschritt (n − 0,5) / 6. Neues Feld `StepModel.nextOpen` = erster späterer Schritt ohne Status. | Nur F8 hat im Prototyp einen Prüfschritt-Screen; andere Elemente haben keinen Einstieg. |
| M9-D6 | F4 läuft über die neue Methode `AppActions.passStep(route, onPassed)`. Die Vorgabe ruft nur `recordStep` (also `None`: nichts, Test-Doubles: unverändert aufgezeichnet); `RootActions` speichert und ruft `onPassed` erst nach erfolgreichem Speichern. Die Shell ersetzt dann den Schritt durch `nextOpen`, ohne `nextOpen` geht es zurück (`pop`). Ist der Schritt nicht mehr oben, passiert nichts. | Platzhalter-Regel: `ph.AbnPruefung.ok` bleibt mit `AppActions.None` ohne Aktion (`PlaceholderUiTest` unverändert grün). Abgedeckt durch D24 aus M8. |
| M9-D7 | F3: `BaupilotRoot` sammelt `dataVersion` (jetzt `distinctUntilChanged`) mit `collectLatest`, solange die Activity gestartet ist; jede neue Version lädt `AppData` neu. Navigation und Saveable-State bleiben, das alte `AppData` bleibt bis zum fertigen Neuladen sichtbar. | Ersetzt D5 aus M8 („eine Erfassung löst kein sofortiges Neuladen aus“). `RootReloadUiTest` prüft jetzt das Neuladen ohne Vordergrundwechsel. |
| M9-D8 | Übersichten (Sanitär, Estrich, Fliesen, Maler, Elektro): eine Zeile mit Link auf eine Prüfung/einen Raum zeigt bei einer erfassten Mangel-Erfassung (auch Teil-Schlüssel wie `…/object/2`) „n Mangel/Mängel“, sonst wird „Offen/Geplant/Heute“ zu „Läuft“. Der Elektro-Ton für einen Mangel ist der von „Fehlt“ (der Prototyp hat dort kein Mangel-Badge). Die Überblicks-Regex akzeptiert „Mängel“. | Prüfungen mit nur einem Schlüssel je Screen (Raum, Verteiler, Druckprobe) wissen nicht, welcher Teilschritt erfasst wurde; „alle Schritte ok“ lässt sich daraus nicht ableiten. |
| M9-D9 | „Abnahmen je Gewerk“: die Fenster-Zeile ersetzt „7 / 12“ durch die Live-Zählung; ein „Geplant“-Gewerk mit einer heute erfassten Prüfung zeigt „Heute“. | Es gibt keinen Status „in Arbeit“; „Heute“ ist der Fixture-Status für das laufende Gewerk. |
| M9-D10 | `StepRecord.values` hat die Vorgabe `{}`. | Eine Erfassung nur mit Status (das „In Ordnung“) schreibt kein `values`; mit dem strengen DTO wurde sie beim Lesen verworfen. |

### Offene Punkte

- **P1 (F2):** Schrittzeilen der Prüf-Screens mit einem Schlüssel je Screen (ElRaum, ElVerteiler, SanDruck, FlBad, MaRaum) bleiben Fixture. Dafür bräuchte die Erfassung die Schrittnummer im Schlüssel (`part = "step/n"`); das ändert auch iOS (gemeinsame Record-Ids, D7) und ist hier nicht gemacht.
- **P2 (F2):** Fortschrittsbalken: Elemente und F8-Schritte folgen den Erfassungen. Der Phasenbalken der Übersicht (`progressPercent` 45 = Phase 5 / 11) und die fest im Prototyp stehenden Balken der Prüf-Screens bleiben, ebenso die Gewerk-Badges auf der Startseite (sie hängen an Angeboten, nicht an Prüfschritten) und die Protokoll-Screens Erd/Rohbau/Zimmerer (abgenommen).
- **P3 (F4):** Für die Schritte 1, 2, 4, 5, 6 von F8 hat der Prototyp keinen Erklärtext und keine eigenen Fotobeschriftungen. Sie zeigen den Android-Titel, einen leeren Text und die Fotobeschriftungen von Schritt 3 („Foto oben“, „Foto seitlich“). Andere Elemente als F8 haben weiter keinen Prüfschritt-Screen; ein durch fremde Erfassungen angefangenes Element verlinkt auf einen Schritt ohne Modell und zeigt den Platzhalter.
- **P4 (F4):** „Nächster offener Schritt“ sucht nur nach vorn; offene frühere Schritte (nur bei Erfassung außer der Reihe möglich) werden übersprungen, nach dem letzten geht es zur Liste.
- **P5 (F1):** Fristen im Fixture-Text, die nicht aus `deadline` gerechnet werden (Mitteilungen „when“, Zeitplan, Angebots-„Frist 15.01.“) sind Gestaltungsdaten und bleiben.
- **P6:** Der Abnahme-Status der Gewerke (`accepted`/`reserved`) kommt weiter nur aus der Unterschrift (M8).

### Verifikation

Lauf auf dem PR-1-Stand, JBR aus Android Studio, `--offline`, ein Gradle-Lauf zur Zeit.

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | Exit 0, `BUILD SUCCESSFUL in 16m 26s`: 993 Tests, 0 Fehler, 0 übersprungen; Release-Kompilierung erfolgreich |
| `scripts/diff-report --all --platform android` | Exit 0: `android: 68 grün, 0 rot, 0 fehlt` |
| Neue Tests | `LiveStatusTest` (12), `LiveDataUiTest` (2), `LocalRepositoryTest`: `nowIsTheClockDayInBerlin`, `defectDueTextsCountFromToday`, `stepsReadTheStepRecords` |
| Geänderte Tests | `RootReloadUiTest` (Neuladen ohne Vordergrund, F3), `AppDataTest.loadsStepModel` (6 Schritt-Screens, F4), `LocalRepositoryTest` (feste Uhr am 18.12.2026 statt Systemzeit) |

`scripts/` und `backend/appwrite/` sind in PR 1 nicht berührt, deshalb kein `node --test`. Nichts unter `ios/`, Toleranzen und Referenzbilder unverändert.

## PR 2 · Regeln und Backend

Gemeinsam mit iOS; nichts davon bestand schon auf `main`. Nichts ist deployt (Operator-Schritte 21 bis 24 in `docs/operator-checkliste.md`).

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M9-D11 | `CLAUDE.md`: die Ausnahme-Zeile gilt für M8 und M9, mit `docs/milestones/M9-*.md` als Quelle. | Aufgabe „Regeln und Backend“. |
| M9-D12 | `appwrite.config.json`: `defects.status` (Vorgabe `open`), `resolvedAt`, `resolvedBy`; `offers.state`, `awardedAt`, `firmId`; `notifications.readAt`; neue Tabellen `firms` (`id`, `name`, `email`, `phone`; Rechte wie `offers`) und `outgoing` (`kind`, `refId`, `firmId`, `createdBy`, `sentAt`, `error`; Rechte wie `steps`). Werte als `varchar`, Zeitpunkte ISO-Text wie `capturedAt`. | Nur anlegen/erweitern; bestehende Spalten und Rechte unverändert (`config.test.mjs`). `error` ist zusätzlich, damit ein Nicht-Versand sichtbar ist. |
| M9-D13 | `firm-mail`: Auslöser `outgoing.rows.*.create` und `.update`. Firmen sind keine Appwrite-Nutzer; die Function legt je Firma einen reinen Mail-Nutzer `firm-<sha256>` mit der Firmen-Adresse an und schickt per `Messaging.createEmail` an ihn. Nachrichten-ID fest je Zeilen-ID (409 = schon gesendet), danach `sentAt`. Ohne Firma/Adresse/Bezug wird einmal `error` gesetzt und nichts gesendet. | Appwrite Messaging adressiert nur Nutzer, Ziele oder Topics. Die eigene Zeilen-Änderung löst `update` erneut aus und endet dann bei `skipped:sent`. |
| M9-D14 | `merge-row`: Ausführung für die drei Teams; prüft die Teamzugehörigkeit des Aufrufers gegen die Tabellenrechte (die Function schreibt mit API-Schlüssel), verweigert ungültige IDs und einen Projektwechsel einer Zeile (409), führt in der gespeicherten Zeilenform zusammen und gibt das Ergebnis zurück. | Ein API-Schlüssel umgeht die Tabellenrechte; ohne Prüfung könnte ein `handwerker` über die Function Angebote schreiben. |
| M9-D15 | Prefs-Schlüssel der Profil-Schalter: `notifyDeadlines`, `notifyDocuments`, `weeklyDigest`. `deadline-reminders` lässt Mitglieder mit `notifyDeadlines: false` aus; fehlende oder nicht lesbare Prefs gelten als an (Fixture-Schalter „Fristen & Termine“ ist an). | W2 schreibt diese Schlüssel in PR 3. |
| M9-D16 | Reset-Seite: statisches HTML plus ES-Modul ohne Build-Schritt; `PUT /account/recovery` per `fetch`. `ENDPOINT`/`PROJECT_ID` müssen der Konfiguration entsprechen (Test). | Keine Abhängigkeit, in Node testbar. |
| M9-D17 | Fixture: `firms` mit den vier Firmen des Prototyps und `…@example.com`-Adressen, `phone: null`; `offers[].firmId`. Der Anti-Erfindungs-Test erlaubt unter `firms[].email` nur `example.com`-Adressen und prüft `firmId` referenziell. Android: `Fixture.firms`, `Firm`, `Offer.firmId`, `SyncSchema` Offers + `firmId`. | Firmenkontakte sind keine Prototyp-Texte. Android dekodiert streng, deshalb muss das Modell mitwachsen. |

### Offene Punkte

- **P7:** iOS dekodiert das Fixture mit `Decodable` (unbekannte Schlüssel werden ignoriert); `firms` und `offers[].firmId` sind auf iOS ungenutzt, bis M9 · iOS sie aufnimmt. Kein iOS-Lauf in diesem PR.
- **P8:** Die Android-Synchronisierung kennt `firms`, `outgoing` und die neuen Spalten noch nicht (außer `offers.firmId`); sie kommen mit den Aktionen in PR 3, `merge-row` im Sync mit PR 4 (S2).
- **P9:** Telefonnummern der Firmen sind leer (der Prototyp nennt keine).

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd backend/appwrite && node --test test/)` | 47 Tests, 47 grün (neu: `firm-mail.test.mjs` 5, `merge-row.test.mjs` 9, `reset-site.test.mjs` 4, `reminders.test.mjs` +1; `config.test.mjs` auf 14 Tabellen und 4 Functions erweitert) |
| `(cd scripts && node --test test/)` | 147 Tests, 147 grün (Anti-Erfindung und Referenzen um `firms` erweitert) |
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | Exit 0, `BUILD SUCCESSFUL in 18m 27s`: 993 Tests, 0 Fehler; Release-Kompilierung erfolgreich |
| `scripts/diff-report --all --platform android` | Exit 0: `android: 68 grün, 0 rot, 0 fehlt` |

## PR 3a · Verdrahtung W1, W2, W4–W8 (Listen, Mängel, Mitteilungen, Vergleich)

PR 3 aus dem Auftrag kommt in drei Teilen, damit jeder PR überschaubar bleibt: 3a (dieser), 3b W9–W11 (PDF-Viewer, Teilen, Gewerk/Typ), 3c W3 und W12–W20 (Prüfschritte, Login).

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M9-D18 | `AppActions` bekommt die M9-Aktionen mit leerer Vorgabe und `live` (Vorgabe `false`). Nur `RootActions` handelt (`live = true`). Lokale Bildschirm-Logik ohne Speichern (Suche W1) hängt an `live`, damit auch sie mit `AppActions.None` ohne Wirkung bleibt. | Regel des Meilensteins; Snapshots, Galerie, `LinkHost` und Test-Doubles bleiben unverändert. |
| M9-D19 | Sync: neue Tabellen `firms` (aus dem Fixture gesät) und `outgoing`; Extra-Spalten `defects.status/resolvedAt/resolvedBy`, `offers.state/awardedAt`, `notifications.readAt`. Zeitpunkt-Spalten im Backend auf 40 Zeichen (wie alle `TIMESTAMP`-Spalten der App); `project-cleanup` löscht auch `firms` und `outgoing`. | Der Schema-Test verlangt mindestens die App-Größe. |
| M9-D20 | W1: die Suche filtert Titel, Firma (Aussteller des Viewers oder Firma des Angebots) und Meta ohne Groß-/Kleinschreibung, zusammen mit dem aktiven Chip. | „nach Titel, Firma und Meta“; Dokumente haben kein Firmenfeld. |
| M9-D21 | W2: die drei Schalter werden auf dem Gerät gespeichert (`pref:<key>` im Sync-Zustand, nicht synchronisiert) und vollständig in die Appwrite-Nutzer-Prefs gemischt (`account.updatePrefs`, andere Prefs-Schlüssel bleiben). Fehler beim Prefs-Schreiben werden nur protokolliert. | Ohne Netz bleibt der Schalter lokal richtig; der nächste Wechsel schreibt alle drei Werte. |
| M9-D22 | W4: „Behoben“ setzt `status = resolved`, `resolvedAt`, `resolvedBy`; die Liste lässt den Mangel weg, „Behobene Mängel“ zählt ihn dazu. | – |
| M9-D23 | W5: die Firma eines Mangels ist die `firms`-Zeile mit dem Namen aus `responsible`, die eines Angebots `offers.firmId`. Ohne Firma oder Adresse kommt der Hinweis „Für diese Firma ist keine E-Mail-Adresse hinterlegt.“, sonst eine `outgoing`-Zeile und „Erinnerung an <Firma> wird gesendet.“ | Das Fixture hat für die überfälligen Mängel keine verantwortliche Firma; der Hinweis-Weg ist dort der richtige. |
| M9-D24 | W6: mit `live` ist jede Zeile antippbar; Öffnen markiert sie gelesen (`readAt`, `unread = false`) und navigiert, wenn sie ein Ziel hat. Glocke und Beschriftung „Mitteilungen, n neu“ folgen der Zahl; bei 0 verschwindet das Abzeichen. | „Der Zähler an der Glocke folgt.“ |
| M9-D25 | W7: Systemdialog „<Beschriftung>?“ mit „Beauftragen“/„Abbrechen“. Danach in einer Transaktion: Angebot `awarded`, die anderen Angebote des Gewerks `declined`, Gewerk-Status „Beauftragt“, `outgoing` Art `award`. Beauftragt wird die beste Spalte des Vergleichs. | „Beauftragt“ ist der Status beauftragter Gewerke im Fixture. |
| M9-D26 | W8: „Rückfrage“ öffnet `mailto:` an die Firma der besten Spalte, Betreff „Rückfrage zu Ihrem Angebot (<Firma>, <Preis>)“. | Der Vergleich nennt die beste Spalte im Auftrags-Knopf. |
| M9-D27 | `scripts/link-coverage.json`: ein Eintrag unter `links` ist jetzt entweder ein Screen-Paar (`from`/`to`, wie bisher, genau 100) oder eine Aktion (`screen`, `element`, `platforms: ["android"]`, Android-Test). Der Platzhalter bleibt für iOS stehen (`platforms: ["ios"]`), bis M9 · iOS ihn verschiebt. `links.mjs` prüft Aktionen ohne Paar-Abgleich, aber mit Test und Tag im Android-Quelltext. Neue Tags `documents.search`, `profile.switch.<n>`. | Die gemeinsame Datei trägt beide Plattformen; ein reines Verschieben hätte den iOS-Platzhalter-Test entwertet. |
| M9-D28 | `PlaceholderUiTest` bleibt unverändert: er tippt die Steuerelemente weiter mit `AppActions.None` und belegt so „ohne Aktion“. | Abnahme: „mit `AppActions.None` bleibt es ohne Aktion“. |

### Offene Punkte

- **P10:** Toast-Texte von W5–W8 stehen nicht im Prototyp (wie D12 in M8).
- **P11:** W7 ändert nur den Gewerk-Status (Gewerk-Screen); die festen Startseiten-Zeilen („Anfragen“ für Estrich) sind Screen-Text und bleiben.

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | Exit 0, `BUILD SUCCESSFUL in 18m 14s`: 1002 Tests, 0 Fehler; Release-Kompilierung erfolgreich |
| `scripts/diff-report --all --platform android` | Exit 0: `android: 68 grün, 0 rot, 0 fehlt` |
| `(cd scripts && node --test test/)` | 148 Tests, 148 grün (neu: Aktions-Links in `links.test.mjs`) |
| `(cd backend/appwrite && node --test test/)` | 47 Tests, 47 grün (`cleanup` jetzt mit 13 Projekttabellen) |
| Neue UI-Tests | `M9ActionsUiTest` (9): W1, W2, W4, W5 (Mangel ohne Adresse, Angebot), W6, W7 (bestätigt, abgebrochen), W8 |

## PR 3b · Verdrahtung W9–W11 (Dokumente, Protokoll-PDF)

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M9-D29 | W9: neue Route `AppRoute.Pdf(source, id)` (`Document` mit Dokument-ID, `Protocol` mit der Gewerk-ID der Abnahme), gespeichert als `pdf:<Source>/<id>`. Eine Dokumentzeile verlinkt die gezeichnete Seite, wenn das Fixture einen Viewer hat, sonst die echte PDF, wenn der Record eine Datei nennt (`BackendRepository.documentFiles()`, Vorgabe leer), sonst nichts. | „Fixture-Dokumente ohne Datei zeigen weiter die gezeichnete Seite.“ |
| M9-D30 | `PdfCache`: die Datei auf dem Gerät gilt, wenn ihr SHA-256 zum Record passt; sonst `Storage.getFileDownload` aus `pdfs`, Prüfung auf `%PDF-` und SHA-256, Ablage am Ort, den der Orphan-Sweep kennt (`projects/<id>/documents|protocols/<fileId>.pdf`). Ohne Backend (Debug unkonfiguriert) nur lokale Dateien. Neue Methode `RemoteGateway.downloadFile`. | Zwischenspeichern ohne neuen Speicherort und ohne Sweep-Sonderfall. |
| M9-D31 | `PdfScreen`: Zurück-Leiste mit Titel und Teilen-Aktion (`pdf.share`), darunter die Seiten auf `well`, je Seite ein Bild aus `PdfRenderer` (1080 px breit, auf Bildschirmbreite skaliert, `contentDescription` „Seite n von m“). Ladetext und Fehlertext stehen nicht im Prototyp. Kein neues Design-System-Teil: nur vorhandene Komponenten und `Image`. Robolectric hat keinen nativen Renderer; dort zeigt der Screen den Fehlertext (der Test akzeptiert Seite oder Fehlertext). | Der Prototyp hat keinen Viewer für echte PDFs; ein neues Galerie-Bauteil hätte neue Goldens verlangt. |
| M9-D32 | Teilen: `ACTION_SEND` `application/pdf` über den vorhandenen `FileProvider` im System-Auswahlmenü. Auf dem gezeichneten Fixture-Dokument ohne Datei kommt der Hinweis „Zu diesem Dokument gibt es keine PDF-Datei.“ | „Teilen über das System-Teilen-Menü.“ |
| M9-D33 | W10: „PDF“ auf Erdarbeiten/Zimmerer öffnet das neueste `protocols`-Record mit `inspectionId` = Gewerk; gibt es keins (das Fixture-Gewerk wurde nie in der App unterschrieben), kommt „Für dieses Gewerk liegt noch kein unterschriebenes Protokoll vor.“ | Das Fixture hat keine Protokoll-Dateien. |
| M9-D34 | W11: erst eine Systemliste „Gewerk“/„Dokumentart“, dann die Gewerknamen bzw. die Chip-Bezeichnungen ohne Zahl; geschrieben werden `documents.tradeId` bzw. `kind`. | „über eine Systemauswahl“. |

### Offene Punkte

- **P12:** Die gezeichnete Seite und die Fakten-Chips im Viewer kommen aus dem Fixture; nach W11 zeigen Liste und Filter die neue Art, die Chips im Viewer weiter die alte.
- **P13:** Der PDF-Viewer ist auf einem Gerät zu prüfen (Operator): Robolectric rendert keine Seiten.

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | Exit 0, `BUILD SUCCESSFUL in 19m 19s`: 1011 Tests, 0 Fehler; Release-Kompilierung erfolgreich |
| `scripts/diff-report --all --platform android` | Exit 0: `android: 68 grün, 0 rot, 0 fehlt` |
| `(cd scripts && node --test test/)` | 148 / 148 |
| `(cd backend/appwrite && node --test test/)` | 47 / 47 (unverändert) |
| Neue Tests | `M9DocumentsUiTest` (6): W9 importierte PDF öffnen und teilen, W9 Hinweis ohne Datei, W10 Erd ohne Protokoll, W10 Zimmerer mit Protokoll, W11 Art, W11 Gewerk; `PdfCacheTest` (3) |

## iOS-Schema-Nachzug (zwischen PR 3b und 3c)

Seit PR 2 (#27) und 3a (#28) schlugen auf `main` neben den bekannten 68 `ScreenSnapshotTests` fünf iOS-Unit-Tests fehl: `SyncSchemaTests.testTablesMatchConfigAndEveryColumnIsCompatible` (4×: Spalten von `defects`, `offers`, `notifications` und die Tabellen `firms`, `outgoing`) und `LocalRepositoryTests.testSeededSnapshotEqualsFixture` (Fixture mit `firms` und `offers[].firmId`). Ausnahme von „nichts unter `ios/`“ vom Nutzer am 04.12.2026 im Projekt-Thread freigegeben („yes change ios“).

| # | Entscheidung | Begründung |
|---|---|---|
| M9-D46 | iOS `SyncSchema`: Tabellen `firms`, `outgoing`; `offers.firmId` (Fixture-Spalte, `Offer.firmId`), `offers.state/awardedAt`, `defects.status/resolvedAt/resolvedBy`, `notifications.readAt` (Extra-Spalten). `Firm`-Typ, `FixtureSeeder` sät `firms`, `SnapshotAssembler` baut `firms` aus den Records. Kein UI- oder Verhaltenswechsel außer: iOS synchronisiert jetzt auch `firms`- und `outgoing`-Zeilen (liest sie nicht). | Kleinste Änderung, die die Tests wieder grün macht; das Fixture bleibt die Quelle wie auf Android. |

| Befehl | Ergebnis |
|---|---|
| `xcodebuild test -project ios/Baupilot.xcodeproj -scheme Baupilot -destination 'platform=iOS Simulator,name=iPhone 15' -only-testing:BaupilotTests/SyncSchemaTests -only-testing:BaupilotTests/LocalRepositoryTests` | `TEST SUCCEEDED`: 28 Tests, 0 Fehler |
| `xcodebuild test … -only-testing:BaupilotTests` | 870 Tests, 68 Fehler, alle `ScreenSnapshotTests` (bekannt, M7-iOS R1/R17); keine weiteren roten Tests, Exit 65 |

## PR 3c · Verdrahtung W3, W12–W20 (Prüfschritte, Login)

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M9-D35 | Werte am Schritt: `LiveStep.values`; `LocalRepository.recordStep` mischt `values` jetzt Schlüssel für Schlüssel in die gespeicherten (vorher ersetzt). `LiveValues` legt sie als reine Funktionen über die Fixture-Modelle (ohne Werte: Eingabe unverändert, `assertSame`). | W12 speichert Start und Endwert getrennt; ein Ersetzen hätte den Start gelöscht. Die M8-Eingaben schreiben ihre Werte immer vollständig, für sie ändert sich nichts. |
| M9-D36 | W12: beim ersten Öffnen mit `live` wird `startedAt` gespeichert; der Ring zählt ab dort sekündlich, Prüfdauer 30 Minuten (`ScreenCopy.SanDruck.TEST_MINUTES`, aus 12:40 bei 58 % abgeleitet, der Prototyp nennt keine Dauer). Der Endwert wird beim Tippen gespeichert (`endBar`). Ring, Restzeit, „Start (hh:mm)“ und die Barrierefreiheits-Beschriftung ersetzen nur Zahlen und Uhrzeit im Fixture-Text. Der Screen hat kein „In Ordnung“; der Schritt-Weg ist `recordStep`. | – |
| M9-D37 | W13: mit `live` ist jede Fliese ein eigener Schalter (`toggleable`, Rolle Switch, Beschriftung der Fliese); ohne bleibt das Raster ein Knoten wie in M7 (D8). Gespeichert wird `hollow` (Liste der IDs); die Ergebniszeile zählt („1 Fliese klingt hohl“, „3 Fliesen klingen hohl“), die Ortsangabe des Fixtures entfällt, sobald die Auswahl abweicht. | Die Fliesen sind 35 dp breit (bekannte Ausnahme der Touch-Ziele, M7). |
| M9-D38 | W14: `ObjectChip` bekommt ein optionales `onClick`; ein Wandchip speichert `wall` (Name), die Wand wird „jetzt“, eine erledigte bleibt erledigt. Foto und „In Ordnung“ gehören zu dieser Wand über denselben Schritt-Record. | – |
| M9-D39 | W15: Systemdialog mit Zahlenfeld („Tag n eintragen“, Hinweis „Vorlauf in °C“); gespeichert `days` (Tag → °C). Gespeicherte Tage werden als erfasste Balken mit eigener Höhe gezeichnet, die Schaltfläche nennt den nächsten Tag. | – |
| M9-D40 | W3: der Schalter speichert `reminder`; eingeschaltet plant `AlarmManager` (ungenau, ohne Exact-Alarm-Recht) die lokale Mitteilung ein Jahr nach heute (F1) um 09:00 Berlin, ausgeschaltet wird sie gelöscht. Titel und Text aus dem Fixture („Rauchwarnmelder“, „Jährlich an Test erinnern“); ein Tipp öffnet die Rauchwarnmelder-Prüfung (`MainActivity` erlaubt dieses Ziel zusätzlich, nie aus einem Push). | WorkManager ist im Testpfad nicht initialisiert (D23); `AlarmManager` überlebt keinen Neustart des Geräts (offener Punkt). |
| M9-D41 | W16: „Mangel“ auf ElRaum, ElVerteiler und ElRauchmelder speichert `defect` am Schritt, dann öffnet das Formular (wie iOS). | – |
| M9-D42 | W17: Chips filtern alle / offen (auch das laufende Element) / Mangel. „Alle 6“ klappt das Geschoss auf und zeigt dessen übrige Elemente (EG F1–F6, OG F7–F12) mit Status aus dem Fortschritt; der Prototyp hat für sie weder Raum noch Typ, die Zeile zeigt die ID. | – |
| M9-D43 | W18: Systemdialog „Passwort vergessen?“ mit E-Mail-Feld, dann `account.createRecovery(email, resetUrl)`; `resetUrl` kommt aus `baupilot.appwrite.resetUrl` (Gradle/`local.properties`, BuildConfig). Ohne URL: „Backend nicht eingerichtet.“ Die Antwort verrät nicht, ob es ein Konto gibt. | Operator-Schritt 23 deployt die Seite. |
| M9-D44 | W19: `AuthGateway.logInWithGoogle(activity)`; `AppwriteAuth` nutzt `createOAuth2Session(activity, GOOGLE)` und denselben Anmelde-Ablauf wie E-Mail (Rolle, Cache, `afterLogin`). `CallbackActivity` mit Schema `appwrite-callback-<projectId>` im Manifest (Platzhalter aus der Projekt-ID). `DemoAuth` (Debug ohne Backend) nimmt an wie beim E-Mail-Login. | Ablauf wie Apple auf iOS. |
| M9-D45 | W20: die Angebotszeile verlinkt ihr Dokument, sobald es einen Viewer oder eine Datei hat (Weg aus W9). Lorenz hat im Fixture kein Dokument und bleibt ohne Aktion. | „sobald das Fixture sie verknüpft“. |

### Offene Punkte

- **P14:** W19 braucht den Google-OAuth-Client in der Appwrite-Konsole (Operator) und einen Geräte-Test; unter Robolectric läuft nur der `DemoAuth`-Weg.
- **P15:** W18 ohne deployte Reset-Seite und `baupilot.appwrite.resetUrl` zeigt nur den Hinweis.
- **P16:** W3: eine mit `AlarmManager` geplante Erinnerung geht bei einem Neustart des Geräts verloren (kein `BOOT_COMPLETED`-Empfänger); die nächste Änderung des Schalters plant sie neu.
- **P17:** W17: die zusätzlichen Elemente zeigen nur ID und Status (keine Daten im Fixture) und haben keinen Prüfschritt.

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | Exit 0, `BUILD SUCCESSFUL in 17m 26s`: 1029 Tests, 0 Fehler; Release-Kompilierung erfolgreich (der Lauf davor hatte 1 rot: `LocalRepositoryTest.stepsReadTheStepRecords` erwartete noch leere `values`; nur die Erwartung angepasst) |
| `scripts/diff-report --all --platform android` | Exit 0: `android: 68 grün, 0 rot, 0 fehlt` |
| `(cd scripts && node --test test/)` | 148 / 148 |
| `(cd backend/appwrite && node --test test/)` | 47 / 47 |
| Neue Tests | `M9StepsUiTest` (10): W3, W12–W20; `LiveValuesTest` (7); `CaptureRepositoryTest.valuesAreMergedKeyByKey` |

## PR 4 · S2 (merge-row im Sync) und S3 (Löschen beim Abmelden)

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M9-D47 | S2: `RemoteGateway.mergeRow` (Vorgabe `null`); `AppwriteGateway` führt die Function `merge-row` synchron aus (`Functions.createExecution`, POST, Körper `{ table, rowId, row }` in gespeicherter Form) und liest die zusammengeführte Zeile aus der Antwort (`MergeRowCodec`). `SyncEngine.pushUpsert` nimmt dieses Ergebnis; ohne Function (nicht deployt, abgelehnt, Antwort ≠ 200 oder kein `{ ok: true, row }`) bleibt der alte Weg `getRow` + lokales Zusammenführen + `upsertRow`. Netzfehler und abgelaufene Sitzung werfen wie bisher (Retry). | „Alter Weg bleibt als Fallback, bis beide Plattformen umgestellt sind.“ iOS nutzt die Function noch nicht. |
| M9-D48 | S3: beim Abmelden zählt `RootActions` die Outbox. Leer: Abmelden wie bisher (D22), danach `LocalRepository.wipe()` (alle Tabellen, alle Dateien unter `projects/`, Fixture neu gesät, Datenversion weiter). Nicht leer: Systemdialog „Nicht übertragene Erfassungen verwerfen?“ mit der Zahl; „Verwerfen und abmelden“ löscht, „Abbrechen“ behält Sitzung und Daten. | R25 geschlossen; ersetzt D22 („lokale Daten und Outbox bleiben“). Neu säen hält die App im gleichen Zustand wie nach einer Neuinstallation. |

### Offene Punkte

- **P18:** S2 wirkt erst mit deployter Function `merge-row` (Operator-Schritt 21); bis dahin und auf iOS läuft der alte Weg.
- **P19:** S3 löscht auch Push-unabhängige Einstellungen auf dem Gerät (`pref:*`, W2); die Benachrichtigungs-Schalter liegen weiter in den Nutzer-Prefs bei Appwrite.

## Abnahme M9 · Android (Stand PR 4)

| Kriterium | Stand | Beleg |
|---|---|---|
| 68 Android-Snapshots grün gegen das Fixture, Toleranzen unverändert, `diff-report` grün | erfüllt | jede PR: `android: 68 grün, 0 rot, 0 fehlt`; `BaupilotPaparazzi`/Toleranzen ohne Diff |
| Ein offline erfasster Prüfschritt ändert sofort Status und Fortschritt auf Element-, Gewerk- und Übersichtsscreen | erfüllt (Gerät: Operator) | F2/F3: `LiveStatusTest`, `LiveDataUiTest`, `RootReloadUiTest`; zweites Gerät nach Pull: Operator-Schritt 11 |
| Fristen und Tageszähler rechnen mit dem echten Datum | erfüllt | F1: `LocalRepositoryTest.nowIsTheClockDayInBerlin`, `defectDueTextsCountFromToday` |
| W1–W20 unter `links` mit grünem Android-UI-Test; mit `AppActions.None` ohne Aktion | erfüllt | `M9ActionsUiTest`, `M9DocumentsUiTest`, `M9StepsUiTest`; `PlaceholderUiTest` unverändert grün; `links.test.mjs` |
| `firm-mail` und `merge-row` mit grünen Tests unter `backend/appwrite/test/`; „Erinnern“ kommt als E-Mail an | Tests erfüllt; E-Mail: Operator-Schritt 24 | `firm-mail.test.mjs`, `merge-row.test.mjs` |
| Volle Android-Suite grün; Bericht mit Entscheidungen und offenen Punkten | erfüllt | Verifikation je PR; dieser Bericht |

### Verifikation PR 4

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | Exit 0, `BUILD SUCCESSFUL in 18m 40s`: 1035 Tests, 0 Fehler; Release-Kompilierung erfolgreich |
| `scripts/diff-report --all --platform android` | Exit 0: `android: 68 grün, 0 rot, 0 fehlt` |
| `(cd scripts && node --test test/)` | 148 / 148 |
| `(cd backend/appwrite && node --test test/)` | 47 / 47 |
| Neue Tests | `SyncEngineTest.s2PushUsesTheServerMergeAndKeepsItsResult`, `s2WithoutTheFunctionThePushFallsBackToGetAndUpsert`, `MergeRowCodecTest` (2), `M9SignOutUiTest` (2) |

## Nachtrag · CI-Flakes nach 3c (05.12.2026)

| # | Ursache | Behebung |
|---|---|---|
| M9-D49 | `CalledFromWrongThreadException` + `SlotTable`-Index (CI, je Lauf ein anderer Test: `TradeFlowUiTest.notificationOpensTrade`, `AppNavigationUiTest.stateSurvivesRecreation`): `repeatOnLifecycle` startet seinen Block im Kontext des Effekts, nicht auf Main. Die Compose-Testregel lässt Effekte ungebunden (unconfined) laufen; nach dem F3-Neuladen setzte der Block `data` darum auf dem Worker-Thread von `loadOrNull` fort und komponierte dort neu. In der App (Main-UI-Dispatcher) trat das nicht auf. | Der Block läuft in `withContext(Dispatchers.Main.immediate)`; ebenso das Schreiben der Seiten in `PdfScreen` und der Takt in `SanDruckScreen`. Neuer Test `RootReloadUiTest.reloadWritesStateOnTheMainThreadOnly` (beobachtet jeden Snapshot-Schreibzugriff): ohne Behebung rot (`DefaultDispatcher-worker-1`), mit Behebung grün. |
| M9-D50 | `M9StepsUiTest.w20…` (`ComposeTimeoutException`): der Test schrieb die Datei-Referenz direkt in den Speicher, ohne die Datenversion zu erhöhen; lief das erste Laden schon vorher, blieb die Angebotszeile ohne Link. | Der Test erhöht die Datenversion wie ein Pull und wartet, bis die Zeile antippbar ist. |
| M9-D51 | CI zeigt nur das Log. | `testLogging.exceptionFormat = FULL`: Fehler stehen mit ganzem Stacktrace im Log. |

Belege: 20 Läufe hintereinander von `w20…`, `notificationOpensTrade`, `stateSurvivesRecreation` und `RootReloadUiTest` (lokal, ein Teil unter CPU-Last): 20 / 20 grün. Volle Suite: 1036 Tests, 0 Fehler; `diff-report` 68 / 68. Die übrigen roten CI-Läufe auf #33 sind Infrastruktur (`MavenArtifactFetcher`: Robolectric-Download).
