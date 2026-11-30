# M8 Android · Nachprüfung

Lauf vom 30.11.2026 auf Branch `feat/implement-m8-android-offene-punkte-md`, `HEAD` = `09bc9365b8e22b82662c714adc5803742147e252`, Arbeitsbaum sauber. Geprüft wurde `docs/m8-android-offene-punkte.md` (226 Zeilen, Run-Log von Step 15 auf Basis `608e6d3`) gegen den Baum. Auftrag laut Klarstellung: „nur Dokumentation“ und „FlBad bleibt bekannte Lücke“. Geändert wurden ausschließlich `docs/`: diese Datei (neu) und angehängte Status-Zeilen `Stand 30.11.2026 (Nachprüfung): …` im Bericht. Kein Text des Berichts wurde umgeschrieben, keine Zeile verschoben.

## Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| N1 | Veraltete Aussagen bekommen nur eine angehängte Status-Zeile `Stand 30.11.2026 (Nachprüfung): … siehe docs/m8-android-nachpruefung.md`; in Tabellenzeilen steht sie in der letzten Zelle. | D-P6: Berichte sind Run-Logs, ältere Berichte bekommen nur Status-Zeilen. |
| N2 | `docs/m8-android-offene-punkte.md` hat danach weiterhin 226 Zeilen; keine Zeile wird eingefügt, entfernt oder verschoben. | `docs/operator-checkliste.md` (Zeilen 21–25, 31–34), `docs/m8-abschluss-offene-punkte.md:7` und `docs/m8-abschluss-nachpruefung.md:34` zitieren Zeilennummern dieses Berichts. |
| N3 | Der volle Gradle-Lauf wurde einmal ausgeführt, mit dem Befehl des Berichts, ohne `--offline`. Alle Android-Zahlen stammen aus den Ergebnis-XML dieses einen Laufs. | Gradle löscht die XML bei jedem Lauf; ein Lauf liefert einen konsistenten Satz. |
| N4 | `@Test`-Zählungen stehen nie als Testzahl da, sondern nur als „@Test-Zählung bbcc7c6“ neben der Messung. | Parametrisierte Klassen machen statische Zählungen unzuverlässig. |
| N5 | Die Invarianten I1, I2 und I10 laufen mit zwei Ankern: `608e6d3 → bbcc7c6` (Commit von M8) und `608e6d3 → HEAD`. I16 läuft auf `HEAD`. | An `HEAD` sind die Befehle des Berichts aus legitimen späteren Gründen nicht mehr leer; „leer“ zu schreiben wäre falsch. |
| N6 | FlBad wäre bei Rot als bekannte Lücke R1 vermerkt und nicht angefasst worden. Gemessen: grün (siehe Verifikation). Toleranzen und Referenzen bleiben unberührt. | Klarstellung „bekannte Lücke“; `CLAUDE.md` verbietet gelockerte Toleranzen. |

## Verifikation

Aus dem Repo-Root; `JAVA_HOME` = JBR aus Android Studio, `ANDROID_HOME=$HOME/Library/Android/sdk`. `android/local.properties` fehlte und wurde (git-ignoriert) angelegt.

