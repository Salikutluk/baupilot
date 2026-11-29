# M2 Abschluss · Offene Punkte

Lauf `48d439e9` vom 29.11.2026, Branch `feat/m2-offene-punkte-md` (Basis `5dc9eab`, M0–M8 gemergt). Auftrag (Klärung `scope-of-work`): die Snapshot-Lücke R11 / AC1 aus `docs/m2-offene-punkte.md` (Z. 62–68, Z. 86) schließen, die acht M2-Screen-Snapshots (Login, Home, Zeitplan, Profil, je hell und dunkel) auf beiden Plattformen (`platform-scope`). Toleranzen bleiben unverändert (iOS Präzision 0,995 / Wahrnehmung 0,98, Android 0,5 %; `tolerance-policy`). Was sich nicht schließen lässt, wird mit Zahlen als offen dokumentiert. R2/D21, R17, R18, D5 und D12 gehören nicht zum Lauf (`known-gaps-in-scope`).

**Ergebnis in einem Satz:** Android ist 8/8 grün (seit M7 Hebel 9a, hier erneut gemessen, keine Codeänderung). iOS bleibt 0/8: beide Hebel, die noch offen und begründet waren, sind gemessen und verworfen; im Baum steht keine Produktionsänderung.

## Baseline (Schritt 0, vor jeder Quelländerung)

| Messung | Ergebnis |
|---|---|
| `(cd scripts && node --test test/)` | 151 Tests, 151 grün |
| `design-freeze --check`, `gen-tokens --check`, `lint-hex`, `gen-icons --check` | alle Exit 0 |
| iOS `ScreenSnapshotTests` (`xcodebuild test`, iPhone 15, iOS 26.2), Lauf 1 | 68 Tests, 68 erwartete Fehlschläge, 0 unexpected |
| iOS, Lauf 2 + `diff-report --baseline` | `changed` leer (deterministisch); Report als `build/m2-abschluss/ios/baseline/unstable.json` |
| `diff-report --all --platform ios` | 0 grün, 68 rot, 0 fehlt; Summe der Sidecar-`value` über alle 68 Zeilen: **66,40055084** (D-A1-Vergleichswert) |
| Android, 8 M2-Klassen (`:app:testDebugUnitTest --tests 'de.baupilot.snapshot.{Login,Home,Zeitplan,Profil}*'`) | `BUILD SUCCESSFUL in 1m 33s`; `diff-report --all --platform android`: 8 grün, 0 rot (60 „fehlt“ im gefilterten Lauf, ohne Bedeutung) |

Die acht iOS-Werte stimmen mit `docs/m7-ios-offene-punkte.md` (Z. 339–352) überein. Android: Zweig 0-B (alle acht grün), daher keine Codeänderung (D-A2).

## Entscheidungen

| # | Entscheidung | Grund |
|---|---|---|
| D-A1 | Annahmeregel = M7 D17 unverändert: Ein Hebel bleibt nur, wenn (a) kein grüner iOS-Snapshot rot wird, (b) die Zahl der grünen steigt **oder** die Summe der `value` über alle 68 sinkt und keine Zeile um mehr als 0,0005 schlechter wird, (c) jede geänderte Maßangabe ihre Prototypzeile nennt. Sonst zurückgesetzt und mit Zahlen dokumentiert. | Die M2-Komponenten teilen sich Code mit allen 68 Screens. |
| D-A2 | Android: nur prüfen, solange die Baseline grün ist. | 8/8 ist in `m7-android` (Z. 123–130) und `m8-abschluss` (Z. 69) dokumentiert und wurde bestätigt. |
| D-A3 | Kein Schriftentausch auf iOS. | Gemessen, siehe nächsten Abschnitt: Google-Fonts-Inter hat dieselben Advances und dasselbe Kerning wie die eingebettete Datei. |
| D-A4 | Ein Hebel zur Grundlinie hätte nur iOS 18+ betroffen (`TextRenderer` ist iOS-18-API, Ziel ist 17.0). | Wurde nicht gebaut (Hebel B widerlegt), bleibt als Randbedingung für einen späteren Versuch. |
| D-A5 | Ausgeschlossen: CG-Schrift-Flags nur im Test, dickere Glyphen, Einzel-Offsets, Text als Bild. | D10 (Snapshot zeigt, was das Gerät zeichnet), „1:1“ in `CLAUDE.md`, Review-Verlauf M2. |

## Inter-Build-Messung (widerlegt die offene M8-Hypothese)

Die offene Hypothese aus `docs/m8-abschluss-offene-punkte.md` (Z. 26) lautete: Die iOS-Referenzen könnten von einem anderen Inter-Build stammen als dem eingebetteten. Ergebnis: **nein**. Rezept zum Nachmessen:

