# M3 Abschluss · Offene Punkte

Lauf `10b75b42` vom 29.11.2026, Branch `feat/m3-offene-punkte-md` (Basis `28ec31b`, M0–M8 gemergt, M2-Abschluss erledigt). Auftrag (Klärungen `scope-of-work`, `platform-scope`, `tolerance-policy`): die offenen Lücken aus `docs/m3-offene-punkte.md` schließen, nämlich die Snapshot-Lücke R2 / AC1 der fünf M3-Screens (Gewerk, Dokumente, DokViewer, Vergleich, Mitteilungen, je hell und dunkel) und die zwei kleinen Reste (drittes Dokumente-Chip, feste Vergleichsbreite), auf beiden Plattformen. Toleranzen bleiben unverändert (iOS 0,995 / 0,98, Android 0,5 %); was sich nicht schließen lässt, wird mit Zahlen dokumentiert.

**Ergebnis in einem Satz:** Android ist 10/10 grün (seit M7 Hebel 9a, hier erneut gemessen), das dritte Dokumente-Chip ist seit dem Roboto-Wechsel (M8 D-P1) schon 91 dp breit und jetzt per Test festgehalten, und die Vergleichsbreite folgt auf beiden Plattformen dem echten Container, mit unverändertem Bild bei 390; iOS bleibt 0/10: ein Hebel (L-D) ist gebaut, gemessen und verworfen, zwei (L-M, L-V) hat die Diagnose widerlegt.

## Baseline (Schritt 0, vor jeder Quelländerung)

| Messung | Ergebnis |
|---|---|
| `(cd scripts && node --test)` | 151 Tests, 151 grün |
| `scripts/design-freeze --check`, `scripts/gen-tokens --check`, `scripts/lint-hex`, `scripts/gen-icons --check` | alle Exit 0 |
| Android `./gradlew --offline --continue :app:testDebugUnitTest --tests 'de.baupilot.snapshot.*SnapshotTest'` | `BUILD SUCCESSFUL`, 11 min 58 s |
| `scripts/diff-report --all --platform android` | 68 grün, 0 rot, 0 fehlt (Baseline `build/m3-abschluss/android/baseline.json`) |
| iOS `xcodebuild test` (iPhone 15), Gallery + Screen zusammen, Lauf 1 | Exit 65, 68 erwartete Fehlschläge |
| iOS, Lauf 2 + `diff-report --baseline` | `changed` leer (deterministisch); `build/m3-abschluss/ios/unstable.json` |
| `diff-report --all --platform ios` | 0 grün, 68 rot; Summe der `value` über alle 68 Zeilen **66,40055084**; Teilsumme der zehn M3-Zeilen 9,78179936 |

Gate G-0: die 68 iOS-Werte stimmen mit `docs/m7-ios-offene-punkte.md` und `docs/m2-abschluss-offene-punkte.md` überein (Summe 66,40055084), Android hat keine rote M3-Zeile. Weder der iOS-Hebelzweig noch ein Schritt A0 war nötig.

**Messung drittes Dokumente-Chip (Schritt 0.3):** waagerechter Kantenscan bei y = 345 px (Chip-Rand oberhalb der Schrift), 3 px = 1 dp, auf `design/reference/android/Dokumente_<hell|dunkel>.png` und `build/snapshots/android/Dokumente_<hell|dunkel>.png`:

| Chip | Referenz (px) | Ist (px) | Breite |
|---|---|---|---|
| 1 „Alle 26“ | 48–248 | 48–248 | 67 dp |
| 2 „Angebote 7“ | 273–566 | 273–566 | 98 dp |
| 3 „Verträge 3“ | 591–863 | 591–863 | 91 dp |
| Beginn Chip 4 | 888 | 888 | |

Referenz und Ist sind in Hell und Dunkel pixelgleich (Zweig 0-A).

## Entscheidungen

