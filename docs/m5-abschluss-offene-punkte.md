# M5 Abschluss · Offene Punkte

Lauf vom 29.11.2026, Branch `feat/implement-m5-offene-punkte-md` (Basis `16b765a`). Arbeitet die offenen Lücken aus `docs/m5-offene-punkte.md` ab (R19, R11, R1 / AC1), misst alle Snapshots neu und hält fest, was bleibt. Toleranzen, Referenzbilder, `design/`, `fixtures/`, `scripts/`, `docs/milestones/`, sichtbare Texte und Galerie-Goldens sind unverändert.

## Baseline

Gemessen vor jeder Änderung; iOS auf einem sauberen Export von `16b765a` (Scratch, kein getrackter Pfad berührt), Android im Arbeitsbaum vor der ersten Änderung:

- Skripte und Backend: `(cd scripts && node --test test/)` 147 Tests, 147 grün; `(cd backend/appwrite && node --test test/)` 28 Tests, 28 grün; `gen-tokens --check`, `gen-icons --check`, `lint-hex` (sauber), `design-freeze --check` (276 Dateien) Exit 0.
- iOS: Gate-Lauf (`ScreenSnapshotTests` und `GallerySnapshotTests`) **zweimal**; `diff-report`: 0 grün, 68 rot, 0 fehlt; Σ `test.value` über 68 Zeilen = 66,429726 (M5: 15,593674); beide Galerie-Tests grün; kein Zeilenunterschied zwischen den zwei Läufen (`actualSha256` gleich), also keine instabile Zeile.
- Android: Gate-Lauf (`de.baupilot.snapshot.*`) einmal; `diff-report`: 68 grün, 0 rot, 0 fehlt (Σ `offByTwoPercent` 10,427119).
- Die Zahlen decken sich mit dem Plan (Abschnitt 2); keine Abweichung. Die 30 M2–M4-Zeilen je Plattform (9 M2/M3-Screens, 6 M4-Screens, hell und dunkel) stehen in `build/m5op/m2m4-rows.json`.

## Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| D-M1 | Jede Codeänderung ist ein **Hebel** und bleibt nur, wenn gegen Baseline und vorigen Stand (a) keine grüne Zeile rot wird, (b) bei den 30 M2–M4-Zeilen je Plattform kein iOS-`test.value` fällt (ε 1e-6) und kein Android-`offByTwoPercent` steigt, (c) alle anderen Zeilen höchstens 0,0005 (iOS) bzw. 0,005 (Android) schlechter werden, (d) Σ steigt (iOS) bzw. fällt (Android), (e) jedes geänderte Maß im Kommentar die Prototyp-Zeile nennt. | Der Nutzer machte „M2–M4 nicht schlechter“ zur ausdrücklichen Grenze. |
| D-M2 | R19 als **Opt-in** `paintsOnWholePoints` (Umgebungswert, Standard `false`), nur an den Wurzeln der M5-Screens gesetzt. Aus: jede Komponente behält ihre bisherige Modifier-Kette. Der Fluss bewegt sich nie, nur das Gemalte. | Probe: Standard-an verschlechtert M2–M4 und 48 Galerieprüfungen; Fluss runden war zweimal schlechter. |
| D-M3 | Text-Einrastformeln: SwiftUI-`Text` `.single`: Versatz = `T − px(ascent) − px(top + baseline − ascent)`, `T = floor(top + baseline + 0,5)`; `GreedyLabel` je Zeile `floor(B + 0,5) − B − 0,5 / scale`; Boxkanten oben und unten auf `floor(y + 0,5)`. Kein fester Versatz für allen Text. | Feste Verschiebung senkte `ElUebersicht` um 0,0048. |
| D-M4 | Unter dem Flag: ElVerteiler-Callout (`.block`, linksbündig) und RohbauMasse-Anweisung als `GreedyLabel` (exakter CSS-Zeilenabstand); übrige `.block`-Texte über `LineSnapModifier` (zeilenweise Bänder). | SwiftUI-Mehrzeiler haben keinen exakten Zeilenabstand. |
| D-M5 | Restversätze nur mit Prototyp-Zeile und Tintenzeilen-Befund; höchstens vier Gate-Läufe; Unerklärtes wird bekannte Lücke. | CLAUDE.md: Werte 1:1, nichts „verbessern“. |
| D-M6 | R11 ohne Produktionsänderung; iOS ist durch zwei bestehende Tests belegt, Android-Stepper und -PDF werden per Test festgeschrieben. Der Android-PDF-Button bleibt ohne `clickable` (Platzhalter ohne Aktion). | Eine Aktion an einem Platzhalter würde „ohne Aktion“ und seine Tests brechen. |
| D-M7 | Keine Änderung an Toleranz, Referenz, Schrift oder Render-Umgebung; R1 wird nur neu gemessen. | CLAUDE.md: Toleranzen nie lockern. |
| D-M8 / D-M9 | Keine neue Galerieseite, keine Neuaufnahme von Galerie-Goldens; jede Änderung eines Goldens wäre der Beleg, dass der Aus-Pfad nicht identisch ist. | Der Flag ist ein Modus bestehender Komponenten. |
| D-M10 | Dieser Bericht ist neu; `docs/m5-offene-punkte.md` bekommt nur Statuszeilen. | Konvention M8 D-P6 / M4 D-O10. |
| D-M11 | Reihenfolge: iOS L1, L2, dann die R11-Tests (nur Tests), dann Gesamtprüfung. | Zuordenbare Deltas. |

