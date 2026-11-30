# M4 Abschluss · Offene Punkte

Lauf vom 29.11.2026, Branch `feat/implement-m4-offene-punkte-md` (Basis `fc2e853`). Schließt die schließbaren Punkte aus `docs/m4-offene-punkte.md` (P1 bis P7), misst alle Snapshots neu und hält fest, was bleibt. Toleranzen, Referenzbilder, `design/`, `fixtures/`, `scripts/` und sichtbare Texte sind unverändert.

## Baseline

Gemessen auf einer sauberen Kopie von `fc2e853` (Scratch, kein getrackter Pfad berührt), vor jeder Änderung:

- Skripte und Backend: `(cd scripts && node --test test/)` 147 Tests, 147 grün; `(cd backend/appwrite && node --test test/)` 28 Tests, 28 grün; `gen-tokens --check`, `gen-icons --check`, `lint-hex`, `design-freeze --check` (276 Dateien) Exit 0.
- iOS: Gate-Lauf (`ScreenSnapshotTests` und `GallerySnapshotTests`) **zweimal**; `diff-report`: 0 grün, 68 rot, 0 fehlt; alle Galerie-Goldens grün; kein Zeilenunterschied zwischen den zwei Läufen (`actualSha256` gleich), also keine instabile Zeile.
- Android: Gate-Lauf (`de.baupilot.snapshot.*`) einmal; `diff-report`: 68 grün, 0 rot, 0 fehlt.
- Die Zahlen decken sich mit dem Plan (Abschnitt 2); keine Abweichung, kein Nicht-Snapshot-Test rot.

Der Stand von `docs/m4-offene-punkte.md` ist durch M7 und M8 überholt: Android ist 12 von 12 (M8: 68 von 68) grün, die iOS-Werte liegen zwischen 0,969 und 0,984.

## Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| D-O1 | Jede Codeänderung ist ein **Hebel** nach M7 D17 und bleibt nur, wenn gegen die Baseline der Plattform (a) keine grüne Zeile (Screen oder Galerie) rot wird, (b) iOS: die Zahl grüner Zeilen steigt **oder** Σ `test.value` über die 68 Zeilen steigt und keine Zeile um mehr als 0,0005 fällt; Android: die Zahl grüner Zeilen steigt **oder** Σ `offByTwoPercent` fällt und keine Zeile um mehr als 0,005 steigt, (c) jedes geänderte Maß im Code-Kommentar die Prototyp-Zeile nennt. Verworfene Hebel werden vollständig zurückgenommen. | Gleiche Regel wie M7; Toleranzen werden nie gelockert. |
| D-O2 | P1: `ListRow`-Untertitel `.greedy` über `GreedyLabel` mit **Opt-in** `snapsBaseline` (Standard `false`); nur `ListRow` übergibt `true`. AbnGewerke wechselt `.block` → `.greedy`. | Ohne den Snap sinkt der Wert (`GreedyLabel` setzt 13 pt-Text 1 Gerätepixel tiefer als `Text` und die Referenz); global gesetzt verschlechtert er andere Screens. |
| D-O3 | P2 wird ohne Code geschlossen (Beleg unten). | Gemessen: Umbruch stimmt bereits (M7 hebel 9a, M8 D-P1). |
| D-O4 | P3: Die Form des ✓ bleibt (bekannte Lücke). Kein neues Schrift-Asset, kein erfundenes Vektor-Häkchen, keine nicht frei verteilbare Systemschrift. Ein Hebel (L6) setzt nur den gemessenen 1-dp-Versatz der gewählten Beschriftung. | CLAUDE.md: Texte wörtlich, keine erfundenen Assets; `scripts/icons.json` enthält kein freistehendes Häkchen; M8 D-P1a lehnt eine Zusatzschrift ab. |
| D-O5 | P4: Schalter in `FormRow` `.padding(.top, 1)` (L3). | `IosAbnMangel.dc.html:79-80`: (48 − 31) / 2 = 8,5 pt, Chrome rundet auf 9. |
| D-O6 | P5: Absatz der aktuellen Karte als `GreedyLabel`, 15 pt, `.factor(22.0 / 15.0)`, `.padding(.bottom, -1)` (L2). | `IosAbnPruefung.dc.html:47`; gleicher Fall wie `EsEbenheitScreen.swift`. |
| D-O7 | P6: `SegmentedProgress` rechnet Kanten auf ganzen Punkten (`scale: 1`) und rastet die gemalte Oberkante per `minY.rounded() − minY` ein (L4). | Chrome rundet Box-Kanten auf ganze CSS-px; Verschieben des Flusses war schlechter (0,9746). |
| D-O8 | P7: `OutlinedButton` `.Compact` polstert 17 dp (L5); `FilledButton` bleibt 16. | `AndAbnMaengel.dc.html:39`: der CSS-Rahmen liegt außerhalb der Polsterung. |
| D-O9 | Galerie-Goldens werden nur für Seiten mit einem Bauteil eines behaltenen Hebels neu aufgenommen, nachdem die Suite mit den alten Goldens grün war; jedes Bild gesichtet, Pixelgröße geprüft. | M7 iOS-Regel, M8 D-P1b. |
| D-O10 | Dieser Bericht ist neu; `docs/m4-offene-punkte.md` bekommt nur Statuszeilen. | M8 D-P6. |
| D-O11 | Reihenfolge iOS L1 → L2 → L3 → L4, Android L5 → L6, je kumulativ gegen den vorigen behaltenen Stand gemessen. | Zuordenbare Deltas. |

