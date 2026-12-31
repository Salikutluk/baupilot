# UX-Review 4 · Umsetzung iOS

Spezifikation: `docs/ux-review-4.md`. Hier steht, was iOS gebaut hat, wo es liegt, wo es abweicht und welche Werte die Goldens haben. Alle neuen Texte stehen in `ios/Baupilot/Resources/Localizable.xcstrings`. Die fachlichen Inhalte (Ausbaustufen, vier Zeilen) tragen im Code den Kommentar „VORLÄUFIG (docs/ux-review-4.md)“.

## UX4-A · Fertighaus

- **Regeln:** `HausPlan.make` (ios/Baupilot/Schedule/HausPlan.swift). `HausAnswers.prefab` (Bauweise „Fertighaus“, `projects.construction`) und `HausAnswers.level` (Antwort 0–4, `nil` wie „Weiß ich noch nicht“). Frage 9 steht in `HausCopy.questions` an 9. Stelle und wird für ein Fertighaus als erste gestellt („Frage 1 von 9“, mit Keller „von 8“; „Später“ auf Position 1).
  - Reihenfolge in `make`: zurückgeholte Standardgewerke → Wegfall (Erdarbeiten) → **Fertighaus** → neue Gewerke aus Frage 4/5 → „+ Gewerk“ → Markierung „über Hausanbieter“.
  - Fertighaus: Bodenplatte/Keller vor dem ersten Hüllen-Gewerk an dessen Beginn (nur wenn kein Gewerk „Bodenplatte“, „Keller“ oder „Bodenplatte/Keller“ im Plan ist; „Nicht einplanen“ als Wahl wirkt). Die vier Hüllen-Gewerke (ohne Schutz nach OB-35d) bekommen 1 Monat direkt danach; alle Gewerke hinter dem letzten Hüllen-Gewerk (ohne Schutz) rücken um „altes Ende der Hülle − Ende der Hausmontage“.
  - Über den Hausanbieter: Name in der Tabelle der Stufe und ohne Schutz. Optionale Gewerke im Plan zählen mit (sie sind im Plan).
  - Der Store setzt `prefab` aus dem Projekt (`LocalProjects.hausPlan`), nicht aus dem Entwurf.
- **Screen 65/66:** `HausFragenFlow` fragt beim Start `AppActions.hausPrefab()` und zeigt bis dahin nur den Hintergrund. Ein alter Entwurf wird auf dieselbe Frage umgerechnet. Screen 66 zeigt `Entry.hint` (OB-35d-Grund, sonst „Hausmontage · über Hausanbieter“ / „über Hausanbieter“).
- **„Zeitplan übernehmen“** (`LocalStore.applyHausPlan` → `awardProviderInTransaction`, eine Transaktion):
  - `firms`: `id` „firm_<zufall>“, `name` „Hausanbieter“, `tradeId` = erstes Gewerk über den Hausanbieter (in Planreihenfolge, Rohbau). Gibt es schon eine Firma eines Angebots mit `meta` „über Hausanbieter“ (auch umbenannt) oder eine Firma „Hausanbieter“, wird sie genommen.
  - `offers` je Gewerk ohne Vergabe und ohne Angebot dieser Firma: `id` „of_<zufall>“, `tradeId`, `firm` (Name der Firma, anfangs „Hausanbieter“), `firmId`, `price` "", `best` false, `pending` false, `meta` "über Hausanbieter" (Text, kein ios/android-Objekt), `state` "awarded", `awardedAt` ISO jetzt. **Abweichung zur Feldliste der Spezifikation:** `best` und `pending` kommen dazu, weil `Offer` sie auf iOS verlangt; Android sollte dieselben Werte schreiben.
  - Kein `outgoing`, kein `statusLabel` am Gewerk (der Status „Beauftragt“ kommt aus dem vergebenen Angebot).
