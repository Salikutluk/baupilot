# P3 – Farbe und Einheitlichkeit (Review-Punkte 9 und 20)

Nur ein Design-Vorschlag. Am eingefrorenen Design (`design/prototype`, `design/reference`, `design/tokens.json`) und an den Apps ist nichts geändert.

- Vorschläge: `design/proposals/ux-review/p3-colour/P3*.dc.html`. Erzeugt werden sie mit `make.mjs` als Kopien der Prototypen. Geändert sind nur Farben, Chips und Buttons. Jede Ersetzung muss greifen, sonst bricht das Skript ab.
- Kontraste: `contrast.mjs` erzeugt `contrast.txt` (WCAG-2.x-Leuchtdichte; ein Selbsttest ist eingebaut).
- Betroffene Bilder: `affected.mjs`.
- Rendern mit `node design/proposals/ux-review/render.mjs`.

## 1 Token-Änderungen

Werte als hell / dunkel. Kontraste in der Form vorher → nachher, gegen Karte (`surface`) und Seite (`bg`).

| Plattform | Token (tokens.json) | alt | neu | gegen Karte | gegen Seite |
| --- | --- | --- | --- | --- | --- |
| iOS | **`fieldBorder` (neu)**, Felder und Sekundär-Buttons; heute `border` | #E2E0DB / #2A2E33 | **#8E8A82 / #6B7178** | 1,32 → 3,44 / 1,21 → 3,35 | 1,20 → 3,13 / 1,35 → 3,74 |
| iOS | `off` (Spur eines ausgeschalteten Schalters) | #D6D4CF / #3A3F45 | **#8E8A82 / #6B7178** | 1,48 → 3,44 / 1,56 → 3,35 | 1,35 → 3,13 / 1,74 → 3,74 |
| iOS | `bar` (Tab-Leiste, untere Aktionsleisten) | #FFFFFFF2 / #17191CF2 (95 %) | **#FFFFFF / #17191C (deckend)** | Text scheint nicht mehr durch (heute ergibt Text unter der Leiste #F3F3F3 bzw. #222427) | – |
| iOS | `border` | #E2E0DB / #2A2E33 | bleibt, nur noch für Trennlinien (rein dekorativ, WCAG 1.4.11 gilt nicht) | – | – |
| Android | `outline` (Felder, Schalter-Rand) | #85736A / #A08D83 | bleibt | 3,89 / 5,17 | 4,29 / 5,85 |
| Android | `offTrack` | #F2E3DA / #38302B | bleibt. Die Grenze zieht der 2-dp-Rand in `outline` (M3) | 1,08 / 1,27 (nur die Fläche) | 1,19 / 1,43 |

- Der weiße Knopf auf `off`: hell 1,48 → 3,44, dunkel 10,62 → 4,93 (beides ≥ 3:1).
- Für die Farbrollen kommen **keine neuen Farbwerte** dazu, nur neue Zuordnungen, alles aus `core`:
  - iOS: `pSoft`/`pFg` (Eigenleistung), `iSoft`/`iFg` (läuft), `eSoft`/`eFg` (überfällig)
  - Android: `plBg`/`plFg`, `infoBg`/`infoFg`, `errBg`/`errFg`, `done`
- Android braucht bei den Tokens nichts. Dort ändern sich nur Rollen.

**Akzent gegen Rot** liegt bei 1,25:1 (dunkel 1,22), **Grün gegen Akzent** bei 1,03:1 (Android `primary` gegen `error` 1,01:1). Ein Farbwechsel behebt das nicht: Erreichen zwei Farben je 4,5:1 auf Weiß (L ≤ 0,183), bräuchte die dunklere für 3:1 untereinander L ≤ 0,028, also fast Schwarz. Deshalb gilt die Regel in Abschnitt 2: Zustände nie nur über Farbe zeigen.

## 2 Farbrollen-Regel

1. **Akzent** (`accent` / `primary`): für die **eine** Hauptaktion eines Screens (gefüllter Button) und für Links bzw. Text-Aktionen. Ausnahme: Auswahl in Navigation und Tabs (Plattform-Standard).
2. **Rot** (`danger`/`err` / `error`): nur für **Zerstörendes** (Löschen) und **Überfälliges**.
3. **Grün** (`ok`/`done`): nur für **Erledigt** (auch erledigte Prüfpunkte wie „in Ordnung“ oder „bezahlt“).
4. **Blau** (`iSoft`/`iFg` / `infoBg`/`infoFg`): **läuft / offen**. **Violett** (`pSoft`/`pFg` / `plBg`/`plFg`): **Eigenleistung**. **Bernstein** (`wSoft`/`wFg` / `warnBg`/`warnFg`): Hinweis bzw. bald fällig.
5. **Ein Zustand nie nur über Farbe**: immer mit Icon und Wort. Das gilt auch für Balkenlegenden: Farbe plus Beschriftung.

