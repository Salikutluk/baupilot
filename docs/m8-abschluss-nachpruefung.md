# M8 Abschluss · Nachprüfung

Lauf vom 30.11.2026, Branch `feat/implement-m8-abschluss-offene-punkte-md`, HEAD `f725c98`. Nachprüfung von AC1–AC8 aus `docs/m8-abschluss-offene-punkte.md`, nur günstige Prüfungen (Klarstellung „verification-depth“). Kein Gap gefunden, der Code oder Goldens betrifft; geändert wurde nur `docs/`.

## Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| D-N0 | D-P2 (D24 Android übernommen) ist **vom Nutzer bestätigt** (Klarstellung `d24-confirmation`: D24 bleibt, die Ausnahme in `CLAUDE.md` bleibt). | Einzige bekannte Lücke aus dem Vorlauf („keine ausdrückliche Bestätigung des Nutzers“). |
| N1 | Die Bestätigung steht als angehängte Statuszeile („Stand 30.11.2026: vom Nutzer bestätigt …“), kein Satz wurde umgeschrieben. | D-P6: Berichte sind Laufprotokolle, ältere Berichte bekommen nur Statuszeilen. |
| N2 | `CLAUDE.md` bleibt byte-unverändert. | Die Ausnahme-Zeile verweist schon auf `docs/m8-abschluss-offene-punkte.md`. |
| N3 | Die Belege dieses Laufs stehen in dieser neuen Datei; `docs/m8-abschluss-offene-punkte.md` bekommt nur Statuszeilen und eine Verweiszeile. | D-P6. |
| N4 | Kein neuer Test. | Es ändert sich nur Markdown unter `docs/`; kein Skript-Test liest `docs/`. |
| N5 | Der Android-Snapshot-Lauf ist `--tests 'de.baupilot.snapshot.*'`, nicht die volle Suite. | `diff-report` liest nur `build/snapshots/android/`; der Filter deckt auch die Galerie-Goldens ab. |
| N6 | Zip-Präsenz wurde nur lesend im echten Checkout geprüft. | Die Zips waren nie getrackt. |

## Verifikation

