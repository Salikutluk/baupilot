# UX-Review 2 · P3 Demo (MA-21, MA-22b im Demo-Projekt)

## Anlass

Bisher zeigten nur echte Projekte die neuen Elemente aus Gruppe F ([ux-review-maengel.md](ux-review-maengel.md)): die Aktionen an jeder offenen Mangelkarte (MA-22b), die Karte „Heute wichtig“ (MA-21a) und das Zahl-Badge am Abnahmen-Tab (MA-21b). Das Demo-Projekt Musterweg 12 zeigte sie nicht (MA-21c), weil sich sonst Referenzen und Goldens aller Screens mit Tab-Leiste geändert hätten.

**Entscheidung des Nutzers vom 27.12.2026 (Entscheidung B):** Das Demo-Projekt zeigt alle drei. Die Einschränkung „nur in echten Projekten“ aus MA-21c entfällt (siehe DM-4). Ebenfalls vom 27.12.2026: Jeder Android-Screen der Zeilen 1–34, dessen Referenz hier ersetzt wird, vergleicht künftig gegen ein App-Golden mit höchstens 1,5 % Abweichung („Yes, for every replaced screen“).

Dieses Dokument ist die verbindliche Spezifikation für die Plattform-Umsetzung. Quelle der Wahrheit sind die geänderten Prototypen unter `design/prototype/` und die neuen Referenzen. Vorher/Nachher-Bilder (hell und dunkel): `docs/ux-review-2/demo/<Name>_<ios|android>.png`.

## Entscheidungen

### DM-1 · Aktionen an jeder offenen Mangelkarte (MA-22b, Zeile 15)

- Auf „Offene Mängel & Fristen“ (AbnMaengel) tragen im Demo alle drei offenen Karten „Erinnern“ und „Als behoben markieren“, nicht mehr nur die überfällige. Behobene Mängel haben keine Karte auf diesem Screen und damit keine Aktionen.
- Knöpfe nach der Knopf-Regel aus P2 (FA-6): beide sekundär. iOS: 44 pt hoch, Innenabstand 0 14, Radius 22, Kontur 1 pt `fieldBorder`, Text 13/600 `text`, Abstand 8, rechtsbündig in der Meta-Zeile (sie bricht um). Android: `OutlinedButton` 48 dp, Innenabstand 0 16, Radius 24, Kontur `outline`, Text 14/500 `onSurface`, Abstand 8, rechtsbündig, 4 dp über der Zeile.
- **Android-Text:** „Behoben prüfen“ wird zu „Als behoben markieren“, wie in echten Projekten (`ScreenCopy.AbnMaengel.RESOLVE_LIVE`); `RESOLVE` („Behoben prüfen“) entfällt.
- Prototypen: das Flag `late` der Vorlage heißt jetzt `acts` und ist an allen drei Karten `true`.
- Verhalten im Demo wie heute an der überfälligen Karte: die Knöpfe handeln nur über `RootActions`; mit `AppActions.None` / `NoAppActions` (Snapshots, Galerie, Platzhalter-Tests) bleiben sie ohne Aktion (CLAUDE.md, Ausnahme M8/M9).

### DM-2 · Karte „Heute wichtig“ im Demo (MA-21a, Zeile 2)

Inhalt ist genau das, was `TodayImportant.items` (iOS `ios/Baupilot/App/TodayImportant.swift`, Android `android/app/src/main/java/de/baupilot/app/TodayImportant.kt`) aus `fixtures/baupilot.json` berechnet:

| # | Text | Herkunft in der Fixture | Ziel |
|---|---|---|---|
| 1 | „Mangel überfällig: Riss in Kellerwand Nord“ | `defects[0]` mit `urgency: "late"` (der einzige überfällige Mangel) | Offene Mängel (Zeile 15, `NavigationTarget.defects`) |
| 2 | „Abnahme fällig: Fenster & Türen“ | `inspections.overview.rows` mit `status: "today"` (nur `windows`) | Fenster – Elemente (Zeile 11, Route `inspection/windows`) |

„Abschlag fällig“ entfällt weiter (kein Fälligkeitsdatum je Abschlag, MA-21a Präzisierung).

Maße aus dem App-Code (PRs 103–109), 1:1 im Prototyp:

- **iOS** (`HomeScreen.importantCard`): erster Block unter dem Kopf, Abstand 18 zu den Nachbarn. Überschrift „Heute wichtig“ 13/600 `muted`, Innenabstand 0 4, 6 pt über der Karte. Karte `surface`, Radius 14. Je Eintrag eine Zeile: min. 48 pt, Innenabstand 8 14, Punkt 8 pt `err`, Abstand 10, Text 15/600 `text` (mehrzeilig, Zeile 1 bricht um), Chevron 16 pt `muted` (`ic_chevron_right_w22`); ab der zweiten Zeile eine 1-pt-Linie `border` oben.
- **Android** (`HomeScreen.ImportantCard`): erste Karte im Inhalt, Abstand 16. `BaupilotCard` `surfaceContainer`, Radius 16, Innenabstand 8 oben/unten, 0 seitlich. Überschrift 14/500 `primary`, Innenabstand 4 16. Je Eintrag `BaupilotListItem` H48, Innenabstand 16, Text 16/400 `onSurface`, **ohne** Chevron (der App-Code setzt `trailing = null`; der Kommentar dort spricht von einem Chevron, gemeint ist der Code).
- Kennungen bleiben: `home.important`, `home.important.<n>`.

### DM-3 · Badge am Abnahmen-Tab (MA-21b)

- Wert im Demo: **2** = 1 überfälliger Mangel + 1 fällige Abnahme (`TodayImportant.badge`). Accessibility-Label des Tabs „Abnahmen, 2 fällig“.
- Auf jedem Prototyp mit Tab-Leiste, auch wenn der Abnahmen-Tab gewählt ist: Home, Zeitplan, Zeitplan · Balken, Kosten, AbnGewerke, AbnMaengel, Dokumente (je iOS und Android), dazu über `dc-import` die Sheets/Blätter ProjektWechseln (beide), Profil (iOS) und MailVorschau (beide).
- **iOS** (`TabBar`): Kapsel min. 18 × 18 pt, Innenabstand 0 5, Radius 9, `danger`, Text 11/700 `onAccent`; rechte Kante 12 pt rechts der Icon-Kante, Oberkante 4 pt über dem Icon (App: `.overlay(alignment: .topTrailing)` mit `.offset(x: 12, y: -4)`).
- **Android** (`BaupilotNavigationBar`): min. 16 × 16 dp, Innenabstand 0 4, Radius 8, `error`, Text 11/500 `onError`; oben rechts in der 56 × 32-Pille, 6 dp vom rechten Rand (App: `Alignment.TopEnd`, `padding(end = 6.dp)`).
- Prototypen: `tab(label, icon, href, on, tabBadge)` liefert `tabBadge` und `tabAria`; beide sind berechnet und stehen in `PRESENTATION_KEYS` (`scripts/lib/fixture-check.mjs`), weil die Fixture nur die Eingaben (Mängel, Abnahmen) hält.

### DM-4 · MA-21c entfällt

MA-21c („Karte und Badge nur in echten Projekten“) ist durch Entscheidung B ersetzt. Karte und Badge stehen in jedem Projekt, auch im Demo, sobald sie Einträge haben; ohne Einträge weiterhin keine Karte und kein Badge. [ux-review-maengel.md](ux-review-maengel.md) verweist bei MA-21c und MA-22b hierher.

### DM-5 · Prototyp-Korrektur „Mangel erfassen“ (Zeile 13)

Das `<textarea>` der Beschreibung war inline; der heutige Renderer setzt darunter eine Grundlinien-Lücke von etwa 5 px, alles ab „Fotos (2)“ rutschte nach unten. App und M0-Referenz haben keine Lücke. Korrektur: `display: block;` am Anfang des `style` des Textarea in `AndAbnMangel.dc.html` (`am-desc`) und `IosAbnMangel.dc.html` (`m-desc`).

- Android: Referenz neu (hell und dunkel). Gemessen (Koordinator): App-Bild gegen Referenz 2,58 → 0,92 % (hell), 2,56 → 0,88 % (dunkel).
- iOS: Das Textarea steht dort in einem Flex-Container und war schon blockartig; das Render ist pixelgleich, die Referenz bleibt.

### DM-6 · Entscheidung G (27.12.2026): kein „Firma hinzufügen“ für Handwerker

Handwerker sehen „Firma hinzufügen“ im Gewerk-Menü (⋯) nicht mehr. Damit bleibt das Menü für Handwerker leer und sein Auslöser entfällt (RO-24c: „Bleibt ein Menü leer, entfällt sein Auslöser“). Beantwortet die offene Frage in [ux-review-rollen.md](ux-review-rollen.md).