1. Die Prototypen laden `https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700` (`design/prototype/IosHome.dc.html:11`, alle 136 Prototypdateien).
2. Mit einem Linux-Chrome-User-Agent liefert Google Fonts eine variable latin-woff2-Datei: `fonts.gstatic.com/s/inter/v20/UcC73FwrK3iLTeHuS_nVMrMxCp50SjIa1ZL7.woff2`, sha256 beginnt mit `3100e775`, endet auf `4c62`.
3. Die Datei ist `Version 4.001;git-66647c0bb`, Achse nur `wght` 100–900 (kein `opsz`), hhea 1984 / −494 / 0, UPM 2048. Die eingebetteten Dateien sind `Version 4.001;git-9221beed3`.
4. `hb-shape` für „Übersicht der Gewerke“, „Willkommen zurück“, „Estrich · Belegreife 72 %“ und „Tav. Wy. AV To“ bei wght 400 / 600 / 700, beide Builds verglichen:
   - Advances und Kerning sind identisch; nur die Glyph-IDs unterscheiden sich (die Google-Fonts-Datei ist ein Subset).
   - Glyph-Bounding-Boxes sind bis ≤ 0,8 / 2048 Einheiten gleich.
   - Die Flächen unterscheiden sich nur durch die überlappenden Konturen der variablen Schrift, die gleich rastern.
   - Einzige Ausnahme: der Advance von `2` bei 700 ist 1290 gegen 1289 Einheiten.

Anders als bei Roboto auf Android (M8 D-P1) ist ein Schriftentausch auf iOS also kein Hebel. Die Messung lief während der Planung; dieser Lauf hat den Abruf nicht wiederholt (kein Netzzugriff nötig).

## Hebel

| Hebel | Variante | grün vorher → nachher | Summe `value` vorher → nachher | geänderte Zeilen | Zeilen schlechter als −0,0005 | Entscheidung |
|---|---|---|---|---|---|---|
| B: Glyph-Grundlinie auf ganzes Geräte-Pixel | nur Diagnose (Schritt 1), keine Produktionsänderung | 0 → 0 | 66,40055084 (unverändert) | — | — | **widerlegt**, Schritt 2 nicht gebaut |
| A: CSS-Mittenrundung bei Halbpixel-Ties (`CssCenterLayout`) | eine Variante, vier Einsatzstellen | 0 → 0 | 66,40055084 → 66,40055084 | 0 von 68 | 0 | **verworfen** (D-A1 b), Baum zurückgesetzt |

### Hebel B: Grundlinie auf ganzem Pixel (widerlegt)

Hypothese: Skia rundet die Glyph-y auf ganze Pixel, SwiftUI setzt den Text-Ursprung auf das 1/3-pt-Raster, die Grundlinie läge bei 15 pt 0,59 px neben dem Raster und verschmiere jede Ober- und Unterkante über zwei Pixelzeilen.

Gemessen vor jeder Produktionsänderung:

- **Fixture** (Test-Entwurf, nicht committet): `Text("HHHH")` mit `.interText(size, .regular, …, .single)` für die elf Größen 11, 12, 13, 14, 15, 16, 17, 20, 24, 30 und 32 (die Größen der M2-Screens und ihrer gemeinsamen Komponenten) sowie `GreedyLabel` 15 pt, über denselben Snapshot-Pfad wie die Screens gerendert (gleiche Trait-Collection und `Snapshotting`-Strategie), schwarz auf weiß. Letzte Tintenzeile der Stammspalte des `H` muss mindestens 90 % der vollen Deckung haben. Ergebnis: **grün bei allen zwölf Fällen**, es gibt keine teilweise gedeckte Unterkante.
- **Echte Bilder** (Python-Skript, nicht committet): Zeilensummen der Tinte in `design/reference/ios/Login_light.png` gegen `build/snapshots/ios/Login_light.png`. Referenz und Ist haben dieselbe scharfe Unterkante auf derselben Pixelzeile:

  | Textzeile (Zeilen) | Zeile | Referenz | Ist |
  |---|---|---|---|
  | 629–672 | 662 → 663 (Grundlinie) | 197 → 36 | 193 → 30 |
  | 629–672 | 637 → 638 → 639 (x-Höhe) | 29 → 118 → 224 | 29 → 128 → 226 |
  | 696–738 | 728 → 729 (Grundlinie) | 203 → 37 | 196 → 28 |
  | 696–738 | 703 → 704 → 705 (x-Höhe) | 38 → 128 → 244 | 37 → 142 → 248 |

  Die Zeilen beginnen und enden bei Referenz und Ist auf denselben Pixelzeilen (z. B. 393–459 in beiden). Der Unterschied sind wenige Prozent Tinte in der Randzeile, kein Versatz der Grundlinie um 0,59 px.

