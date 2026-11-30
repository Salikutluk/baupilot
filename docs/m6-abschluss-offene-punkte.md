# M6 Abschluss · Offene Punkte

Lauf vom 30.11.2026, Branch `feat/implement-m6-offene-punkte-md` (Basis `f9bb6b4`). Arbeitet die behebbaren Android-Lücken aus `docs/m6-offene-punkte.md` ab (R10, G1, `FlUebersicht` hell), klärt R14 im Dokument und misst alle 68 Android-Snapshots neu. Toleranzen, Referenzbilder, `design/`, `fixtures/`, `scripts/`, `docs/milestones/`, sichtbare Texte, Galerie-Goldens und iOS sind unverändert. Nach Vorgabe des Nutzers wurde nur an den behebbaren Android-Lücken gearbeitet; die übrigen M6-Punkte (R2, R3, R6, R11, R15, R16, R17) sind nicht angefasst.

## Baseline

Gemessen im sauberen Arbeitsbaum vor der ersten Änderung (Android, JDK = Android-Studio-`jbr`):

- Skripte und Backend: `(cd scripts && node --test test/)` 147 Tests, 147 grün; `(cd backend/appwrite && node --test test/)` 28 Tests, 28 grün; `gen-tokens --check`, `gen-icons --check`, `lint-hex` (sauber), `design-freeze --check` (276 Dateien) Exit 0.
- Android: Gate-Lauf `de.baupilot.snapshot.*`, `BUILD SUCCESSFUL in 11m 13s`; `diff-report --all --platform android`: **68 grün, 0 rot, 0 fehlt**, Σ `offByTwoPercent` über 68 Zeilen = 10,427119. Die Zahlen decken sich mit dem Plan; keine Abweichung.
- Die vier Zeilen aus M6 (`offByTwoPercent`, Grenze 0,5): `FlUebersicht` hell 0,115025 (M6-Bericht: 0,5040 rot), dunkel 0,084316; `MaRaum` hell 0,208256 (M6: 0,6285), dunkel 0,180549 (M6: 0,6087). Alle vier grün.
- Galerie: `GalleryLightSnapshotTest` und `GalleryDarkSnapshotTest` grün; `GalleryElectricalSteps2` dunkel gegen sein Golden **0 px** (`percentDifferent` 0).
- R10 Ausschnittsvergleich (Skript im Scratch, nicht eingecheckt) auf den Baseline-Bildern: siehe R10. Gemessen: Δref = 3 px, Δact = 0 px, in hell und dunkel (D-6I erfüllt).

## Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| D-6A | Gate (wie M4 D-O1 / M5 D-M1, nur Android): L1 bleibt nur, wenn gegen die Baseline (a) keine grüne Zeile (Screen oder Galerie) rot wird, (b) `MaRaum` hell **und** dunkel in `offByTwoPercent` fallen, (c) jede andere Screen-Zeile ihren `actualSha256` und jedes Galerie-Bild seine SHA-256 behält und die Goldens unberührt sind, (d) der Code die Prototyp-Zeilen `AndMaRaum.dc.html:54,91` nennt. Sonst wird L1 samt Test ganz zurückgenommen. | Toleranzen werden nie gelockert; L1 muss nachweislich auf die zwei ✓-Chips begrenzt sein. |
| D-6B | Auslöser von L1 ist **U+2713 im Label**, geprüft in `ObjectChip`; unabhängig von `state` und `showDoneIcon`. Reiner Layout-Versatz `Modifier.offset(y = 1.dp)` am Label; Größe, Semantik, Text und Icon bleiben. | Ursache ist der Text (Chromes Zeilenbox wächst für die Ersatzglyphe), nicht der Chip-Zustand. Verworfen: neuer Parameter am Aufrufer (trennt Auslöser von Ursache) und `Done && !showDoneIcon` (koppelt an das Icon-Flag). |
| D-6C | Die Breite von „Ost ✓“ (4 px schmaler) bekommt keinen Hebel; sie wird beschrieben (Schritt 3). `ChipFrame.wholeDpWidth` rundet ab und ginge hier in die falsche Richtung. | CLAUDE.md: Werte 1:1. M4 D-O4 und M8 D-P1a lehnen eine Zusatzschrift ab; M5 D-M5: Unerklärtes wird bekannte Lücke. |
| D-6D | Die ✓-Form bleibt (Ersatzschrift, wie M4 D-O4); der Text bleibt „Nord ✓“ / „Ost ✓“. | Pflicht-Text, kein neues Asset. |
| D-6E | G1, `FlUebersicht` hell und R14 werden ohne Code geschlossen, mit Messung bzw. Git-Beleg. Die Historie bleibt unberührt. | Nutzerantworten `scope-of-work` und `r14-rebase`. |
| D-6F | Keine Neuaufnahme von Referenzen oder Galerie-Goldens, keine Toleranzänderung. | Nutzerantwort `tolerance-policy`; CLAUDE.md. |
| D-6G | Dieser Bericht ist neu; `docs/m6-offene-punkte.md` bekommt nur Statuszeilen. | Konvention M4 D-O10, M5 D-M10, M8 D-P6. |
| D-6H | iOS wird nicht neu gemessen; kein iOS-Pfad ändert sich (`git diff --stat f9bb6b4 -- ios` leer). Die iOS-Zahlen stammen aus dem M5-Abschluss und sind als nicht neu gemessen gekennzeichnet. | Der Auftrag betrifft nur Android. |
| D-6I | Das eine dp von L1 ist gemessen, nicht gesetzt: L1 wird nur gebaut, wenn Schritt 0 Δref − Δact = 3 px in hell und dunkel misst. Das Test-Ziel ist Δref. | CLAUDE.md: Werte 1:1. |