- **Hausanbieter bearbeiten:** `AppActions.houseProvider(tradeId)` (vergebenes Angebot mit `meta` „über Hausanbieter“ → Firma) lädt das Menü (47) und Screen 49. Die Menüzeile heißt dann „Hausanbieter bearbeiten“ (gleicher Identifier `trade.menu.firmaHinzufuegen`). Screen 49 zeigt Titel „Hausanbieter“, die Felder vorbelegt, kein Gewerk, den Hinweis (Mail-Symbol wie der bisherige). „Sichern“ (`saveHouseProvider`) prüft Name und E-Mail wie „Firma hinzufügen“, schreibt die geänderten Felder der Firma (leer = `null`) und `firm` jedes Angebots mit dieser `firmId`; Meldung „Firma gesichert.“.
- **Kosten:** `CostModel.trade` erkennt ein vergebenes Angebot ohne Preis: Art `.open`, kein Betrag („–“), nicht in der Prognose, Abschläge wie bei jedem vergebenen Gewerk. Vergleich (zwei Angebote mit Preis nötig) und Zeitplan („Hausanbieter“ als Firma) unverändert.
- **Demo und Beispielmodus** unverändert (Massiv; `hausPrefab` ist dort `false`).
- **UI-Test-Schalter:** `-BaupilotPrefab` legt das `-BaupilotOwnProject` als Fertighaus an (nur DEBUG/Probe).

## UX4-B · vier Zeilen in Frage 5

`HausPlan.extraNames`, `anchors` und `HausCopy.extras`. `HausAnswers.extras` hat 9 Einträge; kürzere Listen (alte Entwürfe, alte Aufrufe) werden mit „Nein“ aufgefüllt, ein eigener `init(from:)` liest Entwürfe ohne die neuen Felder. Keine neuen Prüflisten.

## UX4-C · Hinweis im PDF

`ProtocolPDFWriter.recordNote` (ein Katalog-String), 11 pt, eine Zeile direkt vor den Unterschriften, nach „Vorbehalt“. Nur neu erzeugte Protokolle; „Behobene Mängel“ ohne den Satz.

## UX4-D · Protokoll-Wortlaut (eigener Commit)

- `ProjectInspections.signOffs`: Vorbehaltstext „Die aufgeführten Mängel und Fristen wurden gemeinsam festgehalten.“ und Titel „Protokoll abschließen“ (Screen 14, damit auch das Zurück in Screen 69 über die Routentitel). `ProtocolReviewModel.finish` „Protokoll abschließen“. Die alten Katalog-Schlüssel sind entfernt.
- Ein unterschriebenes Protokoll behält den gespeicherten Text (das PDF liest den gespeicherten Vorbehalt).
- Unverändert: „Abnahmeprotokoll“, der Knopf „Abnahme abschließen“ in der Prüfung (Screen 13), der PDF-Abschnittstitel „Vorbehalt“.
- Goldens neu gegen die neuen Referenzen: AbnSignatur 1,04 / 0,95 %, ProtokollPruefen 0,92 / 0,84 % (Seite-an-Seite in `docs/ux-review-4/golden-ios/`, Vorlage `design/reference/ios`).
- Endpreis (M10, Blatt über Screen 14): neu aufgenommen gegen die neu gerenderte Referenz (1ab7d8a): 1,41 / 1,41 %.

## Kleine Entscheidungen

- Screens 65 und 66 setzen Inter-Zeilen wie Chrome auf den 3×-Renderings (`browserLineMetrics()`, siehe „Ursache HF-I4“). Damit entfällt der frühere Zeilen-Notbehelf `ZeitplanVorschauScreen.lineBox` und der Versatz `offset(y: 1)` der Monate.
- Nicht ohne neues Feld (weggelassen wie in der Spezifikation): Gesamtpreis des Hausanbieters, gespeicherte Ausbaustufe.

## Goldens (mittlere Kanalabweichung gegen docs/ux-review-4/zustaende, hell / dunkel, Grenze 1,5 %)