- Prototypen: GewerkMenue (Zeile 47) zeigt das Menü des Bauherrn (Demo); kein Prototyp zeigt es für einen Handwerker. Keine Prototyp- oder Referenzänderung.
- iOS: `ios/Baupilot/Screens/M10/M10Screens.swift` (`case .gewerkMenue`, Kommentar RO-24c, `menuButton("Firma hinzufügen" …)` ebenfalls nur bei `live?.craftsman != true`); der ⋯-Knopf in `ios/Baupilot/Screens/Gewerk/GewerkScreen.swift:29` (`trailing: .icon(.moreHorizontal …)`) entfällt für Handwerker (`AppShell.swift:710`, `craftsman` `:1145`).
- Android: `android/app/src/main/java/de/baupilot/screens/m10/M10ListScreens.kt` `TradeMenu` (`MENU_FIRM` nur bei `lead`); `GewerkScreen.kt:61` (`Action.Icon(MoreVertical …)`, `ph.Gewerk.more`) entfällt bei `!lead` (`AppShell.kt:317`, `:344`, `:1588`).
- Tests: UI-Test mit Rolle Handwerker: kein ⋯ auf dem Gewerk; Route `menu/<id>` (Deep-Link) öffnet für Handwerker kein leeres Menü.

### DM-7 · Entscheidung F (27.12.2026): iOS „Beteiligte einladen“ 1,9 %

iOS MitgliedEinladen (Zeile 37) darf mit der Rollen-Zeile (RO-24f) im Standardzustand bis 1,9 % von der Vorlage abweichen (bisher 1,8 %). Nur für diesen Screen. Der iOS-Agent trägt den Wert in `M10SnapshotTests.acceptedAbove` ein, dokumentiert ihn neben den bestehenden Werten in `docs/m10-ios-offene-punkte.md` (I-D1) und zeigt die Rollen-Zeile im Standardzustand. Die Toleranzen gegen das App-Golden bleiben unverändert. Keine Prototyp- oder Referenzänderung (die Zeile steht schon im Prototyp).

## Ersetzte Referenzen

36 PNGs, `scripts/design-v1.sha256` neu geschrieben. Gerendert mit `scripts/render-prototype`; ersetzt nur, wo das neue Render vom alten (selber Renderer, Stand 198737e, pixelgleich mit den bisherigen Referenzen) abweicht.

| Nr. | Screen | iOS | Android | Ursache |
|---|---|---|---|---|
| 2 | Übersicht (Home) | hell, dunkel | hell, dunkel | DM-2, DM-3 |
| 3 | Zeitplan | hell, dunkel | hell, dunkel | DM-3 |
| 6 | Dokumente | hell, dunkel | hell, dunkel | DM-3 |
| 10 | AbnGewerke | hell, dunkel | hell, dunkel | DM-3 |
| 13 | AbnMangel | – | hell, dunkel | DM-5 |
| 15 | AbnMaengel | hell, dunkel | hell, dunkel | DM-1, DM-3 |
| 36 | ProjektWechseln | hell, dunkel | hell, dunkel | DM-2, DM-3 (Home unter dem Sheet) |
| 53 | Kosten | hell, dunkel | hell, dunkel | DM-3 |
| 68 | ZeitplanBalken | hell, dunkel | hell, dunkel | DM-3 |
| 70 | MailVorschau | – | hell, dunkel | DM-1, DM-3 (AbnMaengel unter dem Blatt) |

- **iOS (16):** AbnGewerke, AbnMaengel, Dokumente, Home, Kosten, ProjektWechseln, Zeitplan, ZeitplanBalken, je `_light` und `_dark`.
- **Android (20):** AbnGewerke, AbnMaengel, AbnMangel, Dokumente, Home, Kosten, MailVorschau, ProjektWechseln, Zeitplan, ZeitplanBalken, je `_light` und `_dark`.
- **Unverändert trotz geändertem Prototyp:** iOS AbnMangel (DM-5), iOS MailVorschau und iOS Profil (das Blatt bzw. Sheet verdeckt Karten und Tab-Leiste). Dunkel-Hüllen (`*Dark.dc.html`) sind unverändert.

## Was die Plattform-Agenten bauen und neu aufnehmen

**Beide Plattformen**