| # | Entscheidung | Grund |
|---|---|---|
| D-B1 | iOS-Annahmeregel = M7 D17 / M2 D-A1: Ein Hebel bleibt nur, wenn (a) kein grüner iOS-Snapshot rot wird, (b) die Zahl der grünen steigt oder sich die Summe der `value` verbessert und keine Zeile um mehr als 0,0005 schlechter wird, (c) jede geänderte Maßangabe ihre Prototypzeile nennt. Sonst zurückgesetzt und mit Zahlen dokumentiert. `value` ist die Pixel-Trefferquote (höher ist besser); die Formulierung „Summe sinkt“ aus M2 ist in diesem Lauf als „wird nicht schlechter“ gelesen worden. | Die M3-Komponenten teilen sich Code mit M4–M8. |
| D-B2 | Android: keine Snapshot-Hebelarbeit, solange die Baseline 68/68 grün ist; Codeänderungen nur für die zwei Reste. | Stand in Schritt 0 gemessen. |
| D-B3 | Die Vergleichsbreite wird auf beiden Plattformen aus dem echten Container abgeleitet, das Bild bei 390 pt / dp bleibt Byte für Byte gleich; `columns(...)` bleibt unverändert, die Galerie behält ihre festen Breiten. | Rest `m3-offene-punkte.md` (Android) plus derselbe Fehler auf iOS. |
| D-B4 | Das Chip-Rest wird bei gemessenen 91 dp (Zweig 0-A) mit einem Prüftest geschlossen, ohne Regeländerung. | D-P1 hat es geschlossen; eine Pro-Chip-Regel kann Chromes laufende Positions-Rundung nur annähern. |
| D-B5 | iOS-Hebel sind diagnose-gesteuert (G-I1), je eine Variante plus höchstens eine Korrektur, in der Reihenfolge ihres Layout-Anteils. | M2-Abbruchregel. |
| D-B6 | Toleranzen, Referenzen, Differ, Fixtures, Tokens und Texte bleiben unberührt; Galerie-Goldens werden nicht neu aufgenommen. | `CLAUDE.md`, Klärung `tolerance-policy`. |
| D-B7 | Nichts unter `design/` oder `fixtures/`; Messskripte lagen im Scratch-Ordner und sind nicht eingecheckt. | `CLAUDE.md`. |

## Restpunkt 1 – drittes Dokumente-Chip

Der Rest „Chrome 91, hier 92“ stammt aus M3-Zeit mit Roboto 3.015. Seit dem Wechsel auf Roboto 2.137 (M8 D-P1) misst das dritte Chip 91 dp (Tabelle oben). Branch 0-A: keine Verhaltensänderung, nur

- der neue Prüftest `ComponentMetricsListsChipsTest.documentsFilterChipsAreChromeWidths` (drei `FilterChip` wie in `DocumentsScreen.kt`, „Alle 26“ gewählt, „Angebote 7“, „Verträge 3“: 67 / 98 / 91 dp = 201 / 294 / 273 px; grün bei Ankunft), Quelle `AndDokumente.dc.html:27, :98, :103`;
- die KDoc von `wholeDpWidth` (`Chips.kt`): Referenz 67 / 98 / 91, mit Roboto 2.137 gerendert ebenso, mit Roboto 3.015 war das dritte 92.

## Restpunkt 2 – Vergleichsbreite (Android + iOS)

**Android.** `columns(cardWidth, padding, gap, labelColumn)` bleibt unverändert. In `CompareScreen.kt` ist der `ComparisonTable`-Aufruf in `BoxWithConstraints` gefasst und rechnet `columns(maxWidth.value, 16f, 10f, 104f)` (Quelle `AndVergleich.dc.html:28` Inhaltsrand 16, `:30` `104px minmax(0,1fr) minmax(0,1fr)`, Abstand 10, Zeilenrand 16). Bei 390 dp ist `maxWidth` 1074 px / 3 = 358,0 dp, die Spalten bleiben 104 / 101.