## Die Punkte

### P1 · AbnGewerke iOS: Umbruch vor „abgenommen“ (L1, behalten)

Ursache wie im M4-Bericht: SwiftUI `Text` schiebt das kurze Datum nicht allein in die letzte Zeile. Hebel: `InspectionsScreen.tradeRow` übergibt `subtitleLines: .greedy`; `ListRow` zeichnet den `.greedy`-Untertitel mit `GreedyLabel(snapsBaseline: true)` (`IconTile.swift`, `ListRow.swift`). Die Umschaltung allein senkt den Wert (Grundlinie 1 Gerätepixel zu tief); erst mit dem Baseline-Snap steigt er. Text wörtlich, Zeile bleibt ein Bedienhilfen-Element (`testTradeRowLabelKeepsSubtitleVerbatim`).

Gemessen (iOS, gegen Baseline): AbnGewerke hell 0,97350 → 0,97728, dunkel 0,97218 → 0,97600; FlUebersicht hell 0,97743 → 0,97998, dunkel 0,97638 → 0,97885; SanUebersicht hell 0,97348 → 0,97604, dunkel 0,97258 → 0,97505. Σ +0,017654, keine Zeile fällt, Galerie grün.

### P2 · AbnSignatur Android: Vorbehaltszeile (bereits geschlossen)

Kein Code. Im Lauf gemessen (Ist = Referenz, hell und dunkel): Zeile 1 endet nach „Mängel“ mit Tinte x 51–1113, y 819–856; Zeile 2 „und Fristen.“ liegt bei x 50–248, y 873–903. Der Test ist grün (`offByTwoPercent` 0,2370 hell, 0,2204 dunkel). Code: `SignOffScreen.kt`; Ursache der Korrektur: M7 Hebel 9a und M8 D-P1 (Roboto v2.137). Der M4-Befund (Titel 369 gegen 366 px) bezog sich auf Roboto v3.

### P3 · „✓ Mittel“ (AbnMangel) Android: Ersatzschrift (Form bleibt, Versatz L6 behalten)

Layoutlib fällt für U+2713 auf `NotoSansSymbols-Regular-Subsetted.ttf` zurück (Layoutlib-Runtime 16.2.3, `data/fonts/fonts.xml:1409`; dieselbe AOSP-Kette wie auf einem Seriengerät). Gemessen im Planungslauf: Referenz-✓ 29 × 22 px, dünn und gleichmäßig; Ist 31 × 32 px, kräftiger, spitz auslaufend; Beschriftungsbreite gleich (149 px); die Referenz setzt „Mittel“ 3 px (1 dp) tiefer als „Erheblich“, der Ist-Stand liegt auf gleicher Höhe. Anteil am Screenwert: ✓-Kasten 0,0079 / 0,0064, ganze Beschriftung 0,0342 / 0,0272 von 0,2424 / 0,2066. Keine frei lizenzierte Schrift auf dem Rechner trifft die Referenzform (DejaVu, Noto Symbols, Source Sans, Noto CJK gemessen). Die Form ist deshalb **nicht schließbar** (D-O4; Abweichung von der Erwartung des Auftrags, siehe unten).