## Die Punkte

### R10 · Android: „Nord ✓“ / „Ost ✓“ in MaRaum (L1 behalten; Form und Breite bleiben Lücke)

**Ausschnittsvergleich** (MaRaum, Chipzeile y 1242–1338, 3 px = 1 dp; Baseline-Bilder, Farben aus dem Bild abgetastet; Kanten als x-Bereich in px, Ende exklusiv):

| Chip | Referenz x | Ist x (Baseline) | Breite Ref → Ist (px) | Wort-Tinte Ref (x, y) | Wort-Tinte Ist | ✓-Tinte Ref (B × H) | ✓-Tinte Ist (B × H) | `offByTwoPercent` im Chipkasten hell (dunkel) |
|---|---|---|---|---|---|---|---|---|
| Nord ✓ | 96–306 | 96–306 | 210 → 210 | 135–220, 1273–1305 | 135–220, 1270–1302 | 29 × 22 | 31 × 32 (dunkel 31 × 33) | 0,021464 (0,017978) |
| Ost ✓ | 330–516 | 330–512 | 186 → **182** | 369–430, 1275–1305 | 368–429, 1272–1302 | 29 × 22 | 31 × 32 (dunkel 31 × 33) | 0,024942 (0,020671) |
| Süd | 540–684 | 536–681 | 144 → 145 | 577–645, 1270–1302 | 573–641, 1270–1302 | – | – | 0,028439 (0,024467) |
| West | 708–882 | 705–878 | 174 → 173 | Rahmen und Text, y 1272–1302 | y 1272–1302 | – | – | 0,041559 (0,040380) |
| Decke (zweite Zeile, y 1362) | 96–291 | 96–291 | 195 → 195 | y 1390–1422 | y 1390–1422 | – | – | 0,000495 (0,000296) |

(Werte der Tabelle: hell; die Referenz-Wort-Tinte von Ost beginnt im dunklen Bild bei y 1274 statt 1275. „Wort-Tinte“ und „✓-Tinte“ sind die Tintenkästen ohne den 12-px-Rand des Chips.) Anteil am Bildwert (hell / dunkel): beide ✓-Kästen 0,046406 / 0,038649 (22 % / 21 %), „Süd“ und „West“ zusammen (nur Verschiebung) 0,069998 / 0,064847, ganze Chipzeile 0,116404 / 0,103496 (56 % / 57 %).