## Die Punkte

### R19 · iOS malt auf dem 1/3-pt-Raster, Chrome auf ganzen Punkten (L1, behalten)

Hebel L1 (`ios/Baupilot/DesignSystem/WholePoint.swift`, neu): Umgebungswert `paintsOnWholePoints` (Standard `false`), reine Hilfsfunktionen `WholePoint.delta`, `textOffset`, `labelLineOffset`, dazu `wholePointPaint` (`visualEffect`-Versatz aus dem globalen Rahmen), `WholePointFrame` (Hintergrund, Maske und Rahmen mit Ober- und Unterkante auf ganzen Punkten) und `LineSnapModifier` (Original bleibt für Layout und VoiceOver, bandmaskierte Kopien malen jede Zeile; die Kopien sind `accessibilityHidden`). Eingeschaltet nur an den Wurzeln von ElUebersicht, ElRaum, ElVerteiler, ElRauchmelder, RohbauMasse und `ProtocolTemplate` (Rohbau/Erd/Zimmerer). Berührte Komponenten: `InterTextModifier` (`.single`, `.block`/`.greedy`), `TopAlignedLabel` / `GreedyLabel` (`lineSnap`), `InfoCallout`, `StepRow`, `Card`, `StatusList`, `TextButtonFace`. Aus: jede Kette unverändert. Die RohbauMasse-Anweisung (`IosRohbauMasse.dc.html:32`) und der ElVerteiler-Callout (nur `.block`, linksbündig) sind unter dem Flag `GreedyLabel`.

Gemessen (iOS, gegen Baseline): Σ **+0,038162**, 16 Zeilen ändern ihren Bild-Hash (genau die M5-Zeilen), keine fällt, alle 52 übrigen Zeilen und beide Galerie-Tests unverändert (kein Golden angefasst). `positionShare`: Rohbau, Erdarbeiten, Zimmerer 0,10–0,16 → 0; ElVerteiler 0,42 → 0,23; ElRauchmelder 0,46 → 0,34; RohbauMasse 0,37 → 0,24; ElRaum 0,31 → 0,28.

### Restversätze (L2 behalten; L3–L5 nicht umgesetzt)

