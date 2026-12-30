# UX-Review 3 · Umsetzung iOS

Spezifikation: `docs/ux-review-3.md`. Hier steht nur, was iOS davon gebaut hat, wo es liegt, wo es abweicht und welche Werte die Goldens haben. Alle neuen Texte stehen in `ios/Baupilot/Resources/Localizable.xcstrings`.

## UX3-2 · Bericht „Behobene Mängel“

- **PDF:** `ProtocolPDFWriter.resolvedReport(_:images:)` nutzt dasselbe Layout wie das Protokoll. Der Inhalt kommt aus `ios/Baupilot/Protocol/ResolvedReport.swift`.
  - Kopf „Behobene Mängel · <Gewerk>“, dann Titel, „<Gewerk> · <Adresse>“ und „Erstellt am …“.
  - Je Mangel: Titel, die Zeile aus 44 („Gewerk · zuständig“), „Gemeldet am …“ (nur mit Datum), „Behoben am …“ und das Foto, wenn die Datei da ist.
  - Fußzeile „Seite n/m“, ohne SHA. Es gibt keinen rechtlichen Satz.
  - Die Datei wird nur zum Ansehen bzw. Teilen unter `tmp/reports/` geschrieben. Sie wird nicht gespeichert und nicht synchronisiert. Protokolle bleiben unverändert.
  - `Layout.photos` ist aus `ownPoint` herausgezogen; die Bytes der bestehenden Protokolle sind gleich geblieben.
- **„Gemeldet am“:** Das Datum ist der Stempel des Felds `id` des Mangels (`LocalStore+Projects.resolvedDefects`). Dieses Feld wird nur bei der Erfassung geschrieben. Fixture-Mängel haben keine Stempel, deshalb fehlt dort die Zeile.
- **Einstiege:**
  - In 44: „Bericht“ im Kopf, mit Label „Bericht Behobene Mängel als PDF“ und Identifier `resolved.report`.
  - Im Gewerk-Menü (47): „Behobene Mängel als PDF“ vor „Gewerk löschen“ (`trade.menu.report`).
  - Beide erscheinen nur, wenn das Gewerk bzw. irgendein Gewerk behobene Mängel hat (`AppActions.resolvedReportTrades`).
  - Gibt es mehrere Gewerke, fragt ein Dialog „Bericht für welches Gewerk?“ mit einer Zeile je Gewerk in Phasenreihenfolge und „Abbrechen“ (`AppShell`, `.report`).
  - Der Bericht öffnet im PDF-Viewer mit „Teilen“ (`PdfSource.resolvedReport`).
- **Demo (wie Android, `RootActions.DEMO_RESOLVED`):** Die Fixture zählt nur (`resolvedDefects.count` = 3). Der Bericht nimmt deshalb dieselben Zeilen, die 44 zeigt: zuerst die in der App behobenen Mängel, dann so viele Prototyp-Zeilen aus `M10Copy.resolved`, wie die Zahl sie übersteigt (`ResolvedReport.entries`).
  - Gewerke der sechs Zeilen: Kratzer am Fensterrahmen → windows, Silikonfuge offen → plumbing, Abdeckung fehlt → electrical, Putzabplatzung → shell, Dachfenster undicht → roofing, Schwelle zu hoch → windows.
  - „Behoben am“ ist der Tag der Zeile in 2026 (14.12., 11.12., 09.12., 02.12., 27.11., 20.11.), 12:00 Berlin. Es gibt kein „Gemeldet am“ und kein Foto.
  - Bei der Zahl 3 sind das Fenster & Türen, Elektro und Sanitär & Heizung. „Bericht“ fragt deshalb nach dem Gewerk. Jeder in der App behobene Mangel kommt dazu; die Zahl steigt mit, die Prototyp-Zeilen bleiben.
  - Das Gewerk-Menü zeigt die Zeile nur für diese Gewerke. Estrich hat keine, deshalb bleibt die Vorlage von 47 unverändert.
  - Ein angelegtes Bauvorhaben zählt nur eigene Mängel und bekommt keine Prototyp-Zeilen.
  - Der Beispielmodus ohne Konto bleibt ohne Aktion (`NoAppActions`, ES-O5). In Snapshots und der Galerie (`live == nil`) ist „Bericht“ sichtbar, hat aber keine Aktion.

## UX3-5 · Heizplan und Uhrzeit der Druckprobe

- **Prüfliste:** `MeasureSpec.time` und `ProjectChecklists.Step.document` (`StepDocumentSpec`) werden aus `fixtures/project-checklists.json` gelesen.
- **Heizplan:**
  - Der Block in `InspectionStepScreen.documentBlock` steht unter dem Messblock.
  - Ohne Verknüpfung: „Heizplan hinzufügen“ (`step.document.add`). Das ruft `AppActions.addStepDocument` auf.
  - Das ist der Ablauf von „Dokument hinzufügen“ (74): Art `plan`, Gewerk Estrich, Titel „Heizplan“. Danach wird `steps.values.documentId` ohne Status gesetzt.
  - Mit Verknüpfung: eine Zeile „<Titel>, Dokument öffnen“ (`step.document.open`), die das Dokument öffnet.
  - Ein gelöschtes Dokument zählt als nicht verknüpft. Nach der Unterschrift bleibt nur die Zeile (`StepDocument.locked`).
  - Ein Schritt mit Dokument nutzt das Layout des Messschritts: Titel umbrechend, Foto-Kachel im 3er-Raster.