- Beweis (I4): `diff-report --all --platform android --baseline build/m3-abschluss/android/baseline.json` nach dem Volllauf: Exit 0, `changed` leer, `actualSha256` von Vergleich hell und dunkel unverändert (`17ccf1e280d1…` / `8360d96aa16f…`).
- Tests: `ComparisonLayoutTest.columnsFollowANarrowerCard` (342 → 104 / 93, grün bei Ankunft); neu `CompareScreenWidthTest` (Robolectric, `createComposeRule`): bei `w374dp` ist die Kopfzelle `compare.column.<offerId>` 93 dp breit (vor der Änderung rot, 101 dp), bei `w390dp` 101 dp. Die Angebots-ID kommt aus `TestAppData`, nicht fest im Test.

**iOS.** Dieselbe Fehlerklasse: `CompareScreen.swift` rechnete mit `cardWidth: 350` und die Leistenknöpfe mit `free = 340`.

- Neu `ComparisonLayout.barButtons(contentWidth:gap:ratio:)` (rein, `IosVergleich.dc.html:65`): `free = max(0, contentWidth − gap)`, Rückfrage `free / (1 + ratio)`, Vergabe `free · ratio / (1 + ratio)`. Bei 350 gleich den früheren Konstanten.
- `CompareScreen` hält `@State contentWidth = 350`. Die Tabelle liegt in einem kleinen privaten `ProposedWidth`-Layout, das genau die vorgeschlagene Breite meldet; `onGeometryChange` liest diese Breite (Schwelle 1/3 pt, keine Schleife). Dieselbe Hülle klammert die Knopfzeile der Leiste.
- **Warum nicht einfacher (gemessene Sackgassen):** (1) `.frame(maxWidth: .infinity)` plus `onGeometryChange` meldet bei überstehender Tabelle deren eigene Breite (350) und bleibt hängen. (2) `containerRelativeFrame` löste im Snapshot-Host auf 393 pt (Gerätebreite) statt 390 auf und machte Vergleich um 0,033 (hell) bzw. 0,036 (dunkel) schlechter (G-I3 rot). (3) Auch mit klammernder Tabelle blieb der Bildschirm auf 390 pt breit, weil die Knöpfe der unteren Leiste mit je fester Breite (Summe 350 + 2 × 20) den ZStack des Scaffolds weiteten; erst die Klammer um beide Stellen löst das.
- Tests: `ComparisonLayoutTests.testColumnsFollowANarrowerCard` (335 → 91,5), `testBarButtonsAt350MatchTheFormerConstants`, `testBarButtonsFollowContentWidth`, `testBarButtonsAreNonNegative`; neu `CompareScreenWidthTests.testTableFitsA375ptScreen`: `CompareScreen` in einem `UIWindow` mit 375 pt Breite, drei Läufe der Run-Loop à 0,1 s damit die Geometrie ankommt (ein einzelner `ImageRenderer`-Durchgang liefert das Update nicht), `drawHierarchy` bei Skala 3; geprüft wird, dass die Karte bei x = 360 pt (rechts vom Rand bei 355) nicht über den Hintergrund der linken Randspalte hinausragt und links gezeichnet ist (Farben aus dem Bild selbst, kein Hex). Vorher rot (die Karte lief bis 370 pt).
- Beweis G-I3 / I7: `diff-report --all --platform ios --baseline build/m3-abschluss/ios/baseline.json`: Exit 0, `changed` leer, `actualSha256` aller 68 Zeilen gleich, Vergleich hell `75ade90a4254…`, dunkel `9a205bb7bfac…`.

## iOS-Diagnose (Bänder)

Throwaway-Skript (Scratch, nicht eingecheckt): je 60-px-Band (Banding wie `scripts/lib/band-shift.mjs`) mittlere absolute RGB-Abweichung Referenz gegen Snapshot, beste senkrechte und waagerechte Verschiebung (−6…+6 px) und die Abweichung danach. CSV je Zeile: `build/m3-abschluss/ios/bands-<Name>_<Modus>.csv`, Zusammenfassung `bands-summary.txt`. Lage-Anteil (senkrecht) stimmt mit `positionShare` aus `diff-report` überein; neu ist die waagerechte Lage.