**L2 · Zeilenhöhe in Chrome-Einheiten (behalten).** Befund: In der Raumliste von ElRauchmelder (`IosElRauchmelder.dc.html:46`, `min-height: 46px`, 15-px-Text zentriert → Versatz 13,5) stehen Punkt und Status auf dem Pixel der Referenz, nur der Name 1 pt zu tief (Tintenzeilen 1483–1519 gegen 1480–1516 bei x 160–400, alle fünf Zeilen gleich). Ursache: Chrome rechnet im `LayoutUnit` (1/64 px) und schneidet gebrochene Zeilenhöhen ab (14 × 1,4 = 19,6 wird 19,59375; 13 × 1,4 = 18,2 wird 18,1875, Prototyp-Zeilen 25 und 37 derselben Datei); die Summe verschiebt den Halbpunkt-Fall. Hebel: unter dem Flag werden `.factor`-Zeilenboxen in `InterTextModifier` und `GreedyLabel` auf 1/64 abgeschnitten (`WholePoint.layoutUnit`). Gemessen gegen L1: Σ **+0,007050**; ElRauchmelder hell 0,977112 → 0,979630, dunkel 0,976288 → 0,978790; ElVerteiler hell 0,973068 → 0,974106, dunkel 0,971893 → 0,972885; nur diese vier Hashes ändern sich; keine Zeile fällt, M2–M4 und Galerie unverändert.

**L3 (ElRaum), L4 (RohbauMasse-Anweisung), L5 (ElVerteiler-Callout, Zeile 1): nicht kodiert.** Nach L1/L2 stimmen bei ElRaum alle Tintenläufe auf das Pixel (Lagenanteil 0,28 bleibt, ohne dass ein Lauf eine Zeile benennt), bei RohbauMasse liegt der Lauf bei 64 pt 1 px zu hoch (191–244 gegen 192–244) und der bei 113,7 pt 1 px zu kurz, bei ElVerteiler enden die Läufe bei 238 und 288 pt (Kartenunterkanten) 1 px (⅓ pt) zu tief. Für keinen dieser Reste ließ sich eine Prototyp-Zeile benennen, deren Maß der Swift-Code falsch ansetzt (D-M5); sie stehen unter „Bekannte Lücken“. Von vier erlaubten Gate-Läufen wurden zwei gebraucht (L1, L2).

### R11 · Touch-Ziele (kein Produktionscode)

| Ziel | Stand | Beleg |
|---|---|---|
| iOS Stepper | 40 × 40 Fläche, Trefferform `Rectangle().inset(by: -2)` = 44 × 44 | `testValueStepperIs48By150WithButtons40AndHitArea44`; `TouchTargetUITests` (leere Ausnahmeliste) |
| iOS PDF | 36 pt Fläche, Treffer −4 → 44 hoch (ohne Aktion, daher kein `Button`) | `testBannerDocumentButtonIs36TallWithA44HitArea`; `PlaceholderUITests.swift:216,221` |
| Android Stepper | 40 dp im Layout, `clickable` weitet die Treffer auf ≥ 48 dp (kein `minimumInteractiveComponentSize`, so schon M7 korrigiert) | neu: `ValueStepperTouchTargetTest.stepperButtonsAre40WithA48TouchTarget` |
| Android PDF | Platzhalter ohne Aktion: kein Klickziel; mit angehängter Aktion ≥ 48 dp Treffer bei 38 dp Layout (`clickable` steht vor `heightIn`/`padding`) | neu: `ProtocolDocumentButtonTouchTargetTest.withoutAnActionThereIsNoClickTarget`, `.withAnActionTheTouchTargetIs48AndTheLayoutStays38` |

R11 gilt als geschlossen; die Android-Tests sind Wächter (auf dem heutigen Code grün).

### R1 / AC1 · Neu gemessen

Alle 68 Zeilen je Plattform neu gemessen. **Android bleibt 16 von 16 (68 von 68) grün**, alle Hashes gleich der Baseline. **iOS bleibt 0 von 16 (0 von 68) grün**: bester M5-Wert 0,98038 (ElUebersicht hell), Lücke zu 0,995 mindestens 0,0146 auf jeder M5-Zeile; der Rest ist Glyphen-Raster (CoreText gegen Skia), im Code nicht behebbar. Es wurde keine neue grüne iOS-Zeile versprochen und keine erzielt.

## Messwerte der 16 M5-Snapshots (vorher = Baseline `16b765a`, nachher = Endlauf)