L6: ist eine Zelle gewählt **und** `selectedPrefix` nicht leer, wird die Beschriftung 1 dp tiefer gezeichnet (`SegmentedButtons.kt`, `AndAbnMangel.dc.html:59`). Text und Semantik unverändert. Gemessen: AbnMangel hell 0,2424 → 0,2307, dunkel 0,2066 → 0,1971; Σ −0,021294. Behalten.

### P4 · AbnMangel iOS: Schalter (L3, behalten)

`FormRow` setzt `.padding(.top, 1)` auf den Schalter (`FormRow.swift`). Hit-Bereich, Zeilenhöhe, Label und Kennung unverändert. AbnMangel hell 0,98122 → 0,98140, dunkel 0,97998 → 0,98015; Σ +0,000351.

### P5 · AbnPruefung iOS: Umriss der aktuellen Karte (L2, behalten)

Der Absatz der aktuellen Karte ist ein `GreedyLabel` mit 22-pt-Zeilen und `.padding(.bottom, -1)` (`InspectionStepScreen.swift`): in Chrome drei Zeilen à 22 pt in einem 65-pt-Block, SwiftUI hatte 21,75 pt je Zeile. AbnPruefung hell 0,97131 → 0,97617, dunkel 0,96988 → 0,97479; Σ +0,009766.

### P6 · AbnElemente iOS: Segmentkanten (L4, behalten)

`SegmentedProgress` rechnet Kanten auf ganzen Punkten und rastet seine Oberkante ein (`SegmentedProgress.swift`). AbnElemente hell 0,97701 → 0,97768, dunkel 0,97379 → 0,97452; Σ +0,001404.

### P7 · AbnMaengel Android: „Erinnern“ (L5, behalten)

`OutlinedButton` mit `ButtonSize.Compact` polstert 17 dp statt 16 (`Buttons.kt`): CSS-Außenbreite = Text + 34. AbnMaengel hell 0,1901 → 0,1620, dunkel 0,1637 → 0,1378; Σ −0,053952. `FilledButton` Compact (Text + 32) ist per Test festgeschrieben und unverändert.

### P8 · Neu gemessen

Alle 68 Zeilen je Plattform neu gemessen (Abschnitt „Messwerte“). Android bleibt 68 von 68 grün, iOS bleibt 0 von 68 grün (die Lücke zu 0,995 beträgt auf jeder M4-Zeile mindestens 0,011; Ursache Glyphen-Raster R1). Es wurde kein neuer iOS-Treffer versprochen und keiner erzielt.

## Messwerte der 24 M4-Snapshots (vorher = Baseline `fc2e853`, nachher = Endlauf)

| # | Screen | Modus | iOS vorher → nachher (≥ 0,995) | iOS Diff % | Android `offByTwoPercent` vorher → nachher (≤ 0,5) | Android Diff % |
|---|---|---|---|---|---|---|
| 1 | Abnahmen je Gewerk | hell | 0,97350 → 0,97728 rot | 12,7755 → 12,4355 | 0,1307 → 0,1307 grün | 1,9423 → 1,9423 |
| 2 | Abnahmen je Gewerk | dunkel | 0,97218 → 0,97600 rot | 12,7885 → 12,4563 | 0,1049 → 0,1049 grün | 1,9445 → 1,9445 |
| 3 | Fenster – Elemente | hell | 0,97701 → 0,97768 rot | 9,1770 → 9,1150 | 0,2436 → 0,2436 grün | 1,8842 → 1,8842 |
| 4 | Fenster – Elemente | dunkel | 0,97379 → 0,97452 rot | 9,2188 → 9,1595 | 0,2160 → 0,2160 grün | 1,7869 → 1,7869 |
| 5 | Prüfschritt F8 | hell | 0,97131 → 0,97617 rot | 4,7354 → 4,3280 | 0,1723 → 0,1723 grün | 2,1278 → 2,1278 |
| 6 | Prüfschritt F8 | dunkel | 0,96988 → 0,97479 rot | 4,7478 → 4,3415 | 0,1489 → 0,1489 grün | 2,1253 → 2,1253 |
| 7 | Mangel erfassen | hell | 0,98122 → 0,98140 rot | 2,5170 → 2,4776 | 0,2424 → 0,2307 grün | 1,4972 → 1,4815 |
| 8 | Mangel erfassen | dunkel | 0,97998 → 0,98015 rot | 2,4885 → 2,4411 | 0,2066 → 0,1971 grün | 1,4958 → 1,4802 |
| 9 | Abnahme & Unterschrift | hell | 0,97992 → 0,97992 rot | 10,3030 → 10,3030 | 0,2370 → 0,2370 grün | 1,6741 → 1,6741 |
| 10 | Abnahme & Unterschrift | dunkel | 0,97842 → 0,97842 rot | 10,3172 → 10,3172 | 0,2204 → 0,2204 grün | 1,6701 → 1,6701 |
| 11 | Offene Mängel & Fristen | hell | 0,98384 → 0,98384 rot | 11,4542 → 11,4542 | 0,1901 → 0,1620 grün | 1,5176 → 1,4647 |
| 12 | Offene Mängel & Fristen | dunkel | 0,98314 → 0,98314 rot | 11,4455 → 11,4455 | 0,1637 → 0,1378 grün | 1,5148 → 1,4622 |

