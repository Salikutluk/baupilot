# UX-Review 3 · Umsetzung Android

Spezifikation: `docs/ux-review-3.md`. Branch `claude/ux-review-3-android`. Punkt 13 nicht gebaut (Entscheidung des Nutzers).

## UX3-2 · Bericht „Behobene Mängel“

- `protocol/ResolvedReport.kt` (neu): `ResolvedEntry` (Gewerk, Titel, Zeile wie 44, Meldetag, Behebung, Foto), `ResolvedReport.build` (nur das Gewerk, neueste Behebung zuerst, Zeiten Europe/Berlin), `ResolvedReport.trades` (Gewerke mit behobenen Mängeln in Phasenreihenfolge) und `ResolvedReportPdf.render` mit dem vorhandenen `PdfWriter` und dem Seitenfluss des Protokolls (`ProtocolPdf.Layout`, jetzt `internal`): „Behobene Mängel“, „<Gewerk> · <Adresse>“, „Erstellt am TT.MM.JJJJ HH:mm“, je Mangel Titel fett, Zeile, „Gemeldet am …“ (optional), „Behoben am …“, Foto 114 pt breit (Vorschaubild wie die eigenen Prüfpunkte, `ProtocolExporter.thumbnail`), Fußzeile „Seite i/n“. Keine Prüfsumme, keine Unterschrift, kein rechtlicher Satz.
- „Gemeldet am“: Das Schema kennt kein Anlegedatum. Verwendet wird der Zeitstempel des Felds `id` eines in einer App angelegten Mangels (`origin = app`, das Feld wird einmal beim Sichern geschrieben und mit seinem Stempel synchronisiert). Fixture-Mängel (Stempel 0) und Demo-Zeilen haben keinen → Zeile entfällt. `LocalRepository.resolvedDefectEntries()` (neu, ersetzt die interne Abfrage von `resolvedDefectRowsWithPhotos`).
- `PdfSource.Report` (id = Gewerk). `RootActions.loadPdf/sharePdf` erzeugen den Bericht bei jedem Öffnen/Teilen neu in `files/reports/` (vorher geleert, FileProvider-Pfad `reports/` ergänzt); nicht gespeichert, nicht synchronisiert. `PdfCache` liefert für `Report` nichts. Titel im Viewer „Behobene Mängel · <Gewerk>“.
- Einstiege: „Bericht“ in 44 (`Action.Text`, 48 dp, Label „Bericht Behobene Mängel als PDF“, `resolved.report`; nur bei mindestens einer Zeile; Aktion nur live). `AppActions.openResolvedReport(null)`: ein Gewerk → direkt, mehrere → Systemauswahl „Bericht für welches Gewerk?“ (wie „Gewerk ändern“). Gewerk-Menü 47: „Behobene Mängel als PDF“ (`ic_document`, `trade.menu.report`) vor „Gewerk löschen“, sichtbar über `AppActions.loadReportTrades` (live) bzw. `AppData.reportTrades` (Galerie-Zustand `GewerkMenue_Bericht`).
- Demo: die sechs Prototyp-Zeilen von 44, so viele wie `resolvedDefects.count` hergibt, mit Gewerk-Zuordnung (Fenster, Sanitär, Elektro, Rohbau, Dachdecker, Fenster) und den Tagen von 44 im Jahr 2026. Beispielmodus ohne Konto: `AppActions.None` → ohne Wirkung.
- **Abweichung:** Die PDF-Texte des Berichts stehen wie die des Protokolls im Code (P9-Ausnahme für `ProtocolPdf`), nicht in `strings.xml`.

## UX3-5 · Heizplan und Druckprobe

- `ProjectInspections`: `Step.document` (`DocumentSpec(label, kind)`) und `Measure.time` aus `fixtures/project-checklists.json`. `StepModel.document` (`StepDocument`): ohne verknüpftes, vorhandenes Dokument „Heizplan hinzufügen“ (`AddPillButton`, `step.document.add`), sonst Zeile mit `ic_document` 24 `muted`, Titel 16, min. 48 dp, Abstand 16, ohne Chevron, Label „<Titel>, Dokument öffnen“ (`step.document.open`). Gelöschtes Dokument → wieder „Hinzufügen“. Nach der Unterschrift nur ansehen.
- Hinzufügen: öffnet „Dokument hinzufügen“ (74) mit `kind = plan` und dem Gewerk. Über einem Schritt mit Dokument speichert der Import mit Titel „Heizplan“ (`ImportRequest.title`, `PendingCapture.Import.title`, überlebt den Prozess im Saver) und schreibt danach `steps.values.documentId` mit einem `recordStep` ohne Status (`AppActions.linkStepDocument`); der Schritt bleibt offen.
- **Bekannte Grenze:** die Verknüpfung nach dem Import hängt am Rückruf `onImported` im Speicher; stirbt der Prozess während Scanner/Auswahl, steht das Dokument unter Dokumente, aber nicht am Schritt (wie bisher alle `onStored`-Rückrufe).
- Druckprobe (Stand P7: Werte in bar schon vorhanden; neu nur die Uhrzeit): `StoredMeasure.measuredAt`; `values(..., now)` schreibt bei neuem/geändertem Wert `measuredAt` (ISO, UTC, Sekunden), beim Leeren `null`, unverändert nichts. Erledigte Zeile „10,0 bar · 10:02 Uhr“ (+ „ · 1 Foto“), Protokollzeile „10,0 bar · 30.12.2026, 10:02 Uhr“. Kein Zeitgeber, keine Bewertung.

