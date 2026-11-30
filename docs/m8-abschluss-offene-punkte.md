# M8 Abschluss · Offene Punkte

Lauf vom 29.11.2026, Branch `feat/implement-the-plan-68cb2b3f` (Basis `573c834`). Schließt die Android-FlBad-Lücke, regelt D24/D6 im Repo, bündelt die Operator-Schritte und erledigt die repo-seitigen M0-Punkte.

## Baseline

Step 0 wurde nicht als eigener Lauf ausgeführt (kein Voll-Baseline-Lauf, keine Messung vor den Änderungen außer dem roten Test in Step 2a). Die Ausgangswerte stammen aus `docs/m8-android-offene-punkte.md:126` und `docs/m8-ios-offene-punkte.md`: Android 925 Tests, 2 rot (`FlBadLightSnapshotTest` 0,586558 %, `FlBadDarkSnapshotTest` 0,576402 %, Grenze 0,5), `diff-report` 66 von 68 grün; Skript-Tests 141 bis 144.

## Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| D-P1 | Roboto v2.137 Regular/Medium/Bold aus `google/fonts@724bf98e9f5cb98a1d3d5044f45a2e286b817401` (`apache/roboto/`) statt v3.015 eingebettet; gleiche Dateinamen. Keine Änderung an Layout, Text, Toleranz oder Referenz. | Die Android-Referenzbilder stammen aus v2.137; v3.x ist je Zeichen 1 Einheit breiter, die Zeile „Mit dem Griff eines Schraubendrehers leicht auf jede“ bricht dort um (326,095 px gegen 325,835 px bei 326 px Breite). SHA-256 vor dem Kopieren gegen den Plan geprüft (alle vier gleich). |
| D-P1a | Der Pfeil ↑ (U+2191, `LegendRow`) bekommt keine Zusatzschrift. | Neue Schrift wäre ein neues Asset; zum Grünwerden nicht nötig. Kosmetische Lücke auf echten Geräten (Systemschrift-Fallback). |
| D-P1b | Die 60 Galerie-Goldens wurden neu aufgenommen, erst nachdem die ganze Suite mit den alten Goldens grün war. | Siehe M7-Präzedenzfall; ein Golden mit einer nicht mehr ausgelieferten Schrift würde Toleranzbudget verbrauchen. |
| D-P1c | `android/third_party/roboto/OFL.txt` ersetzt durch `LICENSE.txt` (Apache-2.0, selber Commit). | v2.137 ist Apache-2.0. |
| D-P2 | D24 (Android) und D6 (iOS) sind übernommen, kein Codewechsel. `CLAUDE.md` bekommt eine Ausnahme-Zeile; beide M8-Berichte tragen eine Statuszeile. | Planer-Vorgabe, **keine neue ausdrückliche Bestätigung des Nutzers** für Android (für iOS bestätigte der Nutzer „wie Android D24“). Rücknahme R31 bleibt möglich. Stand 30.11.2026: vom Nutzer bestätigt (Klarstellung „d24-confirmation“: D24 bleibt übernommen, die Ausnahme in CLAUDE.md bleibt), siehe `docs/m8-abschluss-nachpruefung.md`. |
| D-P3 | Alle Operator-Schritte stehen einmal in `docs/operator-checkliste.md`; die alten Abschnitte verweisen dorthin. | Vorher sechs Dateien, die sich bei D24 widersprachen. |
| D-P4 | Beide Zips per `git rm --cached` entfernt, `*.zip` in `.gitignore`; Dateien bleiben auf der Platte. | Antwort `m0-points-action`. |
| D-P5 | Der Freeze-Befehl aus M0 Schritt 4 ist korrigiert (`-- baupilot/design baupilot/README.md design`). | Ausgabe jetzt genau die zwei `.DS_Store`-Löschungen. |
| D-P6 | Dieser Bericht ist neu; ältere Berichte bekommen nur Statuszeilen. | Berichte sind Laufprotokolle. |
| D-P7 | `design-v1` ist das Tag-Objekt `e147ec2` auf Commit `609b7f2`; nicht gepusht (Operator). | `git rev-parse design-v1 design-v1^{commit}`. |

## Bekannte Lücken

- **68 rote iOS-`ScreenSnapshotTests`** (M7-iOS, Pixelwert 0,963 bis 0,986 gegen 0,995; Ursachen R1/R17) bleiben unberührt. Ungeprüfte Hypothese aus dem Android-Befund: Auch die iOS-Referenzen könnten von einem anderen Inter-Build stammen als dem eingebetteten Inter v4.1. Messvorschlag: die HarfBuzz-Breite einer umbrechenden Zeile mit Inter v4.1 gegen den Google-Fonts-Inter-Build vergleichen.
- R8, R9, R21 bis R26 und R30 aus `docs/m8-android-offene-punkte.md` bleiben offen (nur Verweis).
- Alle Operator-Schritte sind **nicht ausgeführt** (`docs/operator-checkliste.md`); kein Push, kein Tag-Push.
- Die Historie enthält die zwei Zips weiter (34 MB); kein History-Rewrite.
- D-P2 ist ein Planer-Standard, siehe oben. Stand 30.11.2026: vom Nutzer bestätigt (Klarstellung „d24-confirmation“: D24 bleibt übernommen, die Ausnahme in CLAUDE.md bleibt), siehe `docs/m8-abschluss-nachpruefung.md`.
- Kein Voll-Baseline-Lauf (siehe Baseline). Kein iOS-`xcodebuild`-Lauf; I8 garantiert, dass iOS-Quellen unverändert sind.
- Das rote-zuerst-Beobachten von `repo-hygiene.test.mjs` wurde nicht sichtbar protokolliert (Filter verdeckte die Ausgabe); die Rot-Phase der Schrifttests (2 von 4 rot) wurde beobachtet.