**Stand AC1 (M4):** Android 12 von 12 grün (68 von 68), iOS 0 von 12 grün (0 von 68). AC1 ist für iOS weiterhin nicht erfüllt; kein Toleranzwert wurde geändert.

### Hebel-Gate (D-O1), nur geänderte Zeilen, gegen den jeweils vorigen behaltenen Stand

| Hebel | Plattform | Σ-Delta | Zeilen (vorher → nachher) | grün vorher → nachher | schlechteste Einzelzeile | Gate |
|---|---|---|---|---|---|---|
| L1 | iOS | +0,017654 | AbnGewerke, FlUebersicht, SanUebersicht (je hell und dunkel): +0,0025 bis +0,0038 | 0 → 0 | 0,000000 | behalten |
| L2 | iOS | +0,009766 | AbnPruefung hell +0,004852, dunkel +0,004913 | 0 → 0 | 0,000000 | behalten |
| L3 | iOS | +0,000351 | AbnMangel hell +0,000183, dunkel +0,000168 | 0 → 0 | 0,000000 | behalten |
| L4 | iOS | +0,001404 | AbnElemente hell +0,000671, dunkel +0,000732 | 0 → 0 | 0,000000 | behalten |
| L5 | Android | −0,053952 | AbnMaengel hell −0,028089, dunkel −0,025863 | 68 → 68 | 0,000000 | behalten |
| L6 | Android | −0,021294 | AbnMangel hell −0,011764, dunkel −0,009530 | 68 → 68 | 0,000000 | behalten |
| Endlauf gegen Baseline | iOS | +0,029175 | 12 Zeilen (6 Screens) | 0 → 0 | 0,000000 | — |
| Endlauf gegen Baseline | Android | −0,075247 | 4 Zeilen (2 Screens) | 68 → 68 | 0,000000 | — |

Keine Zeile wechselte ihren Status; alle anderen Zeilen haben unveränderte Bild-Hashes.

## Bekannte Lücken

- **R1 (Glyphen-Raster):** CoreText / Layoutlib gegen Skia; iOS bleibt 0 von 68 grün (M4: 0,970 bis 0,984 gegen 0,995). Nicht im Code behebbar.
- **Form des ✓ (Android, „✓ Mittel“):** Ersatzschrift `NotoSansSymbols-Regular-Subsetted.ttf`, siehe P3; bleibt Text (Pflicht-Text).
- **AbnElemente R17:** Karten- und Trennerkanten darunter bleiben 1 px versetzt.
- **L2:** `-1` gilt exakt für drei Zeilen; bei größerer Dynamic Type (mehr Zeilen) schneidet es 1 pt ab (kosmetisch).
- **L3:** Der Schalter sitzt in höheren Zeilen (große Schrift) 1 pt tiefer als zentriert, höchstens 1 pt.
- **L4:** Der Einrastversatz folgt der globalen Position; während des Scrollens kann er flackern (kosmetisch, in Ruhe auf ganzen Punkten).
- **Nicht angefasst, wie in M4 dokumentiert:** R15 (iOS-Tabs verlieren `@State`), R20 (Android behält Zustände verlassener Routen), VoiceOver-Wert „strokes: n“, R13 (Routen-Grammatik), R16. Weiter M5 / M7.
- Die zwei Galerie-Goldens `GalleryStatusInput` und `GalleryTiles` (iOS) ändern sich bei einer Neuaufnahme auch ohne diesen Lauf (auf der Baseline `fc2e853` gemessen: dieselben vier Dateien); sie wurden nicht neu aufgenommen.