| Screen | größte Bänder (y in px, Anteil an der Gesamtabweichung hell) | senkrechter Lage-Anteil hell / dunkel | waagerechter Lage-Anteil hell / dunkel |
|---|---|---|---|
| Gewerk | 1020 (10,1 %), 1680 (7,9 %), 1860 (7,2 %), 1800 (7,1 %), 720 (6,8 %) | 0,171 / 0,186 | 0,133 / 0,135 |
| Dokumente | 600 (12,6 %), 960 (9,8 %), 1260 (8,8 %), 1080 (7,8 %), 780 (7,0 %) | 0,085 / 0,083 | 0,055 / 0,056 |
| DokViewer | 900 (10,7 %), 1980 (9,5 %), 780 (7,7 %), 1680 (6,8 %), 360 (6,4 %) | 0,229 / 0,246 | 0,087 / 0,086 |
| Vergleich | 2040 (10,3 %), 1800 (9,0 %), 1740 (8,3 %), 1980 (7,8 %), 2340 (7,0 %) | 0,088 / 0,095 | 0,104 / 0,103 |
| Mitteilungen | 360 (12,3 %), 1260 (8,7 %), 1500 (8,6 %), 900 (7,4 %), 1800 (7,2 %) | 0,378 / 0,362 | 0,088 / 0,093 |

Dunkel verhält sich wie hell (gleiche Bänder, gleiche Verschiebungen).

**Gate G-I1 je Hebel:**

- **L-M (Zeilenabstand Mitteilungen): nicht gebaut.** Formal wandert die beste senkrechte Verschiebung von −1 px (y 780–1260, erste Karte) zu +1 / +2 px (y 1320–1860, zweite Karte). Die Trennlinien selbst liegen aber nur ±1 px neben der Referenz (Referenz 807, 1425, 1680; Ist 806, 1426, 1681 bei Skala 3), beide Karten enden auf denselben Pixeln (1935 gegen 1935) und die Zeilenhöhen der Referenz sind ganze Punkte (84 / 85 pt in der ersten, 83 / 85 / 85 pt in der zweiten Karte), nicht 83,78. Es gibt keine wachsende Abdrift des Zeilenabstands, sondern je Karte eine konstante Verschiebung des Textes in der Zeile (Zeilenboxrundung `.block`, bereits M7 Spike 8a-2). Das größte einzelne Band (y 360, 12,3 %, Titel „Mitteilungen“) hat senkrecht 0, aber waagerecht +2 px (−43 % Abweichung): Laufweite des 32-pt-Titels mit `letter-spacing: −0.6px`. Beides hat keinen begründeten Hebel und wird nicht gebaut.
- **L-D (Zeilenraster DocumentPreview): gebaut, siehe Hebel.** Die Regeln der Referenz liegen auf ganzen Punkten (Abstände 54, 54, 57, 54, 57 px = 18, 18, 19, 18, 19 pt, der Boden des laufenden 18,45-pt-Abstands), im Ist auf Drittelpunkten (55, 55, 56, 55, 55 px).
- **L-V (16-pt-Ascent-Tie, Leistenknöpfe Vergleich): nicht gebaut.** Die Bänder 1980 und 2040 haben zwar +1 px, aber die direkte Messung der Beschriftung widerlegt die Hypothese: der Stamm des „R“ in „Rückfrage“ liegt in Referenz und Ist auf denselben Pixelzeilen (2338–2372), ebenso die Tinte beider Beschriftungen (2337–2382). Die Bandverschiebung kommt von den Kanten der Knöpfe (Ist 2346 / 2347 gegen Referenz 2347 / 2348 bei x = 300 / 1000), nicht von der Grundlinie.

Eine waagerechte Restabweichung ohne begründeten Hebel (Titel `letter-spacing`, einzelne Gewerk-Bänder bei dx −1) ist als Befund dokumentiert, nicht gebaut.

## Hebel