| # | Screen | Modus | iOS vorher → nachher (≥ 0,995) | iOS Diff % | iOS `positionShare` | Android `offByTwoPercent` (≤ 0,5) | Android Diff % |
|---|---|---|---|---|---|---|---|
| 1 | Elektro – Übersicht | hell | 0,97997 → 0,98038 rot | 2,7643 → 2,7301 | 0,00 → 0,00 | 0,0939 → 0,0939 grün | 1,7384 |
| 2 | Elektro – Übersicht | dunkel | 0,97891 → 0,97931 rot | 2,7953 → 2,7615 | 0,00 → 0,00 | 0,0661 → 0,0661 grün | 1,7383 |
| 3 | Elektro – Raum | hell | 0,97350 → 0,97522 rot | 3,3469 → 3,2448 | 0,30 → 0,28 | 0,2161 → 0,2161 grün | 2,1593 |
| 4 | Elektro – Raum | dunkel | 0,97166 → 0,97319 rot | 3,3709 → 3,2685 | 0,31 → 0,27 | 0,1835 → 0,1835 grün | 2,1548 |
| 5 | Elektro – Verteiler | hell | 0,96835 → 0,97411 rot | 3,8661 → 3,3121 | 0,42 → 0,20 | 0,1785 → 0,1785 grün | 2,0452 |
| 6 | Elektro – Verteiler | dunkel | 0,96585 → 0,97289 rot | 3,8859 → 3,3337 | 0,41 → 0,19 | 0,1492 → 0,1492 grün | 2,0288 |
| 7 | Elektro – Rauchmelder | hell | 0,97559 → 0,97963 rot | 2,9782 → 2,5962 | 0,46 → 0,21 | 0,1631 → 0,1631 grün | 1,6168 |
| 8 | Elektro – Rauchmelder | dunkel | 0,97469 → 0,97879 rot | 2,9777 → 2,5905 | 0,45 → 0,22 | 0,1228 → 0,1228 grün | 1,6055 |
| 9 | Rohbau – Maße & Lot | hell | 0,97571 → 0,97836 rot | 3,0465 → 2,7550 | 0,37 → 0,24 | 0,1015 → 0,1015 grün | 1,4721 |
| 10 | Rohbau – Maße & Lot | dunkel | 0,97327 → 0,97656 rot | 3,0609 → 2,7714 | 0,35 → 0,23 | 0,0810 → 0,0810 grün | 1,4606 |
| 11 | Rohbau | hell | 0,97575 → 0,97830 rot | 2,9846 → 2,7794 | 0,12 → 0,00 | 0,1785 → 0,1785 grün | 2,0017 |
| 12 | Rohbau | dunkel | 0,97514 → 0,97766 rot | 3,0063 → 2,8024 | 0,13 → 0,00 | 0,1438 → 0,1438 grün | 1,9853 |
| 13 | Erdarbeiten | hell | 0,97516 → 0,97787 rot | 3,0372 → 2,8202 | 0,15 → 0,00 | 0,2181 → 0,2181 grün | 2,0819 |
| 14 | Erdarbeiten | dunkel | 0,97435 → 0,97707 rot | 3,0576 → 2,8417 | 0,16 → 0,00 | 0,1788 → 0,1788 grün | 2,0744 |
| 15 | Zimmerer | hell | 0,97841 → 0,98032 rot | 2,7035 → 2,5533 | 0,10 → 0,00 | 0,1865 → 0,1865 grün | 1,8944 |
| 16 | Zimmerer | dunkel | 0,97737 → 0,97923 rot | 2,7206 → 2,5718 | 0,11 → 0,00 | 0,1493 → 0,1493 grün | 1,8866 |

**Stand AC1 (M5):** Android 16 von 16 grün (68 von 68), iOS 0 von 16 grün (0 von 68). AC1 ist für iOS weiterhin nicht erfüllt; kein Toleranzwert wurde geändert, keine Referenz neu aufgenommen. M5-Σ iOS 15,593674 → 15,647019.

### Hebel-Gate (D-M1), nur geänderte Zeilen, gegen den jeweils vorigen behaltenen Stand