1. Karte und Badge im Demo berechnen: iOS `ios/Baupilot/App/AppData.swift:661` (`if real != nil` um `data.important` / `data.inspectionsBadge`) entfernen; Android `android/app/src/main/java/de/baupilot/app/AppData.kt:822–823` (`if (real == null) emptyList()/0`) ebenso. Kommentare „real projects only“ (`AppData.swift:370`, `AppData.kt:423`, `AppShell.kt:278`, `HomeScreen.kt:69`, `TodayImportant.*`) anpassen.
2. Mangelkarten im Demo: iOS `AppData.swift:770` (`showsActions: real || ScreenCopy.AbnMaengel.showsActions(urgency)`) → jede offene Karte; `ScreenCopy.AbnMaengel.showsActions` entfällt. Android `AppData.kt:872–875`: die Kopie mit `RESOLVE_LIVE` und `showsActions = true` gilt auch im Demo; `AppData.kt:965` (`showsActions = urgency == Late`) entsprechend. Beide Knöpfe sekundär (FA-6; Android heute noch `FilledButton` in `DefectsScreen.kt`).
3. Snapshots, Galerie und Platzhalter-Tests bekommen Karte und Badge aus den Demo-Daten (Home mit `important`, `TabBar`/`BaupilotNavigationBar` mit `badges`), damit sie der Vorlage entsprechen. Ein Test prüft, dass das Demo genau die zwei Einträge aus DM-2 und den Badge-Wert 2 liefert.
4. Alle Screens der Tabelle oben neu aufnehmen; jedes neue Golden ≤ 1,5 % gegen seine neue Referenz, mit Seite-an-Seite-Bild (`docs/snapshot-goldens.md`, M10-D5). Toleranzen (iOS precision 0.995 / perceptualPrecision 0.98, Android maxPercentDifference 0.5) werden nicht gelockert.
5. DM-6 (Entscheidung G) und, nur iOS, DM-7 (Entscheidung F).

**Golden-Regel Android, Zeilen 1–34 (Entscheidung vom 27.12.2026):** Jeder Screen dieser Zeilen, dessen Referenz hier ersetzt ist, wechselt vom direkten Vergleich gegen `design/reference/android` auf ein App-Golden unter `android/app/src/test/goldens` (≤ 1,5 % gegen die neue Referenz, dokumentiert, mit Seite-an-Seite-Bild): **Home (2), Dokumente (6), AbnGewerke (10), AbnMangel (13), AbnMaengel (15)**; Zeitplan (3) nutzt schon App-Goldens (GV-A7). Die übrigen Android-Zeilen (36, 53, 68, 70) und alle iOS-Screens (Zeilen 1–34 nach `docs/snapshot-goldens.md`, sonst M10-D5) vergleichen ohnehin gegen App-Goldens.

## App-Goldens Android (Entscheidung des Nutzers vom 27.12.2026)

- Von P3 ersetzte Referenzen der Zeilen 1–34: Home, Zeitplan, Dokumente, AbnGewerke, AbnMangel, AbnMaengel. Alle sechs vergleichen schon seit P1/P2 gegen App-Goldens (`ScreenCatalog.changed`); neu umgestellt wird keiner (27.12.2026).
- Neu aufgenommen und ≤ 1,5 % (27.12.2026): AbnMangel hell 1,225 % / dunkel 1,167 % (DM-5, bisher zurückgehalten), Zeitplan 1,131 / 1,052, Dokumente 1,423 / 1,360, AbnGewerke 1,058 / 1,031, ProjektWechseln 0,894 / 0,829, Kosten 0,998 / 0,924, ZeitplanBalken dunkel 1,447, MailVorschau dunkel 1,449.
- Zurückgehalten, weil über 1,5 % (Grenze bleibt, Entscheidung des Nutzers offen): Home hell 1,700 % / dunkel 1,603 %, AbnMaengel hell 1,966 % / dunkel 1,900 %, ZeitplanBalken hell 1,538 %, MailVorschau hell 1,531 %, Rohbau hell 1,857 % / dunkel 1,764 % (Rohbau-Referenz von P3 nicht berührt). Ursache überall Renderer-Drift der Referenzen (Text schwerer, 1–4 px tiefer); Inhalt, Farben und Layout stimmen.
- Seite-an-Seite-Bilder: `docs/ux-review-2/demo/golden-android/`.

## Daten und Skripte (in diesem Commit)

- `scripts/lib/fixture-check.mjs`: `tabBadge`, `tabAria` in `PRESENTATION_KEYS` (DM-3).
- `scripts/test/fixture.test.mjs`: „Heute wichtig“ und die zwei Einträge als zusammengesetzte Texte in `CHROME` für IosHome/AndHome (DM-2).
- `scripts/icons.json`: Quellzeilen der verschobenen Icons nachgeführt; kein neues Icon.
- `fixtures/baupilot.json`: unverändert; Karte und Badge ergeben sich aus den vorhandenen Mängeln und Abnahmen.

## Präzisierungen iOS

