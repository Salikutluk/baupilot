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
- **Zurückgehalten: Endpreis (M10, Blatt über Screen 14).** Hinter dem Blatt steht jetzt „Protokoll abschließen“ und der neue Vorbehaltstext; die Referenz `design/reference/ios/Endpreis_*.png` ist in df76608 nicht neu gerendert und zeigt noch den alten Wortlaut. Das neue Golden läge bei 1,91 / 1,91 % (alt 1,43 / 1,42 %, Grenze 1,5 %). Das alte Golden bleibt im Repo, daher ist `M10SnapshotTests.testM10Light/testM10Dark` rot (nur Endpreis, 1,44 % Pixel anders), bis die Endpreis-Referenz neu gerendert ist; dann neu aufnehmen.

## Kleine Entscheidungen

- Screen 66, Zeilen mit „über Hausanbieter“, und Frage 5: Zeilenhöhe wie Chrome sie auf den 3×-Renderings rundet (`ZeitplanVorschauScreen.lineBox`: Ober- und Unterlänge je auf Gerätepixel, 16 → 19,67, 13 → 15,67, 17 → 20,33). Nur in diesen Zeilen; die bestehenden Goldens sind davon nicht betroffen.
- Nicht ohne neues Feld (weggelassen wie in der Spezifikation): Gesamtpreis des Hausanbieters, gespeicherte Ausbaustufe.

## Goldens (mittlere Kanalabweichung gegen docs/ux-review-4/zustaende, hell / dunkel, Grenze 1,5 %)

| Golden | hell | dunkel | Stand |
|---|---|---|---|
| GewerkMenue_Hausanbieter (47) | 1,08 % | 1,00 % | im Repo |
| FirmaHinzufuegen_Hausanbieter (49) | 0,65 % | 0,63 % | im Repo |
| HausFragen_Ausbaustufe (65) | 1,61 % | 1,51 % | **zurückgehalten** |
| HausFragen_Frage5 (65) | 1,58 % | 1,43 % | **zurückgehalten** |
| ZeitplanVorschau_Fertighaus (66) | 1,60 % | 1,47 % | **zurückgehalten** |

Zurückgehalten heißt: kein Golden im Repo, keine Grenze eingetragen (`UXReview4SnapshotTests.heldBack`). Inhalt und Zeilen stimmen; der Rest ist der bekannte Versatz von Screen 65/66 (HF-I4): Kästen liegen rund 0,3 pt tiefer, die Schrift rund 1 pt höher als in Chrome (CoreText-Grundlinie). Bei viel Text (fünf zweizeilige Antworten, neun Zeilen, 13 Zeilen mit Unterzeile) reicht das über 1,5 %. Der Standard-Screen 65 liegt aus demselben Grund bei 1,31 / 1,22 %.

Seite-an-Seite-Bilder (App hell, Vorlage hell, App dunkel, Vorlage dunkel): `docs/ux-review-4/golden-ios/`, auch für die drei zurückgehaltenen.

## Tests

- `BaupilotTests/Projects/UXReview4Tests.swift` (12): Frage 9 zuerst und Zähler, vier Zeilen und alte Antworten (Nein), Einordnung der neuen Zeilen, Musterplan = Prototyp, Gewerke je Ausbaustufe, Bodenplatte/Keller und Verschiebung, geschützte Gewerke, Übernehmen (Firma, Angebote mit Feldern, keine Mitteilung, kein zweiter Hausanbieter), Gewerk mit Daten ohne Vergabe, Massiv ohne Hausanbieter, Umbenennen, Kosten/Vergleich/Zeitplan mit Vergabe ohne Preis.
- `ProtocolPDFTests.testTheRecordNoteStandsRightBeforeTheSignatures`.
- `BaupilotUITests/UXReview4UITests.swift`: Fertighaus → Frage 9 → Vorschau mit Bodenplatte und Hausmontage → Übernehmen → Rohbau → „Hausanbieter bearbeiten“ → Name ändern → der Name steht in Rohbau und Elektro.
- `UXReview4SnapshotTests`: die zwei Goldens hell/dunkel und die Prüfung gegen die Zustandsbilder.