## Befehle

```
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
export ANDROID_HOME=$HOME/Library/Android/sdk
(cd ios && xcodegen generate)
xcodebuild test -project ios/Baupilot.xcodeproj -scheme Baupilot -destination 'platform=iOS Simulator,name=iPhone 15' -derivedDataPath <scratch>/dd -only-testing:BaupilotTests/ScreenSnapshotTests -only-testing:BaupilotTests/GallerySnapshotTests
scripts/diff-report --all --platform ios --out build/m4op/ios/<label>
(cd android && ./gradlew --offline --continue :app:testDebugUnitTest --tests 'de.baupilot.snapshot.*')
scripts/diff-report --all --platform android --out build/m4op/android/<label>
TEST_RUNNER_BAUPILOT_RECORD_GOLDENS=1 xcodebuild test … -only-testing:BaupilotTests/GallerySnapshotTests   # schlägt absichtlich fehl
(cd android && ./gradlew --offline --continue -Pbaupilot.recordGoldens=true :app:testDebugUnitTest --tests 'de.baupilot.snapshot.Gallery*')   # schlägt absichtlich fehl
```

Hinweise: Mehrere `-only-testing:`-Flags als getrennte Wörter übergeben. Immer nur einen Gradle-Lauf zugleich. `scripts/diff-report --all` liest immer `build/snapshots/<plattform>/`; direkt nach dem jeweiligen Testlauf ausführen. Baselines und Hebel-Summaries liegen unter `build/m4op/<plattform>/<label>/` (git-ignoriert).

## Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd scripts && node --test test/)` | 147 Tests, 147 grün |
| `(cd backend/appwrite && node --test test/)` | 28 Tests, 28 grün |
| `gen-tokens --check`, `gen-icons --check`, `lint-hex`, `design-freeze --check` | alle Exit 0 (276 Dateien) |
| iOS `-only-testing:BaupilotTests` (nach den neu aufgenommenen Goldens) | 870 Tests, 68 Fehler = genau die 68 `ScreenSnapshotTests`, 0 unerwartet; alle Galerie-Tests grün |
| iOS `-only-testing:BaupilotUITests` (inklusive `InspectionFlowUITests`, Bedienhilfen-Audit, Große-Schrift-Tests, `testTradeRowLabelKeepsSubtitleVerbatim`) | 100 Tests, 0 Fehler |
| iOS `xcodebuild build -configuration Release -destination 'generic/platform=iOS Simulator'` | `BUILD SUCCEEDED` |
| `scripts/diff-report --all --platform ios` | 0 grün, 68 rot, 0 fehlt |
| Android `:app:testDebugUnitTest :app:compileReleaseKotlin` (nach den neu aufgenommenen Goldens) | Exit 0, `BUILD SUCCESSFUL in 19m 42s`: 977 Tests, 0 Fehler; Release-Kompilierung grün |
| `scripts/diff-report --all --platform android` | `android: 68 grün, 0 rot, 0 fehlt` |
| Neue Tests, rot-zuerst gesehen | iOS: `testGreedySubtitleKeepsAbgenommenOnTheFirstLine` (mit `.block` rot), `testFormRowToggleTopIs9` (26 statt 27), `testSegmentedProgressSegmentsStartAndEndOnTheSnappedEdges` und `testSegmentedProgressSnapsItsTopEdgeToAWholePoint` (auf dem alten Code rot); Android: `compactOutlinedButtonIsLabelPlus34Wide`, `selectedPrefixedLabelSits1dpLower` (0 statt 3 ohne Hebel). Wächter, vorher und nachher grün: `testSnappedGreedySubtitleInkMatchesText` (hält die 1-px-Falle fest), `compactFilledButtonIsLabelPlus32Wide`, `testTradeRowLabelKeepsSubtitleVerbatim`. `testThreeLineChromeParagraphIs65Tall` ist eine neue Komposition (nicht rot-fähig); der Nachweis ist der Gate-Wert von AbnPruefung. |
| Galerie-Goldens | iOS: 3 Seiten neu aufgenommen (6 PNGs, gleiche Pixelgröße 1170 × 2532, Bereiche der Änderung gesichtet); Android: `GalleryDefectForm` und `GalleryInspections` (4 PNGs, gleiche Größe, gesichtet); die Aufnahmeläufe endeten gewollt mit Fehler |
| `git status --porcelain -- design fixtures scripts docs/milestones CLAUDE.md README.md`; `git diff fc2e853 -- '*ScreenCopy*'` und die drei Toleranz-Dateien | leer |

