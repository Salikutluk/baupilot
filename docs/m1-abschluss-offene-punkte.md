# M1 Abschluss · Offene Punkte

Lauf `fd114f13` vom 29.11.2026, Branch `feat/implement-the-plan-fd114f13` (Basis `fc2e853`, M0–M8 gemergt). Schließt die vier M1-Punkte aus `docs/m1-offene-punkte.md`, die der Nutzer gewählt hat: §2 zurückgestellte Komponenten (D13), §3 Touch-Ziele (D14, R11), §4 Schatten auf API 26–27 (D12, R10) und §5 Rendering lokal gegen CI (R1). Lokale `xcodebuild`- und Gradle-Läufe waren erlaubt; Goldens werden nur neu aufgenommen, wo die Belege es verlangen (Ergebnis: nirgends).

Nicht Teil des Laufs: die 68 roten iOS-`ScreenSnapshotTests` (Glyphenraster R1/R17, Inter-Hypothese), Push, Tag-Push, das Beobachten von CI nach dem Fix (Operator-Schritt 2), M8-R-Punkte, `design/`, Toleranzen.

## Baseline (Step 0, vor jeder Quelländerung)

| Messung | Ergebnis |
|---|---|
| `(cd scripts && node --test test/)` und `(cd scripts && node --test)`, Node v26.11.1 | beide 147 Tests, 147 grün (I6: gleiche Menge) |
| iOS `ScreenSnapshotTests` + `GallerySnapshotTests` (`xcodebuild test`, iPhone 15, iOS 26.2) | Exit 65; 70 Tests, 68 Fehler (alle Screens), Galerie 2 von 2 grün |
| iOS `TouchTargetUITests` | Exit 0, 1 Test grün (360 s) |
| Android `:app:testDebugUnitTest --tests 'de.baupilot.snapshot.*'` | Exit 0, `BUILD SUCCESSFUL in 13m 30s` (der erste Versuch wurde vom Zeitlimit des Hintergrundlaufs nach 10 min abgebrochen und mit längerem Limit neu gestartet) |

Rohe Galerieabweichung lokal (`scripts/diff-report`, Kandidaten gegen `ios/BaupilotTests/Snapshots/Goldens`, gleiche Form wie `ci.yml`): 56 von 60 Dateien `0 px (0 %)`. Die übrigen vier:

| Seite | lokal | CI (Läufe 45895403039, 45899565638) |
|---|---|---|
| `GalleryStatusInput_dark` | 14794 px (0,4994 %) | 1,4235 % |
| `GalleryStatusInput_light` | 14901 px (0,503 %) | 1,3045 % |
| `GalleryTiles_dark` | 13487 px (0,4553 %) | nicht gelistet |
| `GalleryTiles_light` | 13404 px (0,4525 %) | nicht gelistet |

Die lokalen Seiten `GalleryDocuments_*` und `GalleryInspectionStep_*` sind 0 px; in CI waren es 3,3888 % / 3,0671 % und 0,635 %. Alle liegen unter `perceptualPrecision` und bestehen.

Die Baseline entspricht §2 des Plans (Galerie grün, 68 Screens rot).

## Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| D-A1 | Kein Golden wird neu aufgenommen (iOS und Android). | Galerie-Goldens sind lokal und auf CI-arm64 grün; die 68 roten Screens stimmen auf beiden überein, sind also keine Drift. Die CI-Artefakte sind abgelaufen. Jede Änderung muss pixelneutral sein; ein geänderter Pixel ist ein Fehler. |
| D-A2 | CI und `scripts/package.json` rufen `node --test` ohne Argument auf; Node bleibt in CI bei 24. | Belegt durch die beiden Läufe auf dem Runner. Node 26 festzulegen würde mehr ändern; `OS=26.2` zu pinnen ist unnötig (beide Ziele waren schon 26.2). |
| D-A3 | `cssShadow(…, sdkInt: Int = Build.VERSION.SDK_INT)`: unter 28 wird dieselbe Schattenfarbe in eine Offscreen-ARGB_8888-Bitmap gezeichnet und die Bitmap gezeichnet. | Ein Software-Canvas kennt `setShadowLayer` auf jeder API-Stufe, `drawBitmap` ist überall beschleunigt. Vorbild für den Parameter: `shouldRequestNotifications(…, sdk: Int, …)`. |
| D-A4 | Android-Checkbox: verworfen. | Kein Prototyp-Board braucht eine (`type="checkbox"`/`role="checkbox"` kommt in `And*.dc.html` nicht vor). |
| D-A5 | `TabScreenScaffold`: kein Galerie-Eintrag. | Vollbild-Rahmen; jeder Tab-Root-Screen-Snapshot deckt ihn ab; eine Galerieseite würde die 844-dp-Seitenwache sprengen. |
| D-A6 | „Status-Kachel-Raster“ (iOS) = die `CountTile`-Reihe (`SignOffScreen.swift:21-23`, IosAbnSignatur:30). | Einziges Kachelraster; die Komponente ist `CountTile`, das Layout der Reihe bleibt Screen-Code. |
| D-A7 | `SegmentedControl.hitShape(for:)` ist `MinimumHitShape()`. | Wächst nur in der Höhe (34/36 → 44), nicht seitlich. |
| D-A8 | Android `SectionHeader(…, titleTestTag: String? = null)`, am Titeltext aller drei Stile. | Spiegelt iOS `SectionHeader(identifier:)`; hält `flatness.count` am Textknoten, den `LaterTradesUiTest` liest. |
| D-A9 | Android `ObjectCheckRow`: Clip nur dann zu reiner Zeichen-Clip-Variante, wenn `verdictCellFiresInBand` rot ist. | Der Test war **grün** (siehe unten); `ObjectCheckRow.kt` bleibt unverändert. |
| D-A10 | Gerätechecks bleiben Operator-Schritte: #18, #19 und neu #21 (Schatten API 26/27). | Kein API-26/27-Image, kein `sdkmanager`, kein Gerät. Ersatz: iOS-26.2-Simulator und Robolectrics echtes Hit-Testing. |
| D-A11 | Ein neuer Bericht (dieser); ältere Berichte bekommen nur Statuszeilen. | Vorbild D-P6. |

## D13 · zurückgestellte Komponenten (17 Punkte)

| Plattform | Punkt | Status | Beleg | Galerie-Golden |
|---|---|---|---|---|
| iOS | Abschnittskopf (20/700 und 13/600 +0,4) | vorhanden | `SectionHeader.swift:4` | `GalleryPagesInspectionElements.swift:39`, `GalleryPagesOverview.swift:8` |
| iOS | Detailtitel | vorhanden | `DetailTitle.swift:4` | `GalleryPagesEarlyTrades.swift:207` |
| iOS | Formularfeld, Textbereich | vorhanden | `FormField.swift:4`, `TextAreaField.swift:5` | `GalleryPagesForms.swift:11`, `GalleryPagesDefectForm.swift:18` |
| iOS | Zahlen-Stepper | vorhanden | `ValueStepper.swift:6` | `GalleryPagesEarlyTrades.swift:49` |
| iOS | Avatar | vorhanden | `Avatar.swift:4` | `GalleryPagesSettings.swift:11` |
| iOS | Status-Kachel-Raster | vorhanden als `CountTile` (D-A6) | `StatTile.swift:4`; Reihe in `SignOffScreen.swift:21-23` | `GalleryPagesTiles.swift:24` |
| iOS | Segmentierter Fortschritt | vorhanden | `SegmentedProgress.swift:6` | `GalleryPagesInspectionElements.swift:20` |
| iOS | Invertiertes Mangel-Paar | vorhanden: `DefectButton(style: .filled)` + `NeutralOutlineButton` | `FlBadScreen.swift:53-57` | `GalleryPage.swift:298-304` |
| Android | Outlined Textfeld | vorhanden | `TextField.kt:45` (`BaupilotOutlinedTextField`) | `GalleryPagesForms.kt:28` |
| Android | Stepper-Pille | vorhanden | `ValueStepper.kt:44` | `GalleryPage.kt:195` |
| Android | Tab-Leiste | vorhanden | `TabRow.kt:43` (`BaupilotTabRow`) | `GalleryPagesTrade.kt:51` |
| Android | Segmentierte Buttons | vorhanden | `SegmentedButtons.kt:36` | `GalleryPagesDefectForm.kt:28` |
| Android | Banner | vorhanden | `AlertBanner.kt:28` | `GalleryPagesEarlyTrades.kt:98` |
| Android | Checkbox | **verworfen** (D-A4) | – | – |
| Android | Tonaler Button | vorhanden | `Buttons.kt:212` | `GalleryPagesForms.kt:60` |
| Android | Abschnittsköpfe | vorhanden, jetzt auch an den zwei Inline-Stellen genutzt | `SectionHeader.kt:40` | `GalleryPagesOverview.kt:20` |
| Android | Screen-Gerüst | vorhanden; Galerie-Eintrag **bewusst nicht** (D-A5); Profil nutzt es jetzt | `ScreenScaffold.kt:29` (`TabScreenScaffold`), `:69` (`DetailScreenScaffold`) | durch die Tab-Root-Screen-Snapshots |

