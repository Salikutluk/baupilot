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