## 3 Gefundene Verstöße (Top 10)

Die Suche lief per grep über die Prototypen ohne `*Dark`; die Zahlen sind Untergrenzen.

1. **Akzent als Status-Fläche** (`aSoft`+`aFg` bzw. `primaryContainer`-Chips) in 26 Dateien. Beispiele: Gewerk „Angebote einholen“, Zeitplan „Läuft“ (iOS mit Akzentrahmen) samt Zeile in `aSoft`, Vergleich, Dokumente nach Gewerk, Leerzustand.
2. **Mehrere gefüllte Akzent-Buttons** auf einem Screen: 23 Dateien haben mehr als eine gefüllte `accent`/`primary`-Fläche (manche davon sind legitime Balken). Echte Fälle: Mängel („Als behoben markieren“ bzw. „Behoben prüfen“ als Zeilenaktion neben der roten Karte), Registrieren, GewerkEigen, Dokumente.
3. **Grün ohne „erledigt“**: „Günstigstes“ (Gewerk, Vergleich; Android zusätzlich grüne Karte), „Puffer“ und negative Abweichung in Kosten, „Eigenleistung“ als grüner Balken in Kosten.
4. **Rot ohne Zerstören oder Überfällig**: „Pflicht“ (Estrich-Belegreife), die Markierung „Mangel“ in Prüfschritten (ElRaum, MaRaum, RohbauMasse, SanGefaelle, FlBad), „Löst nicht aus“. Das sind Befunde, also eher Bernstein mit Icon, siehe offene Fragen.
5. **Eigenleistung in Info-Blau** (Zeitplan, Kosten): dieselbe Farbe wie „Offen“ bzw. „läuft“, beides ist nicht unterscheidbar.
6. **Akzent als Datenfarbe**: der Kosten-Balken „Bezahlt“ ist orange. Android dunkel: „Beauftragt“ hat #3D1A00 auf #231F1B, 1,05:1, ist also unsichtbar.
7. **Chips ohne Icon**: alle sechs Status-Labels sind heute nur farbiges Wort.
8. **Sekundär-Button-Rand** in iOS `border`, 1,32:1 („Erinnern“ in Mängel).
9. **Schalter „an“ in Grün** (`on`): verletzt Regel 3, ist aber iOS-System-Standard (offene Frage).
10. **iOS Abbrechen und Sichern** in Formularen, beide in Akzent: iOS-üblich, bleibt (offene Frage).

## 4 Status-Chips: ein Stil für sechs Labels

Bild `11-Chips.png`, Quelle `P3Chips.dc.html`.

- **Form:** Höhe 24, Innenabstand 0 8. Radius iOS 7 / Android 8. Schrift 12 (iOS 600 / Android 500). Icon 12 (Strich 2,6), Abstand 4. Icon und Wort stehen immer zusammen.

| Label | heute (iOS / Android) | Vorschlag Icon | Farbe iOS | Farbe Android |
| --- | --- | --- | --- | --- |
| Erledigt | `oSoft`/`oFg` bzw. `okBg`/`okFg`, ohne Icon | Haken | `oSoft`/`oFg` | `okBg`/`okFg` |
| Läuft | Akzent-Rahmen (`aFg`) bzw. `primary`-Rahmen | Play-Dreieck | `iSoft`/`iFg` | `infoBg`/`infoFg` |
| Geplant | `open`/`text` bzw. `planBg`/`muted` | Kalender | `open`/`text` | `planBg`/`muted` |
| Optional | nur in der Balken-Legende (gestrichelt) | Plus | transparent, gestrichelt 1 px `fieldBorder`, `muted` | transparent, gestrichelt `outline`, `muted` |
| Eigenleistung | `iSoft`/`iFg` bzw. `infoBg`/`infoFg` | Person | `pSoft`/`pFg` | `plBg`/`plFg` |
| Überfällig | `eSoft`/`eFg` bzw. `errBg`/`errFg`, ohne Icon | Warndreieck | `eSoft`/`eFg` | `errBg`/`errFg` |