| Golden | hell | dunkel | Stand |
|---|---|---|---|
| GewerkMenue_Hausanbieter (47) | 1,08 % | 1,00 % | im Repo |
| FirmaHinzufuegen_Hausanbieter (49) | 0,65 % | 0,63 % | im Repo |
| HausFragen_Ausbaustufe (65) | 0,56 % | 0,59 % | im Repo seit 31.12.2026 (vorher zurückgehalten, 1,61 / 1,51 %) |
| HausFragen_Frage5 (65) | 0,58 % | 0,60 % | im Repo seit 31.12.2026 (vorher zurückgehalten, 1,58 / 1,43 %) |
| ZeitplanVorschau_Fertighaus (66) | 1,03 % | 0,96 % | im Repo seit 31.12.2026 (vorher zurückgehalten, 1,60 / 1,47 %) |

### Ursache HF-I4 und Behebung (31.12.2026)

Gemessen mit Zeilen- und Spaltenversatz je Bildstreifen gegen die Vorlagen (Inline-Styles von IosHausFragen / IosZeitplanVorschau). Drei Ursachen, keine davon ist die Höhe der BackBar:

1. **Zeilenbox auf dem falschen Raster.** Die Vorlagen sind 3×-Renderings; Chrome rundet Ober- und Unterlänge von Inter dort in Gerätepixeln, `InterMetrics` rundet in CSS-Pixeln. Eine 17-pt-Zeile ist in Chrome 20⅓ hoch mit der Grundlinie bei 16⅓ (App bisher 20 / 15), 13 pt 15⅔ / 12⅔ (App 16 / 12), der 26-pt-Titel (Zeilenhöhe 32) hat die Grundlinie bei 25⅓ (App 24). Die Schrift saß deshalb 3–4 Gerätepixel zu hoch, die Kästen 1 Pixel zu tief. Die Verschiebung um eine Einheit bei abgerundeter Unterlänge (Blink unter Linux, `InterMetrics.baselineOffset`) zeigen die 3×-Renderings nicht (13 und 17 pt gemessen). Behebung: `View.browserLineMetrics()` (Typography.swift, Umgebungswert `interLineScale` = 3) rechnet Zeilenbox, Grundlinie und halben Durchschuss für `interText` und `GreedyLabel` auf dem Gerätepixel-Raster. Nur auf Screen 65 und 66; der Standard (Raster 1) und alle anderen Screens bleiben gleich (alle anderen Goldens byte-gleich).
2. **Zurück-Pfeil.** Der Prototyp zeichnet einen 12×20-Pfeil mit 4 pt Abstand, die BackBar den 24-pt-Chevron (−6 pt Rand, 2 pt Abstand): „Zurück“ stand 4 pt zu weit rechts. Behebung: `BackBar(…, arrow: true)` zeichnet den Pfad `M10 2L2 10l8 8` (Strich 2,4, rund) in 12×20 mit Abstand 4; nur 65/66 setzen ihn (Galerie-Seite Navigation: „BackBar · arrow“; auf der Seite Structure war kein Platz mehr). Ohne Chevron („Später“ auf Frage 1) unverändert.
3. **Untere Leiste 1 pt zu niedrig.** CSS `border-top: 1px` macht die Leiste 97 pt hoch, die App legte die Linie über die 96 pt hohe Leiste. Behebung: 13 statt 12 pt oben in `HausBar`.

Verschieben allein (UX4-D-Nachtrag) half Screen 66 nicht, weil dort 13-pt-Zeilen (Nummern, Monate) und 16-pt-Namen um verschiedene Beträge versetzt waren; das lag an Ursache 1.

Mitbewegte Goldens (hell / dunkel, vorher → nachher, gegen ihre Vorlage bzw. ihr Zustandsbild; alle näher an der Vorlage, keins schlechter):