Vier Stellen zeichneten eine DS-Komponente noch inline; alle nutzen sie jetzt (pixelneutral, siehe Integration):

| Stelle | Vorher | Jetzt |
|---|---|---|
| iOS `GewerkScreen.swift` (`steps`) | `Text(…).interText(20, .bold)` + `.isHeader` | `SectionHeader(model.stepsHeading, style: .title())` |
| Android `RohbauMasseScreen.kt` (`measuredHeading`) | `BaupilotText(14.sp, 500, Tokens.primary)` | `SectionHeader(…, SectionHeaderStyle.Compact())` |
| Android `EsEbenheitScreen.kt` (`MeasuredSection`) | dasselbe mit `testTag("flatness.count")` | `SectionHeader(…, Compact(), titleTestTag = "flatness.count")` |
| Android `ProfileScreen.kt` | von Hand gebautes `Box` + `Column` + Scroll-Spalte (das `Box` hatte kein weiteres Kind) | `TabScreenScaffold(topBar = …, spacing = 0.dp, contentPadding = PaddingValues(0.dp), modifier = Modifier.testTag("screen.profile"))` |

Ein Test, der „Screens nutzen DS-Komponenten“ erzwingt, gibt es weiter nicht (siehe Bekannte Lücken).

## Touch-Ziele (D14, R11)

Die M7-Tests messen **gemeldete** Frames. Die neuen Tests tippen und prüfen eine Zustandsänderung. Gefundene Fehler hinter grünen Frame-Tests (alle pixelneutral behoben):

**iOS** (`ios/BaupilotUITests/TouchBandUITests.swift`, iPhone 15 / iOS 26.2; der Rot-Lauf vor den Fixes wurde beobachtet):