## Befehle

```
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
export ANDROID_HOME=$HOME/Library/Android/sdk
(cd android && ./gradlew --offline --continue :app:testDebugUnitTest --tests 'de.baupilot.designsystem.BaupilotFontsTest')
(cd android && ./gradlew --offline --continue :app:testDebugUnitTest --tests '*FlBad*')
(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)
(cd android && ./gradlew --offline --continue :app:testDebugUnitTest --tests 'de.baupilot.snapshot.Gallery*' -Pbaupilot.recordGoldens=true)   # schlägt absichtlich fehl
(cd android && ./gradlew --offline --continue :app:cleanTestDebugUnitTest :app:testDebugUnitTest --tests 'de.baupilot.snapshot.Gallery*')
```

Hinweis: Zwei gleichzeitig laufende Gradle-Aufrufe im selben Projekt überschreiben sich das Ergebnisverzeichnis (`NoSuchFileException … in-progress-results-generic.bin`, falsch rote Läufe). Immer nur einen Lauf starten.

## Verifikation

| Befehl | Ergebnis |
|---|---|
| `BaupilotFontsTest` vor dem Tausch | 4 Tests, 2 rot (`robotoFilesAreTheReferenceBuild`, `robotoNameTableSaysVersion2_137`) |
| `--tests '*FlBad*'` nach dem Tausch | grün: `FlBadLightSnapshotTest`, `FlBadDarkSnapshotTest` (8 Tests des Filters, 0 Fehler) |
| `:app:testDebugUnitTest :app:compileReleaseKotlin` (alte Goldens) | Exit 0, `BUILD SUCCESSFUL in 21m 24s`: 974 Tests, 0 Fehler; Release-Kompilierung erfolgreich |
| Goldens neu aufgenommen | 60 von 60 PNGs geändert, bei allen gleiche Pixelgröße (IHDR geprüft); Aufnahmelauf Exit 1 (gewollt) |
| Galerie-Lauf ohne Flag | Exit 0: `GalleryLight`, `GalleryDark`, `GalleryPageHeightTest` (2) grün |
| `scripts/diff-report --all --platform android` | Exit 0: `android: 68 grün, 0 rot, 0 fehlt` |
| `(cd scripts && node --test test/)` | 147 Tests, 147 grün (inklusive 3 neue `repo-hygiene`) |
| `(cd backend/appwrite && node --test test/)` | 28 Tests, 28 grün |
| `scripts/design-freeze --check`, `gen-tokens --check`, `lint-hex`, `gen-icons --check` | alle Exit 0 (276 Dateien) |
| `git diff -M --name-status 56a50fa design-v1 -- baupilot/design baupilot/README.md design \| grep -v '^R100'` | genau `D baupilot/design/.DS_Store` und `D baupilot/design/reference/.DS_Store` |
| `git ls-files \| grep -ci '\.zip$'`; `ls *.zip` | 0; beide Dateien vorhanden |
| `git diff 573c834 --stat -- design ios scripts/link-coverage.json android/app/src/main` | nur `Typography.kt` (1 Zeile) und die 3 TTFs |

### Abnahme

| Kriterium | Stand | Beleg |
|---|---|---|
| AC1 Android 68 von 68, Toleranzen unverändert | erfüllt | `diff-report`; `BaupilotPaparazzi.kt` und `StagedSnapshotHandler.kt` ohne Diff |
| AC2 Volle Suite grün | erfüllt | 974 Tests, 0 Fehler, Release-Kompilierung grün |
| AC3 Schrift und Lizenz | erfüllt | `BaupilotFontsTest` (Hash und Name-Tabelle), `LICENSE.txt` vorhanden, `OFL.txt` entfernt, README-Tabelle |
| AC4 Kein Zip getrackt | erfüllt | `repo-hygiene.test.mjs` |
| AC5 Freeze-Befehl | erfüllt | Ausgabe oben |
| AC6 D24/D6 widerspruchsfrei | erfüllt | `CLAUDE.md`, beide M8-Berichte; Code, `link-coverage.json`, Placeholder-Tests unverändert; `PlaceholderUiTest` im Gesamtlauf grün |
| AC7 Operator-Schritte einmal gebündelt | erfüllt, nicht ausgeführt | `docs/operator-checkliste.md` (20 Einträge); Verweise in den alten Abschnitten |
| AC8 Lücken sichtbar | erfüllt | Abschnitt „Bekannte Lücken“ |

### Abweichungen vom Plan

Keine. Zusätzlich zu den Plan-Zeilen wurde in `docs/m8-android-offene-punkte.md` die Zeile D24 selbst auf „übernommen“ gesetzt, und die M0-Punkte 6, 7 und 11 tragen eine Statuszeile.

Nachprüfung vom 30.11.2026: `docs/m8-abschluss-nachpruefung.md`.
