# UX-Review 2 · P6 Scannen und Import (Review-Punkt 27)

## Anlass

Review-Punkt 27: Papier auf der Baustelle (Lieferschein, Kassenbon, Angebot per Post) kommt heute nur als fertiges PDF in die App. Dokumente „+“ (iOS) bzw. „Dokument hinzufügen“ (Android) öffnet direkt die Dateiauswahl für PDFs (`UIDocumentPickerViewController` für `.pdf`, `ActivityResultContracts.OpenDocument`). Eine Ausgabe (Screen 54) hat keinen Beleg.

Ist-Stand (gefunden):

- Import: iOS `RootActions.importDocument` (`ios/Baupilot/App/RootActions.swift:393`) über `AppShell.importDocument` (`ios/Baupilot/App/AppShell.swift:1329`; Einstiege Dokumente „+“ und „Erstes Dokument hinzufügen“ in `DocumentsScreen.swift`, „Angebot hinzufügen“ in `GewerkScreen.swift`); Android `RootActions.importDocument` (`android/app/src/main/java/de/baupilot/app/RootActions.kt:1634`) über `AppShell.kt:329`. Speichern: iOS `LocalStore+Capture.importDocument` (`ios/Baupilot/Persistence/LocalStore+Capture.swift:701`), Android `LocalRepository.importDocument` (`android/app/src/main/java/de/baupilot/data/local/LocalRepository.kt:1727`): nur PDF (`%PDF-`), höchstens 50 MB (`maxImportBytes` / `MAX_IMPORT_BYTES` = 52 428 800, Bucket `pdfs` ebenso), Titel = Dateiname ohne „.pdf“ (höchstens 255 Zeichen, sonst „Dokument“), `meta` „PDF · <Tag>“, Datei lokal, Upload über die Warteschlange (`SyncBucket.Pdfs`, Name `<projectId>/documents/<id>.pdf`), Zeile über die Outbox. Danach öffnet „Zuordnen“ und liest das PDF auf dem Gerät (docs/angebot-auslesen.md; Seiten ohne Text per Vision bzw. ML Kit Texterkennung).
- Quellen-Blatt: Screen 60 „Foto hinzufügen“ (`IosFotoQuelle`/`AndFotoQuelle`; iOS `PhotoSourceSheet` und `CameraPresenter` in `ios/Baupilot/App/MediaPresenters.swift`/`RootView.swift`, Android `PhotoSourceSheet` in `screens/ownpoint/OwnPointScreens.kt`). Ohne Kamera geht iOS direkt in die Mediathek. Bilder: iOS `ImageSanitizer.jpeg` (neu kodiert, ohne EXIF/GPS), Android `copyImage` (JPEG bleibt, EXIF wird beim Speichern entfernt, sonst JPEG mit höchstens 3000 px Kante, `GALLERY_MAX_EDGE`).
- Berechtigungen: iOS `NSCameraUsageDescription` „Fotos zu Prüfschritten und Mängeln aufnehmen.“ (`ios/project.yml:34`), kein `NSPhotoLibraryUsageDescription` (`PhotosPicker` braucht keins). Android: keine Kamera- oder Medien-Berechtigung im Manifest (`TakePicture`, `PickVisualMedia`).
- Buckets (`backend/appwrite/appwrite.config.json`): `pdfs` nur `pdf` (50 MB), `photos` nur `jpg`/`jpeg` (20 MB). `documents.fileId` zeigt immer in `pdfs`.