| Test | vor dem Fix | Fix | danach |
|---|---|---|---|
| `testObjectCheckRowCornerTapRecords` (SanBad ✕, Tipp 5,3 pt von beiden Kanten) | **rot**: kein Mangel-Eintrag im `probe.log` | `ObjectCheckRow.markButton`: `.contentShape(shape)` | grün |
| `testSegmentEdgeTapSelectsOwnSegment` (AbnGewerke, 2 pt innerhalb der rechten Kante von Segment 0) | **rot**: der Tipp wählte das Nachbarsegment (Ansicht wechselte zu „defects“) | `SegmentedControl.hitShape(for:)` → `MinimumHitShape()` (D-A7) | grün |
| `testSegmentBandTapSelects` (3 pt über der gezeichneten Oberkante) | grün | – | grün |
| `testFilterChipBandTapSelects` (Dokumente, 2 pt über der gezeichneten Chip-Oberkante) | **rot**: der `ScrollView` verwarf den Tipp im Band | `FilterChips`: `.padding(.vertical, 4)` im `ScrollView`, `.padding(.vertical, -4)` außen | grün |
| `testToggleBandTapSwitches` (Profil, 3 pt über dem 31 pt hohen Track) | grün | – | grün |
| `testStepperBandTapChangesValue` (RohbauMasse, „+“ 1 pt über der 40-pt-Kante) | grün | – | grün |
| `ComponentMetricsStatusInputTests.testSegmentHitShapeGrowsOnlyHeight` (ersetzt `testSegmentedControlCompactHitShapeIs44`) | **rot** (Breite 90 statt 80 bei compact, 88 statt 80 bei medium) | wie oben | grün |

Zusätzlich: `PillButton` (Outline-Stil) bekam `.contentShape(shape)` (latent, die Aktion ist heute nil; pixelneutral durch die Galerie-Goldens belegt, kein Tap-Test nötig).

Der Test der Segmentkante benutzt, anders als der Plan („ein nicht erstes Segment ist gewählt“), die feste Auswahl 0 von AbnGewerke und prüft stattdessen, dass die Ansicht `trades` bleibt; der Fehlerfall wechselt sichtbar zu `defects`.

**Android** (`TouchBandTapTest`, Robolectric, echtes `AndroidComposeView`-Hit-Testing; Tipp 1 px innerhalb des Bandes `(48 dp − gezeichnet) / 2`): alle 10 Fälle grün, darunter `filterChipIgnoresTapBeyondBand` (Tipp 2 dp jenseits des Bandes zählt 0, der Test unterscheidet also) und `segmentBandResolvesToTappedSegment`. **`verdictCellFiresInBand` war entgegen der Planannahme nicht rot**: der Zeilen-`clip` beschneidet das Band des 40-dp-`VerdictCell` im Hit-Test nicht. Folge: `ObjectCheckRow.kt` bleibt unverändert (D-A9), keine bekannte Lücke.

## Schatten auf API 26–27 (D12, R10)

- **Rückfall:** `CssShadow.kt`. Unter API 28 (`cssShadowNeedsBitmap`) zeichnet `drawWithCache` den identischen Schattenpaint einmal je Größe, Dichte, Layoutrichtung, Form und aufgelöster Farbe in eine ARGB_8888-Bitmap (Rand `ceil(3σ) + 1` plus Versatz, `cssShadowBitmapBounds`; leere Größe zeichnet nichts) und `onDrawBehind` die Bitmap. Ab API 28 ist der Pfad derselbe wie vorher (gleicher Paint, gleicher Pfad, gleicher Radius).
- **Aufrufer:** zwei, nicht nur der FAB: `ExtendedFab.kt:52` (0 3 8) und `DocumentPreview.kt:96` (0 4 14); beide erben den Rückfall.
- **Tests:** `CssShadowTest` (4: `needsBitmapBelow28`, `radiusMatchesM1Derivation`, `bitmapBoundsPadAndOffset`, `bitmapBoundsNullForEmptySize`) und `CssShadowFallbackRenderTest.fallbackMatchesShadowLayer`: 411 × 168 px Box, r16, `0 3 8`, einmal `sdkInt = 26`, einmal Standard (36): gleiche Größe, **maximale Kanalabweichung 0** (Grenze 1), und der Rückfall-Frame unterscheidet sich vom Frame ohne Schatten.
- **Messung der Abbildung** (`scripts/test/android-shadow.test.mjs`, 3 Tests, keine festen Koordinaten, Füllung über den Tokenwert aus `Tokens.kt`):
  - FAB-Halo, `Home_<modus>.png` gegen `GalleryButtons_<modus>.png` (Füllung 411 × 168 px, Ring 24 px links, oben, unten): **hell 0 von 24912, dunkel 0 von 24912** Pixeln weichen ab.
  - DocumentPreview-Alpha `1 − c/bg`, `DokViewer_light.png` gegen `GalleryDocuments_light.png`, Spalte unter der Seite, 54 vergleichbare Zeilen (dann beginnt im Referenzbild das nächste Element): **max. |Δα| = 0,0039** (Grenze 0,005). Die Planzahl 0,003 war die der Recherche; der echte Wert ist 0,0039.