| Hebel | Plattform | Σ-Delta | Zeilen | grün vorher → nachher | schlechteste Einzelzeile | M2–M4 | Gate |
|---|---|---|---|---|---|---|---|
| L1 | iOS | +0,038162 | 16 M5-Zeilen: +0,0004 bis +0,0060 | 0 → 0 | +0,000397 (keine fällt) | unverändert | behalten |
| L2 | iOS | +0,007050 | ElRauchmelder (+0,0025), ElVerteiler (+0,0010), je hell und dunkel | 0 → 0 | +0,000992 (keine fällt) | unverändert | behalten |
| L2b (Zeilenraster, Review M1) | iOS | +0,008133 | RohbauMasse, ElRaum, ElVerteiler, ElRauchmelder, je hell und dunkel | 0 → 0 | −0,000092 (ElRauchmelder hell, bleibt über Baseline) | unverändert | behalten |
| Endlauf gegen Baseline | iOS | +0,053345 | 16 Zeilen (8 Screens) | 0 → 0 | +0,000397 | 0 Zeilen geändert | — |
| Endlauf gegen Baseline | Android | ±0,000000 | 0 Zeilen | 68 → 68 | 0 | 0 Zeilen geändert | — |

Keine Zeile wechselte ihren Status; alle anderen Zeilen haben unveränderte Bild-Hashes.

## Bekannte Lücken

- **R1 (Glyphen-Raster):** iOS bleibt 0 von 68 grün (M5: 0,967 bis 0,980 gegen 0,995; kleinste Lücke 0,0146). Nicht im Code behebbar.
- **Unerklärte Restversätze iOS (kein Hebel, D-M5):** ElRaum (Lagenanteil 0,28, kein einzelner Tintenlauf benennbar); RohbauMasse: Lauf bei 64 pt 1 px zu hoch, Lauf bei 113,7 pt 1 px zu kurz; ElVerteiler: Kartenunterkanten bei 238 und 288 pt 1 px (⅓ pt) zu tief; ElRauchmelder: Raumliste ab 493 pt 1 px zu hoch.
- **Malen beim Scrollen:** `wholePointPaint` und `WholePointFrame` rechnen aus dem globalen Rahmen und können beim Scrollen um ≤ ⅔ pt flackern (kosmetisch, in Ruhe auf ganzen Punkten); `TopAlignedLabel.lineSnap` gilt zum Zeichenzeitpunkt und ist bis zum nächsten Neuzeichnen veraltet. `LineSnapModifier` zeichnet jeden umbrochenen Text (N+1)-mal und jeder `WholePointFrame` ist ein `GeometryReader` auf dem globalen Rahmen, den SwiftUI bei jedem Scroll-Bild neu auswertet; für sechs Screens vertretbar, bei mehr Screens messen.
- **`LineSnapModifier`:** zeichnet den Text mehrfach (Original unsichtbar, eine maskierte Kopie je Zeile); die Kopien sind für VoiceOver verborgen, das Original bleibt das Bedienhilfen-Element.
- **Zeilenabstand der Einrastung:** In einem Vierzeilen-Test liegen die Zeilen 2 und 3 nach dem zeilenweisen Einrasten nicht alle auf Chromes ganzen Punkten (UIKit rastet jede Zeile selbst); gemessen und gebucht wird der Gate-Wert, nicht das Modell.
- **M6-Screens nicht eingeschaltet:** M6 R17 hat dieselbe Ursache, wird dort berichtet; das Einschalten von `paintsOnWholePoints` für M6 ist Folgearbeit.
- **Nicht angefasst:** R6, R8, R14, R15 (wie im M5-Bericht), das Android-U+2713-Glyph.

## Befehle

```
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
export ANDROID_HOME=$HOME/Library/Android/sdk
(cd ios && xcodegen generate)
xcodebuild test -project ios/Baupilot.xcodeproj -scheme Baupilot -destination 'platform=iOS Simulator,name=iPhone 15' -derivedDataPath <scratch>/dd -only-testing:BaupilotTests/ScreenSnapshotTests -only-testing:BaupilotTests/GallerySnapshotTests
scripts/diff-report --all --platform ios --out build/m5op/ios/<label>
(cd android && ./gradlew --offline --continue :app:testDebugUnitTest --tests 'de.baupilot.snapshot.*')
scripts/diff-report --all --platform android --out build/m5op/android/<label>
```