- **Bald fällig** („noch 21 Tage“) behält Bernstein, **später fällig** bleibt neutral. Beide bekommen das Uhr-Icon.
- **Schriftkontrast:** mindestens 6,24:1 über alle 24 Kombinationen; die Tabelle steht in `contrast.txt`.

## 5 Hinzufügen-Buttons

**Heute gibt es 7 Varianten:**

- iOS:
  - gefüllte Akzent-Leiste unten mit „+“ (Kosten, Budget, Abschläge)
  - Listenzeile mit `aSoft`-Kachel und Akzent-Text (Gewerk, Signatur, GewerkEigen)
  - runder 44-pt-Knopf auf `surface` (Zeitplan)
  - runder 44-pt-Knopf gefüllt in Akzent (Dokumente)
- Android:
  - erweiterter FAB „+ Ausgabe“ (Kosten)
  - Tonal-Pille mit **Büroklammer** (Gewerk „Angebot hinzufügen“)
  - quadratischer FAB in `secondaryContainer` (GewerkEigen)
  - „+“-Icon in der App-Leiste (Zeitplan)

**Vorschlag:**

- **Standard: Hinzufügen-Zeile am Ende der Liste, die sie füllt.** Immer das Icon „+“ (keine Büroklammer, kein Pfeil) und die Beschriftung „<Objekt> hinzufügen“ in Akzent.
  - iOS: Kachel 32–38 in `aSoft`
  - Android: Text-Button mit „+“ in `primary`, ohne Fläche
- **Hinzufügen ist die Hauptaktion des Screens** (Kosten → Ausgabe): Dann ist es der eine Primär-Button. Beschriftung auch dann vollständig, also Android-FAB „Ausgabe hinzufügen“ statt „Ausgabe“.
- **Kopfzeile:** „+“-Icon-Button nur für den Screen als Ganzes (Zeitplan → Gewerk), mit aria-label „<Objekt> hinzufügen“.

## 6 Regel für Primär- und Sekundär-Buttons

| Stufe | iOS | Android | Wann |
| --- | --- | --- | --- |
| Primär | gefüllt `accent`, Schrift `onAccent`, H 50, R 14 | gefüllt `primary`, Schrift `onPrimary`, H 48, Pille | genau **eine** pro Screen, die Hauptaktion |
| Sekundär | Kontur 1 px `fieldBorder` (≥ 3:1), Schrift `text` | Kontur 1 dp `outline`, Schrift `text` | weitere Aktionen, **alle Zeilen- und Kartenaktionen** |
| Text bzw. Link | nur Text in `accent` | nur Text in `primary` | Navigation, „Bearbeiten“, Hinzufügen-Zeile |
| Zerstörend | Text oder Kontur in `danger` plus Wort „Löschen …“ | dito mit `error` | nur Löschen oder Entfernen |

Folge in Mängel: „Als behoben markieren“ bzw. „Behoben prüfen“ wird Sekundär. Die rote Überfällig-Karte steht dann nicht mehr neben einer orangen Fläche, die gleich hell ist (1,25:1).

## 7 Wie viele Referenzbilder und Goldens sich ändern

Ermittelt mit `affected.mjs`, einer Heuristik über die Prototypen der 72 Zeilen in `design/screens.md`. Jede Änderung trifft hell **und** dunkel.

| | iOS hell | iOS dunkel | Android hell | Android dunkel |
| --- | --- | --- | --- | --- |
| Referenzbilder `design/reference/<p>` (je 72) | **54** | **54** | **21** | **21** |
| App-Goldens der Screens | 54 | 54 | 10 | 10 |
| Galerie-Goldens (geschätzt aus den Galerie-Seiten mit TabBar, BottomActionBar, Toggle, FormField, StatusBadge, ScheduleChart, SettingsRow) | ca. 10 | ca. 10 | ca. 3–4 (Chips, Buttons, Listen) | ca. 3–4 |

- **iOS:**
  - 108 von 144 Referenzbildern, gleich viele App-Goldens, dazu rund 20 von 68 Galerie-Goldens.
  - Allein die drei Tokens treffen 46 Screens: `bar` 26, `fieldBorder` 17, `off` 14.
  - Unverändert bleiben nur die Prüfschritt-Screens ohne Tab-Leiste und Felder (Erd, Rohbau, El…, San…, Es…, FlBad, MaRaum, PlanAnpassen, FotoQuelle, MailVorschau, AbnPruefung).
  - **Das ist praktisch „alle“:** Neu aufnehmen, Seite-an-Seite-Bild und die Prüfung mit ≤ 1,5 % pro Golden (CLAUDE.md) betreffen den ganzen Satz.