**Befund.**
- **Senkrechte Lage (gemessen):** Die Wörter „Nord“ und „Ost“ stehen im Ist 3 px (1 dp) höher als in der Referenz (Unterkante 1302 gegen 1305, Oberkante 1270 gegen 1273). Δ = Unterkante des ✓-Worts − Unterkante von „Süd“ (bzw. „West“; die Wörter haben keine Unterlängen; die Oberkante von „S“ und „O“ schwankt wegen des Überschwingers um 1 px, die von „N“ und „W“ nicht). Referenz Δref = 3 px, Ist Δact = 0 px, in hell und dunkel, für Nord und Ost. Δref − Δact = 3 px = 1 dp. Das entspricht dem Muster von M4 L6 (`SegmentedButtons.kt:77-79`).
- **✓-Form (gemessen):** Die Referenz-✓ ist 29 × 22 px und dünn; die des Ist kommt aus der Layoutlib-Ersatzschrift (`NotoSansSymbols-Regular-Subsetted.ttf`) und ist 31 × 32 px (dunkel 31 × 33) und fett. Die Form weicht bei jeder Verschiebung ab (derselbe Befund wie M4 P3).
- **Breite (gemessen):** „Nord ✓“ stimmt in der Breite exakt (210 px), „Ost ✓“ ist 4 px schmaler. Die Wörter selbst haben dieselbe Tintenbreite (Nord 86, Ost 62 px). „Süd“ und „West“ rücken dadurch um 4 bzw. 3 px nach links; ihre Kästen tragen 0,028439 / 0,041559 (hell).

**Hebel L1 (behalten).** `ObjectChip` (`Chips.kt`): Enthält das Label U+2713, bekommt der Label-Text `Modifier.offset(y = 1.dp)`; sonst unverändert. Die Signatur, die Größe (`offset` ändert das Messen nicht), `Role.Tab`, `paint.wall.N`, der Text und der Icon-Zweig sind unverändert; der Kommentar nennt `AndMaRaum.dc.html:54,91` und den Zwilling `SegmentedButtons.kt:77-79`. Rot zuerst: `tickCarryingObjectChipLabelSits1dpLower` (`ComponentMetricsSignOffTest`) lief ohne L1 rot mit „expected:<3> but was:<0>“, also genau Δact = 0; mit L1 grün. Gemessen gegen Baseline: nur `MaRaum` hell und dunkel ändern ihren Bild-Hash; Wort-Δ im Ist jetzt 3 px = Δref; alle Chip-Kanten unverändert (I-1).

| Kasten | hell vorher → nachher | dunkel vorher → nachher |
|---|---|---|
| Nord ✓ | 0,021464 → 0,008491 | 0,017978 → 0,007051 |
| Ost ✓ | 0,024942 → 0,016942 | 0,020671 → 0,014037 |
| beide ✓-Kästen | 0,046406 → 0,025433 | 0,038649 → 0,021088 |
| Süd, West | 0,069998 → 0,069998 | 0,064847 → 0,064847 |
| Chipzeile | 0,116404 → 0,095430 | 0,103496 → 0,085936 |
| `MaRaum` Bild | 0,208256 → 0,187282 | 0,180549 → 0,162989 |

Die Werte entsprechen der Simulation im Plan (ein Verschieben des Label-Inhalts um 3 px nach unten).

**Breite von „Ost ✓“ (Schritt 3, kein Hebel).** Natürliche Breiten im Ist (der Chip hat dort keine Rundung auf ganze dp, die Bildbreite ist die natürliche): Nord ✓ 210 px, Ost ✓ 182, Süd 145, West 173, Decke 195; Referenz 210, 186, 144, 174, 195 (alle Kanten der Referenz auf ganzen dp: 70, 62, 48, 58, 65). Aus den Tintenabständen (gemessen): Wort-zu-✓-Abstand Ref 18 / 16 px (Nord / Ost) gegen Ist 15 / 13 px, also in beiden gleich 3 px kleiner; Abstand von der ✓-Tinte links bis zum Chip-Ende Ref 67 / 69 px gegen Ist 70 / 69 px. Die Differenz „Ist − Referenz“ dieses Abstands ist bei Nord +3 und bei Ost 0, die der Chipbreiten 0 und −4: **keine konstante Differenz des ✓-Vorschubs** (dann wären beide gleich). Die Wortbreiten sind gleich, also deutet nichts auf einen Rundungsfehler der Roboto-Vorschübe. Ein reines Abrunden auf ganze dp (Chromes Kantenraster) kann höchstens < 1 dp erklären, die 4 px sind 1,33 dp. **Ergebnis: keines der beiden; Ursache nicht isoliert** (gemessen: die Zahlen oben; die Ausschließung beider Erklärungen ist Schluss aus ihnen, nicht ein Test). Kein Produktionscode, jede Lösung wäre ein erfundenes Maß je Label oder eine neue Schrift (D-6C, D-6D).