Hinweise: Mehrere `-only-testing:`-Flags als getrennte Wörter übergeben. Immer nur einen Gradle-Lauf zugleich. `scripts/diff-report --all` liest immer `build/snapshots/<plattform>/`; direkt nach dem jeweiligen Testlauf ausführen. Baselines und Hebel-Summaries liegen unter `build/m5op/<plattform>/<label>/` (git-ignoriert).

## Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd scripts && node --test test/)` | 147 Tests, 147 grün |
| `(cd backend/appwrite && node --test test/)` | 28 Tests, 28 grün |
| `gen-tokens --check`, `gen-icons --check`, `lint-hex`, `design-freeze --check` | alle Exit 0 (`lint-hex: sauber`, 276 Dateien) |
| iOS `-only-testing:BaupilotTests` | 878 Tests, 68 Fehler = genau die 68 `ScreenSnapshotTests`, 0 unerwartet; alle Galerie-Tests grün |
| iOS `-only-testing:BaupilotUITests` (inklusive `EarlyTradesUITests`, `AccessibilityAuditUITests.testAuditAllScreens`, `TouchTargetUITests`, `PlaceholderUITests`, Große-Schrift-Tests) | 102 Tests, 0 Fehler |
| iOS `xcodebuild build -configuration Release -destination 'generic/platform=iOS Simulator'` | `BUILD SUCCEEDED` |
| `scripts/diff-report --all --platform ios` | 0 grün, 68 rot, 0 fehlt |
| Android `:app:testDebugUnitTest :app:compileReleaseKotlin` | `BUILD SUCCESSFUL in 22m 11s`: 980 Tests, 0 Fehler; Release-Kompilierung grün |
| `scripts/diff-report --all --platform android` | `android: 68 grün, 0 rot, 0 fehlt` |
| Neue Tests | iOS (`ComponentMetricsEarlyTradesTests`): `testWholePointDeltaRoundsHalfUpLikeChrome`, `testTextOffsetIsZeroWhenTheBaselineAlreadySitsOnAWholePoint`, `testTextOffsetMovesAThirdPointBaselineOntoTheWholePoint`, `testLabelLineOffsetAimsHalfADevicePixelAboveTheWholePoint`, `testWarnCalloutIsPainted63TallWhenOptedIn` (190 → 189 Zeilen), `testGreedyLabelLinePitchIsWholePointsWhenOptedIn`, `testLayoutUnitTruncatesFractionalLineHeightsToSixtyFourths`, `testBlockTextHeightFollowsLayoutUnitsOnlyWhenOptedIn`; iOS-UI-Wächter `testProtocolBannersKeepTitleAndTextLabels`, `testRohbauMasseInstructionAndElVerteilerCalloutStayReadable`; Android-Wächter `ValueStepperTouchTargetTest`, `ProtocolDocumentButtonTouchTargetTest` (2 Tests) |
| `git status --porcelain -- design fixtures scripts docs/milestones CLAUDE.md README.md`; Toleranz-Dateien; Galerie-Goldens | leer |

### Abnahme

| Kriterium | Stand | Beleg |
|---|---|---|
| AC1 R19: Lage-Versatz auf den M5-Screens verringert | erfüllt (teilweise: Reste bleiben) | `positionShare` und Werte oben; Warnbox 63 pt (`testWarnCalloutIsPainted63TallWhenOptedIn`) |
| AC2 Restversätze versucht, behalten oder als Lücke mit Position | erfüllt | L2 behalten, L3–L5 mit Positionen unter „Bekannte Lücken“ |
| AC3 R11 je Ziel ein Zustand, testgestützt, ohne Layoutänderung | erfüllt | Tabelle R11 |
| AC4 M2–M4 nicht schlechter, keine grüne Zeile rot | erfüllt | Gate-Tabelle: 0 M2–M4-Zeilen geändert |
| AC5 Alle 68 Zeilen je Plattform neu gemessen, Reds benannt | erfüllt | Tabelle der 16 Zeilen; iOS 0 von 16 grün |
| AC6 Toleranzen, Referenzen, `design/`, `fixtures/`, `scripts/`, Texte, Goldens unverändert; Text bleibt zugänglich | erfüllt | leere `git status`-Pfade; UI-Wächter |
| AC7 Bericht und Statuszeilen | erfüllt | diese Datei; `docs/m5-offene-punkte.md` |