## UX3-11 · Foto ansehen (Screen 76)

- Design-System `PhotoViewer` (neu) mit Galerie-Seite `GalleryPhotoViewer` (hell/dunkel): Top-App-Bar „Foto i von n“ mit Schließen (`photo.viewer.close`), Fläche 560 dp `well` (Foto eingepasst, Pinch 1–4×, Doppeltippen 1×/2,5×, Ziehen gezoomt, Wischen bei 1× blättert, Zoom wird je Foto zurückgesetzt), Punkte 8/8 in 32 dp (für die Bedienhilfe ausgeblendet, bei einem Foto keine), Titel 16/500, Unterzeile 14 `muted`. Bild-Label „Foto i von n: Titel“, Aktionen „Nächstes Foto“/„Vorheriges Foto“, `photo.viewer.image`, `photo.viewer`. Fehlende Datei → `ic_image` 48 `muted`.
- Route `AppRoute.Photo(PhotoSet)` (`photo/view:` + JSON, Dateipfade), System-Zurück schließt.
- Einstiege: Fotos im Mangel-Formular (13), Foto der Behebung in 44 und im Dialog 73, Prüfschritt-Fotos (12/75), eigene Prüfpunkte (59). Andere Screens zeigen keine gespeicherten Fotos (nur Prototyp-Bilder) und bleiben unverändert.
- **Abweichung:** öffnet man aus Dialog 73 die Ansicht, ist der Dialog darunter beim Zurückkehren wieder da; ein im Dialog geändertes Datum kann dabei auf heute zurückfallen.

## UX3-12 · „Beispiel ansehen“ im Leerzustand

- `EmptyStateScreen(onExample)`: Outlined 40 dp, 0 24, Radius 20, Rand 1 `outline`, 14/500 `primary`, Trefferfläche 48 dp ohne Layoutverschiebung, `empty.example`, Rolle Schaltfläche.
- `BaupilotRoot`: Beispielmodus auch angemeldet ohne Projekt. „Eigenes Bauvorhaben anlegen“ beendet ihn und öffnet „Bauvorhaben anlegen“ über dem Leerzustand (`initialCreating`), Abbrechen → Leerzustand. „Abmelden“ im Beispielmodus mit Konto meldet wirklich ab (→ Login). Zustand nur im Speicher → Neustart zeigt den Leerzustand. Nichts gespeichert.

## UX3-14 · März 2027

- `HouseAnswers.SHOWN_SAMPLE` / `SAMPLE_START = "März 2027"` / `SAMPLE_MOVE_IN = "Mai 2028"` für Snapshot-/Galerie-Werte von 65/66; `HouseAnswers.SAMPLE` und „März 2026“ in 35 bleiben.

## Goldens (mittlere Abweichung gegen Vorlage, Grenze 1,5 %)

| Screen / Zustand | hell | dunkel |
|---|---|---|
| BehobeneMaengel (44) | 0,606 % | 0,582 % |
| BehobeneMaengel_Foto | 0,638 % | 0,614 % |
| Leerzustand (50) | 0,560 % | 0,536 % |
| ZeitplanVorschau (66) | 0,966 % | 0,946 % |
| ZeitplanVorschau_Einzug | 0,929 % | 0,898 % |
| HausFragen_Frage6 | 0,409 % | 0,400 % |
| HausFragen_Frage7 | 0,350 % | 0,340 % |
| FotoAnsicht (76, neu) | 0,172 % | 0,166 % |
| GewerkMenue_Bericht (47, neu) | 0,984 % | 0,934 % |
| Messschritt_Heizplan (75, neu) | 0,587 % | 0,571 % |
| Messschritt_HeizplanDok (75, neu) | 0,451 % | 0,436 % |
| Messschritt_Druck (75, neu) | 0,680 % | 0,659 % |

Alle unter 1,5 %, nichts zurückgehalten, keine Grenze geändert. Seite-an-Seite-Bilder: `docs/ux-review-3/golden-android/`. Neu außerdem `GalleryPhotoViewer_{light,dark}`. `StateCatalog.picture` liest die UX-3-Zustände aus `docs/ux-review-3/zustaende/`; `ScreenCatalog.m10` hat „FotoAnsicht“ (Zeile 76).

## Tests

`UxReview3Test` / `UxReview3UiTest` / `EmptyStateExampleUiTest` (neu), zwei Fälle in `CaptureRepositoryTest` (Meldetag nur bei App-Mängeln, Import-Titel „Heizplan“).

Volle Android-Suite (`:app:testDebugUnitTest :app:compileReleaseKotlin`, 30.12.2026): 1641 Tests, 0 fehlgeschlagen, 0 übersprungen; Release-Kompilierung grün.
