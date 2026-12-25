# UX-Review Zeitplan als Liste – Android

Umsetzung von ZP-1 … ZP-7 aus [../ux-review-zeitplan.md](../ux-review-zeitplan.md) in der Android-App. Hier stehen nur die kleinen Entscheidungen der Umsetzung (ZP-A…), die Golden-Abweichungen und die Tests.

## Kleine Entscheidungen

| # | Entscheidung |
|---|---|
| ZP-A1 | Reihenfolge unter dem Titel: Segment „Liste \| Balken“, Re-Entry-Karte (OB-35a, nur echte Projekte), Karte „Jetzt Handwerker anfragen“, dann Liste bzw. Legende + Balken, darunter „Beauftragte Firmen“. Die Anfrage-Karte bleibt in beiden Ansichten (sie ist der Weg zu „Estrich“ aus dem Zeitplan und hält die bestehenden Link-Tests). |
| ZP-A2 | Segment = bestehendes `SegmentedButtons` (42 hoch, Haken 18 vor der Wahl, wie AndAbschlag). Die Wahl liegt in `AppNavigationState.scheduleBars`: bleibt beim Tabwechsel, nicht im Saver (nur diese Sitzung). |
| ZP-A3 | Zeile: min. 64 hoch, Innenabstand 0 12, Radius 12; Marke in 24er-Box (Haken 20 `done`, Punkt 12 `primary`, Kreis 12 mit 2 `outline`); Name 16, darunter „Monatsbereich · Firma“ 13 `muted`, einzeilig mit Auslassung; Chip H24; Chevron 18 `muted`. Die laufende Zeile hat `secondaryContainer` (wie die gewählte Haus-Fragen-Antwort). Keine Trennlinien. Die Zeile ist screen-privat, keine neue Design-System-Komponente. |
| ZP-A4 | Chip-Farben (bestehende `StatusChipColors`): Erledigt = Ok, Läuft = Outline (`primary` mit `outline`-Rand, weil die getönte Zeile dieselbe Farbe wie `primaryContainer` hat), Optional = Neutral, Eigenleistung = Info, Geplant = Open. „Läuft“ gilt auch für überfällige Gewerke (Ende vorbei, nicht erledigt), wie der Balken. |
| ZP-A5 | Firma = Firma des beauftragten Angebots (Demo und echte Projekte, aus den Kosten-Eingaben), Eigenleistung aus `selfPerformed`. „Heute“ steht vor der ersten Zeile nach dem letzten Gewerk, das vor dem heutigen Monat endet (in Planreihenfolge); oben, wenn noch keins geendet hat; nicht ohne Baubeginn oder wenn heute vor dem Start oder nach dem Ende des Plans liegt. Ohne Baubeginn: „Noch ohne Termin“. |
| ZP-A6 | Pixel-Ausrichtung: die zweite Zeile 1 dp tiefer gemalt (Chrome-Zeilenboxen in der Flex-Spalte), wie OB-A6. |
| ZP-A7 | Barrierefreiheit: die Zeile ersetzt ihre Texte durch das Label (`clearAndSetSemantics`), Klick-Aktion „Öffnet die Gewerk-Seite“; „Heute“ ist eine Überschrift. In der Allowlist der großen Schrift steht die einzeilige zweite Zeile (`schedule.list.sub`, AndZeitplan.dc.html:70); der Eintrag für die Balken-Namen zeigt jetzt auf AndZeitplanBalken.dc.html:70. |
| ZP-A8 | Prototyp: alle Zeilen verlinken auf AndGewerk.dc.html (Tippen öffnet die Gewerk-Seite, ZP-2). Skripte: Meilensteine `UX-*` zählen wie M10 (`scripts/lib/screens.mjs`, `prototype.mjs`); die abgeleiteten Zeilenwerte der Liste (`sub`, `label`, `status` in AndZeitplan) sind von der renderVals-Abdeckung (AC3) ausgenommen, die Gewerknamen bleiben geprüft (`scripts/lib/fixture-check.mjs`). |
| ZP-A9 | Andere Screens: kein Prototyp bettet AndZeitplan ein (nur Links aus Gewerk hinzufügen und Plan anpassen); ihre Goldens sind unverändert. |

## Referenzen und Goldens (≤ 1,5 % mittlere Kanalabweichung)

| Screen | Referenz | hell | dunkel | Seite an Seite |
|---|---|---|---|---|
| Zeitplan (3, Liste) | ersetzt | 1,02 % | 0,93 % | [Zeitplan_android.png](Zeitplan_android.png) |
| ZeitplanBalken (68) | neu | 1,40 % | 1,31 % | [ZeitplanBalken_android.png](ZeitplanBalken_android.png) |

Der bisherige Zeitplan lag bei 1,33 % (hell) gegen seine Vorlage; der Balken-Screen ist derselbe Inhalt 54 dp tiefer.

## Tests

- `schedule/ScheduleListTest`: Chip-Vorrang (inkl. überfällig), Firma/Eigenleistung, Zeilen-Label, „Noch ohne Termin“, Lage von „Heute“ (Mitte, oben, außerhalb), Demo-Liste wie der Prototyp.
- `app/ScheduleListUiTest` (MainActivity, Demo): Zeile öffnet die Gewerk-Seite; Segment wechselt, bleibt beim Tabwechsel; Anfrage-Karte und „+“ in beiden Ansichten.
- `app/ScheduleListScreenTest`: „+“ und „Beauftragte Firmen“ in Liste und Balken.
- `app/ScheduleListSemanticsTest`: Label, Aktion, Überschrift „Heute“, Zeile ≥ 48 dp.
- Snapshots: `ZeitplanLight/DarkSnapshotTest` (Liste), `M10Light/DarkSnapshotTest` mit ZeitplanBalken, `M10DesignCheckTest`, `ScreenCatalogTest` (33 neue Zeilen).