### G1 · `GalleryDarkSnapshotTest.allPages` (geschlossen, ohne Code in diesem Lauf)

Gemessen auf `f9bb6b4` und im Endlauf: `GalleryLightSnapshotTest` und `GalleryDarkSnapshotTest` grün; `GalleryElectricalSteps2` dunkel gegen sein Golden **0 px** (`scripts/diff-report --platform android --name GalleryElectricalSteps2 --mode dark --actual build/snapshots/android-gallery/GalleryElectricalSteps2_dark.png --reference-dir android/app/src/test/goldens`), alle 60 Galeriebilder (30 Seiten × hell/dunkel) ebenfalls ohne Abweichung. Schließungsweg (Verlauf, nicht dieser Lauf): die Korrektur `Step.trailing` vor `body` (`VerticalStepper.kt`) und die Neuaufnahme der 60 Android-Galerie-Goldens nach dem Roboto-v2.137-Wechsel (`37e43f0`, M8 D-P1b). Der Bericht widersprach sich: der Punkt G1 sagte „behoben“, die Phase-20-Zeile „Nicht erfüllt“ nannte noch die 0,514528 %; beides steht jetzt mit Statuszeile.

### `FlUebersicht` hell (geschlossen, ohne Code in diesem Lauf)

0,5040 % (rot, Grenze 0,5) → **0,115025** (grün), gemessen auf `f9bb6b4` und im Endlauf; dunkel 0,084316. Der Wert war schon in M7 grün (Zeile 31: 0.1974 ✓, `docs/m7-android-offene-punkte.md:183-184`). Dass der Hebel 9a (`TextMotion.Animated`, grün 12 → 64, `docs/m7-android-offene-punkte.md:192`) das bewirkte, ist **abgeleitet, nicht gemessen**: der 9a-Absatz nennt `FlUebersicht` nicht je Zeile. Spätere Läufe (M8, Roboto v2.137) senkten den Wert weiter auf 0,115025.

### R14 · M5-Commits doppelt auf `feat/m6` (im Dokument geklärt, Historie unberührt)