Entscheidungsgate: Test und Realbild stimmen überein, die Hypothese ist widerlegt. Beide Diagnose-Tests und der dafür angelegte Hilfscode (`renderImage` in `ReferenceSnapshot`) wurden gelöscht, weil sie nur eine Tatsache festhielten, von der nichts abhängt (D-A1, I7). Schritt 2 (Produktionsänderung) entfällt.

### Hebel A: CSS-Mittenrundung (verworfen)

Vorbedingung gemessen: In `Home_light` liegen Titel, Untertitel und Status-Badge der Gewerke-Zeilen 1–3 um **1 Pixel höher** als in der Referenz (bestes vertikales Verschieben −1; Titel Δ 168 943 → 63 895, Badge 161 558 → 102 054 bei Zeile 1), das Chevron (16 pt in 40 pt, kein Tie) liegt gleich. Die Halbpixel-Ties 39/40 (Textspalte) und 25/40 (Badge) passen dazu.

Gebaut und wieder entfernt (Patch und Layout im Lauf-Scratch, nicht im Baum):

- `CssCenter.offset(container:child:scale:)` = `floor(((H − h)/2·s + 0,5))/s` und ein `CssCenterLayout` (HStack-Verteilung der Breiten, Kinder vertikal auf dieses Pixel gesetzt, `firstTextBaseline` des ersten Kindes weitergereicht).
- Einsatzstellen mit je einer geprüften Prototypzeile, jede lautet `align-items: center`: `ListRow.row` → `IosHome.dc.html:52`, Text-Kachel → `:53`, `DocumentTile` → `:69`, `SectionHeader`-Link → `:48`.
- Rot-zuerst: ein gerendertes `ListRow`-Fixture (16-pt-Titel, 13-pt-Untertitel, Kachel 48×40, Trailing wie Home) bei Zeilenanfang 0,25 pt lieferte als letzte Tintenzeile des Titel-`H` 85 statt der erwarteten 86; mit dem Hebel 86.
- **Phasen-Messung des Fixtures** (zwölf Zeilenanfänge von 0 bis 11/12 pt): ohne Hebel liegt der Titel bei den Phasen 2/12, 3/12, 6/12, 7/12, 10/12 und 11/12 ein Pixel zu hoch, mit Hebel bei **allen zwölf** auf dem erwarteten Pixel. Auf dem 1/3-Raster (Phasen 0, 1/12, 4/12, 5/12, 8/12, 9/12) setzt SwiftUI den Tie schon nach unten.
- **Echte Screens:** `ScreenSnapshotTests` (68) danach: 68 erwartete Fehlschläge, `diff-report --baseline … --unstable …` Exit 0, `changed` leer, Summe 66,40055084 → 66,40055084, null geänderte Zeilen. Die Sha-256 aller 68 Bilder sind gleich der Baseline. Die letzte Tintenzeile des „E“ von „Elektriker“ in `Home_light` ist vorher wie nachher 1063 (Referenz 1064).

Auswertung: Der Tie-Versatz existiert im Fixture bei Zeilenanfängen zwischen den Pixeln, aber die echten Screens liegen auf Phasen, bei denen SwiftUI den Tie schon wie Chrome auflöst. Der 1-Pixel-Versatz der Home-Zeilen hat damit eine andere Ursache als die Mittenrundung. Eine Korrektur der Variante (Stoppregel: eine Variante plus höchstens eine Korrektur) gibt es nicht: Ein Hebel ohne jede Wirkung hat keine Einsatzstelle, die man streichen könnte. D-A1 (b) ist nicht erfüllt, der Baum ist zurückgesetzt (I7: `diff-report --baseline` Exit 0, `changed` leer, `git status` ohne Fremddatei).

Ungeprüfte Spur für einen späteren Versuch (nicht Teil dieses Laufs, nicht gebaut): Bei 16 pt ist die exakte Ascent 15,5 pt. Der Text-Ursprung liegt dadurch 0,5 pt (1,5 px) neben der Chrome-Grundlinie, ein Tie im Text-Alignment-Guide statt in der Zentrierung. Das ist der Rest, den Hebel B bei 15 pt (Abstand 0,47 pt) nicht gezeigt hat, und er wäre mit eigener Messung zu prüfen.

## Messwerte der 8 M2-Snapshots je Plattform (vorher = nachher)

**iOS** (Übereinstimmung, gefordert 0,995; Lage-Anteil aus `m7-ios`):

