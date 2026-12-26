# UX-Review Zeitplan als Liste – iOS

Umsetzung von ZP-1 … ZP-7 aus [../ux-review-zeitplan.md](../ux-review-zeitplan.md) in der iOS-App, im Verhalten wie Android ([android.md](android.md)). Hier stehen nur die kleinen Entscheidungen der Umsetzung (ZP-I…), die Golden-Abweichungen und die Tests.

## Kleine Entscheidungen

| # | Entscheidung |
|---|---|
| ZP-I1 | Reihenfolge unter dem Titel wie ZP-A1: Segment „Liste \| Balken“, Re-Entry-Karte (OB-35a, nur echte Projekte), „Jetzt Handwerker anfragen“, dann Liste bzw. Legende + Balken, darunter „Beauftragte Firmen“. „+“ und Anfrage-Karte in beiden Ansichten. |
| ZP-I2 | Segment = bestehendes `SegmentedControl` (44 hoch auf `chip`, Innenabstand 2, gewählte Hälfte `surface` mit Schatten, wie die Abnahmen-Ansicht IosAbnMaengel:24-27), Bedienhilfe „Ansicht“. Die Wahl liegt in `AppNavigation.scheduleBars`: bleibt bei Gewerk-Seite und Tabwechsel, wird nicht gespeichert (nur diese Sitzung). |
| ZP-I3 | Zeile (IosZeitplan:46-73): Liste auf einer `surface`-Karte (Radius 16, Innenabstand 4), wie die gruppierten iOS-Listen (Profil, Dokumente); Android steht ohne Karte auf dem Hintergrund. Zeile min. 64 hoch, Innenabstand 0 12, Radius 12, Abstand 12; Marke in 24er-Box (Haken 20 `done`, Punkt 12 `accent`, Kreis 12 mit 2 `plan`); Name 16 (laufend 600), darunter „Monatsbereich · Firma“ 13 `muted`, einzeilig mit Auslassung; Chip; Chevron 14 `muted` wie die Anfrage-Zeilen. Die laufende Zeile hat `aSoft` (wie die gewählte Haus-Fragen-Antwort). Keine Trennlinien. Zeile und Chip sind screen-privat, keine neue Design-System-Komponente (wie ZP-A3). |
| ZP-I4 | Chip 12 / 600, Innenabstand 8 × 4, Radius 7 (Maße von `StatusBadge` compact) in den bestehenden Farben: Erledigt `oSoft`/`oFg`, Läuft ohne Fläche mit 1 `accent`-Rand und `aFg` (auf der getönten Zeile), Optional `chip`/`muted`, Eigenleistung `iSoft`/`iFg`, Geplant `open`/`text`. Vorrang und „überfällig = Läuft“ wie ZP-A4. |
| ZP-I5 | Logik in `Schedule/ScheduleList.swift`, gleich wie Android `ScheduleList.make`: Firma = Firma des beauftragten Angebots (Kosten-Eingaben), Eigenleistung aus `selfTrades`; „Heute“ wie ZP-A5; ohne Baubeginn „Noch ohne Termin“. Der Monatsbereich nutzt die Formatierung von Screen 66 (`HausPlan.range`, aus `HausPlan.label` herausgezogen). |
| ZP-I6 | Pixel-Ausrichtung: die Listenkarte 1 pt höher gemalt (Chrome-Zeilenboxen der Karte darüber), wie UX-I5. Ohne: 1,68 / 1,54 %. |
| ZP-I7 | Barrierefreiheit: die Zeile ist ein Element über `accessibilityRepresentation` (ein textloses Element mit Merkmal Button, Standard-Aktion, dem Label „<Gewerk>, <Status>, <Monatsbereich>, <Firma>“ und dem Hinweis „Öffnet die Gewerk-Seite“); `accessibilityElement(children: .ignore)` ließ Name und zweite Zeile für XCUITest und den Audit sichtbar (Text-Kürzung und Kontrast der Einzeltexte, Überlappung unter der Tab-Leiste bei XL); eine Darstellung als `Button(label)` meldete der Audit als gekürzt und kontrastarm. „Heute“ ist eine Überschrift. Kennungen `schedule.row.N`, `schedule.today`, `schedule.segment.list/bars`. |
| ZP-I8 | Screen 68 ist `DebugScreens.extra` „ZeitplanBalken“ (Zeitplan-Tab mit `scheduleBars`), kein `M10Screen`, weil er keine eigene Route ist; Snapshot in `ZeitplanSnapshotTests`. `DebugScreensTests` zählt `UX-*`-Zeilen wie M10. Der Accessibility-Test des Diagramms schaltet vorher auf „Balken“. |
| ZP-I9 | Prototyp: IosZeitplan.dc.html ist die Liste (Zeilen berechnet wie AndZeitplan, alle verlinken auf IosGewerk.dc.html), IosZeitplanBalken.dc.html das bisherige Diagramm mit Segment; die Dark-Dateien sind Hüllen. AC3-Ausnahme `sub`, `label`, `status` für IosZeitplan; Icon-Quellzeilen in `scripts/icons.json` nachgezogen. Kommentare in `ScreenCopy`, `AskRow`, `ScheduleChart` zeigen auf die neuen Zeilen. |
| ZP-I10 | Audit: beim Start (hell, in manchen Läufen auch dunkel) meldet der Audit die Tab-Beschriftungen über der Liste als kontrastarm (die Leiste ist `bar`, 95 % deckend; die Zeilentexte dahinter scheinen durch). Ohne Token-Änderung nicht zu beheben, daher zehn `AuditAllowlist`-Einträge (Zeitplan, Kontrast, je Tab-Beschriftung und Erscheinungsbild, `orNilElement`, `mayNotFire`). Nach dem Scrollen kein Befund. |