- **Druckprobe:**
  - Gebaut sind `values.measuredAt` (ISO, UTC) und dessen Anzeige.
  - `measuredAt` wird nur geschrieben, wenn der Messwert neu ist oder sich geändert hat. Leeren schreibt `null`.
  - Die erledigte Zeile zeigt „10,0 bar · 10:02 Uhr“. Die Protokollzeile zeigt „…: 10,0 bar · 30.12.2026, 10:02 Uhr“ (Berlin).
  - Es gibt keinen Zeitgeber und keine Bewertung.
  - Die Druckwerte selbst stammen schon aus P7.
- **Abweichungen:**
  - Wie die Messschritte aus P7 kommen Heizplan und Uhrzeit aus den Prüflisten, die nur ein angelegtes Bauvorhaben nutzt. Die Estrich- und Sanitär-Schritte der Demo sind Fixture-Screens ohne Messwert und ohne Dokument; dort erscheint der Block nicht.
  - Beim Heizplan fragt der Ablauf keinen Titel ab. Der Titel kommt aus dem Dateinamen „Heizplan“, und das Zuordnen-Sheet entfällt.

## UX3-11 · Screen 76 „Foto ansehen“

- **Komponente:**
  - `ios/Baupilot/DesignSystem/Components/PhotoViewer.swift` mit Galerieseite `GalleryPhotoViewer`.
  - Maße 1:1 aus `IosFotoAnsicht.dc.html`: Kopf ab 50 pt, 44 pt hoch; dann 10 pt Abstand; Bildfläche 560 pt auf `well`; Punktezeile 28 pt; Titel 17/600 und Unterzeile 14 `muted`.
  - Blättern über eine Paging-ScrollView. Jede Seite ist ein `UIScrollView`: Pinch 1–4×, Doppeltipp 1× ↔ 2,5×, Ziehen im Zoom. Ein Seitenwechsel setzt den Zoom zurück.
  - Fehlt die Datei, zeigt die Seite das Bild-Symbol (48 pt, `muted`). Bei einem Foto steht „Foto 1 von 1“ und es gibt keine Punkte.
  - Bedienhilfe: ein einstellbares Bild „Foto i von n: <Titel>“ mit „Nächstes Foto“ / „Vorheriges Foto“. Die Punkte sind ausgeblendet.
  - Identifier: `photo.viewer`, `photo.viewer.image`, `photo.viewer.close`.
- **Einstiege:** über `EnvironmentValues.showPhotos`. `AppShell` zeigt den Screen als `fullScreenCover`.
  - Fotos des Mangels in 13 (`defect.photo.i`).
  - Behebungsfoto in 44 (`resolved.photo`) und in 73 (`defect.resolve.photo`).
  - Schrittfotos in 12 und 75 (`step.photo.i`).
  - Fotos des eigenen Prüfpunkts in 59 (`ownPoint.photo.i`).
  - Raum- und andere Schritt-Screens zeigen auf iOS keine Fotodateien, sondern nur Platzhalter. Dort gibt es nichts zu öffnen.
- **Abweichung:** Der Screen hat keine eigene `AppRoute` und keinen Deep Link; er liegt als Vollbild über dem aufrufenden Screen. `DebugScreensTests` nimmt FotoAnsicht deshalb wie die anderen Sheets aus der M10-Liste aus. Der Snapshot steht in `PhotoViewerSnapshotTests`.

## UX3-12 · „Beispiel ansehen“ im Leerzustand (50)

- Die Schaltfläche liegt unter dem Text (`empty.example`). Sie öffnet den Beispielmodus mit Konto (`RootView.openExample`, nur bei `noProject`).
- „Eigenes Bauvorhaben anlegen“ beendet das Beispiel und öffnet „Bauvorhaben anlegen“ (35) über dem Leerzustand. „Abbrechen“ führt zurück in den Leerzustand.
- „Abmelden“ meldet wirklich ab und zeigt das Login.
- Das Beispiel nutzt `MockRepository` und `NoAppActions`: nichts wird gespeichert, kein Netz.
- Für den UI-Test startet der Probe-Build mit `-BaupilotNoProject` ohne Demo-Bauvorhaben (`AppServices.seedsDemo`).
- **Abweichung:** Die Unterzeile im Bauvorhaben-Wechsler bleibt auch mit Konto „Beispiel ohne Konto. Hier wird nichts gespeichert.“ (ES-7, unverändert).

## UX3-14

Betrifft nur Android. Die iOS-Goldens HausFragen_Frage6/7 und ZeitplanVorschau_Einzug bleiben unverändert und grün.