- **Offen:** das Aussehen auf API 26/27 selbst, Speicher der Bitmap (FAB etwa 0,5 MB, DocumentPreview etwa 3,9 MB, einmal je Größe und Thema) → Operator-Schritt 21.

## R1 · lokal gegen CI

- **Warum CI in etwa 10 s rot war:** `.github/workflows/ci.yml` rief `cd scripts && node --test test/` auf. Node 24 auf dem Runner meldet `Cannot find module '…/scripts/test'` (Lauf 46245621164, `--log-failed`); `ios` und `android` wurden übersprungen, in allen 40 Läufen. Node 26 lokal nimmt ein Verzeichnis an.
- **Fix:** `node --test` ohne Argument in `ci.yml`, `scripts/package.json` und `README.md` (zwei Stellen). Der neue Test `node --test gets no directory argument` in `scripts/test/repo-hygiene.test.mjs` war vorher auf allen drei Dateien rot (4 Treffer: `ci.yml:19`, `scripts/package.json:1`, `README.md:36` und `:246`) und ist grün. `node --test` und `node --test test/` laufen lokal dieselben 147 Tests.
- **Belege für R1:** zwei CI-Läufe, die den iOS-Job erreichten: 45895403039 und 45899565638, Branch `claude/project-thread-7n1rbe`, Commit `7e2210b`, `macos-15-arm64` 20261123, Xcode 26.3, iPhone 15 auf iOS 26.2 (beide Ziele waren schon 26.2). Galerie 2 von 2 grün; Screens 68 von 68 rot mit Werten, die dem lokalen M7-Stand bis 1,5e-5 entsprechen, also keine Architektur-Drift. Rohe CI-Galerieabweichung: `GalleryDocuments_dark` 100390 px (3,3888 %), `_light` 3,0671 %, `GalleryStatusInput_dark` 1,4235 %, `_light` 1,3045 %, `GalleryInspectionStep_*` 0,635 %; alle bestehen auf `perceptualPrecision`. Lokale Vergleichswerte: Tabelle in der Baseline. Die Artefakte der beiden Läufe sind abgelaufen (`retention-days: 1`); die Logs bleiben.
- **Warum kein Re-Record (D-A1):** es gibt nichts zu übernehmen (Artefakte weg), die Galerie ist beidseitig grün, und die roten Screens sind kein Driftbefund.
- **Herkunft der CI-Zahlen:** Lauf-IDs, Image, Xcode und die rohen CI-Werte stammen aus den Logs der beiden Läufe, wie sie der Plan festhält; dieser Lauf hat GitHub nicht erneut abgefragt.

## Integration (Step 8)

Kandidaten nach den Änderungen gegen die Kandidaten vor den Änderungen (`scripts/diff-report … --actual-dir <nach> --reference-dir <vor>`):

| Satz | Ergebnis |
|---|---|
| iOS Screens (68), gleicher Testsatz wie die Baseline (`ScreenSnapshotTests` + `GallerySnapshotTests`) | 68 von 68 `0 px (0 %)`; Fehleranzahl 68, gleiche Werte (I7) |
| iOS Galerie (60) | 60 von 60 `0 px (0 %)` |
| Android Screens (68) und Galerie (alle) | `0 px (0 %)` |