| Befehl | Ergebnis |
|---|---|
| `git status --porcelain`; `git rev-parse HEAD` | leer; `f725c982e8834ac2ba866dfb2b0b787bbbc6a460` |
| `(cd scripts && node --test test/)` | 147 Tests, 147 bestanden, 0 fehlgeschlagen |
| `(cd backend/appwrite && node --test test/)` | 28 Tests, 28 bestanden, 0 fehlgeschlagen |
| `scripts/design-freeze --check` | Exit 0, „design/ matches scripts/design-v1.sha256 (276 files)“ |
| `scripts/gen-tokens --check` | Exit 0 |
| `scripts/lint-hex` | Exit 0, „lint-hex: sauber“ |
| `scripts/gen-icons --check` | Exit 0 |
| `git diff -M --name-status 56a50fa design-v1 -- baupilot/design baupilot/README.md design \| grep -v '^R100'` | genau `D baupilot/design/.DS_Store`, `D baupilot/design/reference/.DS_Store`; `design-v1^{commit}` = `609b7f2` |
| `shasum -a 256 android/app/src/main/res/font/*.ttf` | Regular `79e851…6d95`, Medium `f205cc…bb68`, Bold `7d0b99…ff86`; gleich mit `BaupilotFontsTest.kt:27-29` und `README.md:275-277` |
| `ls android/third_party/roboto/` | nur `LICENSE.txt`; `README.md` nennt Apache-2.0 und `LICENSE.txt` |
| `git ls-files \| grep -ci '\.zip$'`; `grep -n zip .gitignore` | `0`; `.gitignore:21` `*.zip` |
| `git diff --stat 573c834 37e43f0 -- design ios scripts/link-coverage.json android/app/src/main` | nur `Typography.kt` (1 Zeile) und die 3 TTFs |
| `git diff 37e43f0^ 37e43f0 -- BaupilotPaparazzi.kt StagedSnapshotHandler.kt scripts/link-coverage.json PlaceholderUiTest.kt` | leer (0 Byte); `BaupilotPaparazzi.kt:11` `MAX_PERCENT_DIFFERENCE = 0.5` |
| `grep -n "Konsolidiert in .docs/operator-checkliste.md"` über die fünf Quelldateien | je ein Treffer: `m7-android:394`, `m7-ios:631`, `m8-android:167`, `m8-ios:160`, `backend/appwrite/README.md:33`; `docs/m0-offene-punkte.md:11` verweist ebenfalls dorthin |
| nummerierte Schritte in `docs/operator-checkliste.md` | 20 |
| `CLAUDE.md:20` | Ausnahme-Zeile M8 vorhanden |
| `ls /Users/fatihsalikutluk/Development/repository/baupilot/*.zip`; `find … -maxdepth 3 -iname '*.zip'` | **keine Treffer** (siehe Bekannte Lücken) |
| `./gradlew --offline --continue :app:testDebugUnitTest --tests 'de.baupilot.designsystem.BaupilotFontsTest'` | BUILD SUCCESSFUL (Exit 0) |
| `… --tests '*FlBad*'` | BUILD SUCCESSFUL (Exit 0); `FlBadLightSnapshotTest` und `FlBadDarkSnapshotTest` je 1 Test, 0 Fehler (Ergebnis-XML aus dem Folgelauf) |
| `… --tests 'de.baupilot.app.PlaceholderUiTest' --tests 'de.baupilot.app.M8ActionsUiTest'` | BUILD SUCCESSFUL (Exit 0) |
| `… --tests 'de.baupilot.snapshot.*'` | BUILD SUCCESSFUL (Exit 0); 76 Ergebnisdateien, 125 Tests, 0 übersprungen, 0 Fehlschläge, 0 Fehler; `GalleryLightSnapshotTest` 1, `GalleryDarkSnapshotTest` 1, `GalleryPageHeightTest` 2, jeweils 0 Fehler |
| `scripts/diff-report --all --platform android` (direkt nach dem Snapshot-Lauf; `build/snapshots/android/` 136 Dateien, mtime 07:59:56, Lauf 07:59:46–08:11:10) | `android: 68 grün, 0 rot, 0 fehlt`, Exit 0 |
| `git diff --stat f725c98 -- . ':!docs'` | leer |
| `git diff --quiet f725c98 -- CLAUDE.md design scripts/link-coverage.json ios BaupilotPaparazzi.kt StagedSnapshotHandler.kt PlaceholderUiTest.kt` | Exit 0 |
| Step 3: `grep -c "30.11.2026: vom Nutzer bestätigt"` | `m8-abschluss-offene-punkte.md` 2, `m8-android-offene-punkte.md` 4, `m8-ios-offene-punkte.md` 2, `operator-checkliste.md` 1 |
| Step 3: Spaltenzahl der erweiterten Tabellenzeilen (D-P2, D24, D6) | je 4 Trennzeichen, wie die Nachbarzeilen |

Die Testzahlen der drei ersten Gradle-Läufe wurden nicht einzeln festgehalten (Gradle löscht die Ergebnis-XML je Lauf); belegt ist dort nur „BUILD SUCCESSFUL“. Die Zahl „4 Tests“ für `BaupilotFontsTest` aus dem Plan ist daher in diesem Lauf nicht gemessen.

## Abnahme