Auf `main` kamen M5 (`a2f1798`, „worca: M5“) und M6 (`3fcbbd6` … `15e3391`) über den Merge-Commit `12613c5` („Merge pull request #6 from Salikutluk/feat/m5“), nicht per Squash; jeder dieser Commits steht genau einmal auf `main` (`git log --format=%h main` gezählt). Es ist der Merge-Fall, den der M6-Bericht beschreibt: nichts ist doppelt, ein `git rebase --onto` entfällt. Dieser Branch trägt über `main` (`fc2e853`) nur `16b765a` und `f9bb6b4` (`git log --oneline fc2e853..HEAD`). Es wurde nichts rebased oder gemergt.

## Messwerte

Vorher = Baseline `f9bb6b4`, nachher = Endlauf (`offByTwoPercent`, Grenze 0,5):

| Zeile | vorher | nachher | M6-Bericht |
|---|---|---|---|
| `MaRaum` hell | 0,208256 | 0,187282 | 0,6285 rot |
| `MaRaum` dunkel | 0,180549 | 0,162989 | 0,6087 rot |
| `FlUebersicht` hell | 0,115025 | 0,115025 | 0,5040 rot |
| `FlUebersicht` dunkel | 0,084316 | 0,084316 | grün |
| `GalleryElectricalSteps2` dunkel gegen Golden | 0 px | 0 px | 0,514528 % rot |

**Hebel-Gate (D-6A):**

| Hebel | Plattform | Σ-Delta | Zeilen | grün vorher → nachher | schlechteste Einzelzeile | Rest | Gate |
|---|---|---|---|---|---|---|---|
| L1 | Android | −0,038534 | `MaRaum` hell (−0,020974), dunkel (−0,017561) | 68 → 68 | 0 (keine steigt) | 66 Zeilen und alle 60 Galeriebilder mit gleichem Hash | behalten |
| Endlauf gegen L1 | Android | ±0,000000 | 0 Zeilen | 68 → 68 | 0 | 0 Hashes geändert | — |

Σ über 68 Zeilen: Baseline 10,427119, nach L1 10,388585. Alle anderen Zeilen (auch die SanBad-Zeilen, die ebenfalls `ObjectChip` nutzen) und alle 60 Galerie-Bilder behalten ihren Bild-Hash (`diff` der beiden `gallery.sha256` leer); keine Zeile wechselte ihren Status; die Goldens sind unberührt.

## Stand AC1

**Android: 68 von 68 grün (gemessen)**, davon die 22 M6-Zeilen (`design/screens.md` Zeilen 24–34, hell und dunkel): 22 von 22 grün, nach 3 von 22 im M6-Bericht. **iOS: 0 von 68 grün**, übernommen aus `docs/m5-abschluss-offene-punkte.md` und `docs/m7-ios-offene-punkte.md`, **in diesem Lauf nicht neu gemessen** (D-6H; kein iOS-Pfad geändert). AC1 ist für iOS weiterhin nicht erfüllt (R1 Glyphen-Raster, R17 Lage-Versatz). Toleranzen und Referenzen sind unverändert.

## Bekannte Lücken

- **✓-Form (R10):** Die Ersatzglyphe der Layoutlib (31 × 32 px, fett) weicht von Chromes (29 × 22 px, dünn) ab; kein Hebel ohne neue Schrift (D-6D, M4 D-O4).
- **Breite von „Ost ✓“ (R10):** 182 gegen 186 px (−4); „Süd“ und „West“ sitzen dadurch 4 bzw. 3 px zu weit links (Kästen 0,028439 und 0,041559 hell, 0,069998 zusammen = 34 % des Bildwerts). Ursache nicht isoliert (siehe R10). Gemessen: die Breiten; abgeleitet: dass es keine konstante ✓-Vorschub-Differenz ist.
- **R1 iOS / R17:** iOS bleibt 0 von 68 (nicht neu gemessen). R17 (Malen auf ganze Punkte in M6-Screens) wurde vom Nutzer nicht gewählt.
- **Nicht angefasst:** R2, R3, R6, R11, R15, R16, R17.

## Befehle

```
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
export ANDROID_HOME=$HOME/Library/Android/sdk
(cd android && ./gradlew --offline --continue :app:testDebugUnitTest --tests 'de.baupilot.snapshot.*')
scripts/diff-report --all --platform android --out build/m6op/android/<label>        # baseline | L1 | final
(cd build/snapshots/android-gallery && shasum -a 256 *.png) > build/m6op/android/<label>/gallery.sha256
scripts/diff-report --platform android --name GalleryElectricalSteps2 --mode dark \
  --actual build/snapshots/android-gallery/GalleryElectricalSteps2_dark.png \
  --reference-dir android/app/src/test/goldens --out build/m6op/android/<label>/g1
(cd android && ./gradlew --offline :app:testDebugUnitTest --tests 'de.baupilot.designsystem.ComponentMetricsSignOffTest' --tests 'de.baupilot.designsystem.ComponentMetricsLaterTradesTest')
(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)
```

Hinweise: Immer nur einen Gradle-Lauf zugleich. `scripts/diff-report` liest `build/snapshots/<plattform>/` und muss direkt nach dem Testlauf laufen; immer `--out` angeben (sonst schreibt es nach `reports/`). Baseline, L1 und Endlauf liegen unter `build/m6op/android/<label>/` (git-ignoriert). Der Ausschnittsvergleich ist ein Python-Skript im Scratch (nicht eingecheckt): Chips je Zeile aus der Farbänderung im Bild, Füllfarben aus dem Bild abgetastet, `offByTwoPercent` je Kasten mit derselben Formel wie `scripts/lib/offbytwo.mjs`.

## Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd scripts && node --test test/)` | 147 Tests, 147 grün |
| `(cd backend/appwrite && node --test test/)` | 28 Tests, 28 grün |
| `gen-tokens --check`, `gen-icons --check`, `lint-hex`, `design-freeze --check` | alle Exit 0 (`lint-hex: sauber`, 276 Dateien) |
| Android `:app:testDebugUnitTest :app:compileReleaseKotlin` | `BUILD SUCCESSFUL in 20m 43s`: 981 Tests, 0 Fehler, 0 übersprungen (980 vorher + der neue Test); Release-Kompilierung grün |
| `scripts/diff-report --all --platform android` (Endlauf) | `android: 68 grün, 0 rot, 0 fehlt`; Endlauf gegen L1: 0 Hashes geändert, `gallery.sha256` gleich der Baseline und L1 |
| Neuer Test | `ComponentMetricsSignOffTest.tickCarryingObjectChipLabelSits1dpLower` (rot ohne L1: erwartet 3, war 0; grün mit L1); Wächter grün: `selectedPrefixedLabelSits1dpLower`, `ComponentMetricsLaterTradesTest.doneObjectChipWithoutIconIsNarrower` (21 Tests der Klasse grün), `PlaceholderUiTest` |
| `git diff --stat f9bb6b4 -- ios design fixtures scripts docs/milestones CLAUDE.md README.md android/app/src/test/goldens design/reference`; `BaupilotPaparazzi.kt`, `*ScreenCopy*`, `AppData.kt` | leer |
| `git status --porcelain` | nur `Chips.kt`, `ComponentMetricsSignOffTest.kt` und die zwei Dokumente |

### Abnahme

| Kriterium | Stand | Beleg |
|---|---|---|
| AC-1 R10 Ausschnittsvergleich erledigt und festgehalten | erfüllt | Tabelle unter R10 |
| AC-2 R10 senkrechter Versatz | erfüllt (L1 behalten) | `tickCarryingObjectChipLabelSits1dpLower` rot → grün; Gate-Tabelle: `MaRaum` hell und dunkel fallen |
| AC-3 Rest (✓-Form, Breite) beschrieben und als Lücke geführt | erfüllt | „Bekannte Lücken“, Schritt 3 unter R10 |
| AC-4 G1 geschlossen | erfüllt | `GalleryDarkSnapshotTest` grün; 0 px; Statuszeilen lösen den Widerspruch |
| AC-5 `FlUebersicht` hell ≤ 0,5 | erfüllt | 0,115025 |
| AC-6 R14 im Dokument, Historie unberührt | erfüllt | `12613c5`; `git log --oneline fc2e853..HEAD` zeigt nur `16b765a`, `f9bb6b4` |
| AC-7 Toleranzen, Referenzen, Goldens, `design/`, `fixtures/`, `scripts/`, Texte, iOS unverändert | erfüllt | leere Pfad-Diffs; `design-system.test.mjs` (T-DS-3) grün |
| AC-8 keine Regression | erfüllt | 68 von 68 grün; 66 Zeilen und 60 Galeriebilder hash-gleich |
| AC-9 Bericht nach Konvention, AC1 ehrlich | erfüllt | diese Datei; Statuszeilen in `docs/m6-offene-punkte.md`; iOS als nicht neu gemessen gekennzeichnet |

### Abweichungen vom Plan

- **Senkrechtes Δ aus der Wort-Unterkante statt der Cap-Oberkante.** Der Plan nannte die Cap-Oberkante von N, O, S und W. Gemessen schwankt die Oberkante von „S“ und „O“ wegen des Überschwingers (Referenz 1271 gegen Ist 1272 bei „Süd“ hell, obwohl die Zeile gleich liegt); die Unterkante der Wörter (keine Unterlängen) ist eindeutig. Die flachen Kappen „N“ und „W“ geben dieselben 3 px (Nord − West: Referenz 3, Ist 0, hell und dunkel). Das ändert weder die Entscheidung D-6I noch einen Wert.
- **Decke liegt in der zweiten Chipzeile** (`FlowRow`-Umbruch, y 1362–1458), nicht in der Chipzeile y 1242–1338; der Vergleich misst sie dort.
- **Schritt 3 aus dem Bild,** nicht mit einer Wegwerf-Paparazzi-Messung: die natürlichen Breiten sind die Chipbreiten im Ist-Bild (Schritt 3 erlaubte das).
- **Endlauf aus dem Gesamtlauf:** Das §4-Endmaß wurde direkt nach `:app:testDebugUnitTest :app:compileReleaseKotlin` genommen (der Lauf schreibt dieselben Snapshots), statt einen zusätzlichen reinen Snapshot-Lauf zu starten.
- **Commits:** keine; der Lauf lässt die Änderungen unversioniert.