| Hebel | Variante | grün vorher → nachher | Summe `value` vorher → nachher | geänderte Zeilen | Zeilen schlechter als −0,0005 | Entscheidung |
|---|---|---|---|---|---|---|
| L-M: Zeilenabstand Mitteilungen | nur Diagnose, keine Produktionsänderung | 0 → 0 | 66,40055084 (unverändert) | — | — | nicht gebaut (G-I1: kein Zeilenabstands-Drift, Trennlinien ±1 px) |
| L-D: ganzzahliges Zeilenraster `DocumentPreview` | eine Variante (Zeilenhöhe = Boden des laufenden 18,45-pt-Abstands, Regel unten gepinnt) plus eine Korrektur (Regel als Overlay am Rahmenende, weil der Inhalt 18,45 pt hoch ist und im 18-pt-Rahmen die Regel mitgezogen hat) | 0 → 0 | 66,40055084 → 66,39585117 | 3 von 68 | 3 (DokViewer hell −0,001511, DokViewer dunkel −0,001511, FlUebersicht hell −0,001678) | **verworfen** (D-B1 b), Baum zurückgesetzt |
| L-V: 16-pt-Ascent-Tie Leistenknöpfe | nur Diagnose | 0 → 0 | 66,40055084 (unverändert) | — | — | nicht gebaut (G-I1: „R“-Stamm in Referenz und Ist auf denselben Zeilen) |

**L-D im Einzelnen.** Der Fixturtest (`ComponentMetricsDocumentPreviewTests`, Regeln bei Skala 3 relativ zur ersten Regel `[0, 54, 108, 165, 219, 276]`) war vor der Änderung rot (`[0, 55, 110, 166, 221, 276]`) und danach grün; die Regeln lagen dann wie in der Referenz auf ganzen Punkten. Auf den echten Screens wurden aber beide DokViewer-Zeilen schlechter (hell 0,9831848 → 0,9816742, dunkel 0,98275757 → 0,98124695) und FlUebersicht hell ebenfalls (0,97743225 → 0,9757538; dasselbe Bild mit demselben Sha-256 trat auch in einem früheren, verworfenen Compare-Versuch dieses Laufs auf und verschwand mit der Baseline wieder; `DocumentPreview` steht dort nicht, die Ursache ist nicht untersucht). Zur Ursache bei DokViewer: das Raster der Regeln stimmt zwar, die Basis der ersten Regel liegt aber weiter 1 px über der Referenz (Ist 806, Referenz 807 px), und der Text in den Zeilen folgt dem neuen Raster nicht wie in Chrome; weitere Varianten bleiben nach der Abbruchregel aus. Produktionsänderung und Test sind zurückgesetzt (kein Test für ein nicht übernommenes Verhalten); danach `diff-report --baseline …`: Exit 0, `changed` leer. Zahlen unter `build/m3-abschluss/ios/ld-rejected-summary.json`.

## Messwerte der 10 M3-Snapshots je Plattform (vorher = nachher)

**iOS** (`value` = Pixel-Trefferquote, nötig 0,995; Lage-Anteil senkrecht), unverändert gegen die Baseline:

| Screen | hell `value` / Lage-Anteil | dunkel `value` / Lage-Anteil |
|---|---|---|
| Gewerk | 0,9790497 / 0,171 | 0,9780121 / 0,186 |
| Dokumente | 0,97680664 / 0,085 | 0,97598267 / 0,083 |
| DokViewer | 0,9831848 / 0,229 | 0,98275757 / 0,246 |
| Vergleich | 0,97798157 / 0,088 | 0,97702026 / 0,095 |
| Mitteilungen | 0,9762726 / 0,378 | 0,97473145 / 0,362 |

Teilsumme der zehn Zeilen 9,78179936, Summe aller 68 Zeilen 66,40055084.

**Android** (`offByTwoPercent` aus `diff-report`, erlaubt 0,5 % abweichende Pixel; grüne Zeilen schreiben kein `value`), Baseline = nach dem Volllauf (`actualSha256` unverändert):

| Screen | hell | dunkel |
|---|---|---|
| Gewerk | 0,1324 | 0,1118 |
| Dokumente | 0,1752 | 0,1437 |
| DokViewer | 0,1239 | 0,1165 |
| Vergleich | 0,1001 | 0,0659 |
| Mitteilungen | 0,0667 | 0,0473 |

## Bekannte Lücken