| Befehl | Ergebnis |
|---|---|
| `git rev-parse HEAD`, `git status --porcelain` | `09bc9365b8e22b82662c714adc5803742147e252`, Ausgabe leer |
| `(cd backend/appwrite && node --test test/)` | Exit 0: 28 Tests, 28 grün |
| `(cd scripts && node --test test/)` | Exit 0: 147 Tests, 147 grün |
| `scripts/gen-tokens --check` | Exit 0 |
| `scripts/gen-icons --check` | Exit 0 |
| `scripts/lint-hex` | Exit 0 („sauber“) |
| `scripts/design-freeze --check` | Exit 0 (276 Dateien) |
| `(cd android && ./gradlew --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | Exit 0, `BUILD SUCCESSFUL in 21m 5s`, 43 Tasks ausgeführt, keine `FAILED`-Zeile; 155 Ergebnisdateien, 977 Tests, 0 rot, 0 Fehler, 0 übersprungen; `:app:compileReleaseKotlin` erfolgreich |
| Stand von `build/snapshots/android/` vor `diff-report` | 136 Dateien (68 PNG, 68 JSON), ältester Eintrag 08:39, neuester 08:50; Lauf-Fenster 08:29 bis 08:50, also frisch |
| `scripts/diff-report --all --platform android` | Exit 0: `android: 68 grün, 0 rot, 0 fehlt`; `reports/summary-android.json` `totals`: `{'android': {'green': 68, 'red': 0, 'missing': 0}}`; beide `FlBad`-Zeilen (hell, dunkel): `test.passed` = true, Grenze 0.5 % |
| `git diff --stat 608e6d3 bbcc7c6 -- <Pfade I10>` | leer |
| `git diff --stat 608e6d3 HEAD -- <Pfade I10>` | 204 Dateien (199 unter `ios`, dazu `CLAUDE.md` +1 Zeile, `README.md`, `scripts/link-coverage.json`, `scripts/test/links.test.mjs`, `scripts/test/repo-hygiene.test.mjs`); Commits `3c05f98`, `8b90c5f`, `37e43f0`, `16b765a` |
| `git diff --stat 608e6d3 bbcc7c6 -- <Pfade I1>` | leer |
| `git diff --stat 608e6d3 HEAD -- <Pfade I1>` | 60 Dateien, alle unter `android/app/src/test/goldens` (Commits `37e43f0`, `16b765a`) |
| `git diff 608e6d3 bbcc7c6 -- <Pfade I2>` | leer |
| `git diff --stat 608e6d3 HEAD -- <Pfade I2>` | 3 Dateien, alle unter `scripts` (`link-coverage.json`, `links.test.mjs`, `repo-hygiene.test.mjs`; Commits `3c05f98`, `37e43f0`); `PlaceholderUiTest.kt` unverändert |
| `git diff 608e6d3 HEAD -- scripts/link-coverage.json` | eine Zeile: `"platforms": {"ios": false → true}` (`3c05f98`); die Platzhalter-Einträge sind unverändert |
| `git grep -n "baupilot.fcm.apiKey=" -- ':!*.md'` | leer, Exit 1 (I16) |
| `git log --follow --oneline docs/m8-android-offene-punkte.md` | `09bc936`, `37e43f0`, `bbcc7c6` |
| `git rev-list --parents -n1 bbcc7c6` | nur Elternteil `608e6d31bccb402dd2f6b7366f445eb67f161e1f`; `bbcc7c6` ist in Merge `b09a571` (PR #10) enthalten |
| `git log --oneline 608e6d3..HEAD -- backend/appwrite/test scripts/test` | `37e43f0`, `8b90c5f`, `b09a571`, `bbcc7c6`, `3c05f98`; `git diff --stat bbcc7c6 HEAD` auf diese Pfade: `reminders.test.mjs` +10 Zeilen (`8b90c5f`), `links.test.mjs` +45, `repo-hygiene.test.mjs` +25 |
| `grep -n MAX_PERCENT_DIFFERENCE android/app/src/test/java/de/baupilot/snapshot/BaupilotPaparazzi.kt` | `const val MAX_PERCENT_DIFFERENCE = 0.5` (Zeile 11) |
| Zitate `m8-android-offene-punkte.md:<n>` in `docs/` | alle stimmen (171, 172, 173, 174, 175, 176, 177, 184 in `operator-checkliste.md`; 126 in `m8-abschluss-offene-punkte.md:7`) außer `operator-checkliste.md:25` (Zeile 183), siehe Befunde |
| SDK-Prüfung (`javap`, Tabelle Zeilen 61 bis 82) | nicht erneut geprüft, Version unverändert (`appwrite = "25.2.0"`, `android/gradle/libs.versions.toml:14`) |

## Befunde

Art: `veraltet` = bei Step 15 wahr, später geändert; `ungenau` = stimmte nie mit dem committeten Code (`bbcc7c6`) überein; `Querverweis` = Drift in einem anderen Dokument.

| Zeile | Aussage im Bericht | Stand HEAD | Beleg | Art |
|---|---|---|---|---|
| 3 | Arbeitsbaum von `feat/implement-the-plan`, Basis `608e6d3`, „nicht committet“ | Committet als `bbcc7c6` (ein Elternteil `608e6d3`), über PR #10 (`b09a571`) in main | `git log --follow`, `git rev-list --parents -n1 bbcc7c6` | veraltet |
| 28 (D24) | `scripts/link-coverage.json` ist unverändert | Seit `608e6d3` nur `platforms.ios` false → true (`3c05f98`); Platzhalter-Einträge unverändert | `git diff 608e6d3 HEAD -- scripts/link-coverage.json` | veraltet |
| 28 (D24) | Liste der acht Platzhalter mit `ph.Profil.row.6` | Das Manifest führt `ph.Profil.row.<n>` (Zeile 6 ist die Abmelden-Zeile, `ProfileScreen.kt:43,104`); zusätzlich handelt `ph.Gewerk.add` (Manifest-Eintrag, `GewerkScreen.kt:60`) über `RootActions.importDocument` (`AppShell.kt:184`), steht aber nicht in der Liste | Lesen, `scripts/link-coverage.json` | ungenau |
| 30 (D2) | Record-Feld `table` | Das Feld heißt `tableId`; Room-Tabelle `records`, Schlüssel `(tableId, id)` | `RecordEntity.kt:10-23` | ungenau |
| 39 (D11) | `AuthSelector.select(config, isDebug)` | Dritter Parameter `appwrite: () -> AuthGateway`; die Zweige stimmen | `backend/AuthSelector.kt:4` | ungenau |
| 47 (D19) | Flag nur nach beobachteter Remote-Zeile `projects`; Flag gesetzt und Zeile fehlt → Purge | Flag auch nach erfolgreichem Push einer `projects`-Op (`SyncEngine.kt:199`); der Purge braucht zusätzlich `stillMember` (gecachter Nutzer und `gateway.hasAccess`, `SyncEngine.kt:88-112`); Bootstrap entfällt, solange eine `projects`-UPSERT-Op in der Outbox liegt (`SyncEngine.kt:118-122`) | Lesen | ungenau |
| 57 (D-B2) | `ThrowawayDatabase_Impl.kt` wird erzeugt, `app/schemas/de.baupilot.data.local.ThrowawayDatabase/1.json` geschrieben | Zustand von Step 1; in `bbcc7c6` und am Baum nicht mehr vorhanden (`git grep Throwaway -- android` leer); das Schema liegt unter `app/schemas/de.baupilot.data.local.BaupilotDatabase`; KSP 2.3.14 und AGP 9.4.1 gelten weiter (`libs.versions.toml:2,11`) | `ls android/app/schemas`, `git grep` | ungenau |
| 98 (R1) | FlBad hell und dunkel bleiben rot | Grün; Roboto-Einbettung seit `37e43f0` (D-P1); `diff-report` 68 grün | Verifikation; `docs/m8-abschluss-offene-punkte.md:13` | veraltet |
| 124, 125 | Backend 27, Skripte 141 Tests | 28 und 147, alle grün. Ursprung: `reminders.test.mjs` +1 (`8b90c5f`); `links.test.mjs` +3 und `repo-hygiene.test.mjs` +3 (iOS-Commits und `37e43f0`) | `node --test`, `git diff --stat bbcc7c6 HEAD` | veraltet |
| 126, 127 | Gesamtlauf 925 Tests, 2 rot (FlBad), `BUILD FAILED in 20m 2s` | 977 Tests, 0 rot, `BUILD SUCCESSFUL in 21m 5s` | Gradle-Lauf, Ergebnis-XML | veraltet |
| 130 | 71 Snapshot-Testfälle, 69 grün, 2 rot | 71 Testfälle, 71 grün (76 Klassen unter `de.baupilot.snapshot`, 125 Tests) | Ergebnis-XML | veraltet |
| 131 | `diff-report` 66 grün, 2 rot, Test-Werte 0.586558 % und 0.576402 % | 68 grün, 0 rot, 0 fehlt | `reports/summary-android.json` | veraltet |
| 132 bis 134, 136, 138, 139 | sync 43 (SyncEngineTest 23), data.local 13, capture 33, backend 24, `app.*UiTest` 138, TouchTarget 34 | 50 (30), 30, 44, 32, 139 und 35, siehe Testzahlen. Die @Test-Zählung an `bbcc7c6` ist für die ersten fünf Gruppen schon gleich der heutigen Messung; der Bericht passte also nicht zum committeten Code. Ursache nicht aus git belegbar (alles liegt in einem Commit) | Ergebnis-XML, `git show bbcc7c6:<Datei>` | ungenau (TouchTarget: Ursache nicht belegt) |
| 155 bis 157, 205 bis 207 | I10, I1, I2 „leer“ gegen `608e6d3` | Leer bis `bbcc7c6`; an `HEAD` nicht leer: I10 204 Dateien, I1 60 Goldens, I2 3 `scripts`-Dateien, Commits siehe Verifikation | `git diff --stat` | veraltet |
| 214 (A1) | 66 von 68 grün, FlBad rot; Goldens, Referenzen und `snapshot/`-Tests unverändert | 68 von 68 grün; 60 Goldens haben sich nach M8 geändert (`37e43f0`, `16b765a`) | `diff-report`, I1 an `HEAD` | veraltet |
| Querverweis | `docs/operator-checkliste.md:25` zitiert `docs/m8-android-offene-punkte.md:183` für `deadline-reminders` | Zeile 183 ist die Flugmodus-Prüfung; der Schritt `deadline-reminders` steht in Zeile 187. Bestehende Drift, nicht durch diesen Lauf verursacht; hier nicht korrigiert (anderes Dokument) | `sed -n '183p;187p'` | Querverweis |

**Historisch (kein Eintrag, keine Status-Zeile):** der Abschnitt „Baseline“ (Zeilen 11 bis 20, darunter die Step-1-Messung mit `ThrowawayDatabase`), Zeile 120 und 193 („Step 15, Arbeitsbaum“), Zeile 129 (Baseline-Differenz) und der Absatz in Zeile 141 sind Messungen eines benannten früheren Zustands und bleiben als Aufzeichnung wahr.

**Hält** (an der Quelle gelesen, soweit nicht anders vermerkt): D1 (`CaptureRepository.kt:10`, `LocalRepository.kt:79`, `BackendRepository.kt:6`), D3 (statische Inhalte aus dem Asset, `LocalRepository.kt:145-271`; Tabellen `SyncSchema.kt`), D4 (`LocalRepository.kt:83-105`), D5 (`BaupilotRoot.kt:118`), D6 (`AppActions.kt:20-26`, `AppShell.kt:135`, `BaupilotRoot.kt:171`), D7 (`StepKeys.kt:22`, `LocalRepository.kt:443,503,544,783`), D8 (`FieldMerge.kt:71-75`, `StampClock.kt:15`), D9 (`BaupilotApplication.kt:145-151`, `AndroidManifest.xml:35-37` mit `tools:node="remove"`), D10 und D-B4 (`app/build.gradle.kts:37-41`, `BackendConfig.kt:10`), D12 (`RootActions.kt:114-326`), D13 (`appwrite.config.json:189,1476-1484`, `rowSecurity: false`), D14 (`TakePicture` und `OpenDocument` in `BaupilotRoot.kt:85-86`, der MIME-Typ `application/pdf` kommt beim Start des Launchers, `BaupilotRoot.kt:206`; kein `CAMERA` im Manifest, keine CameraX-Abhängigkeit, GPS-Tags in `ExifScrubber.kt`), D15 (`AppShell.kt:184,545`, `RootActions.kt:331-341`, `LocalRepository.kt:867-871`), D16 (`PdfWriter.kt:82-113`), D17 (`ProtocolHash.kt:15`, `ProtocolPdf.kt:69`, `ProtocolExporter.kt:63-65`), D18 (Toast `RootActions.kt:120,295`; keine Navigation und kein Schreiben: `LocalRepository.kt:439` bricht vor jedem Schreibzugriff ab; Handwerker-Text `ProtocolPdf.kt:11`), D20 (`reminders.js:49-53,89`, `ReminderPayload.kt`), D22 (`RootActions.kt:186-199`, `AppwriteAuth.kt:88-98`), D23 (`BaupilotApplication.kt:46-74`, `AndroidManifest.xml:45-47`, `robolectric.properties`), D25 (`AppwriteAuth.kt:76`, `RootActions.kt:180`), D26 (`LocalRepository.kt:105,229,260-264`, `FixtureSeeder.kt`), D-I1 (`stat_reminder.xml`, `AndroidManifest.xml:63`, `ReminderNotifier.kt:32`), D-I2 (`TestBaupilotApplication.kt:54`), D-B1 und D-B3 (`libs.versions.toml:14,16,17`), die neun Toast-Texte (`RootActions.kt:115-123`), `android/local.properties` und die Operator-Checkliste, Zeilen 171 bis 177, 184. D21 hält indirekt: `LinkCoverageUiTest` und `PlaceholderUiTest` sind grün; ein Vorher-Nachher-Vergleich aller `testTag` wurde nicht gemacht.

## Testzahlen

Quelle „Dieser Lauf“: Ergebnis-XML des Gradle-Laufs oben (Summe der Attribute je `testsuite@name`); die Knoten-Suiten aus den `node --test`-Läufen.

| Block | Bericht (Step 15) | Dieser Lauf (Ergebnis-XML) | @Test-Zählung bbcc7c6 (nur bei Abweichung) |
|---|---|---|---|
| Backend `node --test` | 27 | 28 | – |
| Skripte `node --test` | 141 | 147 | – |
| Android gesamt | 925 Tests, 2 rot | 977 Tests, 0 rot, 0 Fehler, 0 übersprungen (155 Dateien; Bericht: 153) | – |
| `de.baupilot.snapshot.*SnapshotTest` | 71 Testfälle, 2 rot | 71 Testfälle, 0 rot | – |
| `de.baupilot.sync.*` | 43 | 50 (`SyncEngineTest` 30, `OfflineSyncTest` 1) | 50 (`SyncEngineTest` 30) |
| `de.baupilot.data.local.*` | 13 | 30 (`LocalRepositoryTest` 30) | 30 |
| `de.baupilot.capture.*` | 33 | 44 | 44 |
| `de.baupilot.protocol.*` | 14 | 14 | – |
| `de.baupilot.backend.*` | 24 | 32 | 32 |
| `de.baupilot.push.*` | 9 | 9 | – |
| `de.baupilot.app.*UiTest` | 138 (`CaptureFlowUiTest` 11, `M8ActionsUiTest` 26, `LinkCoverageUiTest` 19, `PlaceholderUiTest` 29) | 139 (11, 26, 19, 29) | 139 |
| `*Accessibility*` / `*TouchTarget*` | 68 / 34 | 68 / 35 | nicht gezählt |

Die Summe der Gruppen erklärt die 52 zusätzlichen Tests gegenüber 925 nicht vollständig; nach `bbcc7c6` kamen in `de.baupilot.designsystem` fünf `@Test`-Methoden hinzu (`BaupilotFontsTest`, `ComponentMetricsButtonsFabTest`, `ComponentMetricsSignOffTest`; `git diff bbcc7c6 HEAD -- android/app/src/test/java`). Die Zahlen von Step 15 sind nicht reproduzierbar, weil keine Ergebnisdatei dieses Laufs vorliegt (alle Android-Zahlen kamen aus einem Gradle-Bericht, den Gradle bei jedem Lauf löscht).

## Abnahme

| # | Kriterium | Stand | Beleg |
|---|---|---|---|
| AC1 | Jeder Befehl aus „Befehle“ und „Verifikation“ des Berichts wurde auf `09bc936` erneut ausgeführt und das Ergebnis festgehalten | erfüllt (SDK-`javap` ausgenommen, siehe Bekannte Lücken) | Tabelle Verifikation |
| AC2 | Jede Aussage des Berichts ist als hält, veraltet, ungenau, historisch oder nicht geprüft eingestuft, mit Beleg | erfüllt | Tabelle Befunde und die zwei Absätze danach |
| AC3 | Veraltete Zahlen sind durch gemessene Werte mit Quelle ersetzt | erfüllt (als Status-Zeilen, nicht als Umschreiben) | Tabelle Testzahlen |
| AC4 | Veraltete Zeilen enden mit `Stand 30.11.2026 (Nachprüfung)` und verweisen hierher | erfüllt | Zeilenvergleich gegen `HEAD` |
| AC5 | Kein Code, Test, Golden, Referenz oder Toleranz geändert; FlBad nicht bearbeitet | erfüllt | `git status --porcelain` zeigt nur zwei Dateien unter `docs/`; `MAX_PERCENT_DIFFERENCE = 0.5` |
| AC6 | Keine Zeilenzitate anderer Dokumente gebrochen; bestehende Drift gemeldet | erfüllt | 226 Zeilen, vier bestehende Bestätigungszeilen unverändert, Drift in `operator-checkliste.md:25` als Befund |

## Bekannte Lücken

- R8, R9, R21 bis R26 und R30 sind unverändert offen; R31 ist am 30.11.2026 vom Nutzer bestätigt (Bericht, Zeile 97).
- R1 (FlBad) ist in diesem Lauf grün; ein Rendering-Eingriff war nicht nötig und wurde nicht gemacht.
- Operator-Läufe (A2, A3b, T1, FCM-Zustellung, Accessibility-Scanner) wurden nicht ausgeführt.
- Die SDK-Prüfung (`javap`, Zeilen 61 bis 82) wurde nicht wiederholt.
- Nicht geprüft: ein Vorher-Nachher-Vergleich aller `testTag` (D21, nur indirekt durch grüne Tests belegt); Zeilen ohne Code-Beleg, die zur Laufzeit geprüft werden müssten, wurden nicht als „hält“ geführt.
- Die Drift `operator-checkliste.md:25` → `:183` (richtig: `:187`) bleibt für einen Lauf, der diese Datei besitzt.
- Die Step-15-Zahlen je Paket sind nicht reproduzierbar (siehe Testzahlen).

## Befehle

```sh
(cd backend/appwrite && node --test test/)
(cd scripts && node --test test/)
scripts/gen-tokens --check && scripts/gen-icons --check && scripts/lint-hex && scripts/design-freeze --check
(cd android && ./gradlew --continue :app:testDebugUnitTest :app:compileReleaseKotlin)
scripts/diff-report --all --platform android
git diff --stat 608e6d3 bbcc7c6 -- ios design fixtures scripts README.md docs/milestones docs/plans CLAUDE.md android/app/src/test/goldens android/app/src/test/java/de/baupilot/snapshot android/app/src/test/java/de/baupilot/app/PlaceholderUiTest.kt
git diff --stat 608e6d3 HEAD -- <dieselben Pfade>
git grep -n "baupilot.fcm.apiKey=" -- ':!*.md'
```

Ein Gradle-Lauf zugleich; `diff-report` direkt danach. Die Summen je Gruppe stammen aus einem nicht committeten Skript, das `testsuite@tests`, `failures`, `errors` und `skipped` der Dateien `android/app/build/test-results/testDebugUnitTest/TEST-*.xml` addiert.