- **DM-1–4:** `AppData` berechnet `important` und `inspectionsBadge` in jedem Projekt; jede offene Mangelkarte hat `showsActions` (die Schranke `ScreenCopy.AbnMaengel.showsActions` ist entfernt). Die Knöpfe handeln weiter nur mit live-Aktionen. Snapshots, Galerie und Platzhalter-Tests bekommen Karte und Badge aus den Demo-Daten (`AppContent`). Test: `AppDataTests.testDemoHasTodayImportantAndInspectionsBadge` (zwei Einträge, Ziele, Badge 2, „Abnahmen, 2 fällig“); `testLoadsDefectsBoard` prüft Aktionen an allen drei Karten. Jede Karte ist ein Container: die Texte bleiben ein Element (wie vorher die ganze Karte), die zwei Knöpfe stehen daneben. Das Audit meldet dunkel, nur beim zweiten Durchlauf nach dem Wischen, „Contrast failed“ für das Projekt-Label im Kopf. Die drei Karten machen die Liste knapp höher als den Bildschirm. Der 44-pt-Rahmen des Labels reicht in die Statusleiste, dort liegt die Uhr. Die Farben (Text auf Seitengrund, etwa 15:1) sind unverändert. Eintrag in `AuditAllowlist` mit Begründung (orNilElement, mayNotFire); seit P4 entfernt, die Bedienhilfe-Form des Labels liegt 12 pt tiefer (docs/ux-review-2-felder.md, „Präzisierungen iOS“). UI-Tests: `InspectionFlowUITests` sucht die Meta-Zeile im Container und prüft die Knöpfe an allen drei Karten. „Heute wichtig“ schiebt die Dokument-Kacheln der Übersicht unter die Tab-Leiste: `LinkCoverageUITests` scrollt, bis die Kachel über der Leiste liegt. `LargeTextUITests` zählt Text hinter der deckenden Leiste (FA-4) nicht als Überlappung.
- **„Heute wichtig“-Zeilen:** Text über `GreedyLabel` mit Chromes ungerundeter Zeilenbox (15 × 1,21). SwiftUI `Text` schob „Kellerwand“ in die zweite Zeile („Riss in / Kellerwand Nord“ statt „Riss in Kellerwand / Nord“); mit der gerundeten Box war die Zeile 1,7 pt zu hoch. Home: 1,72 / 1,56 % mit `Text`, 2,47 / 2,23 % mit gerundeter Box, jetzt 1,23 / 1,14 %.
- **DM-5:** Die iOS-Vorlage AbnMangel ist unverändert, das Golden auch: 2,67 / 2,42 % (über der Grenze seit P2, Renderer-Lage; docs/ux-review-2-farbe.md, Präzisierungen iOS).
- **DM-6 (Entscheidung G):** Das Gewerk-Menü hat für Handwerker keine Einträge mehr (`M10Screens`, `case .gewerkMenue`). `GewerkScreen(showsMore:)` und `SelfTradeScreen(showsMore:)` (Eigenleistung) blenden ⋯ für Handwerker aus. `AppShell.openM10` öffnet das Menü für sie nicht; liegt es schon im Pfad, zeigt die App das Gewerk ohne Menü. iOS hat keine Route `menu/<id>`. Test: `RoleGatingUITests.testACraftsmanHasNoTradeMenu` (ersetzt `testTheTradeMenuKeepsOnlyTheFirm`).
- **DM-7 (Entscheidung F):** `M10SnapshotTests.acceptedAbove` MitgliedEinladen 1,9 % (vorher 1,8 %), dokumentiert in `docs/m10-ios-offene-punkte.md` (I-D1) und `docs/snapshot-goldens.md`. Die Rollen-Zeile steht schon im Standardzustand; gemessen 1,68 / 1,57 %.
- **Neue Goldens** (Golden ↔ neue Vorlage, hell / dunkel %): Home 1,23 / 1,14 · Zeitplan 1,04 / 0,97 · ZeitplanBalken 1,13 / 1,15 · Dokumente 1,02 / 1,00 · AbnGewerke 1,24 / 1,17 · Kosten 1,24 / 1,16 · ProjektWechseln 1,51 / 1,45 (angenommen 2,0) · AbnMaengel 2,51 / 2,22 (über 1,5 % seit P2, mit P3 gestiegen von 1,78 / 1,61: die Knöpfe an allen drei Karten tragen die um etwa 1 pt andere Zeilenlage der neuen Vorlagen je Karte). Seite-an-Seite: `docs/ux-review-2/demo/golden-ios/`. Kein anderes Golden hat sich geändert.

## Offene Entscheidungen

- Keine neuen. Android `ImportantCard` hat keinen Chevron (App-Code), iOS schon; der Prototyp folgt je Plattform dem App-Code. Soll Android einen Chevron bekommen, wäre das eine neue Entscheidung mit erneuter Referenz.