- **R2 / AC1 iOS (offen):** 0 von 10 M3-Screens grün, Werte 0,9747–0,9832 gegen 0,995; der größte Abstand ist Mitteilungen dunkel (0,0203), der kleinste DokViewer hell (0,0122). Auch der höchste Layout-Anteil (Mitteilungen, 0,36–0,38) kann eine Zeile nicht auf 0,995 heben; die dokumentierte Obergrenze reiner Layouthebel ist rund 0,985–0,987 (`m2-abschluss-offene-punkte.md`). Der Rest ist das Glyphenraster von CoreText gegen Skia (R1) und der Text in den Zeilen. Toleranzen unverändert.
- **R2 / AC1 Android:** geschlossen, 10 von 10 grün.
- **Nicht gebaute Hebel:** L-M und L-V durch die Diagnose widerlegt, L-D verworfen (Zahlen oben).
- **Waagerechte Restabweichung** (Titel `letter-spacing`, einzelne Bänder bei dx −1): Befund, kein begründeter Hebel.
- **R15 / D15, R20 / D9, R13:** unverändert wie in `docs/m3-offene-punkte.md`, nur Verweis.

## Verifikation

Befehle und Ergebnisse, wie ausgeführt (Befehle ohne `test/`, wie die `repo-hygiene`-Konvention):

| Schritt | Ergebnis |
|---|---|
| `(cd scripts && node --test)` | 151 Tests, 151 grün |
| `scripts/design-freeze --check`, `scripts/gen-tokens --check`, `scripts/lint-hex`, `scripts/gen-icons --check` | alle Exit 0 |
| Android `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | `BUILD SUCCESSFUL`, 28 min 11 s, 993 Tests, 0 Fehler (u. a. die neuen Tests und `TradeFlowUiTest`) |
| `scripts/diff-report --all --platform android --baseline build/m3-abschluss/android/baseline.json` | 68 grün, 0 rot, Exit 0, `changed` leer |
| iOS `(cd ios && xcodegen generate)` | Projekt erzeugt |
| iOS `xcodebuild test … -only-testing:BaupilotTests` (iPhone 15) | Exit 65, 870 Tests, 68 Fehlschläge, alle 68 aus `ScreenSnapshotTests` (erwartet), 0 unexpected; die neuen Compare-Tests, Metriken, Galerie und Canary grün |
| iOS `scripts/diff-report --all --platform ios --baseline … --unstable …` | 0 grün, 68 rot, Exit 0, `changed` leer (kein Hebel übernommen) |
| iOS `-only-testing:BaupilotUITests/TradeFlowUITests` | Exit 0, 11 Tests, 0 Fehler |
| `git diff --exit-code 28ec31b -- android/app/src/test/java/de/baupilot/snapshot/BaupilotPaparazzi.kt ios/BaupilotTests/Snapshots/ReferenceSnapshot.swift` | Exit 0 (I1) |
| `git diff --exit-code 28ec31b -- design fixtures` | Exit 0 (I2) |
| `git diff --exit-code 28ec31b -- ios/BaupilotTests/Snapshots/Goldens android/app/src/test/goldens` | Exit 0 (I6) |
| Unicode-Prüfung beider Dokumente (Python) | `[]` |

## Übergabe

- Messartefakte unter `build/m3-abschluss/` (git-ignoriert): `android/baseline.json`, `android/full-run.log`, `ios/baseline.json`, `ios/unstable.json`, `ios/bands-*.csv`, `ios/bands-summary.txt`, `ios/ld-rejected-summary.json` und die Lauf-Logs.
- Geänderte Quellen: `Chips.kt` (nur KDoc), `CompareScreen.kt` (Android und iOS), `ComparisonLayout.swift`.
- Neue / erweiterte Tests: `ComponentMetricsListsChipsTest`, `ComparisonLayoutTest`, `CompareScreenWidthTest` (Android); `ComparisonLayoutTests`, `CompareScreenWidthTests` (iOS).
- Dokumente: diese Datei neu, `docs/m3-offene-punkte.md` um drei Statuszeilen ergänzt (nichts gelöscht). README, `operator-checkliste.md` und die Dokumente m4–m8 sind unverändert.