## Goldens (mittlere Kanalabweichung gegen Vorlage bzw. Zustandsbild, hell / dunkel)

| Golden | Vorlage | hell | dunkel | Grenze |
|---|---|---|---|---|
| BehobeneMaengel (44) | design/reference/ios | 2,50 % | 2,19 % | 2,5 (gesenkt am 30.12.2026, vorher 2,6; UX3-2a) |
| BehobeneMaengel_Foto | docs/ux-review-2/felder/zustaende | 2,51 % | 2,20 % | 2,55 (28.12.2026, unverändert) |
| Leerzustand (50) | design/reference/ios | 0,64 % | 0,61 % | 1,5 |
| FotoAnsicht (76) | design/reference/ios | 0,37 % | 0,38 % | 1,5 |
| GewerkMenue_Bericht (47) | docs/ux-review-3/zustaende | 0,89 % | 0,80 % | 1,5 |
| Messschritt_Heizplan (75) | docs/ux-review-3/zustaende | 1,04 % | 0,93 % | 1,5 |
| Messschritt_HeizplanDok (75) | docs/ux-review-3/zustaende | 0,94 % | 0,86 % | 1,5 |
| Messschritt_Druck (75) | docs/ux-review-3/zustaende | 0,95 % | 0,86 % | 1,5 |
| GalleryPhotoViewer | (Galerie, ohne Vorlage) | – | – | – |

Seite-an-Seite-Bilder liegen unter `docs/ux-review-3/golden-ios/`.

**UX3-2a (30.12.2026): Umbruch der Zeilen in „Behobene Mängel“ wie im Entwurf.** Zuerst zurückgehalten war BehobeneMaengel_Foto hell mit 2,59 % (Grenze 2,55 %). Ursache: Die Unterzeile der Zeilen lief über SwiftUI-`Text`, das das letzte Wort einer Zeile nach unten schiebt („Treppenhaus · / Rohbau Kraft“, „Terrassentür · / Fensterbau Weber“); Chrome bricht gierig („Treppenhaus · Rohbau / Kraft“). `M10Section` hat dafür `greedySub` (Unterzeile über `GreedyLabel`), gesetzt nur in Screen 44, damit die Goldens der anderen M10-Screens gleich bleiben (beim Neuaufnehmen byte-gleich geprüft). Danach brechen alle Zeilen wie im Entwurf; neu aufgenommen: BehobeneMaengel hell/dunkel 2,50 / 2,19 % (vorher 2,57 / 2,25), BehobeneMaengel_Foto 2,51 / 2,20 % (vorher 2,59 / 2,27). Die Grenze von 44 ist auf 2,5 gesenkt (vorher 2,6, `acceptedAbove`); BehobeneMaengel_Foto bleibt bei 2,55 (2,51 auf 0,05 aufgerundet). Rest-Abweichung: jede Zeile ist in der App rund 1 pt höher als im Entwurf (Zeilenbox), das summiert sich nach unten; nicht Teil dieses Punkts.

## Tests

- `BaupilotTests/App/UXReview3Tests.swift`:
  - Bericht: Demo-Zeilen bis zur Zahl (Gewerke, Tage, ohne „Gemeldet am“ und Foto), Gewerk-Filter, Reihenfolge, „Gemeldet am“ nur mit Datum, Foto nur mit Datei, PDF-Inhalt, keine Änderung am Speicher und an den Protokollen, Gewerke in Phasenreihenfolge.
  - Prüfliste: `document` und `time` werden gelesen.
  - `measuredAt`: gesetzt, gleich, geändert, geleert; erledigte Zeile; Protokollzeile.
  - Heizplan: verknüpft, im Dokument `plan`/Estrich, gelöscht, nach der Unterschrift gesperrt.
  - Foto-Ansicht: Zähler, Blättern, Labels, Unterzeile je Einstieg.
- `BaupilotUITests/UXReview3UITests.swift`:
  - Leerzustand → Beispiel → Bauvorhaben anlegen → Abbrechen → Leerzustand → Beispiel → Abmelden → Login → Neustart → Leerzustand.
  - Demo: „Bericht“ fragt nach Fenster & Türen, Elektro, Sanitär & Heizung (Phasenreihenfolge), ein behobener Rohbau-Mangel kommt davor; Estrich ohne Menüzeile.
  - Angelegtes Bauvorhaben: ein Gewerk behoben, „Bericht“ öffnet das PDF direkt.
  - Heizplan hinzufügen und öffnen.
  - Schrittfoto und Mangelfotos öffnen den Viewer: Zähler, Unterzeile, Blättern, „Fertig“.
- Snapshots:
  - `PhotoViewerSnapshotTests` (FotoAnsicht, GewerkMenue_Bericht).
  - `MeasureStepSnapshotTests` (drei neue Zustände).
  - `GallerySnapshotTests` (GalleryPhotoViewer).
  - `M10SnapshotTests` / `FieldsSnapshotTests` (44, 50, BehobeneMaengel_Foto).