| Kriterium | Stand | Beleg |
|---|---|---|
| AC1 Android 68/68, Toleranzen unverändert | erfüllt | `diff-report`: `68 grün, 0 rot, 0 fehlt`; `MAX_PERCENT_DIFFERENCE = 0.5`; Toleranz-Dateien seit `37e43f0^` unverändert |
| AC2 Volle Suite grün | erfüllt laut M4-Lauf (`docs/m4-abschluss-offene-punkte.md:142`, Android-Baum unverändert seit `16b765a`: `git diff --stat 16b765a f725c98 -- android ios design scripts` leer), in diesem Lauf nicht erneut ausgeführt | siehe Bekannte Lücken |
| AC3 Schrift und Lizenz | erfüllt | Hashes gleich in Dateien, Test und README; `BaupilotFontsTest` grün; `LICENSE.txt` vorhanden |
| AC4 Kein Zip getrackt | erfüllt | 0 getrackte Zips, `*.zip` ignoriert; `repo-hygiene.test.mjs` in der grünen Skript-Suite. Die Zip-Dateien auf der Platte sind **nicht** bestätigt |
| AC5 Freeze-Befehl | erfüllt | genau die zwei `.DS_Store`-Löschungen |
| AC6 D24/D6 konsistent | erfüllt, D24 jetzt vom Nutzer bestätigt | `CLAUDE.md:20`; Statuszeilen in den vier Dateien; `PlaceholderUiTest` und `M8ActionsUiTest` grün |
| AC7 Operator-Schritte einmal gebündelt | erfüllt | 20 Schritte; Verweise in den fünf Quelldateien |
| AC8 Lücken sichtbar | erfüllt | „Bekannte Lücken“ in beiden Berichten; die „Planer-Standard“-Lücke ist als bestätigt markiert |

## Bekannte Lücken

- Volle Android-Suite (`:app:testDebugUnitTest :app:compileReleaseKotlin`, rund 21 Minuten) nicht erneut gelaufen (Wahl des Nutzers). Befehl siehe unten.
- Kein iOS-`xcodebuild`-Lauf; die 68 roten iOS-`ScreenSnapshotTests` und die übrigen „Bekannten Lücken“ des Vorlaufs (iOS-Inter-Hypothese, R8, R9, R21 bis R26, R30) bleiben unverändert offen.
- Zip-Dateien: Der Vorlauf nennt „beide Dateien vorhanden“. Im echten Checkout (`/Users/fatihsalikutluk/Development/repository/baupilot`) wurde bis Tiefe 3 keine `*.zip` gefunden. Sie wurden dort verschoben oder gelöscht; AC4 betrifft nur die Nicht-Verfolgung und bleibt erfüllt. Die Historie enthält die Zips weiter (kein History-Rewrite).
- Drift: Die Zeile des Vorlaufs `git diff 573c834 --stat -- design ios scripts/link-coverage.json android/app/src/main` → „nur `Typography.kt` und die 3 TTFs“ gilt auf HEAD nicht mehr, weil der spätere M4-Lauf (`16b765a`) `Buttons.kt`, `SegmentedButtons.kt` und iOS-Quellen änderte. Auf den eigenen Commit des Vorlaufs begrenzt (`573c834` bis `37e43f0`) stimmt die Aussage (siehe Verifikation). Der Vorlauf-Bericht bleibt als Laufprotokoll unverändert.
- Der Plan nennt `GallerySnapshotTest`; die Galerie-Tests heißen `GalleryLightSnapshotTest`, `GalleryDarkSnapshotTest` und `GalleryPageHeightTest`.
- Alle Operator-Schritte (`docs/operator-checkliste.md`) sind weiter nicht ausgeführt; kein Push, kein Tag-Push. R31 (Rücknahme D24) bleibt technisch möglich, ist aber nicht mehr offen.

## Befehle

```
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
export ANDROID_HOME=$HOME/Library/Android/sdk
(cd android && ./gradlew --offline --continue :app:testDebugUnitTest --tests 'de.baupilot.designsystem.BaupilotFontsTest')
(cd android && ./gradlew --offline --continue :app:testDebugUnitTest --tests '*FlBad*')
(cd android && ./gradlew --offline --continue :app:testDebugUnitTest --tests 'de.baupilot.app.PlaceholderUiTest' --tests 'de.baupilot.app.M8ActionsUiTest')
(cd android && ./gradlew --offline --continue :app:testDebugUnitTest --tests 'de.baupilot.snapshot.*')
scripts/diff-report --all --platform android
# volle Suite (nicht Teil dieses Laufs)
(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)
```

Immer nur ein Gradle-Lauf zugleich (gemeinsame `in-progress-results-generic.bin`, sonst falsch rote Läufe); `diff-report` direkt nach dem Snapshot-Lauf, den er liest. `android/local.properties` (`sdk.dir=…`) wird lokal angelegt und ist git-ignoriert.