| Golden | vorher | nachher |
|---|---|---|
| HausFragen (65, design/reference) | 1,24 / 1,17 % | 0,49 / 0,50 % |
| HausFragen_Frage6 (ux-review-2/felder) | 0,85 / 0,80 % | 0,30 / 0,31 % |
| HausFragen_Frage7 (ux-review-2/felder) | 0,84 / 0,78 % | 0,27 / 0,29 % |
| ZeitplanVorschau (66, design/reference) | 1,31 / 1,25 % | 1,08 / 1,02 % |
| ZeitplanVorschau_Einzug (ux-review-2/felder) | 1,32 / 1,23 % | 0,91 / 0,87 % |
| GalleryNavigation (Galerie, ohne Vorlage) | – | neue Zeile „BackBar · arrow“ |

Rest auf 66: Schriftkanten (CoreText gegen Skia) und zwei Stellen im Inhalt: In der Standard-Vorlage bricht „Apr – Mai 2028“ neben dem Chip „Optional“ in zwei Zeilen um (Flexbox schrumpft die Monatsspalte), die App hält die Monate einzeilig; der Chip „Optional“ (gemeinsamer `StatusChip`) ist rund 1 pt schmaler. Beides nicht geändert.

Seite-an-Seite-Bilder (App hell, Vorlage hell, App dunkel, Vorlage dunkel): `docs/ux-review-4/golden-ios/`, für die fünf UX4-Zustände, AbnSignatur, ProtokollPruefen, Endpreis und die fünf mitbewegten Goldens (HausFragen, HausFragen_Frage6, HausFragen_Frage7, ZeitplanVorschau, ZeitplanVorschau_Einzug).

## Tests

- `BaupilotTests/Projects/UXReview4Tests.swift` (12): Frage 9 zuerst und Zähler, vier Zeilen und alte Antworten (Nein), Einordnung der neuen Zeilen, Musterplan = Prototyp, Gewerke je Ausbaustufe, Bodenplatte/Keller und Verschiebung, geschützte Gewerke, Übernehmen (Firma, Angebote mit Feldern, keine Mitteilung, kein zweiter Hausanbieter), Gewerk mit Daten ohne Vergabe, Massiv ohne Hausanbieter, Umbenennen, Kosten/Vergleich/Zeitplan mit Vergabe ohne Preis.
- `ProtocolPDFTests.testTheRecordNoteStandsRightBeforeTheSignatures`.
- `BaupilotUITests/UXReview4UITests.swift`: Fertighaus → Frage 9 → Vorschau mit Bodenplatte und Hausmontage → Übernehmen → Rohbau → „Hausanbieter bearbeiten“ → Name ändern → der Name steht in Rohbau und Elektro.
- `UXReview4SnapshotTests`: die fünf Goldens hell/dunkel und die Prüfung gegen die Zustandsbilder (≤ 1,5 %).
- `TypographyTests.testDevicePixelLineBoxOfTheThreeTimesRenders`: Zeilenbox und Grundlinie auf dem Gerätepixel-Raster.
- `CostsUITests` (31.12.2026): `testFinalPriceExpenseAndBudget` und `testFundingSourceIsAddedAndDeleted` waren im Klassenlauf rot und allein grün, auch auf dem Basis-Zweig. Kein Zustand zwischen den Tests (Probe-Speicher, Dateien und Haus-Einstellungen sind je Start neu): Die Tests lasen „Zugesagt“ einmal direkt nach der Meldung „Geldquelle gesichert.“, die App zeigt die neuen Summen aber erst mit dem nächsten Neuladen (M9 F3, Abfrage jede Sekunde, auf einem ausgelasteten Rechner länger). Belegt mit der Fehlermeldung, die den Wert erst nach dem Fehlschlag liest: dort stand schon „692.000 €“. Die Tests warten jetzt auf den erwarteten Wert (`shows`, 10 s, derselbe Wert wie vorher), wie es die Abschlag-Prüfung derselben Klasse schon tat.