**Schema:** keine Änderung außer der schon freigegebenen Spalte `expenses.documentId` (varchar 64, optional, „Beleg einer Ausgabe, wie `payments.documentId`“, PR #112, noch nicht gemergt). Die Plattform-Umsetzung von SC-4/SC-5 setzt #112 voraus.

**Entscheidung des Nutzers vom 27.12.2026** („Do all of them with your recommendations“): Dokumente mit der Kamera scannen (iOS VisionKit, Android ML Kit Document Scanner oder Gleichwertiges) und aus der Mediathek importieren (iOS `PhotosPicker`, Android Photo Picker), für Dokumente (Dokument hinzufügen) und für den Beleg einer Ausgabe (`expenses.documentId`).

Ebenfalls vom 27.12.2026: Jeder Android-Screen der Zeilen 1–34, dessen Referenz ersetzt wird, vergleicht künftig gegen ein App-Golden mit höchstens 1,5 % Abweichung (in diesem Paket betroffen: keiner, siehe unten).

Dieses Dokument ist die verbindliche Spezifikation für die Plattform-Umsetzung. Quelle der Wahrheit sind die geänderten und neuen Prototypen unter `design/prototype/` und die neuen Referenzen. Vorher/Nachher-Bilder: `docs/ux-review-2/scannen/`, Galerie-Zustände einzeln unter `docs/ux-review-2/scannen/zustaende/<Name>_<Zustand>_<ios|android>_<light|dark>.png`.

## Entscheidungen

### SC-1 · Neuer Screen 74 „Dokument hinzufügen“ (Quellen-Blatt)

Jeder Einstieg, der heute die PDF-Auswahl öffnet, öffnet stattdessen dieses Blatt: Dokumente „+“ / „Dokument hinzufügen“, „Erstes Dokument hinzufügen“, Gewerk „Angebot hinzufügen“, „Erste Schritte“ Schritt 4 (ES-2). Umsetzung an der einen Stelle `importDocument` (iOS `RootActions`, Android `RootActions`), nicht je Einstieg. Aufbau wie Screen 60:

- **iOS** (`IosDokQuelle.dc.html`, Aktionsblatt über `IosDokumente`, Scrim 40 %): links/rechts 8, unten 34, Abstand 8. Gruppe `sheet`, Radius 14: Titel „Dokument hinzufügen“ 13 `muted`, Innenabstand 14 16, Linie 1 pt `sep`; drei Zeilen je min. 57 pt, 20 `accent`, zentriert, getrennt durch 1 pt `sep`: „Dokument scannen“, „Aus Fotos wählen“, „Datei wählen“. Darunter „Abbrechen“ (57 pt, Radius 14, `surface`, 20/600 `accent`). Baustein `ActionSheet` wie `PhotoSourceSheet`.
- **Android** (`AndDokQuelle.dc.html`, Bottom Sheet über `AndDokumente`, Scrim 32 %): Radius 28 oben, `surfaceContainerLow`, Innenabstand unten 32; Griff 32 × 4 `outline` (22 oben, 14 unten); Titel „Dokument hinzufügen“ 16/500, Innenabstand 0 24 8; drei Zeilen je min. 56 dp, Innenabstand 0 24, Abstand 16, Icon 22 dp `muted`, Text 16 `onSurface`: `ic_camera` „Dokument scannen“, `ic_gallery` „Aus Galerie wählen“, `ic_document` „Datei wählen“. Antippen des Scrims oder Zurück schließt es (wie `PhotoSourceSheet`).
- Wortlaut der Mediathek-Zeile je Plattform wie Screen 60 (iOS „Aus Fotos wählen“, Android „Aus Galerie wählen“).
- **„Dokument scannen“ fehlt**, wenn das Gerät nicht scannen kann: iOS `VNDocumentCameraViewController.isSupported == false` oder keine Kamera (Simulator); Android `PackageManager.FEATURE_CAMERA_ANY` fehlt oder Google Play-Dienste sind nicht verfügbar (`GoogleApiAvailability.isGooglePlayServicesAvailable != SUCCESS`). Das Blatt bleibt dann mit zwei Zeilen (kein Direktsprung wie bei Screen 60, weil zwei Quellen bleiben).
- Kennungen: `documentSource`, `documentSource.scan`, `documentSource.photo`, `documentSource.file`, iOS zusätzlich `documentSource.cancel`. Accessibility: Rolle Dialog mit Label = Titel; Zeilen Rolle Schaltfläche, Label = Zeilentext. Touch-Ziele 57 pt / 56 dp.
- Mit `NoAppActions` / `AppActions.None` (Snapshots, Galerie, Demo, Beispielmodus) öffnet der Einstieg wie heute nichts.
- Route für Tests und Galerie: `document/source` (Blatt). Kein Link-Ziel von außen.

### SC-2 · „Dokument scannen“

- **iOS:** VisionKit `VNDocumentCameraViewController` als Vollbild (`fullScreenCover`, wie `CameraPicker`). Vorher Kamerazugriff prüfen wie `CameraPresenter.chooseCamera`: erlaubt → Scanner; unbestimmt → Systemabfrage, bei Ablehnung nichts; verweigert/eingeschränkt → der vorhandene Hinweis „Kein Zugriff auf die Kamera. Sie können ihn in den Einstellungen erlauben.“ mit „Einstellungen“ / „Abbrechen“ (`PhotoSourceCopy.denied`). Ergebnis: alle Seiten (`VNDocumentCameraScan.pageCount`, Reihenfolge des Scanners).
- **Android:** ML Kit Document Scanner (`GmsDocumentScanning`, SC-7) mit `setScannerMode(SCANNER_MODE_FULL)`, `setResultFormats(RESULT_FORMAT_PDF)`, `setGalleryImportAllowed(false)` (die Mediathek hat ihre eigene Zeile), ohne Seitenlimit-Änderung (Vorgabe des Scanners). Start über `getStartScanIntent(activity)` und `ActivityResultContracts.StartIntentSenderForResult`, neben den vorhandenen Launchern in `BaupilotRoot.kt:107`. Ergebnis: das PDF des Scanners (`GmsDocumentScanningResult.pdf.uri`).
- Abbrechen im Scanner: nichts passiert, kein Hinweis (wie die PDF-Auswahl heute).
- Danach wie ein importiertes PDF: speichern (SC-5), „Zuordnen“ öffnet mit „PDF wird gelesen …“ (AA-6); Seiten ohne Textebene liest die vorhandene Texterkennung.

### SC-3 · „Aus Fotos wählen“ / „Aus Galerie wählen“ und „Datei wählen“

- **iOS:** `PhotosPicker` (ein Bild, `matching: .images`, `preferredItemEncoding: .compatible`), keine Mediathek-Berechtigung. Laden wie `CameraCover` (`loadTransferable(type: Data.self)`), dann `ImageSanitizer.jpeg` (ohne EXIF/GPS).
- **Android:** Photo Picker `PickVisualMedia(ImageOnly)` (vorhandener `gallery`-Launcher; auf API 26–29 über den Rückfall von `activity-compose`), keine Berechtigung. Bild über `copyImage` (JPEG bleibt; sonst JPEG mit höchstens 3000 px Kante); EXIF wird entfernt.
- Ein Bild je Import (mehrseitige Papiere: „Dokument scannen“).
- **„Datei wählen“:** die heutige PDF-Auswahl, unverändert.

### SC-4 · Beleg an der Ausgabe (Screen 54)

Neue Zeile unter „Gewerk“, über dem Info-Hinweis.

- **Ohne Beleg** (Standardzustand, Referenz ersetzt):
  - **iOS:** Karte `surface`, Radius 16, min. 50 pt, Innenabstand 0 14, Abstand 10: `+` 20 pt (Strich 2,4) und „Beleg hinzufügen“ 16/600, beide `accent` (FA-7-Listenzeile). Abstand zum Nachbarn 16 (Stapel der Seite).
  - **Android:** Zeile 48 dp, Innenabstand 0 16, Abstand 8: `+` 20 dp (Strich 2,2) und „Beleg hinzufügen“ 14/500, beide `primary`; 8 dp Abstand zum Info-Hinweis.
  - Antippen öffnet Screen 74 mit dem Titel **„Beleg hinzufügen“** über der Ausgabe (Galerie-Zustand `beleg = true` in `IosDokQuelle`/`AndDokQuelle`), sonst gleich.
- **Mit Beleg** (Galerie-Zustand `beleg = true` in `IosAusgabe`/`AndAusgabe`):
  - **iOS:** Karte `surface`, Radius 16, min. 72 pt, Innenabstand 8 6 8 8, Abstand 4. Links eine Schaltfläche über Vorschaubild und Text (Abstand 12): Vorschaubild 56 × 56, Radius 10 (erste Seite des PDFs; bis sie gerendert ist Platzhalter `chip` mit `ic_document` 22 pt `muted`), Titel 16 `text` einzeilig mit Auslassung, darunter `meta` 13 `muted` (Abstand 2). Rechts „Beleg entfernen“ 44 × 44 mit × 20 pt `muted`.
  - **Android:** Zeile min. 72 dp, Innenabstand 8 4 8 16, Abstand 4; Vorschaubild 56 × 56 dp, Radius 12, Platzhalter `surfaceContainer` mit `ic_document` 22 dp `muted`, Abstand 16; Titel 16 `onSurface`, `meta` 14 `muted`; „Beleg entfernen“ 48 × 48 dp mit × 24 dp `muted`.
  - Antippen von Bild oder Text öffnet „Dokument ansehen“ (Screen 7) mit dem Beleg; vor dem ersten „Sichern“ (Beleg nur als Entwurf, SC-5) ohne Aktion.
  - Beispiel im Prototyp: „Beleg · Fliesenkleber und Silikon“, „PDF · 12.12.2026“.
- Höchstens ein Beleg je Ausgabe. Ein neuer Beleg ersetzt den alten nur nach „Beleg entfernen“ (die Zeile „Beleg hinzufügen“ erscheint erst dann wieder).
- Accessibility: „Beleg hinzufügen“ Rolle Schaltfläche; Bild und Text gemeinsam „Beleg ansehen, <Titel>“; „Beleg entfernen“. Kennungen `expense.receipt.add`, `expense.receipt.open`, `expense.receipt.remove`.

### SC-5 · Format, Name und Speicherung

Alle drei Quellen enden als **ein PDF**, weil `documents.fileId` nur in den Bucket `pdfs` zeigt (nur `pdf`), „Dokument ansehen“ nur PDFs zeigt und „Zuordnen“/„Rechnung prüfen“ PDFs lesen. Die Bilder darin bleiben JPEG.

| Quelle | Inhalt der Datei | Titel (`documents.title`) |
|---|---|---|
| Dokument scannen | iOS: je Scan-Seite eine PDF-Seite, Bild als JPEG (`ImageSanitizer`-Qualität, `DCTDecode`), Seitengröße = Bildseitenverhältnis bei 72 dpi auf A4-Breite (595 pt) skaliert; Schreiber wie die Fotos im Protokoll-PDF (`ProtocolPDFWriter`). Android: das PDF des ML-Kit-Scanners unverändert. | „Scan TT.MM.JJJJ“ (Tag des Imports, Europe/Berlin) |
| Aus Fotos / Galerie | eine PDF-Seite mit dem JPEG (iOS wie oben; Android ebenso über `PdfWriter.image` wie die Fotos eigener Prüfpunkte in `ProtocolPdf`), JPEG höchstens 3000 px Kante | „Foto TT.MM.JJJJ“ |
| Datei wählen | das gewählte PDF wie heute | Dateiname ohne „.pdf“ wie heute |
| Beleg (jede Quelle) | wie die Zeile der Quelle | „Beleg · <Was wurde gekauft?>“ (Wert beim Sichern, getrimmt, höchstens 255 Zeichen) |

- Danach unverändert: Prüfung `%PDF-` und höchstens 50 MB, Datei unter `documents/<id>.pdf`, `meta` „PDF · <Tag>“, `origin` wie heute, Upload `<projectId>/documents/<id>.pdf` in `pdfs`, Zeile `documents` über die Outbox.
- **Dokumente:** gespeichert sofort nach der Auswahl, danach „Zuordnen“ wie heute (Typ, Gewerk; Vorschlag aus dem Lesen).
- **Beleg:** bis „Sichern“ nur ein Entwurf (Datei in einem App-eigenen Temp-Ordner, kein Upload, keine Zeile). „Sichern“ schreibt in **einer** Transaktion: `documents`-Zeile (`kind = "invoice"`, `tradeId` = Gewerk der Ausgabe oder leer), Upload-Auftrag und `expenses.documentId` = Dokument-ID. „Abbrechen“ oder „Beleg entfernen“ vor dem Sichern verwirft die Datei (wie FE-7). Kein „Zuordnen“, kein „Rechnung prüfen“ nach einem Beleg.
- Beleg einer schon gesicherten Ausgabe entfernen und sichern: `expenses.documentId = ""`; das Dokument bleibt unter Dokumente (kein Löschen von Daten ohne Rückfrage).
- „Dokument ansehen“ zeigt bei einem Dokument, das Beleg einer Ausgabe ist (`expenses.documentId` zeigt darauf, nicht gelöscht), **nicht** die Aktion „Rechnung prüfen“ (RE: Screen 7); der Kassenbon gehört zu keinem Abschlag. Abgeleitet, keine neue Spalte.
- Ausgabe löschen: das Beleg-Dokument bleibt (wie oben).
- Rechte: wie „Ausgabe hinzufügen“ heute (nur wer Ausgaben anlegen darf, sieht die Zeile).

### SC-6 · Offline, Upload und Fehler

- Scannen, Foto und Datei funktionieren offline (Ausnahme Android-Scanner beim ersten Start, unten). Upload und Zeilen wie jeder Import: lokal, Warteschlange, Outbox; Sync-Banner und „Erneut senden“ (ES-8/ES-9) gelten unverändert. Ein Gerät ohne die Datei zeigt den Platzhalter des Vorschaubilds, bis sie geladen ist; „Dokument ansehen“ lädt wie heute (`PdfCache`).
- Fehlermeldungen (Alert iOS `AppAlert`, Toast Android `RootToasts`):

| Lage | Text | Neu? |
|---|---|---|
| Kamera verweigert (iOS, Scannen) | „Kein Zugriff auf die Kamera. Sie können ihn in den Einstellungen erlauben.“ + „Einstellungen“ | vorhanden |
| Scanner startet nicht (Android: Modul nicht geladen, z. B. erster Start ohne Netz; iOS: Scanner meldet Fehler) | „Der Scanner ist gerade nicht verfügbar. Wählen Sie ein Foto oder eine Datei.“ | neu |
| Foto lässt sich nicht lesen oder umwandeln | „Das Foto konnte nicht gelesen werden.“ | neu |
| PDF/Scan größer als 50 MB | „Die Datei ist größer als 50 MB.“ | vorhanden |
| Gewählte Datei ist kein PDF | „Nur PDF-Dateien können importiert werden.“ | vorhanden |
| Speichern auf dem Gerät scheitert | „Speichern fehlgeschlagen.“ | vorhanden |
| Abbrechen in Scanner, Mediathek oder Dateiauswahl | kein Hinweis | – |

### SC-7 · Abhängigkeiten und Berechtigungen

- **iOS:** keine neue Abhängigkeit (VisionKit und PhotosUI sind Systemframeworks, iOS 17+). `NSCameraUsageDescription` in `ios/project.yml` wird zu „Fotos zu Prüfschritten und Mängeln aufnehmen und Dokumente scannen.“ Kein `NSPhotoLibraryUsageDescription` (der `PhotosPicker` läuft außerhalb der App).
- **Android, neu:** `com.google.android.gms:play-services-mlkit-document-scanner`, Version **16.0.0** (stabile Version; vor dem Einbau die aktuelle Version in Google Maven prüfen), im Versionskatalog als `mlkitDocumentScanner` / `mlkit-document-scanner`. Warum: Android hat keinen eingebauten Dokumentscanner (kein Plattform-Gegenstück zu VisionKit); der ML-Kit-Scanner bringt Kantenerkennung, Zuschnitt, Entzerrung und PDF-Ausgabe, läuft in einer Oberfläche der Google Play-Dienste und braucht **keine Kamera-Berechtigung**; das Modell lädt Play-Dienste nach, die App wird kaum größer. Vorhandene ML-Kit-Abhängigkeit: `com.google.mlkit:text-recognition` 16.0.1 (Lesen, bleibt).
- **Android, Manifest:** keine neue Berechtigung (Scanner und Photo Picker brauchen keine). Geräte ohne Play-Dienste: SC-1 (Zeile fehlt).

## Neue Screens

| Nr. | Screen | Prototypen | Referenz | Route |
|---|---|---|---|---|
| 74 | Dokument hinzufügen | prototype/IosDokQuelle.dc.html, prototype/AndDokQuelle.dc.html (+ `…Dark.dc.html`-Hüllen) | reference/{ios,android}/DokQuelle_{light,dark}.png | `document/source` (Blatt) |

Meilenstein-Spalte `UX-2`; Golden-Regel wie Screen 73: Golden aus der App, höchstens 1,5 % gegen die Referenz.

## Galerie-Zustände (ohne eigenen Screen)

| Screen | Zustand | Konstante | Bilder |
|---|---|---|---|
| 54 Ausgabe | mit Beleg | `beleg = true` | `Ausgabe_Beleg_*` |
| 74 Dokument hinzufügen | „Beleg hinzufügen“ über der Ausgabe | `beleg = true` | `DokQuelle_Beleg_*` |

## Ersetzte Referenzen

4 PNGs ersetzt, 4 neu; `scripts/design-v1.sha256` neu geschrieben. Gerendert mit `scripts/render-prototype`; ersetzt nur, wo das neue Render vom alten in Farbe oder Alpha abweicht (vollständiger RGBA-Vergleich; Dokumente als Gegenprobe byte-gleich).

| Nr. | Screen | iOS | Android | Ursache |
|---|---|---|---|---|
| 54 | Ausgabe hinzufügen | hell, dunkel | hell, dunkel | SC-4 („Beleg hinzufügen“) |
| 74 | Dokument hinzufügen | neu hell, dunkel | neu hell, dunkel | SC-1 |

- **iOS (2 ersetzt + 2 neu):** Ausgabe `_light`, `_dark`; neu DokQuelle `_light`, `_dark`.
- **Android (2 ersetzt + 2 neu):** dieselben Namen.
- Dokumente (6) und Foto hinzufügen (60) bleiben unverändert (das „+“ ist im Prototyp schon ein Knopf ohne Ziel).

Vorher/Nachher: `docs/ux-review-2/scannen/Ausgabe_<ios|android>.png` (alt/neu, hell/dunkel); neu: `DokQuelle_<ios|android>.png` (hell, dunkel, Beleg hell/dunkel), `Ausgabe_Beleg_<ios|android>.png`.

## Was die Plattform-Agenten bauen und testen

**Beide Plattformen**

1. Schema aus #112: `expenses.documentId` (Text 64) in Sync, lokalem Speicher und Ausgaben-Modell; Fixture unverändert (die Demo-Ausgaben haben keinen Beleg). **Android:** `MockRepository` liest die Fixture mit `ignoreUnknownKeys = false`; das Feld ist optional und fehlt in der Fixture.
2. SC-1: Quellen-Blatt (iOS als `ActionSheet` wie `PhotoSourceSheet`, Android wie `PhotoSourceSheet` mit drei Zeilen) in `importDocument`, Titel-Parameter für „Beleg hinzufügen“, Scanner-Verfügbarkeit.
3. SC-2/SC-3: iOS `DocumentScanPresenter` (VisionKit) und Mediathek neben `CameraPresenter`/`DocumentPresenter`; Android Launcher für den Scanner (`StartIntentSenderForResult`) und Wiederverwendung von `gallery`/`picker`.
4. SC-5: Bilder → PDF (iOS über `ProtocolPDFWriter`-Bildseiten, Android über `PdfWriter.image`), Titelregeln, dann der vorhandene `importDocument`-Speicherweg (gleiche Prüfungen). Beleg-Entwurf und eine Transaktion beim Sichern (iOS `LocalStore+Costs.saveExpense`, Android `LocalRepository.saveExpense`), `kind = "invoice"`, „Rechnung prüfen“ in „Dokument ansehen“ für Belege aus.
5. SC-4: Zeile in „Ausgabe“ (iOS `CostsScreens.swift`, Android `screens/costs/CostsScreens.kt`) mit Vorschaubild der ersten PDF-Seite (iOS PDFKit, Android `PdfRenderer`) und Platzhalter.
6. SC-6: zwei neue Texte; SC-7: `NSCameraUsageDescription`, Versionskatalog und `app/build.gradle.kts`.
7. Design-System: keine neue Komponente nötig (`ActionSheet`, Bottom-Sheet-Zeilen von Screen 60, FA-7-Hinzufügen-Zeile, Vorschaubild mit Platzhalter aus FE-6). Fehlt die Vorschaubild-Zeile mit Entfernen-Knopf als Baustein, zuerst im Design-System anlegen, mit Galerie-Snapshot.

**Tests (mindestens)**

- Blatt: alle Einstiege öffnen es; ohne Scanner zwei Zeilen; Abbrechen ohne Wirkung; `NoAppActions` / `AppActions.None` öffnet nichts.
- Scan (mit Test-Doubles für Scanner/Kamera): Seiten in Reihenfolge, Titel „Scan TT.MM.JJJJ“, Kamera verweigert → Hinweis, Scanner-Fehler → Text, Abbrechen → nichts gespeichert.
- Foto: JPEG ohne EXIF/GPS in einer PDF-Seite, Titel „Foto …“, unlesbares Bild → Text; PDF > 50 MB → vorhandener Text.
- Beleg: Entwurf → Sichern schreibt Dokument, Upload und `documentId` in einer Transaktion; Abbrechen/Entfernen vor dem Sichern verwirft die Datei; Entfernen nach dem Sichern leert `documentId`, Dokument bleibt; „Dokument ansehen“ ohne „Rechnung prüfen“ für Belege; offline gesichert und später hochgeladen.
- Accessibility-Labels aus den Prototypen; Touch-Ziele ≥ 44 pt / 48 dp („Beleg entfernen“, Blattzeilen).

**Snapshots und Goldens**

- Ausgabe (54) neu aufnehmen, Screen 74 und die zwei Galerie-Zustände (hell und dunkel). Jedes neue Golden ≤ 1,5 % gegen seine Referenz bzw. das Zustandsbild unter `zustaende/`, mit Seite-an-Seite-Bild (`docs/snapshot-goldens.md`, M10-D5). Toleranzen (iOS precision 0.995 / perceptualPrecision 0.98, Android maxPercentDifference 0.5) werden nicht gelockert.
- **Golden-Regel Android, Zeilen 1–34 (Entscheidung vom 27.12.2026):** In diesem Paket wird keine Referenz der Zeilen 1–34 ersetzt; Ausgabe (54) und Screen 74 vergleichen ohnehin gegen App-Goldens.

## Umsetzung Android

- Schema und Modell: `ExpenseRecord.documentId` (optional, "" nach „Beleg entfernen“; `receiptId` liest nur einen gesetzten Wert), `SyncSchema` `expenses.documentId` (Text 64). `SyncSchemaTest.configDeclaresEverySchemaColumn` braucht die Spalte aus PR 112 in `backend/appwrite/appwrite.config.json` (in diesem Zweig noch nicht).
- SC-1: Route `AppRoute.DocumentSource(tradeId, kind)` (`document/source`, mit Gewerk/Art `document/source:<kind>/<tradeId>`), Blatt `DocumentSourceSheet` neben `PhotoSourceSheet` (gemeinsamer Aufbau `SourceSheet` in `screens/ownpoint/OwnPointScreens.kt`). Alle Einstiege laufen über `onImport` in `AppShell` (Dokumente „Dokument hinzufügen“, „Erstes Dokument hinzufügen“, Gewerk „Angebot hinzufügen“, Übersicht „Dokument“, Erste Schritte Schritt 4); ohne lebende Aktionen (`AppActions.None`, Beispielmodus, Snapshots) ruft der Einstieg wie bisher nur `importDocument` (kein Blatt). „Dokument scannen“ fehlt, wenn `RootEnvironment.canScan` falsch ist (`FEATURE_CAMERA_ANY` fehlt oder `GoogleApiAvailability` ≠ `SUCCESS`).
- SC-2: `play-services-mlkit-document-scanner` 16.0.0 (Versionskatalog `mlkitDocumentScanner` / `mlkit-document-scanner`), `GmsDocumentScannerOptions` Vollmodus, nur PDF, ohne Galerie-Import; Start über `StartIntentSenderForResult` in `BaupilotRoot`, Ergebnis `RootActions.onScanResult`. Startet der Scanner nicht: „Der Scanner ist gerade nicht verfügbar. Wählen Sie ein Foto oder eine Datei.“ Abbrechen: nichts.
- SC-3/SC-5: Foto über den vorhandenen Photo Picker, dann `copyUprightImage` (EXIF-Drehung angewandt, höchstens 3000 px Kante, JPEG) und `protocol/ImagePdf` (eine Seite 595 pt breit im Seitenverhältnis des Bildes, `PdfWriter` mit Seitenhöhe; APP1–APP13, APP15 und COM entfernt, also EXIF/GPS, XMP, Kommentare). Unlesbar: „Das Foto konnte nicht gelesen werden.“ Titel über `ImportRequest.label` („Scan TT.MM.JJJJ“, „Foto TT.MM.JJJJ“), sonst Dateiname. Danach der unveränderte Speicherweg (`%PDF-`, 50 MB, Bucket `pdfs`, Outbox) und „Zuordnen“.
- SC-4: Zeile „Beleg hinzufügen“ (`AddRow` ohne Linie, Innenabstand 0 16) bzw. neuer Baustein `AttachmentRow` (Galerie-Seite `GalleryReceipt`) in `ExpenseScreen`; Vorschau der ersten Seite über `PdfRenderer` (`screens/pdf/render`), sonst Platzhalter. Das Blatt „Beleg hinzufügen“ liegt im Formular (die Eingaben bleiben erhalten), Zurück schließt es. Öffnen nur für einen gesicherten Beleg (`Receipt.target`, „Dokument ansehen“).
- SC-5: Entwurf `RootActions.draftReceipt` → Datei unter `drafts/` (geprüft auf `%PDF-` und 50 MB, sonst die vorhandenen Texte), kein Upload, keine Zeile; „Abbrechen“/Schließen und „Beleg entfernen“ vor dem Sichern löschen sie. `LocalRepository.saveExpense(expense, userId, receipt)` schreibt `documents`-Zeile (`kind = "invoice"`, `tradeId` der Ausgabe, Titel „Beleg · <Was wurde gekauft?>“), Upload und `expenses.documentId` in einer Transaktion; ein abgelehnter Beleg verhindert das ganze Sichern. „Rechnung prüfen“ entfällt in „Dokument ansehen“ für Dokumente in `AppData.receipts`.
- SC-D1: „Beleg entfernen“ an einer gesicherten Ausgabe setzt beim Sichern `documentId = ""`; Dokument und Datei bleiben, auch beim Löschen der Ausgabe. SC-D2: kein Auslesen.
- Rechte: wie „Ausgabe hinzufügen“ (`mayEditCosts`); ein Handwerker bekommt „Kosten ändern können Bauherr und Bauleitung.“ und es öffnet sich nichts.
- Tests: `DocumentSourceUiTest` (jede Zeile, Gewerk-Einstieg mit Gewerk/Art, zwei Zeilen ohne Scanner, Scrim schließt, `AppActions.None` öffnet nichts, Beleg-Entwurf und Entfernen, gesicherter Beleg nur entknüpft), `DocumentSourceActionsTest` (Launcher je Quelle, Scanner nicht verfügbar, Galerie-Foto → einseitiges PDF „Foto 18.12.2026“, unlesbares Foto, Beleg nur Entwurf, kein PDF → Hinweis; Handwerker), `ImagePdfTest` (EXIF/GPS/Kommentar entfernt, Seitengröße), `CostWritesTest` (Beleg in einer Transaktion, Bearbeiten behält ihn, Entfernen entknüpft, Löschen behält das Dokument, abgelehnter Beleg schreibt nichts, Titel Scan/Foto).
- Offen: SC-O6 (ohne Play-Dienste kein Scannen).
- Prozess-Neustart (29.12.2026): Der Entwurf steht als Pfad in `CaptureSession.receiptDraft` (gesichert über `CaptureSession.Saver`), die Eingaben von „Ausgabe“ in `rememberSaveable`. Beides kommt nach einem Prozess-Neustart zurück, auch wenn der Prozess endet, während Scanner, Galerie oder Dateiauswahl offen sind. Verlassen von „Ausgabe“ ohne „Sichern“ löscht den Entwurf (`RootActions.onNavigation`; ein Tab-Wechsel nicht), „Sichern“ legt ihn ab und löscht die Entwurfsdatei. Tests: `DocumentSourceActionsTest` (`aReceiptPickedAcrossAProcessDeathIsStillDrafted`, `leavingTheExpenseDropsTheReceiptDraft`).

### App-Goldens Android (27.12.2026)

- Ausgabe (54) neu aufgenommen: hell 0,794 % / dunkel 0,772 %; DokQuelle (74, neu in `ScreenCatalog.m10`): 0,936 / 0,891.
- Galerie-Zustände (geprüft gegen `zustaende/` durch `StateDesignCheckTest`): Ausgabe_Beleg 0,851 / 0,824, DokQuelle_Beleg 0,668 / 0,646.
- Seite-an-Seite-Bilder: `docs/ux-review-2/scannen/golden-android/`.

## Präzisierungen iOS

- Schema: `ExpenseRecord.documentId` (optional; "" nach „Beleg entfernen“, gelesen nur ein gesetzter Wert), `SyncSchema` `expenses.documentId`. Die Backend-Spalte kommt mit PR #112; `SyncSchemaTests` bleibt bis dahin rot (der Integrationszweig ändert `backend/` nicht).
- SC-1: `DocumentPresenter.pick(title:)` zeigt Screen 74 (`DocumentSourceSheet` auf dem gemeinsamen `ActionSheet`, Kennungen `documentSource`, `documentSource.scan|photo|file|cancel`, Rolle Dialog mit Titel). Eine Stelle für alle Einstiege: `RootActions.importDocument`; „Beleg hinzufügen“ über `RootActions.pickReceipt` mit dem Titel „Beleg hinzufügen“. „Dokument scannen“ fehlt, wenn `VNDocumentCameraViewController.isSupported` falsch ist oder keine Kamera da ist (Simulator: zwei Zeilen). Mit `NoAppActions` und im Probe-Modus gibt es kein Blatt (Probe: festes PDF sofort).
- SC-2: VisionKit-Scanner als `fullScreenCover`, Kamerazugriff wie „Foto aufnehmen“ (verweigert → vorhandener Hinweis mit „Einstellungen“). Scanner-Fehler → „Der Scanner ist gerade nicht verfügbar. Wählen Sie ein Foto oder eine Datei.“, Abbrechen → nichts.
- SC-3/SC-5: `PhotosPicker` (ein Bild); Scan-Seiten und Foto werden über `ProtocolImage.thumbnail(maxPixels: 3000, quality: 0,8)` neu kodiert (Ausrichtung angewandt, sRGB, ohne EXIF/GPS) und von `ProtocolPDFWriter.imageDocument` je Bild auf eine Seite 595 pt breit im Seitenverhältnis gelegt (`DCTDecode`). Titel „Scan TT.MM.JJJJ“ / „Foto TT.MM.JJJJ“ (Europe/Berlin), dann der unveränderte Speicherweg. Unlesbares Foto → „Das Foto konnte nicht gelesen werden.“ Protokoll-PDFs sind byte-gleich (Seitengröße nur bei Bilddokumenten anders).
- SC-4: Zeile „Beleg hinzufügen“ (`AddRow`, Abstand 10, `surface` r16, min. 50) bzw. Baustein `ReceiptRow` (Galerie-Seite `GalleryReceipt`) unter „Gewerk“; Vorschau der ersten Seite über PDFKit, sonst Platzhalter. Ein Entwurf zeigt den Namen der Quelle („Scan …“, Dateiname) und „PDF · <heute>“; Öffnen erst nach dem Sichern.
- SC-5: Der Entwurf bleibt bis „Sichern“ im Speicher des Formulars (kein Temp-Ordner nötig; „Abbrechen“ verwirft ihn mit dem Formular). „Sichern“: `CaptureRepository.stageReceipt` prüft `%PDF-`/50 MB und schreibt die Datei, `LocalStore.saveExpense(receipt:)` schreibt `documents`-Zeile (`kind = "invoice"`, Gewerk der Ausgabe, „Beleg · <Was wurde gekauft?>“), Upload und `expenses.documentId` in **einer** Transaktion; scheitert sie, wird die Datei gelöscht. „Rechnung prüfen“ entfällt in „Dokument ansehen“ für Belege.
- SC-D1/SC-D2 wie spezifiziert. `NSCameraUsageDescription` = „Fotos zu Prüfschritten und Mängeln aufnehmen und Dokumente scannen.“
- Tests: `ScanTests` (Foto → eine Seite ohne GPS/EXIF, Seitengröße; Scan-Seiten in Reihenfolge; Scanner-Fehler und unlesbares Foto mit Text; Abbrechen, Kamera verweigert; Beleg in einer Transaktion, Entfernen entknüpft, Dokument bleibt; verworfener/abgelehnter Beleg schreibt nichts), `CostsUITests.testAReceiptIsSavedWithItsExpenseAndRemovingItKeepsTheDocument` (Probe: Beleg sichern, ohne „Rechnung prüfen“ öffnen, entfernen, Dokument bleibt), `MediaPresentersTests`, `ScanSnapshotTests`.
- Das Blatt selbst ist ohne Backend nicht per UI-Test erreichbar (Probe hat kein Blatt); geprüft über Snapshot und `ScanTests`.

### App-Goldens iOS (28.12.2026)

- Ausgabe (54) neu aufgenommen: hell 1,19 % / dunkel 1,11 % (vorher 2,17 / 2,34 gegen die ersetzte Referenz); DokQuelle (74): 0,78 / 0,75.
- Zustände gegen `zustaende/`: Ausgabe_Beleg 1,24 / 1,16, DokQuelle_Beleg 0,92 / 0,89.
- Seite-an-Seite-Bilder: `docs/ux-review-2/scannen/golden-ios/`. Kein Bild über 1,5 % durch P6.

## Daten und Skripte (in diesem Commit)

- `fixtures/baupilot.json`: unverändert.
- `scripts/icons.json`: unverändert (Blatt nutzt `ic_camera`, `ic_gallery`, `ic_document`; Beleg-Zeile `ic_plus_*`, `ic_document`, `ic_x`).
- `design/screens.md`: Zeile 74.

## Kleine Entscheidungen (27.12.2026, nach der Regel des Nutzers: kleine, später änderbare Punkte mit der Empfehlung entscheiden)

- **SC-D1 (war SC-O2):** „Beleg entfernen“ löst nur die Verknüpfung (`expenses.documentId` leer). Das Dokument bleibt unter Dokumente; es wird nichts gelöscht, auch nicht beim Löschen der Ausgabe.
- **SC-D2 (war SC-O1):** Kein Auslesen von Betrag und Datum aus dem Beleg in diesem Paket. Folgepunkt; dafür ließe sich der Weg von „Angebot auslesen“ (AA) wiederverwenden.

## Offene Entscheidungen

- **SC-O1:** Folgepunkt, siehe SC-D2.
- **SC-O2:** entschieden, siehe SC-D1.
- **SC-O3:** Mehrere Fotos zu einem PDF (z. B. langer Kassenbon in zwei Bildern) ist nicht vorgesehen; dafür gibt es „Dokument scannen“.
- **SC-O4:** Belege stehen unter Dokumente im Filter „Rechnungen“ (`kind = "invoice"`). Ein eigener Typ „Beleg“ bräuchte einen neuen Wert in der Dokumentart (Filter, Zähler, Texte).
- **SC-O5:** Android-Version des Scanners vor dem Einbau bestätigen (16.0.0 laut Stand dieser Spezifikation).
- **SC-O6:** Geräte ohne Google Play-Dienste können auf Android nicht scannen; eine eigene Kamera-Lösung mit Kantenerkennung wäre deutlich mehr Aufwand.