- **Android:**
  - 42 von 144 Referenzbildern (21 Screens, nur durch Rollen). App-Goldens: 20, dazu wenige Galerie-Seiten.
  - Kein Token ändert sich, also **nicht „alle“**.
  - Die Rollen-Suche ist eine Untergrenze: Akzent-Chips auf Home oder Leerzustand fängt das Muster nicht.
- **Wichtig:** Die 68 bestehenden Screens sind laut CLAUDE.md eingefroren. Diese Änderung braucht eine ausdrückliche Entscheidung des Nutzers, wie M10-D5 bzw. die Ausnahme vom 20.12.2026.

## 8 Bilder

1. `01-Ausgabe_ios.png`: Formular. Feldrahmen in `fieldBorder` (3,4:1), vorher kaum sichtbar.
2. `02-Ausgabe_android.png`: Formular Android. Unverändert, `outline` erfüllt 3:1 schon.
3. `03-Zeitplan_ios.png`: Chips mit Icon, „Läuft“ in Blau ohne Akzent-Zeile, Eigenleistung in Violett, **Tab-Leiste deckend** (vorher scheint „Sanitär & Heizung“ durch).
4. `04-Zeitplan_android.png`: dieselben Chips in M3-Form, laufende Zeile ohne Akzentfläche.
5. `05-AbnMaengel_ios.png`: Überfällig mit Warndreieck, Fristen mit Uhr, Zeilenaktionen als Sekundär-Kontur.
6. `06-AbnMaengel_android.png`: dito Android, „Behoben prüfen“ als Kontur.
7. `07-Kosten_ios.png`: Balken Bezahlt = Grün, offen = Blau, Eigenleistung = Violett, Puffer in Textfarbe.
8. `08-Kosten_android.png`: dito, „Beauftragt“ dunkel jetzt sichtbar, FAB „Ausgabe hinzufügen“.
9. `09-Gewerk_ios.png`: Phase „Angebote einholen“ als Läuft-Chip (Blau, Play-Icon), „Günstigstes“ neutral.
10. `10-Gewerk_android.png`: dito, grüne Karte entfernt, „Angebot hinzufügen“ als Text-Button mit „+“.
11. `11-Chips.png`: Chip-Blatt mit sechs Status-Chips, Primär, Sekundär, Hinzufügen, Feld, Schalter aus/an (iOS und Android, hell und dunkel). Die Schrift folgt der Render-Plattform; deshalb erscheint im iOS-Bild auch der Android-Abschnitt in Inter und umgekehrt.

Einzel-Renders: `renders/<Screen>_<ios|android>_<light|dark>[_vorher].png`, außerdem `renders/Chips_*`.

## 9 Offene Fragen

1. **Schalter „an“**: Grün als iOS-System-Standard behalten (Ausnahme zu Regel 3) oder auf Akzent umstellen? Android nutzt schon `primary`.
2. **„Mangel“-Befunde in Prüfschritten**: heute rot. Vorschlag Bernstein mit Warn-Icon, Rot erst, wenn die Frist überschritten ist. Gewünscht?
3. **Zeitplan ZP-3** (laufende Zeile in `aSoft` hinterlegt) wird hier zurückgenommen, weil es eine Akzentfläche für einen Status ist. Ersatz: blauer Chip, fette Zeile, „Heute“-Linie. Einverstanden, oder die Zeile in `iSoft` hinterlegen?
4. **`fieldBorder` als eigener Token** (Vorschlag) oder `border` global anheben? Global würde jede Trennlinie dunkel und schwer.
5. **Schaltwert**: `off` und `fieldBorder` teilen den Wert #8E8A82 / #6B7178. Einen Token „controlOutline“ daraus machen?
6. **Tab-Auswahl und iOS-„Abbrechen“** in Akzent als Plattform-Ausnahme festschreiben?
7. **Umsetzung erst nach Freigabe**: iOS heißt praktisch alle Goldens neu aufnehmen (siehe Abschnitt 7), Android rund 30 %. Gemeinsam mit anderen P-Paketen bündeln?
8. **Allowlist im Audit**: Es geht um die 10 Kontrast-Einträge für Zeitplan, je 5 Tab-Labels hell und dunkel, in `ios/BaupilotUITests/AccessibilityAuditUITests.swift` (`AuditAllowlist`, Zeilen 186–195). Mit deckendem `bar` sollten sie überflüssig werden und dann entfernt werden. Das ist nur am Prototyp gefolgert, nicht im Simulator geprüft.