| Screen | hell | dunkel |
|---|---|---|
| Login | 0,981430 | 0,980209 |
| Home | 0,981140 | 0,980164 |
| Zeitplan | 0,984680 | 0,984055 |
| Profil | 0,984055 | 0,983292 |

Alle acht rot. Der Schlusslauf (nach dem Zurücksetzen, `BaupilotTests` komplett) liefert dieselben Werte (`changed` leer).

**Android** (erlaubt 0,5 % abweichende Pixel; ein grüner Test schreibt im Sidecar kein `value`, daher der `offByTwoPercent`-Wert aus `diff-report`, wie in `m7-android`):

| Screen | hell | dunkel |
|---|---|---|
| Login | grün, 0,103 | grün, 0,083 |
| Home | grün, 0,217 | grün, 0,190 |
| Zeitplan | grün, 0,231 | grün, 0,194 |
| Profil | grün, 0,129 | grün, 0,106 |

## Bekannte Lücken

- **R11 / AC1 auf iOS bleibt offen:** 0 von 8 (und 0 von 68) grün, Werte 0,9802–0,9847 gegen 0,995. Ursachenklasse unverändert Glyphen-Raster (Lage-Anteil 0,10–0,25 laut `m7-ios`, also kein reines Layoutproblem). Die Obergrenze für reine Layout-Hebel liegt bei etwa 0,985–0,987.
- **Auch die beiden letzten begründeten Hebel sind jetzt gemessen:** Grundlinie auf ganzem Pixel (widerlegt), CSS-Mittenrundung (wirkungslos). Der Inter-Build ist kein Unterschied (widerlegt). Bereits früher verworfen: `alignmentGuide`-Tie, `.layoutPriority`, ganzzahlige Layout-Höhe, Spikes 8a-1, 8a-2, 8b (`m7-ios` Z. 320–322).
- **R2/D21, R17, R18, D5, D12** bleiben wie in `docs/m2-offene-punkte.md` dokumentiert offen (nur Verweis; keine Zeile dazu geändert).
- Der iOS-17-Pfad eines `TextRenderer`-Hebels ließe sich hier nicht testen (keine iOS-17-Runtime installiert, `m0`).

## Verifikation

| Befehl | Exit | Ergebnis |
|---|---|---|
| `(cd scripts && node --test test/)` (vorher und nachher) | 0 | 151 Tests, 151 grün |
| `scripts/design-freeze --check`, `gen-tokens --check`, `lint-hex`, `gen-icons --check` | je 0 | wie Baseline |
| `xcodebuild test … -only-testing:BaupilotTests` (iPhone 15), Schlusslauf | nicht erfasst (`** TEST FAILED **` durch die 68 erwarteten Fehlschläge) | 865 Tests, 68 Fehler, 0 unexpected: genau die 68 `ScreenSnapshotTests`; `GallerySnapshotTests`, `ReferenceCanarySnapshotTests`, `TypographyTests` und alle `ComponentMetrics*`-Suiten grün, Goldens unverändert |
| `scripts/diff-report --all --platform ios --baseline … --unstable …` (Schlusslauf) | 0 | 0 grün, 68 rot, `changed` leer (I7, I11) |
| Android 8 M2-Klassen, Schlusslauf | 0 | `diff-report`: 8 grün, 0 rot |
| `git diff --exit-code 5dc9eab -- android/ design/ ios/` | 0 | keine Änderung (I1, I2, I3, I6, I10) |

Nicht erneut gelaufen: die XCUITests (`BaupilotUITests`) und der volle Android-Lauf. Gegenüber dem Checkpoint ändert dieser Lauf keine Datei unter `ios/`, `android/`, `design/` oder `scripts/`; beide Läufe wären eine Wiederholung der dokumentierten Ergebnisse von M8 (`docs/m8-abschluss-offene-punkte.md`).

## Übergabe

- Nichts committet (Vorgabe des Laufs). Geändert sind nur diese Datei (neu) und zwei Statuszeilen in `docs/m2-offene-punkte.md`.
- Messartefakte liegen unter `build/m2-abschluss/` (git-ignoriert): Baseline-Reports, beide Lauf-Logs, Hebel-A-Summary.
- Operator-Schritt: CI nach dem Merge beobachten. Die iOS-Screen-Snapshots bleiben dort wie bisher rot (Artefakte `build/snapshots/*`, wie in `docs/m2-offene-punkte.md` beschrieben).
- `docs/m8-abschluss-offene-punkte.md` bleibt unverändert: Kein Hebel wurde übernommen, die Statuszeile dort (Z. 26) bleibt gültig; die Inter-Hypothese ist hier widerlegt, siehe Abschnitt „Inter-Build-Messung“.
