# UX-Review 2 · P2 Farbe und Konsistenz (Review-Punkte 9 und 20)

## Anlass

Review-Punkt 9: Farben tragen keine feste Bedeutung. Grün steht für „erledigt“, aber auch für „Puffer“, „Günstigstes“ und die Eigenleistung; Rot (bzw. das rotnahe Akzent-Orange) für überfällig, für Befunde und für die Hauptaktion. Feldränder (`border` #E2E0DB) und die Aus-Spur der Schalter (`off`) liegen bei 1,2–1,7 : 1 und sind kaum zu sehen. Die iOS-Tab-Leiste ist zu 95 % deckend; der durchscheinende Inhalt löst den Kontrast-Befund des iOS-Audits aus (10 Allowlist-Einträge).

Review-Punkt 20: Gleiche Dinge sehen verschieden aus. Sechs Statuswörter in drei Chip-Formen, sieben Varianten von „hinzufügen“, mehrere Vollton-Knöpfe auf einer Karte.

Entscheidung des Nutzers vom 27.12.2026 zum Entwurf P3-Farbe („Do all of them with your recommendations“): Punkte 9 und 20 und Entscheidung E umsetzen, iOS-Tab-Leiste und Abschläge-Leiste deckend, Feldrand und Aus-Spur ≥ 3 : 1, die Farbrollen unten, ein Chip-Stil, ein Hinzufügen-Stil, eine Knopf-Regel. Eingefrorene Screens und Referenzen dürfen dafür geändert werden.

Entwurf: `design/proposals/ux-review/p3-colour/` und `docs/ux-review-design/p3-colour/NOTES.md` (Entwurfs-Worktree). Dieses Dokument ist die verbindliche Spezifikation für die Plattform-Umsetzung. Quelle der Wahrheit sind die geänderten Prototypen unter `design/prototype/`, `design/tokens.json` und die neuen Referenzen. Vorher/Nachher-Bilder: `docs/ux-review-2/farbe/` (ein Bild je Screen und Plattform, `00_Uebersicht.png` mit fünf Beispielen).

## Entscheidungen

### FA-1 · Tokens (nur iOS)

| Token | alt hell / dunkel | neu hell / dunkel | Kontrast zu `surface` (Karte) vorher → nachher, hell · dunkel | Kontrast zu `bg` (Seite) vorher → nachher, hell · dunkel |
|---|---|---|---|---|
| `fieldBorder` (neu) | – (bisher `border` #E2E0DB / #2A2E33) | #8E8A82 / #6B7178 | 1,32 → 3,44 · 1,21 → 3,35 | 1,20 → 3,13 · 1,35 → 3,74 |
| `off` (Schalter-Spur aus) | #D6D4CF / #3A3F45 | #8E8A82 / #6B7178 | 1,48 → 3,44 · 1,56 → 3,35 | 1,35 → 3,13 · 1,74 → 3,74 |
| `bar` (Tab- und untere Aktionsleiste) | #FFFFFFF2 / #17191CF2 | #FFFFFF / #17191C (deckend) | – | durchscheinender Text ergab #F3F3F3 / #222427 unter den Tab-Labels, jetzt reines `bar` |

- Knopf auf Spur (Schalter aus): hell 1,48 → 3,44, dunkel 10,62 → 4,93.
- `border` bleibt unverändert und gilt nur noch für Trennlinien und Kartenränder.
- `barSolid` (Ergänzung aus UX-10, `scripts/tokens-supplement.json`) ist jetzt gleich `bar`. Er bleibt stehen, damit kein App-Code bricht; die Plattformen dürfen ihn durch `bar` ersetzen.
- **Android:** keine Token-Änderung. `outline` #85736A / #A08D83 liegt bei 3,89 / 5,17 zur Karte und 4,29 / 5,85 zur Seite. Feldränder nutzen `outline`, `outlineVariant` nur Trennlinien und Karten.
- Generiert mit `scripts/gen-tokens`: `ios/Baupilot/DesignSystem/Tokens.swift` (bar, off, neu `fieldBorder`). `Tokens.kt` ist unverändert.

**fieldBorder gilt für:** alle Eingabefelder (34–56 pt hoch), Textbereiche und die 120-pt-Box, Auswahl-Chips in Formularen (Abschlag, Geldquelle, RechnungPruefen, MaRaum), Options-Knöpfe in AbnMaengel/AbnMangel, die Kontur sekundärer Knöpfe (FA-6) und den gestrichelten Rand des Chips „Optional“.

### FA-2 · Farbrollen

| Rolle | iOS | Android | Bedeutung |
|---|---|---|---|
| Akzent | `accent`, `aSoft`/`aFg` | `primary`, `primaryContainer` | die eine Hauptaktion je Screen, Links, Auswahl (Tab, Segment) |
| Gefahr | `err`, `eSoft`/`eFg` | `error`, `errBg`/`errFg` | nur zerstörende Aktionen (Löschen) und Überfälliges |
| Erledigt | `ok`, `oSoft`/`oFg` | `okFg`, `okBg` | nur „erledigt/bezahlt“ |
| Läuft/offen | `iFg`, `iSoft` | `infoFg`, `infoBg` | läuft, heute, beauftragt-offen, Angebote einholen |
| Eigenleistung | `pFg`, `pSoft` | `plFg`, `plBg` | Eigenleistung |
| Warnung | `wFg`, `wSoft` | `warnFg`, `warnBg` | bald fällig, Befund (Mangel, Fehlt, Pflicht, Mit Vorbehalt), Vergleichen/Anfragen |
| Neutral | `text`, `muted`, `chip`, `open` | `onSurface`, `muted`, `surfaceContainerHigh` | Günstigstes, Puffer, später, geplant |

Regel: **Ein Zustand wird nie nur durch Farbe gezeigt**, immer mit Icon oder Wort. Begründung: Akzent gegen Gefahr 1,25 / 1,22 : 1, Erledigt gegen Akzent 1,03 / 1,44 : 1, Android `primary` gegen `error` 1,01 : 1.

### FA-3 · Was sich an Farben verschiebt

- Befund-Markierungen in den Prüfschritten („Mangel“, „Fehlt“, „Pflicht“, „Mit Vorbehalt“, Ergebnis-Zeilen) sind jetzt **Warnung** (Bernstein), nicht Rot. „Löschen“ bleibt Rot.
- Zeitplan: Die laufende Zeile ist nicht mehr getönt; der Punkt ist `iFg`/`infoFg`, der Chip „Läuft“ blau mit Play-Icon (Entscheidung ZP-3). Balken „Läuft“ ebenso.
- Kosten: Balken Bezahlt = Erledigt, Beauftragt-offen = Läuft, Eigenleistung = Lila. „Puffer“ und eine fallende Δ sind neutral (`text`).
- „Günstigstes“ (Gewerk, Vergleich) ist ein neutraler Tag; die grüne Bestes-Angebot-Karte auf Android entfällt.
- Home: Badge „Beauftragt“ blau, „Vergleichen“ und „Anfragen“ Bernstein (Android „Anfragen“ nicht mehr Akzent-Kontur).
- Dokumente: die fällige Rechnung ist Bernstein statt Akzent.

### FA-4 · Deckende Leisten

iOS-Tab-Leiste und alle unteren Aktionsleisten (`bar`, z. B. Kosten, Abschläge) sind deckend. Kein Material/Blur. Android unverändert (Navigationsleiste ist schon deckend).

**FA-4a · Deckende Statusleiste der Tab-Wurzeln (iOS)** – kleine Entscheidung vom 28.12.2026 nach der Empfehlung, aus demselben Grund wie die deckende Tab-Leiste (Entscheidung E): Auf jeder Tab-Wurzel (Übersicht, Zeitplan, Kosten, Abnahmen inkl. Offene Mängel, Dokumente) liegt hinter der Statusleiste eine Fläche in der Seitenfarbe `bg`, 47 pt hoch wie die Statusleiste des Prototyps, dort beginnt der Kopf der Tab-Wurzel (`SyncBannerSlot` in `ios/Baupilot/App/AppShell.swift`; mit Sync- oder Beispiel-Streifen füllt dieser Streifen die Statusleiste wie bisher). Gescrollter Inhalt liegt so nicht mehr unter der Uhr. Bei Scroll-Position 0 hat die Fläche die Farbe der Seite; in Snapshots gibt es keinen sicheren Bereich, die Fläche ist 0 pt hoch. **Betroffene Referenzen: keine** (alle Goldens unverändert). Dazu scrollen Audit und XL-Test mit einem gehaltenen Ziehen (ohne Schwung) und messen erst, wenn zwei Bildschirmfotos im Abstand von 0,2 s gleich sind (`swipeUpAndSettleScreen` in `ios/BaupilotUITests/ScrollSettling.swift`); vorher endete das Wischen mit Schwung an wechselnden, auch gebrochenen Positionen, und der Audit meldete die Chips „Beauftragt“, „Vergleichen“, „Anfragen“ auf Home (Kontrast 8–10 : 1 laut Tokens) mal mit, mal ohne „Contrast failed“. **Stand 28.12.2026: nicht ganz behoben.** Mit der Fläche läuft auf Home kein Text mehr unter die Uhr. Der Audit auf den Tab-Wurzeln (Home, Zeitplan, Dokumente, AbnGewerke, AbnMaengel; Kosten ist nicht in der Audit-Liste der 34 Screens) und der XL-Test waren in 2 von 3 Läufen grün. Im dritten Lauf meldete der Audit auf Home dieselben drei Chips mit „Contrast failed“ und zweimal „Potentially inaccessible text“. Nach dem Wechsel auf den vollen 44-pt-Rahmen des Projekt-Labels (docs/ux-review-2-felder.md, Allowlist AbnMaengel) dasselbe Bild in 2 von 3 Läufen; das Bildschirmfoto des Befunds zeigt einen ruhigen Bildschirm mit vollständig sichtbaren Chips, das Wischen ist also nicht die Ursache. Kein Allowlist-Eintrag; offener Punkt für den Nutzer.

**Stand 29.12.2026: behoben (Test-Harness, kleine Entscheidung des Koordinators vom 29.12.2026 nach der Empfehlung, Option 1).** Ursache: Nach dem Scrollen lag die oberste Zeile von Home („Heute wichtig“, Zeile 0, 52 pt hoch) bei y = −14,67 pt, also teilweise unter dem oberen Bildschirmrand. Die Element-Erkennung des Audits scrollt ein so angeschnittenes Element selbst ins Bild (auf −5,0 pt), mitten in seinen Prüfungen, und misst Farben und Texte danach an der alten Stelle. Daher wechselnd „Contrast failed for SwiftUI.AccessibilityNode“ und „Potentially inaccessible text“ ohne Element. **Nachweis, dass die Meldungen falsch waren:** Die Element-Bilder des Audits zeigen genau die Token-Farben (hell #1E40AF auf #E3EBFC, #78350F auf #FEF3C7; dunkel #93C5FD auf #1A2740). Gemessen: „Beauftragt“ 7,29 : 1 hell / 8,27 : 1 dunkel, „Vergleichen“/„Anfragen“ 8,15 : 1 / 9,23 : 1; alle iOS-Chip-Paare ≥ 5,39 : 1, alle Android-`StatusChipColors` ≥ 7,22 : 1. Keine Token- und keine Bildänderung. Ohne Erfolg versucht: Audit in mehrere Aufrufe getrennt (3–4 von 10 Läufen rot), Inhalt per `safeAreaPadding` unter der Statusleiste beginnen lassen (der Audit beachtet es nicht; zurückgenommen). **Änderung:** Nach dem Scrollen zieht `alignTopEdge()` (`ios/BaupilotUITests/ScrollSettling.swift`) den Inhalt so weit nach unten, dass kein Blatt-Element mehr vom oberen Rand angeschnitten ist, dann wird erneut auf ein ruhiges Bild gewartet. Gilt für alle 34 Screens des Audits. Alle Audit-Prüfungen bleiben an, keine Ausnahme, kein Screen aus dem Audit genommen. **Läufe:** Home × 10: 10 grün (jeder Lauf: ein Zug, danach nichts angeschnitten). Voller Audit (34 Screens, hell + dunkel) × 5: 4 grün, 1 rot – Lauf 1 meldete zweimal „Contrast nearly passed“ auf Login hell, im ersten Audit vor dem Scrollen (diese Stelle ändert Option 1 nicht); es war der erste Screen nach dem Umschalten des Simulators. Gemessen auf dem Bild des Befunds: Platzhalter 4,61 : 1, orange Links 4,71 : 1 (≥ 4,5 : 1). Login × 10 danach: 10 grün. Home in allen 5 Läufen grün. Volle iOS-Suite einmal (1322 Tests): 1321 grün, 1 rot – „Audit failed to complete in time“ auf AbnSignatur hell, ebenfalls im ersten Audit vor dem Scrollen (in den 5 vollen Audit-Läufen grün; gleiche Art wie der einmalige XL-Timeout auf SanGefaelle, offener Punkt). Home grün.

### FA-5 · StatusChip (ein Stil für alle Statuswörter)

Maße: Höhe 24, Innenabstand 0 8, Abstand Icon–Text 4, Icon 12 (Strich 2,6, runde Enden), Schrift 12. iOS Radius 7, Gewicht 600; Android Radius 8, Gewicht 500.

| Art | Wörter (Beispiele) | iOS bg / fg | Android bg / fg | Icon |
|---|---|---|---|---|
| erledigt | Erledigt, Bezahlt, OK | `oSoft` / `oFg` | `okBg` / `okFg` | `ic_check_w26` |
| läuft | Läuft, Heute, Angebote einholen | `iSoft` / `iFg` | `infoBg` / `infoFg` | `ic_play_w26` |
| geplant | Geplant, KW … | `open` / `text` | `planBg` / `muted` | `ic_calendar_w26` |
| optional | Optional | transparent, 1 px gestrichelt `fieldBorder`, Text `muted` | transparent, 1 dp gestrichelt `outline`, `muted` | `ic_plus_w26` |
| Eigenleistung | Eigenleistung | `pSoft` / `pFg` | `plBg` / `plFg` | `ic_user_w26` |
| überfällig | 3 Tage überfällig | `eSoft` / `eFg` | `errBg` / `errFg` | `ic_alert_triangle_w26` |
| Befund | Mangel, Fehlt, Pflicht, Mit Vorbehalt | `wSoft` / `wFg` | `warnBg` / `warnFg` | `ic_alert_triangle_w26` |
| bald fällig | noch 21 Tage | `wSoft` / `wFg` | `warnBg` / `warnFg` | `ic_clock_w26` |
| später | noch 28 Tage | `chip` / `muted` | `surfaceContainerHigh` / `muted` | `ic_clock_w26` |
| neutral | Offen, Günstigstes | `chip` / `muted` | `surfaceContainerHigh` / `muted` | – |

- **Kopf-Tags** (Gewerk „Angebote einholen“, GewerkEigen „Eigenleistung“) behalten ihre Größe (iOS 13 pt, Innenabstand 6/10; Android 32 dp hoch, Abstand 6) und bekommen Rollenfarbe und ein 12er-Icon.
- **Android-Listen mit Avatar und Wort rechts** (El-, San-, Ma-Übersicht, AbnElemente, AbnGewerke) bleiben ohne Chip; nur die Farbe folgt der Rolle (läuft/heute → info, Mangel/Fehlt → warn). Wort und Avatar tragen den Zustand.
- Kleinster Textkontrast eines Chips: 6,24 : 1.
- Neue Icons (`scripts/icons.json`, von `scripts/gen-icons` erzeugt): `ic_alert_triangle_w26`, `ic_calendar_w26`, `ic_clock_w26`, `ic_play_w26`, `ic_plus_w26`, `ic_user_w26`. `ic_check_w26` gab es schon.

### FA-6 · Knopf-Regel

- **Primär** (Vollton `accent`/`primary`): höchstens einer je Screen bzw. Karte, die Hauptaktion.
- **Sekundär**: iOS Kontur 1 pt `fieldBorder`, Text `text`, keine Fläche (der Seitengrund scheint durch); Android `OutlinedButton` (Kontur `outline`, Text `onSurface`).
- **Zerstörend**: Text bzw. Vollton `err`/`error`, nur für Löschen.
- Geändert: AbnMaengel „Als behoben markieren“ (iOS) / „Behoben prüfen“ (Android) sind sekundär; Android „Erinnern“ Text `onSurface`. iOS ProtokollPruefen „Zurück“ sekundär. Vergleich „Rückfrage“ sekundär. GewerkEigen „Dokument hinzufügen“ ist ein sekundärer Icon-Knopf (iOS 50 pt Kontur `fieldBorder`, Android 56 dp Kontur `outline`). iOS FlBad „Als Mangel“ tonal Warnung.

### FA-7 · Hinzufügen (ein Stil)

- Immer `+`-Icon und, wo Text steht, „<Objekt> hinzufügen“.
- iOS im Kopf: runder Icon-Knopf 44 pt, `surface` mit `accent`-Icon (Zeitplan, Kosten, jetzt auch Dokumente).
- iOS in Listen: Zeile „+ <Objekt> hinzufügen“ (ZeitplanVorschau „Gewerk hinzufügen“, Icon 20 pt, Strich 2,4).
- Android: Extended FAB mit vollem Text („Ausgabe hinzufügen“, „Dokument hinzufügen“, „Abschlag hinzufügen“, „Geldquelle hinzufügen“); in Leisten ein Text-Knopf in `primary` mit `+` (Gewerk „Angebot hinzufügen“); in Listen die Zeile wie iOS (Icon 20 dp, Strich 2,2).
- Die Büroklammer entfällt: `ic_paperclip` ist aus dem Manifest gelöscht, ersetzt durch `+`.

### FA-8 · Ausnahmen (bleiben, wie sie sind)

- iOS-Schalter „an“ bleibt grün (Plattform-Konvention).
- Auswahl in Tab-Leiste, Segment und Navigation in Akzent; iOS „Abbrechen“/„Sichern“ in Akzent.
- Fortschrittsbalken und die Hervorhebung des aktuellen Abschnitts (Akzent-Rand, Android `primaryContainer`-Karten) bleiben Akzent.
- Android-Listen-Überschriften in `primary`.
- iOS-Stepper-Markierung „jetzt“ unverändert.
- Android HausFragen: nicht gewählte Options-Karten haben jetzt den Rand `outline` statt `outlineVariant` (Feldrand-Regel).

## Behobene Verstöße je Screen

| Screen | iOS | Android |
|---|---|---|
| Zeitplan | StatusChip mit Icons, Läuft blau, Zeile nicht getönt, deckende Leiste | StatusChip, Läuft info |
| ZeitplanBalken | Legende/Balken Läuft blau | ebenso |
| ZeitplanVorschau | Optional gestrichelt + Plus, „Gewerk hinzufügen“ | ebenso |
| Kosten, Budget, Eigenleistung | Badges als StatusChip, Balkenrollen, Puffer/Δ neutral, deckende Leiste | ebenso, FAB „Ausgabe hinzufügen“ |
| Abschläge, Abschlag, Geldquelle, RechnungPruefen, BezahltAus, Ausgabe | deckende Leiste, Feldrand/Chips `fieldBorder` | FAB-Texte |
| AbnMaengel (+ MailVorschau) | Frist-Chips mit Icons, ein Primär weniger | ebenso |
| AbnElemente, AbnGewerke, El/Es/Fl/Ma/San-Übersicht | StatusChip mit Rollen, Mangel = Warnung | Farben nach Rolle, Es/Fl StatusChip |
| 15 Prüf-Screens (AbnPruefung, Rohbau, RohbauMasse, ElRaum, ElVerteiler, ElRauchmelder, SanGefaelle, SanDruck, EsEbenheit, EsBelegreife, FlBad, MaRaum, EigenerPruefpunkt, AbnSignatur, AbnMangel; dazu Endpreis, FotoQuelle über dc-import) | Befund Warnung statt Rot | ebenso |
| Gewerk (+ GewerkMenue, PlanAnpassen), GewerkEigen, Vergleich | Tag Läuft/Eigenleistung, Günstigstes neutral, sekundäre Knöpfe | ebenso, keine grüne Karte, „+ Angebot hinzufügen“ |
| Home (+ Profil, ProjektWechseln) | Badges nach Rolle, deckende Leiste | ebenso |
| Dokumente, DokViewer | fällige Rechnung Bernstein, Kopf-„+“ `surface`/`accent` | ebenso, FAB „Dokument hinzufügen“ |
| ProtokollPruefen | „Zurück“ sekundär | – |
| alle Formulare (Login, Registrieren, ProfilBearbeiten, FirmaHinzufuegen, GewerkHinzufuegen, ProjektAnlegen, TermineBearbeiten, MitgliedEinladen, Benachrichtigungen, Datenexport …) | Feldrand `fieldBorder`, Schalter-Spur `off` | – |
| HausFragen | Schalter-Spur | Options-Karten `outline` |

## iOS: Allowlist-Einträge zum Entfernen

`ios/BaupilotUITests/AccessibilityAuditUITests.swift`, `AuditAllowlist.entries`, Zeilen 186–195: die 10 Einträge `screen: "Zeitplan", auditType: .contrast` für die Tab-Labels „Übersicht“, „Zeitplan“, „Abnahmen“, „Dokumente“, „Profil“, je `dark: false` und `dark: true` (Grund dort: `Tokens.bar` zu 95 % deckend). Mit FA-4 entfällt die Ursache; der iOS-Agent entfernt alle zehn und weist nach, dass der Audit grün bleibt. Zeile 185 (ElRauchmelder `okInk`) bleibt.

## Design-System: anlegen oder ändern (je mit Galerie-Snapshot)

| Komponente | iOS | Android |
|---|---|---|
| `StatusChip` (neu) | Arten nach FA-5 inkl. Befund/bald fällig/später/neutral, Größe normal und Kopf-Tag; Galerie: alle Arten hell/dunkel | dasselbe in Compose |
| `AddButton` / `AddRow` (neu oder vereinheitlicht) | Kopf-Icon-Knopf 44 pt `surface`/`accent`, Listenzeile „+ … hinzufügen“ | Extended FAB mit vollem Text, Text-Knopf mit `+`, Listenzeile |
| `PrimaryButton` / `SecondaryButton` / `DestructiveButton` | Sekundär Kontur `fieldBorder`, Text `text` | Sekundär `OutlinedButton` `outline`/`onSurface` |
| Eingabefelder (`StatusInput`, Textbereich, Auswahl-Chips) | Rand `fieldBorder` | Rand `outline` (prüfen) |
| `Toggle` | Spur aus `off` (neu), an bleibt grün | – |
| `TabBar` / `BottomActionBar` | deckend `bar`, kein Material | – |
| Icons | sechs neue `_w26`-Icons sind generiert | sechs neue Drawables generiert; **`BaupilotIcon.Paperclip` entfällt** |

**Android baut erst wieder nach dieser Änderung:** `ic_paperclip` ist gelöscht. Auf das Plus der Prototypen umstellen (`M12 5v14M5 12h14`: in AndGewerk 18 dp, Strich 2,2 = `BaupilotIcon.PlusW22`; in AndGewerkEigen 24 dp, Strich 2 = `BaupilotIcon.Plus`, im 56-dp-Kontur-Knopf):

- `android/app/src/main/java/de/baupilot/screens/costs/SelfScreens.kt:143`
- `android/app/src/main/java/de/baupilot/screens/gewerk/GewerkScreen.kt:74`
- `android/app/src/debug/java/de/baupilot/gallery/GalleryPagesTrade.kt:68`
- `android/app/src/test/java/de/baupilot/designsystem/ComponentMetricsButtonsFabTest.kt:172`

## Ersetzte Referenzen

199 PNGs (`design/reference/<plattform>/<Name>_<light|dark>.png`), `scripts/design-v1.sha256` neu geschrieben.

- **iOS (121):** hell und dunkel: AbnElemente, AbnGewerke, AbnMaengel, AbnMangel, AbnPruefung, AbnSignatur, Abschlaege, Abschlag, Ausgabe, Benachrichtigungen, BezahltAus, Budget, Dokumente, EigenerPruefpunkt, Eigenleistung, ElRauchmelder, ElRaum, ElUebersicht, ElVerteiler, Endpreis, EsBelegreife, EsEbenheit, EsUebersicht, FirmaHinzufuegen, FlBad, FlUebersicht, FotoQuelle, Geldquelle, Gewerk, GewerkEigen, GewerkHinzufuegen, GewerkMenue, Home, Kosten, Login, MaRaum, MaUebersicht, MailVorschau, MitgliedEinladen, PlanAnpassen, Profil, ProfilBearbeiten, ProjektAnlegen, ProjektWechseln, ProtokollPruefen, RechnungPruefen, Registrieren, Rohbau, RohbauMasse, SanBad, SanDruck, SanGefaelle, SanUebersicht, TermineBearbeiten, Vergleich, Zeitplan, ZeitplanBalken, ZeitplanVorschau (58 × 2); nur dunkel: Datenexport, DokViewer, HausFragen, Leerzustand, PlanSteht.
- **Android (78):** hell und dunkel: AbnElemente, AbnGewerke, AbnMaengel, AbnMangel, AbnPruefung, AbnSignatur, Abschlaege, Budget, Dokumente, EigenerPruefpunkt, ElRaum, ElUebersicht, ElVerteiler, Endpreis, EsBelegreife, EsEbenheit, EsUebersicht, FlBad, FlUebersicht, Gewerk, GewerkEigen, GewerkMenue, HausFragen, Home, Kosten, MaRaum, MaUebersicht, MailVorschau, PlanAnpassen, ProjektWechseln, Rohbau, RohbauMasse, SanDruck, SanGefaelle, SanUebersicht, Vergleich, Zeitplan, ZeitplanBalken, ZeitplanVorschau.

Nur Referenzen mit echter Pixeländerung gegenüber dem Stand vorher (a098818, gleich gerendert) sind ersetzt. Einige Referenzen (z. B. Erd, Zimmerer, Mitteilungen auf beiden Plattformen, Android SanBad, DokViewer, Eigenleistung) weichen schon vor dieser Änderung vom heutigen Render ab; sie sind unverändert geblieben, weil P2 sie nicht berührt.

## Golden-Regeln

- **iOS:** alle betroffenen Screens gegen App-Goldens (`ios/BaupilotTests/Snapshots/Goldens`), precision 0.995 / perceptualPrecision 0.98. Jedes neue Golden ≤ 1,5 % Abweichung gegen seine neue Referenz, mit Seite-an-Seite-Bild (`docs/snapshot-goldens.md`).
- **Android:** Zeilen 1–34 aus `design/screens.md` direkt gegen die neue Referenz, maxPercentDifference 0.5. Alle übrigen Zeilen gegen App-Goldens (`android/app/src/test/goldens`), gleiche Toleranz, jedes Golden ≤ 1,5 % gegen seine Referenz (M10-D5).
- Toleranzen werden nicht gelockert. Galerie-Snapshots der neuen bzw. geänderten Komponenten kommen dazu.

### App-Goldens Android (Entscheidung des Nutzers vom 27.12.2026)

Der Nutzer hat am 27.12.2026 entschieden („Ja, für jeden ersetzten Screen“): Jeder Screen der Zeilen 1–34, dessen Android-Referenz P2 ersetzt hat, wird wie M10 gegen ein App-Golden (`android/app/src/test/goldens`) geprüft, maxPercentDifference 0.5, und `M10DesignCheckTest` hält jedes Golden ≤ 1,5 % gegen seine neue Referenz. Damit gilt die Regel „Zeilen 1–34 direkt“ oben für diese Screens nicht mehr. Seite-an-Seite-Bilder: `docs/ux-review-2/farbe/golden-android/`.

- Neu auf App-Goldens umgestellt (27.12.2026, hell und dunkel, `ScreenCatalog.changed`): Vergleich, AbnElemente, AbnPruefung, AbnMangel, Rohbau, RohbauMasse, ElUebersicht, ElRaum, ElVerteiler, SanUebersicht, SanGefaelle, SanDruck, EsUebersicht, EsEbenheit, EsBelegreife, FlUebersicht, FlBad, MaUebersicht, MaRaum.
- Schon vorher auf App-Goldens, Golden neu aufgenommen (27.12.2026): Home, Zeitplan, Gewerk, Dokumente, AbnGewerke, AbnMaengel, AbnSignatur.
- Weiter direkt gegen die Referenz (Referenz nicht ersetzt): Login, DokViewer, Mitteilungen, Erd, Zimmerer, ElRauchmelder, SanBad.
- Zurückgehalten, weil über 1,5 % gegen die neue Referenz (Entscheidung des Nutzers offen; Grenze bleibt): Home hell 1,568 %, ZeitplanBalken hell 1,537 %, MailVorschau hell 1,512 %, AbnMangel hell 2,581 % / dunkel 2,561 %, Rohbau hell 1,857 % / dunkel 1,764 %. Die Abweichung ist Renderer-Drift der neuen Referenzen (Text schwerer und 1–4 px tiefer, bei AbnMangel ab „Fotos“ aufsummiert); Farben und Layout stimmen, siehe Seite-an-Seite-Bilder.
- **Eigene Grenzen je Screen (Entscheidung des Nutzers vom 28.12.2026, „Per screen, these 24 only“):** Die sieben nach P7 zurückgehaltenen Android-Bilder sind als Goldens übernommen. Jedes hat eine eigene Grenze knapp über dem gemessenen Wert (der höhere von hell/dunkel, auf 0,05 % aufgerundet), eingetragen in `M10DesignCheckTest.SCREEN_LIMITS` und von `StateDesignCheckTest` mitbenutzt:

  | Screen | hell / dunkel (%, nach P7) | Grenze (%) |
  |---|---|---|
  | Home | 1,645 / 1,548 | 1,65 |
  | AbnMaengel | 1,966 / 1,900 | 2,00 |
  | Rohbau | 1,857 / 1,764 | 1,90 |
  | ZeitplanBalken | 1,538 / 1,447 | 1,55 |
  | MailVorschau | 1,531 / 1,449 | 1,55 |
  | Zustand Home_Beispiel | 1,794 / 1,668 | 1,80 |
  | Zustand Home_SyncFehler | 1,851 / 1,728 | 1,90 |

  Keine Android-Grenze über 2,0 %. Alle anderen Screens und Zustände behalten 1,5 %; es gibt keine allgemein höhere Grenze, auch nicht für künftige Screens.

## Präzisierungen iOS

- **`StatusChip`** (`ios/Baupilot/DesignSystem/Components/StatusChip.swift`): zehn Arten nach FA-5, Größe `.regular` (24 hoch, 0 8, 12/600, Radius 7) und `.header` (Kopf-Tag 13/600, 6/10, Radius 8), Icon 12, Abstand 4. Optional hat keine Fläche und einen gestrichelten 1-pt-Rand `fieldBorder` (3/3). Farben lassen sich je Screen überschreiben (`background:`/`foreground:`), weil Komponenten keine Screen-Varianten der Tokens nutzen dürfen (T-DS-1): AbnMaengel „noch 21 Tage“ in `wFg.abnMaengel`, „noch 28 Tage“ auf `chip.abnMaengel`, AbnGewerke „Mit Vorbehalt“ in `wFg.abnGewerke`; der Vergleich gibt `chip.vergleich` als `ComparisonTable(badgeBackground:)` mit. `ListRow` hat dafür `.chip` und `.chipAndChevron`.
- **Breite des Chips:** CoreText macht den Text etwa 1 px breiter als Chromes Vorschub. Der Text im Chip hat daher −⅙ pt waagerecht. Ohne das kürzte ElUebersicht „EG · 14 Steckdosen, 4 Licht“ zu „4 Lic…“, und Zeitplan kürzte die Untertitel ein Zeichen früher als die Vorlage. Der Chip ist kein zusammengefasstes Accessibility-Element (das Icon ist ohnehin verborgen): Mit `.accessibilityElement(children: .combine)` meldeten Accessibility-Audit und XL-Test für die Übersichten (AbnElemente, El/Es/Fl/Ma-Übersicht) „Dynamic Type teilweise nicht unterstützt“ und abgeschnittenen Text. Die Höhe 24 ist eine Mindesthöhe, damit große Schrift den Chip wachsen lässt.
- **`AddButton` / `AddRow`** (`AddButton.swift`): runder 44-pt-Knopf `surface` mit `accent`-Plus (Zeitplan, Kosten, Dokumente; ersetzt `TabHeaderPlus`), Listenzeile mit 20-pt-Plus und 16/600 `accent`, Abstand 12 (ZeitplanVorschau „Gewerk hinzufügen“, Kennung `haus.plan.add` bleibt).
- **Sekundäre Knöpfe** (`SecondaryButton`, `SecondaryIconButton`): Kontur 1 pt `fieldBorder` innen, Text `text`, Fläche durchsichtig. Wie FA-6 und die Vorlagen (AbnMaengel, ProtokollPruefen, Vergleich): keine Fläche. Der Parameter `chip` entfällt.
- **Home-Badges:** `TradeTone` heißt jetzt `ordered` (beauftragt → info) und `attention` (vergleichen/anfragen → Warnung).
- **`CountTile`:** Ton `.error` ist durch `.finding` (`wSoft` / `wFg`) ersetzt (AbnSignatur, Endpreis).
- **Feld-Beschriftung (`M10Field`):** Die Beschriftung über den Formularfeldern hat Chromes Zeilenbox 15,73 pt (`scaledFrame`), nicht die gerundeten 16. Mit dem dunkleren `fieldBorder` zeigten sich die 0,27 pt je Feld als Kante; Ausgabe, FirmaHinzufuegen, MitgliedEinladen, GewerkHinzufuegen, ProjektAnlegen, Registrieren und TermineBearbeiten fielen damit unter ihre Grenze (z. B. Ausgabe 1,77 → 1,13 %).
- **Allowlist:** Die zehn Zeitplan-Kontrast-Einträge der Tab-Labels sind aus `AccessibilityAuditUITests.swift` entfernt; ElRauchmelder und die Dokumente-Einträge bleiben.
- **Renderer der neuen Vorlagen:** Die in P2 ersetzten iOS-Vorlagen sind mit einem anderen Text-Renderer gezeichnet als die alten. Gemessen an Kanten (pt): Rohbau Zurück-Leiste und Titel alt 66,3 / 70,7 / 73,3, neu 67,0 / 72,3 / 74,7; Listenzeilen sitzen etwa 1 pt höher, ab der zweiten Zeile mehrzeiliger Texte summiert sich das (Login: Funktionsliste und Felder ab y 465 um 2,7 pt höher; ElUebersicht, EsBelegreife, FlBad, ElRauchmelder: 1–1,3 pt). Die App liegt auf den alten Vorlagen (gleiche Kanten bis auf ⅓ pt). Inhalt, Farben und Umbrüche stimmen nach Durchsicht aller Seite-an-Seite-Bilder (docs/ux-review-2/farbe/golden-ios/).
- **Eigene Grenzen, Entscheidung des Nutzers vom 28.12.2026** („Per screen, these 24 only“; Golden ↔ neue Vorlage, hell / dunkel → eigene Grenze = der höhere Wert, exakt gemessen und auf die nächsten 0,05 % aufgerundet; höchstens 3,2 %; alle anderen Bilder behalten 1,5 %, keine allgemeine höhere Grenze; `M10SnapshotTests.ownLimits`, geprüft in `M10SnapshotTests`, `FieldsSnapshotTests`, `FirstStartSnapshotTests`; in Klammern das Paket, das den Screen über 1,5 % brachte): SanUebersicht 3,14 / 2,84 → 3,15 (P2) · SanBad 2,72 / 2,37 → 2,75 (P2) · AbnMangel 2,67 / 2,42 → 2,70 (P2) · AbnMaengel 2,51 / 2,22 → 2,55 (P2, mit P3 gestiegen) · Rohbau 2,50 / 2,23 → 2,50 (exakt 2,495; P2) · ElUebersicht 2,27 / 2,03 → 2,30 (P2) · Gewerk 2,23 / 2,05 → 2,25 (P2) · FlUebersicht 2,23 / 1,97 → 2,25 (P2) · ElRauchmelder 2,16 / 1,80 → 2,20 (P2) · Login 1,98 / 1,86 → 2,00 (P2, mit P5 gestiegen) · EsBelegreife 1,97 / 1,79 → 2,00 (P2) · EsUebersicht 1,89 / 1,67 → 1,90 (P2) · FlBad 1,71 / 1,61 → 1,75 (P2) · Abschlag 1,57 / 1,50 → 1,60 (P4) · Home 1,53 / 1,42 → 1,55 (P4) · Zustand BehobeneMaengel_Foto 2,54 / 2,23 → 2,55 (P4, eigener Eintrag, nicht der von BehobeneMaengel) · Zustand Home_Beispiel hell 1,55 → 1,60 (exakt 1,554; P5). Durch P6 und P7 liegt kein Bild über 1,5 %. Die Goldens sind unverändert.

## Offene Entscheidungen

Keine. Alle Fragen des Entwurfs sind durch die Entscheidung vom 27.12.2026 und die dort festgelegten Empfehlungen beantwortet (Schalter „an“ grün, Befunde Bernstein, ZP-3 blau, `fieldBorder` eigenes Token, Android ohne Token-Änderung).