### Abweichungen vom Plan

- **iOS-Baseline** lief auf einem sauberen Export von `16b765a` im Scratch statt im Arbeitsbaum (der Baum wurde parallel geändert); die Werte decken sich mit dem Plan.
- **Reihenfolge Test/Code:** Die iOS-Tests für L1 wurden nach dem Hebel geschrieben (der Plan hatte die Probe schon gemessen); „rot zuerst“ wurde für sie nicht gesehen.
- **`GreedyLabel`-Zeilenraster (Review-Zyklus 1, M1):** Der Plan verlangte „alle Abstände Vielfache von 3 px“ aus dem Modell `Grundlinie_i = oben + i·Box + gezeichnet`. Gemessen (erste Fassung) lagen die Tintenunterkanten mit Flag bei 48, 115, 177, 243 px gegen 48, 114, 179, 244 ohne (Chrome: 48, 114, 180, 243): UIKit rastet jede Zeile selbst (`round((Grundlinie + i·Box)·scale)/scale − Anhebung`, dann Aufrunden auf das Pixel) und verschiebt eine Zeichnung nur um ganze Geräte-Pixel (Gleichverschiebungen in 1/12-pt-Schritten gemessen: Versatz wird gerundet, Halbe weg von null); der Halbpunkt-Fall 59,5 pt kippte zudem durch Fließkomma. `WholePoint.labelLineOffset` rechnet jetzt je Zeile den ganzen Pixel-Schritt von UIKits gerasterter Zeile zu Chromes Zielpunkt (Ziel in 1/64 pt gerundet, danach `floor(+0,5)`) und liefert nie einen Bruchteil auf einer Rundungskante. Der Test hält alle vier Zeilen fest (Flag: 48, 114, 180, 243; ohne: 48, 114, 179, 244) und die Hilfsfunktion in zwei Einheitstests (ganze Pixel-Schritte; exakte Hälfte trotz Fließkomma-Rauschen). Gate-Wert neu gemessen: Σ gegen Baseline +0,053345 (zuvor +0,045212), 16 Zeilen ändern den Hash, keine fällt, M2–M4 und Galerie unverändert; gegen den vorigen Stand: RohbauMasse hell/dunkel +0,0016, ElRaum +0,0023, ElVerteiler +0,0003, ElRauchmelder −0,0001 (bleibt über Baseline).
- **Bedienhilfen:** Der erste UI-Lauf zeigte, was der Plan als Risiko nannte: `LineSnapModifier` blendet das Original mit `opacity(0)` aus, und ein Element mit Deckkraft 0 verlässt den Zugänglichkeitsbaum (`protocol.banner` und `measure.result` ohne Beschriftung, `testAuditAllScreens` und zwei `EarlyTradesUITests` rot). Behoben mit dem Plan-Rückfall `.accessibilityRepresentation { content }`; danach alle UI-Tests grün und die Snapshot-Hashes unverändert.
- **Maske in `Card`:** `lint-hex` meldete `Color.black` (named-color); die Maske nutzt jetzt `Tokens.surface.color` (nur die Deckkraft zählt; Hashes unverändert).
- **L2** ist anders als geplant kein Einzel-Maß einer Prototyp-Zeile, sondern die LayoutUnit-Abschneidung gebrochener Zeilenhöhen unter dem Flag (Prototyp-Zeilen 25 und 37 von `IosElRauchmelder.dc.html` als Beleg); sie ersetzt L2–L5 des Plans, die einzeln nicht begründbar waren.
- **`.single where grown`** (Review m1): nutzt wieder die unabgeschnittene Zeilenbox (`unitBox`); die LayoutUnit-Abschneidung gilt nur für die Standardgröße unter dem Flag. `.multi` bleibt abgeschnitten, weil Chrome auch dort mit LayoutUnit rechnet.
- **Commits:** keine; der Lauf lässt die Änderungen unversioniert.