Beim Gesamtlauf `-only-testing:BaupilotTests` wich `FlUebersicht_light` um 8938 px (0,3017 %) von der Baseline ab. Das ist die dokumentierte reihenfolgeabhängige Verschiebung (`docs/m7-ios-offene-punkte.md`, „FlUebersicht_light“); ein Lauf mit dem Testsatz der Baseline ergab 0 px. Die geänderten Komponenten kommen in `FlUebersicht` nicht vor.

## Befehle und Ergebnisse (Verifikation)

```
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
export ANDROID_HOME=$HOME/Library/Android/sdk
```

| # | Befehl | Exit | Ergebnis |
|---|---|---|---|
| 1 | `(cd scripts && node --test)` | 0 | 151 Tests, 151 grün (147 + 1 `repo-hygiene` + 3 `android-shadow`) |
| 2 | `scripts/gen-tokens --check`, `gen-icons --check`, `lint-hex`, `design-freeze --check` | 0 / 0 / 0 / 0 | `lint-hex: sauber` (ein Fund in meinem Renderttest, `Color.White`, vorher behoben); `design/ matches scripts/design-v1.sha256 (276 files)` |
| 3 | `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest --tests '*CssShadow*' --tests '*TouchBand*')` | 0 | `CssShadowTest` 4, `TouchBandTapTest` 10, `CssShadowFallbackRenderTest` 1; alle grün |
| 4 | `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | 0 | `BUILD SUCCESSFUL in 24m 7s`: 989 Tests, 0 Fehler, 0 übersprungen; Release-Kompilierung grün |
| 5 | `scripts/diff-report --all --platform android` | 0 | `android: 68 grün, 0 rot, 0 fehlt` |
| 6 | `(cd ios && xcodegen generate)` + `xcodebuild test … -only-testing:BaupilotTests` (mit `TEST_RUNNER_SNAPSHOT_ARTIFACTS`) | 65 | 865 Tests, genau 68 bekannte Fehler (die Screens), Galerie grün |
| 7 | `xcodebuild test … -only-testing:BaupilotUITests/TouchBandUITests` (zusammen mit `ComponentMetricsStatusInputTests`) | 0 | 6 UI-Tests grün; 16 Unit-Tests grün |
| 8 | `… -only-testing:BaupilotUITests/TouchTargetUITests` | 0 | 1 Test grün (365 s) |
| 9 | `… -only-testing:BaupilotUITests/PlaceholderUITests` | 0 | 31 Tests grün (599 s) |
| 10 | `… -only-testing:BaupilotUITests/M8ActionsUITests` | 0 | 6 Tests grün |
| 11 | `… -only-testing:BaupilotUITests/AccessibilityAuditUITests` | 0 | 2 Tests grün (1030 s) |
| 12 | `xcodebuild build … -configuration Release -destination 'generic/platform=iOS Simulator'` | 0 | `** BUILD SUCCEEDED **` |
| 13 | iOS-/Android-Kandidatenvergleich vor/nach | 0 | siehe Integration |
| 14 | `git diff --name-only fc2e853 -- '*.png'` | 0 | leer |

Rote Phase vor den Fixes: `repo-hygiene` (4 Treffer in 3 Dateien), `testSegmentHitShapeGrowsOnlyHeight`, `testObjectCheckRowCornerTapRecords`, `testSegmentEdgeTapSelectsOwnSegment`, `testFilterChipBandTapSelects` (alle beobachtet). Nicht als eigener Lauf beobachtet: die Rotphase von `CssShadowTest` und `CssShadowFallbackRenderTest` (rot durch fehlende Funktionen bzw. fehlenden Parameter, also Kompilierfehler; die Implementierung wurde vor dem ersten Gradle-Lauf geschrieben, weil die Basislinienläufe Gradle belegten).

## Abnahme

| AC | Stand | Beleg |
|---|---|---|
| AC1 D13 | erfüllt | Tabelle oben; vier Inline-Stellen auf DS-Komponenten, Kandidaten 0 px; Checkbox und Galerie-Eintrag entschieden; `LaterTradesUiTest`, `AppNavigationUiTest`, `LinkCoverageUiTest` im grünen Android-Gesamtlauf |
| AC2 iOS-Bänder | erfüllt | `TouchBandUITests` 6 grün, die zwei Rot-zuerst-Tests rot beobachtet (dazu ein dritter, `testFilterChipBandTapSelects`) |
| AC3 Android-Bänder | erfüllt | `TouchBandTapTest` 10 grün (die VerdictCell-Annahme „rot“ traf nicht zu) |
| AC4 Schatten | erfüllt | `CssShadowTest` (4), `fallbackMatchesShadowLayer` (Δ 0), alle Goldens ohne Neuaufnahme grün |
| AC5 Abbildung gemessen | erfüllt | `android-shadow.test.mjs`, Zahlen oben |
| AC6 CI und R1 | erfüllt, CI nicht beobachtet | `repo-hygiene` rot → grün; Abschnitt R1; kein PNG im Diff |
| AC7 Doku | erfüllt | dieser Bericht, Statuszeilen, Operator-Zeilen 2, 3, 21 |
| AC8 keine Regression | erfüllt (siehe Tabelle) | Punkte 1 bis 14 |

## Bekannte Lücken

- **Kein Gerät:** keine Touch-Prüfung und keine API-26/27-Schattenprüfung auf echter Hardware (Operator-Schritte 18, 19, 21).
- **CI nicht beobachtet:** kein Push (I8); der `android`-Job lief auf `main` noch nie und kann aus anderem Grund rot werden (Operator-Schritt 2).
- **68 rote iOS-`ScreenSnapshotTests`** bleiben unberührt (Glyphenraster R1/R17, Inter-Hypothese ungeprüft).
- Es gibt weiter keinen automatischen Wächter gegen Inline-Duplikate von DS-Komponenten und keinen für „Komponente hat Galerie-Eintrag“.
- Android: Near-Hit gegen einen echten Eltern-Knoten mit eigener Zeigereingabe ist über die isolierten Tests hinaus nicht abgedeckt.
- Lokal weichen `GalleryStatusInput_*` und `GalleryTiles_*` um rund 0,45 bis 0,50 % von den Goldens ab (bestehen auf `perceptualPrecision`); die CI-Abweichung ist größer (bis 3,39 %). Das lässt weniger Spielraum für künftige Galerieänderungen; keine Aktion (D-A1).
- `docs/milestones/M7.md:13` ist ungehakt; Meilensteindateien bleiben unverändert.

## Abweichungen vom Plan

1. `verdictCellFiresInBand` war grün, nicht rot: kein Eingriff in `ObjectCheckRow.kt`.
2. `testSegmentEdgeTapSelectsOwnSegment` prüft „Ansicht bleibt `trades`“ statt „Segment 0 ist gewählt, während ein anderes gewählt war“ (AbnGewerke hat die feste Auswahl 0); `testFilterChipBandTapSelects` war rot und bekam den im Plan vorgesehenen Fix.
3. `CssShadowFallbackRenderTest` schreibt jeden Frame über einen `ArtifactSnapshotHandler` nach `frame.png` und kopiert ihn nach `fallback.png`, `layer.png`, `none.png`, weil ein Handler nur eine Datei kennt. Der Test rendert auf `Tokens.bg`, weil das Fenster des Paparazzi-Themes dunkelgrau ist und ein schwarzer Schatten mit 18 % dort kaum zu unterscheiden war.
4. Der DocumentPreview-Wert ist 0,0039, nicht 0,003 (Grenze 0,005 unverändert).
5. Die Rotphase von `CssShadowTest` / `CssShadowFallbackRenderTest` wurde nicht als eigener Lauf beobachtet (siehe oben).
6. Der Gesamtlauf iOS-Unit-Tests zeigte die bekannte `FlUebersicht_light`-Streuung; der Nachweis „0 px“ stammt aus einem Lauf mit dem Testsatz der Baseline.