Der Gradle-Gesamtlauf und der iOS-Lauf wurden vor der Dokumentation beendet; Dokumentationsänderungen (zwei Dateien unter `docs/`) berühren keinen Test außer `scripts/test`, der oben grün ist.

### Abnahme

| Kriterium | Stand | Beleg |
|---|---|---|
| AC1 iOS AbnGewerke bricht nach „abgenommen“ (P1) | erfüllt | `testGreedySubtitleKeepsAbgenommenOnTheFirstLine` (rot mit `.block`, grün mit `.greedy`); L1-Gate |
| AC2 Android AbnSignatur bricht wie die Referenz (P2) | erfüllt (schon vorher) | Tintenkoordinaten oben; AbnSignatur grün |
| AC3 Android U+2713 behandelt (P3) | teilweise: Versatz behoben, Form bleibt Lücke | Ersatzschrift, Messung und Gründe oben; `selectedPrefixedLabelSits1dpLower` |
| AC4 Übrige Versätze (P4 bis P7) je versucht und nach D-O1 entschieden | erfüllt, alle vier behalten | `testFormRowToggleTopIs9`, `testThreeLineChromeParagraphIs65Tall`, `testSegmentedProgress…`, `compactOutlinedButtonIsLabelPlus34Wide`; Gate-Tabelle |
| AC5 Neu gemessen, AC1 (M4) ehrlich benannt | erfüllt | Tabelle der 24 Zeilen; iOS 0 von 12 grün |
| AC6 Toleranzen, Referenzen, `design/`, `fixtures/`, `scripts/`, sichtbare Texte unverändert | erfüllt | `git status` der Pfade leer; `ScreenCopy*` ohne Diff |
| AC7 Keine Regression | erfüllt | iOS nur die 68 Screen-Zeilen rot, Android 0 Fehler |
| AC8 R15, R20, VoiceOver, R13 unberührt und gelistet | erfüllt | Abschnitt „Bekannte Lücken“ |

### Abweichungen vom Plan

- **P3 / U+2713:** Der Auftrag wollte das ✓ „beheben“. Gemessen ist die Glyphenform nicht schließbar, ohne Text, Schrift-Asset oder erfundenes Bild anzufassen (D-O4); behoben ist nur der 1-dp-Versatz.
- **Testhelfer:** `ImageRenderer` zeichnet für `UIViewRepresentable` nur einen Platzhalter, und ein Fenster ohne Hintergrund verliert SwiftUI-Text. `MetricHelpers.swift` bekommt `renderHosted` (über SnapshotTesting) mit weißer Seite; die zwei iOS-Tests für L1 nutzen ihn. Tinte = deutlich nicht weißes Pixel.
- **L1-Test:** Konfiguration `.padded(v: 0)` statt `.minHeight(54)`, damit die zweite Zeile am unteren Rand der Zeile liegt; Textspaltenbreite 186,33 pt wie im Plan.
- **Android-L6-Test:** Der Test liegt in `ComponentMetricsSignOffTest.kt` (dort wird `SegmentedButtons` schon vermessen) und liest ein Bild; die Paparazzi-Regel der Klasse nutzt dazu einen mitschneidenden Handler statt `NoopSnapshotHandler`.
- **Erste L5-Messung verworfen:** Beim Rot-Test rutschte ein `sed` auch auf die Zeile des `FilledButton` (17 statt 16); die Messung (Σ +0,24) war dadurch falsch. Korrigiert, `FilledButton`-Test hält die 16 fest, L5 neu gemessen (Σ −0,053952).
- **Goldens iOS:** Neu aufgenommen wurden nur `GalleryDefectForm`, `GalleryInspectionElements` und `GalleryPlumbing` (hell und dunkel); die vier Dateien von `GalleryStatusInput` und `GalleryTiles` wurden zurückgesetzt (Drift auch auf der Baseline).
- **Commits:** keine; der Lauf lässt die Änderungen unversioniert.