## Referenzen und Goldens (≤ 1,5 % mittlere Kanalabweichung)

| Screen | Referenz | hell | dunkel | Seite an Seite |
|---|---|---|---|---|
| Zeitplan (3, Liste) | ersetzt | 1,05 % | 1,00 % | [Zeitplan_ios.png](Zeitplan_ios.png) |
| ZeitplanBalken (68) | neu | 1,47 % | 1,45 % | [ZeitplanBalken_ios.png](ZeitplanBalken_ios.png) |

Der bisherige Zeitplan lag bei 1,49 / 1,48 %; der Balken-Screen ist derselbe Inhalt unter dem Segment. Andere Goldens sind unverändert.

## Tests

- `BaupilotTests/Schedule/ScheduleListTests`: Chip-Vorrang (inkl. überfällig, optional vor Eigenleistung), Firma/Eigenleistung, Monatsbereich und Zeilen-Label, Lage von „Heute“ (Mitte, oben, Ende, außerhalb), „Noch ohne Termin“ ohne Trennlinie, Demo-Liste wie der Prototyp.
- `BaupilotTests/Snapshots/ZeitplanSnapshotTests`: Screen 68 hell/dunkel gegen das Golden und ≤ 1,5 % gegen die Vorlage; Screen 3 in `ScreenSnapshotTests`.
- `BaupilotUITests/ScheduleListUITests`: 11 Zeilen, je ein Element mit Label (Texte keine eigenen Elemente), „Heute“; Zeile → Gewerk-Seite; Segment wechselt, Anfrage-Karte und „+“ in beiden Ansichten, die Wahl bleibt über Gewerk-Seite und Tabwechsel.
- `BaupilotUITests/OwnProjectUITests.testTwoOffersAreFiledAndCompared`: nach dem Beauftragen nennt die Estrich-Zeile „Hahn“, „Beauftragte Firmen“ in Liste und Balken, „+“ aus den Balken öffnet „Gewerk hinzufügen“.
