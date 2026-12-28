# UX-Review 2 · P7 Messschritte in eigenen Bauvorhaben (Review-Punkt 25)

## Anlass

Review-Punkt 25: Im Demo-Projekt gibt es Messungen mit eigenen Screens (Rohbau „Maße & Lot“ 18, „Gefälle Abwasser“ 25, „Druckprobe Trinkwasser“ 26, „Ebenheit messen“ 29, „Aufheizen & Belegreife“ 30). In einem eigenen Bauvorhaben sind dieselben Prüfungen nur Schritte mit „In Ordnung“ / „Mangel“; ein Messwert lässt sich nicht festhalten.

Ist-Stand (gefunden):

- **Demo:** Messwerte und Parameter in `fixtures/baupilot.json` → `measurements` (`shellOpening`: Toleranz 12 mm, Soll 1010 × 1385, Ist 1005 × 1395; `screedFlatness`: Grenzwert 4 mm, Spalt 3, Punkte 2/3/6; `drainSlope`: Soll 1,0 %, 20 dm / 25 mm, Abschnitte A1–A4; `screedHeating`: 21-Tage-Plan in °C, 5 erfasste Tage). Interaktive Parameter `RohbauMasse.toleranz`, `EsEbenheit.grenzwert`, `SanGefaelle.soll` (design/screens.md). Die Screens speichern in `steps.values`: RohbauMasse `actualW`/`actualH` (mm, Zahl), SanGefaelle `lenDm`/`dropMm` (Zahl), SanDruck `startedAt` (ISO) und `endBar` (Text), EsEbenheit `points` (Liste), EsBelegreife `days` (Tag → °C). Die Druckprobe zeigt einen Zeitgeber über 30 Minuten (`LiveValues.pressureTestMinutes`, als „etwa 30 Minuten“ ohne Quelle im Prototyp markiert, `ScreenCopy.kt:911`). ElVerteiler (22) hat keine Zahl, nur „Ausgelöst“ / „Löst nicht aus“.
- **Eigene Bauvorhaben** (I-D63…I-D66, M10A-D63): Prüflisten aus `fixtures/project-checklists.json` (`trades.<tradeId>[]` mit `id`, `name`, `steps[]` aus `label` und `text`; „fachlich noch nicht geprüft“). Jeder Schritt öffnet den Prüfschritt-Screen (Typ wie 12) ohne Beispielinhalt: Route `inspectionStep(tradeId, elementId: check.id, step: n)`, Schlüssel `steps.stepKey` = `<tradeId>/element/<checkId>/step/<n>`, Zeilen-ID `StepKeys.recordId` (iOS `ios/Baupilot/Capture/StepKeys.swift`, Android `capture/StepKeys`). Aufbau: iOS `ProjectInspections.stepScreens()` (`ios/Baupilot/App/ProjectInspections.swift`), Android `app/ProjectInspections.kt`.
- **Speichern:** Tabelle `steps` (`stepKey` 128, `tradeId`, `status` 16, `values` varchar 2048 JSON, `capturedAt`). `recordStep` führt `values` Schlüssel für Schlüssel zusammen (Android `LocalRepository.recordStep`, iOS `RootActions.recordStep`). **Keine Schemaänderung** in diesem Paket.

**Entscheidung des Nutzers vom 27.12.2026** („Do all of them with your recommendations“): Messschritte für eigene Bauvorhaben für dieselben Prüfungen, die das Demo schon hat; Messwerte in den vorhandenen `steps.values`; keine erfundenen Prüfinhalte (Grenzwerte, Toleranzen, Normen, Anleitungen, die es im Demo, in der Fixture oder in der App nicht gibt, bleiben freie Eingabe oder entfallen und stehen unten als offene Punkte für Fachleute).

Ebenfalls vom 27.12.2026: Jeder Android-Screen der Zeilen 1–34, dessen Referenz ersetzt wird, vergleicht künftig gegen ein App-Golden mit höchstens 1,5 % Abweichung (in diesem Paket betroffen: keiner).

Dieses Dokument ist die verbindliche Spezifikation für die Plattform-Umsetzung. Quelle der Wahrheit sind die neuen Prototypen und Referenzen. Bilder: `docs/ux-review-2/messschritte/`, Galerie-Zustände einzeln unter `docs/ux-review-2/messschritte/zustaende/<Name>_<Zustand>_<ios|android>_<light|dark>.png`.

## Entscheidungen

### MS-1 · Welche Schritte Messschritte werden (aus vorhandenen Daten)

Nur Schritte, deren Prüfung das Demo als Messung führt und die es in `project-checklists.json` schon gibt. Feldnamen und Einheiten stammen aus dem Schritttext bzw. dem Demo-Screen; kein Soll- oder Grenzwert wird vorgegeben.

| Gewerk / Prüfung (`project-checklists.json`) | Schritt | Demo-Vorbild | Eingabe | Einheit | Nachkommastellen | „Soll“-Feld (optional, frei) |
|---|---|---|---|---|---|---|
| `shell` / `dimensions` „Maße & Lot von Wänden und Öffnungen“ | 1 „Breite der Öffnungen“ | 18 RohbauMasse | „Kleinster Wert“ | mm | 0 | „Soll laut Plan“ |
| ebenso | 2 „Höhe der Öffnungen“ | 18 | „Kleinster Wert“ | mm | 0 | „Soll laut Plan“ |
| `plumbing` / `slope` „Gefälle Abwasser“ | 1 „Gefälle jeder Leitung messen“ | 25 SanGefaelle | „Gemessen“ | % | 1 | „Soll laut Installateur“ |
| `plumbing` / `pressure` „Druckprobe Trinkwasser“ | 2 „Manometer zu Beginn“ | 26 SanDruck | „Druck“ | bar | 1 | – |
| ebenso | 3 „Manometer am Ende ablesen“ | 26 | „Druck“ | bar | 1 | – |
| `screed` / `flatness` „Ebenheit“ | 1 „2-m-Richtlatte in jedem Raum auflegen“ | 29 EsEbenheit | „Größter Spalt“ | mm | 0 | „Vereinbart“ |
| `screed` / `heating` „Aufheizprotokoll“ | 2 „Vorlauftemperatur täglich notiert“ | 30 EsBelegreife | Tageswerte „Tag n“ | °C | 0 | – |

- Nicht übernommen, weil das Demo dort **keine Zahl** misst: `electrical` / `panel` (FI-Test, ElVerteiler: nur ausgelöst ja/nein; bleibt „In Ordnung“ / „Mangel“), „Wände im Lot“ (Wasserwaage, Blase mittig).
- Nicht übernommen, weil das Demo dazu **keinen Mess-Screen** hat (offene Punkte MS-O4): `screed` / `height` „Abstand messen“, `screed` / `moisture` „CM-Messung“, `electrical` / `protocol` (Isolations-, Erdungswiderstand, Auslösezeit).
- Ort und Anzahl der Messstellen (Demo: Elemente F1–F7, Abschnitte A1–A4, Punkte) gibt es im eigenen Bauvorhaben nicht; der Schritttext sagt schon, welcher Wert gilt („Den kleinsten Wert …“, „den größten Spalt“). Ein Wert je Schritt.

**Wie ein eigenes Bauvorhaben die Messschritte bekommt:** `fixtures/project-checklists.json` bekommt an genau diesen sieben Schritten ein optionales Objekt `measure` (in diesem Commit):

```json
{ "kind": "value", "unit": "%", "decimals": 1, "label": "Gemessen", "target": "Soll laut Installateur" }
{ "kind": "days", "unit": "°C", "decimals": 0, "label": "Vorlauf" }
```

- `kind`: `value` (ein Messwert, MS-3) oder `days` (Tageswerte, MS-4); `target` fehlt, wenn es kein Soll-Feld gibt. Texte `label`/`target` wie in der Tabelle.
- Gilt für jedes eigene Bauvorhaben, neue und bestehende (die Prüflisten werden heute schon zur Laufzeit aus der gebündelten Datei gebaut). Beide Decoder ignorieren unbekannte Schlüssel (iOS `Decodable`, Android `Json { ignoreUnknownKeys = true }`); ältere App-Versionen zeigen die Schritte weiter ohne Eingabe.
- `ProjectChecklists.Step` bekommt `measure` (optional); `stepScreens()` gibt es an das Schritt-Modell weiter.

### MS-2 · Neuer Screen 75 „Messschritt“ (Prüfschritt mit Messwert)

Der Prüfschritt eines eigenen Bauvorhabens (Typ 12, I-D64) mit einem Mess-Block im aktuellen Schritt, zwischen Text und Foto-Kacheln. Alles andere bleibt wie der heutige Prüfschritt eines eigenen Bauvorhabens: Kopf (iOS Zurück mit Gewerk-Name und „Schritt n von m“, Titel = Prüfung, Unterzeile = Gewerk; Android Schließen, Titel, Unterzeile, „n / m“, Fortschrittsbalken), erledigte Schritte darüber, eine Foto-Kachel „Foto“, „Mangel“ / „In Ordnung“, folgende Schritte darunter. Prototyp-Inhalt aus `project-checklists.json` („Sanitär & Heizung“, „Gefälle Abwasser“, Schritt 1 von 2), Beispielwert „1,4“ aus der Fixture (`drainSlope.sections[A1]`).

**MS-3 · Ein Messwert** (`kind: value`, Standardzustand):

- **iOS:** Raster mit zwei Spalten, Abstand 10 (ohne `target` ein Feld über die halbe Breite, linke Spalte). Je Feld: Beschriftung 13/600 `muted`, einzeilig mit Auslassung, 6 pt darüber; Feld 48 pt hoch, Radius 12, Rand 1 pt `fieldBorder`, `surface`, Innenabstand 0 14, Abstand 6: Wert 16 `text` (leer: „Optional“ in `muted`), rechts die Einheit 16 `muted`. Abstand zu Text und Kacheln 14 (Stapel der Karte).
- **Android:** Raster mit zwei Spalten, Abstand 8, 8 dp zusätzlich oben. Outlined-Feld 56 dp, Radius 4, Rand 1 dp `outline`, schwebende Beschriftung 12 `muted` (bei Fehler `err`), Innenabstand 0 16, Abstand 4: Wert 16 `onSurface` (leer „Optional“ `muted`), Einheit 16 `muted` als Suffix.
- Tastatur: Ziffern mit Komma (iOS `.decimalPad`, Android `KeyboardType.Decimal`); bei 0 Nachkommastellen `.numberPad` / `KeyboardType.Number`.
- Accessibility: Feld-Label „<Beschriftung>, <Wert oder Optional>“, Einheit als Teil des Werts gelesen („1,4 Prozent“ durch die Plattform). Kennungen `step.measure.value`, `step.measure.target`.
- Auch das „Gemessen“-Feld ist optional: „In Ordnung“ und „Mangel“ gehen ohne Wert (I-D65: nicht jeder Schritt passt).

**MS-4 · Tageswerte** (`kind: days`, Galerie-Zustand `art = 'tage'`; Beispiel „Estrich“, „Aufheizprotokoll“, Schritt 2 von 3, drei erfasste Tage mit 25 °C aus `screedHeating.planCelsius`):

- **iOS:** Liste in `chip`, Radius 12; je Tag eine Zeile min. 44 pt, Innenabstand 0 14, „Tag n“ 16 `text`, Wert „25 °C“ 16 `muted`, ab Zeile 2 Linie 1 pt `border`. Darunter Schaltfläche „Tag <n+1> eintragen“: 44 pt, Radius 12, Rand 1,5 pt `accent`, `+` 18 pt (Strich 2,4) und Text 16/600 `accent`.
- **Android:** Zeilen min. 48 dp, „Tag n“ 16, Wert 14 `muted`, ab Zeile 2 Linie 1 dp `outlineVariant`. Darunter Outlined-Knopf „Tag <n+1> eintragen“ 40 dp, Radius 20, Innenabstand 0 16 0 12, `+` 18 dp (Strich 2,2), 14/500 `primary`.
- Ohne erfassten Tag: keine Liste, nur „Tag 1 eintragen“.
- Der Knopf öffnet den vorhandenen Eingabedialog des Demos (W15: Titel „Tag <n> eintragen“, Feld „Vorlauf in °C“, `EsBelegreifeScreen.readingHint` / `RootToasts.READING_HINT`). Kein Heizplan und keine Balken (der Plan kommt vom Heizungsbauer, MS-O2).
- Antippen einer Tageszeile öffnet denselben Dialog zum Ändern, solange das Protokoll des Gewerks nicht unterschrieben ist (MS-D2).

**Erledigte Messschritte:** Die Zeile des erledigten Schritts zeigt rechts (iOS) bzw. in der Unterzeile (Android) den Wert mit Einheit, z. B. „1,4 %“, bei Tageswerten „3 Tage“; mit Fotos „1,4 % · 1 Foto“. Ohne Wert wie heute.

Route für Tests und Galerie: wie jeder Prüfschritt eines eigenen Bauvorhabens, `inspection/{trade}/{check}/step/{n}`; Screen 75 ist kein eigenes Link-Ziel.

### MS-5 · Prüfung der Eingabe (nur Format und Zahl)

- Erlaubt: Ziffern, höchstens ein Komma (ein Punkt wird als Komma gelesen), höchstens 6 Stellen vor dem Komma, höchstens `decimals` Stellen danach, nicht negativ. Leerzeichen am Rand werden entfernt.
- Fehlertexte unter dem Feld (iOS 13 `err`, Rahmen 2 pt `err`; Android Hilfetext 12/16 `err`, Rahmen 2 dp `err`, Beschriftung `err`):
  - keine Zahl: „Bitte eine Zahl eingeben.“
  - zu viele Nachkommastellen: „Höchstens 1 Nachkommastelle.“ bzw. bei 0 Stellen „Bitte eine ganze Zahl eingeben.“
- Geprüft beim Verlassen des Felds und beim Antippen von „In Ordnung“ / „Mangel“. Solange ein Feld fehlerhaft ist, speichern beide Knöpfe nicht (der Fokus springt ins Feld); leere Felder sind kein Fehler.
- **Keine** Bewertung des Werts: kein Vergleich mit dem Soll, keine Farbe für „innerhalb/außerhalb“, kein Vorschlag „Mangel erfassen“. Ob der Wert passt, entscheidet der Nutzer mit „In Ordnung“ oder „Mangel“ (MS-O1).
- Tageswerte: dieselbe Regel (ganze Zahl, nicht negativ) im Dialog, wie heute im Demo.
- Galerie-Zustand `art = 'fehler'`: „1,45“ in „Gemessen“ mit „Höchstens 1 Nachkommastelle.“

### MS-6 · Speichern in `steps.values`

Gespeichert wird mit dem Status, in **einem** `recordStep` (eine Transaktion, Outbox wie heute): „In Ordnung“ → `status = ok`, „Mangel“ → `status = defect` (öffnet danach wie heute „Mangel erfassen“). Tageswerte werden zusätzlich sofort beim Sichern des Dialogs gespeichert (wie im Demo, ohne Status).

| `kind` | Schlüssel in `values` | Format |
|---|---|---|
| `value` | `measured` | Text, Zahl mit Punkt als Dezimaltrenner, so viele Nachkommastellen wie eingegeben (z. B. `"1.4"`, `"1005"`); fehlt bei leerem Feld |
| `value` | `target` | ebenso, nur wenn ausgefüllt |
| `value` | `unit` | Einheit aus `measure.unit` (`"mm"`, `"%"`, `"bar"`), nur wenn `measured` oder `target` gesetzt ist |
| `days` | `days` | Objekt Tag → °C als ganze Zahl, wie im Demo (`{"1": 25, "2": 25}`; iOS `LiveValues.days`) |

- Text statt Zahl für `measured`/`target`, damit „1,40“ nicht zu 1.3999… wird und der Server den Wert unverändert behält (Spalte ist JSON-Text, 2048 Zeichen).
- Leeren eines vorher gespeicherten Werts: der Schlüssel wird mit `null` überschrieben (das Zusammenführen nach Schlüsseln bleibt erhalten).
- Anzeige mit Komma und der gespeicherten Einheit. Ändert sich später `measure` in der Datei, bleibt die gespeicherte Einheit maßgeblich.
- Offline und Konflikte wie jeder Prüfschritt (lokal, Outbox, Stempel je Feld).
- Das Abnahmeprotokoll (PDF) zeigt jeden Messwert neben seinem Prüfschritt (Wert, Einheit, ggf. „Soll“; Tageswerte als Liste) — kleine Entscheidung vom 27.12.2026, MS-D1.

### MS-7 · Was das Demo behält

- Die Demo-Screens 18, 22, 25, 26, 29, 30 bleiben unverändert, mit ihren Fixture-Werten, Parametern (Toleranz 12 mm, Grenzwert 4 mm, Soll 1,0 %), Bewertungen („Innerhalb der Toleranz“, „Zu flach“ …), dem 30-Minuten-Zeitgeber und ihren `values`-Schlüsseln. Diese Zahlen gelten nur für das Beispielhaus und werden **nicht** in eigene Bauvorhaben übernommen.
- `fixtures/baupilot.json` bleibt unverändert; Screen 75 erscheint nie im Demo-Projekt.

## Neue Screens

| Nr. | Screen | Prototypen | Referenz | Route |
|---|---|---|---|---|
| 75 | Messschritt | prototype/IosMessschritt.dc.html, prototype/AndMessschritt.dc.html (+ `…Dark.dc.html`-Hüllen) | reference/{ios,android}/Messschritt_{light,dark}.png | `inspection/{trade}/{check}/step/{n}` (Messschritt eines eigenen Bauvorhabens) |

Meilenstein-Spalte `UX-2`; Golden-Regel wie Screen 73: Golden aus der App, höchstens 1,5 % gegen die Referenz.

## Galerie-Zustände (ohne eigenen Screen)

| Screen | Zustand | Konstante | Bilder |
|---|---|---|---|
| 75 Messschritt | Formatfehler | `art = 'fehler'` | `Messschritt_Fehler_*` |
| 75 Messschritt | Tageswerte (Aufheizprotokoll) | `art = 'tage'` | `Messschritt_Tage_*` |

## Ersetzte Referenzen

Keine ersetzt, 4 neu (Messschritt hell/dunkel je Plattform); `scripts/design-v1.sha256` neu geschrieben. Kein bestehender Prototyp geändert.

- **iOS (0 ersetzt + 2 neu):** Messschritt `_light`, `_dark`.
- **Android (0 ersetzt + 2 neu):** dieselben Namen.

Bilder: `docs/ux-review-2/messschritte/Messschritt_<ios|android>.png` (Messwert, Formatfehler, Tageswerte, dunkel).

## Was die Plattform-Agenten bauen und testen

**Beide Plattformen**

1. `ProjectChecklists.Step.measure` (optional; `kind`, `unit`, `decimals`, `label`, `target`) lesen, an das Schritt-Modell geben (iOS `StepModel`, Android Gegenstück).
2. MS-3/MS-4: Mess-Block im Prüfschritt (iOS `InspectionStepScreen.swift`, Android Prüfschritt-Screen), Tageswerte mit dem vorhandenen W15-Dialog.
3. MS-5: Zahlenprüfung als reine Funktion (`MeasureInput.parse(text, decimals) -> Result`), dieselben Fälle auf beiden Plattformen.
4. MS-6: `recordStep` mit Status und Werten in einem Aufruf; Anzeige erledigter Schritte.
5a. MS-D1: Messwerte im Abnahmeprotokoll-PDF (iOS `ProtocolPDFWriter.swift`, Android `ProtocolPdf.kt`) neben dem Prüfschritt; Test mit einem Wert, einem Soll und Tageswerten.
5b. MS-D2: Erledigter Messschritt bzw. Tageszeile wieder öffnen und ändern, solange das Protokoll des Gewerks nicht unterschrieben ist; danach nur lesbar. Test für beide Fälle.
5. Design-System: Messfeld mit Einheit und Fehlerzustand (iOS Feld wie `DateEntry`/Formularfeld mit Suffix, Android `OutlinedTextField` mit `suffix`) zuerst anlegen, mit Galerie-Snapshot hell/dunkel; Tageszeilen-Liste aus vorhandenen Listenzeilen.

**Tests (mindestens)**

- Datei: genau die sieben Schritte haben `measure`; alle übrigen Schritte zeigen keinen Mess-Block.
- Prüfung: „1,4“, „1.4“, „ 12 “, „0“ gültig; „1,45“ (1 Stelle), „1,5“ bei 0 Stellen, „-1“, „1,2,3“, „abc“, „1234567“ ungültig mit dem jeweiligen Text; leer gültig.
- Speichern: „In Ordnung“ mit Wert schreibt `status`, `measured`, `unit` (und `target`) in einem Datensatz; ohne Wert nur `status`; „Mangel“ speichert die Werte und öffnet „Mangel erfassen“; fehlerhaftes Feld speichert nicht; Leeren schreibt `null`; Tageswerte zusammengeführt wie im Demo.
- Erledigter Schritt zeigt „1,4 %“; offline gespeichert und später gesendet.
- Demo unverändert: Snapshots 18, 22, 25, 26, 29, 30 gegen ihre bisherigen Referenzen/Goldens.
- Accessibility-Labels aus den Prototypen; Touch-Ziele ≥ 44 pt / 48 dp (Felder, „Tag n eintragen“).

**Snapshots und Goldens**

- Screen 75 und die zwei Galerie-Zustände, hell und dunkel, als App-Goldens (≤ 1,5 % gegen Referenz bzw. Zustandsbild, Seite-an-Seite-Bild, `docs/snapshot-goldens.md`, M10-D5). Toleranzen werden nicht gelockert.
- **Golden-Regel Android, Zeilen 1–34:** keine Referenz der Zeilen 1–34 ersetzt; nichts umzustellen.

## Umsetzung Android

- Modell: `ProjectChecklists.Measure` (`kind`, `unit`, `decimals`, `label`, `target`) an `ProjectChecklists.Step.measure`; `ProjectInspections.stepScreens` gibt dem `StepModel` ein `StepMeasure` (Vorgabe, gespeicherte Werte `StoredMeasure`, `locked`, sobald `signedRow(trade)` gesetzt ist). Alle anderen Schritte haben `measure = null` und zeigen keinen Block.
- MS-3/MS-4 im `InspectionStepScreen` zwischen Text und Kacheln: zwei Outlined-Felder (`BaupilotOutlinedTextField` mit neuem `suffix`, `keyboardOptions`, `thickError`, `onBlur`), ohne `target` nur die linke Spalte; Tageszeilen (min. 48 dp, Linie ab Zeile 2) und der neue Baustein `AddPillButton` („Tag n eintragen“, Galerie-Seite `GalleryMeasureField`). Knopf und Zeile öffnen den W15-Dialog über `AppActions.enterReading` (Tage sofort gespeichert, wie im Demo). Das Foto-Raster eines eigenen Bauvorhabens hat jetzt drei Spalten (eine Kachel „Foto“ auf einem Drittel, wie im Prototyp).
- MS-5: `app/MeasureInput.parse(text, decimals)` (Punkt = Komma, ≤ 6 Stellen vor, ≤ `decimals` nach dem Komma, nicht negativ, leer gültig). Geprüft beim Verlassen des Felds und bei „In Ordnung“ / „Mangel“; bei Fehler speichert kein Knopf, der Fokus springt ins Feld.
- MS-6: `StepAction.Measured(ok, values)` → „In Ordnung“ `passStep(route, values)`, „Mangel“ `recordStep(route, null, DEFECT, values)` und danach „Mangel erfassen“, je ein `recordStep`. `StoredMeasure.values`: `measured`/`target` als Text mit Punkt, `unit` nur bei gesetztem Wert, Leeren eines gespeicherten Werts schreibt `null`. Erledigte Zeile: „1,4 %“ bzw. „3 Tage“, mit Fotos „ · 1 Foto“.
- MS-D1: `SignOffModel.measurements` → `ProtocolDocument.measurements` (`MeasurementBlock(step, value)`, bei leerer Liste nicht im Inhalts-JSON, Hash alter Protokolle unverändert) → `ProtocolPdf` Abschnitt „Messwerte“: „– <Prüfung> · <Schritt>: 1,4 % · Soll 1 %“, Tageswerte „Tag 1: 25 °C · Tag 2: …“.
- MS-D2: nach der Unterschrift des Gewerks sind die Felder nur lesbar, „Tag n eintragen“ fehlt, Tageszeilen sind ohne Aktion; „In Ordnung“ / „Mangel“ schreiben dann keine Werte.
- Tests: `MeasureStepTest` (sieben Messschritte in der Datei, Prüffälle, Werte setzen/leeren, erledigte Zeile, Sperre nach Unterschrift, PDF mit Wert und Soll), `MeasureStepUiTest` (Fehler blockiert beide Knöpfe, „In Ordnung“ mit Wert und Soll, Leeren → `null`, unterschrieben nur lesbar, Tageszeilen ohne Dialog, Dialog-Einstiege). Beispielmodelle in `MeasureSamples` (Test).

### App-Goldens Android (27.12.2026)

- Messschritt (75, neu in `ScreenCatalog.m10`): hell 0,679 % / dunkel 0,662 %.
- Galerie-Zustände (gegen `zustaende/`, `StateDesignCheckTest`): Messschritt_Fehler 0,721 / 0,707, Messschritt_Tage 0,641 / 0,619.
- Seite-an-Seite-Bilder: `docs/ux-review-2/messschritte/golden-android/`.
- Abweichung: Der Fortschrittsbalken bleibt wie bei jedem Prüfschritt eines eigenen Bauvorhabens (Schritt n von m füllt (n − ½) / m); der Prototyp füllt erledigte / m (0 % bzw. 33 %). Nicht geändert, weil MS-2 „alles andere wie der heutige Prüfschritt“ verlangt.

## Präzisierungen iOS

- MS-1: `ProjectChecklists.Step.measure` liest das optionale `measure` aus `fixtures/project-checklists.json`; `ProjectInspections.stepScreens()` setzt `StepModel.measure` (`StepMeasure`: Spezifikation, gespeicherte Werte, `locked`). Logik in `ios/Baupilot/App/MeasureInput.swift`.
- MS-3/MS-5: Baustein `MeasureField` (Galerie-Seite `GalleryMeasureField`): Feld 48 pt, Radius 12, Rand 1 pt `fieldBorder` bzw. 2 pt `err`, Einheit 16 `muted`, Fehler 13 `err` (Zeilenhöhe 1,35). Tastatur `decimalPad` bzw. `numberPad`; Komma und Punkt werden angenommen, gespeichert mit Punkt, angezeigt mit Komma. Ohne „Soll“ bleibt die rechte Spalte leer. „In Ordnung“ und „Mangel“ prüfen das Format; ein Fehler hält den Schritt an und setzt den Fokus ins erste fehlerhafte Feld. Kennungen `step.measure.value`, `step.measure.target`.
- MS-4: Tageszeilen in `chip`, Radius 12, Zeile 44 pt (ab Zeile 2 plus 1 pt Linie `border`, wie die `border-top` im Prototyp); „Tag n eintragen“ öffnet einen Dialog mit Zahlfeld (Hinweis wie Screen 25) und speichert sofort über `recordStep` (Status bleibt offen). Kennungen `step.measure.day.<n>`, `step.measure.addDay`, im Dialog `readiness.reading`, `readiness.save`.
- MS-6: Werte in `steps.values` (`measured`, `target`, `unit` bzw. `days`); gelöschte Werte werden als `null` geschrieben. Erledigte Zeile rechts „1,4 %“ / „3 Tage“, mit Fotos „· 1 Foto“.
- Auf dem Messschritt-Screen brechen Schritttitel und erledigte Zeilen um (wie im Prototyp, Titel gierig wie Chrome); die Kacheln behalten das 3-Spalten-Raster (Foto-Kachel ein Drittel breit). Andere Prüfschritt-Screens bleiben unverändert (eine Zeile, volle Breite), damit ihre Goldens gleich bleiben.
- Fortschritt: Eigene Prüfschritte haben auf iOS keinen Fortschrittsbalken, nur „Schritt n von m“; der iOS-Prototyp `IosMessschritt` hat ebenfalls keinen. Der Messschritt bleibt darin wie die übrigen eigenen Schritte (Android zeigt dort den Balken seiner eigenen Schritte).
- MS-D2: Nach der Unterschrift des Gewerks (`signedRow`) zeigt der Schritt die Werte nur noch an (Text statt Feld, keine „Tag eintragen“-Schaltfläche); ändern vorher schreibt Status und Werte in einem `recordStep`.
- Protokoll: `ProtocolDocument.measurements` (`step`, `value`) nur, wenn vorhanden; `ProtocolPDFWriter` schreibt dann den Abschnitt „Messwerte“ vor „Eigene Prüfpunkte“ („– <Prüfung · Schritt>: 1,4 % · Soll 1 %“, Tage als „Tag 1: 25 °C · …“). Ohne Messwerte sind Inhalt, Hash und PDF unverändert.
- Tests: `MeasureStepTests` (genau die sieben Schritte, Formatprüfung, Werte/`null`, Zusammenfassung, Protokoll mit und ohne Messwerte), `MeasureStepSnapshotTests`, `OwnProjectUITests.testAMeasuredStepIsCheckedStoredShownAndLockedAfterTheSignOff` (Formatfehler hält an, Wert und Soll gesichert und in der Zeile, nach der Unterschrift nur lesbar, Tageswert sofort gesichert).

### App-Goldens iOS (28.12.2026)

- Messschritt (75) hell 0,93 % / dunkel 0,82 %; Zustände gegen `zustaende/`: Messschritt_Fehler 1,04 / 0,92, Messschritt_Tage 1,01 / 0,88.
- Seite-an-Seite-Bilder: `docs/ux-review-2/messschritte/golden-ios/`. Kein Bild über 1,5 %.

## Daten und Skripte (in diesem Commit)

- `fixtures/project-checklists.json`: `measure` an sieben Schritten (MS-1); sonst unverändert.
- `fixtures/baupilot.json`: unverändert.
- `scripts/icons.json`: unverändert (vorhandene Icons).
- `design/screens.md`: Zeile 75.

## Kleine Entscheidungen (27.12.2026, nach der Regel des Nutzers: kleine, später änderbare Punkte mit der Empfehlung entscheiden)

- **MS-D1 (war MS-O5):** Messwerte stehen im Abnahmeprotokoll (PDF) neben ihrem Prüfschritt: Wert mit Einheit, „Soll“ falls eingetragen, Tageswerte als Liste. Das Protokoll entsteht wie bisher beim Unterschreiben; nichts wird nachträglich ergänzt.
- **MS-D2 (war MS-O6):** Ein erledigter Messschritt und seine Tageswerte bleiben änderbar, bis das Protokoll des Gewerks unterschrieben bzw. abgeschlossen ist; danach nur lesbar. Ändern schreibt Status und Werte wieder in einem `recordStep`.
- **MS-D3 (war MS-O7):** Ein Messwert je Schritt. Mehrere Messstellen je Schritt sind eine spätere Erweiterung (Folgepunkt).

## Offene Punkte (fachliche Prüfung nötig)

- **MS-O1 (Fachleute):** Grenzwerte und Toleranzen für eigene Bauvorhaben (Maßtoleranz von Öffnungen, Mindestgefälle Abwasser, Ebenheitstoleranz für Estrich, zulässiger Druckabfall). Die App bewertet nichts; das „Soll“-Feld ist freie Eingabe. Mit fachlich geprüften Werten (und Quelle, z. B. Norm und Ausgabe) könnte eine Bewertung wie im Demo folgen.
- **MS-O2 (Fachleute):** Heizplan für das Aufheizprotokoll (Temperaturen, Dauer) und Belegreife-Grenzwerte (CM-%). Heute nur Tageswerte ohne Plan.
- **MS-O3 (Fachleute):** Prüfdruck und Dauer der Druckprobe („legt der Installateur fest“). Der 30-Minuten-Zeitgeber des Demos wird nicht übernommen; Beginn und Ende sind zwei Schritte mit je einem Wert und `capturedAt`.
- **MS-O4 (Fachleute, Umfang):** Weitere Messungen ohne Demo-Vorbild: Höhe zum Meterriss (Estrich), CM-Messung, Werte des Elektro-Prüfprotokolls (Isolations-, Erdungswiderstand, Auslösezeit und Berührungsspannung je FI). Nur mit fachlich geprüften Einheiten und Texten.
- **MS-O5:** entschieden, siehe MS-D1.
- **MS-O6:** entschieden, siehe MS-D2.
- **MS-O7:** Folgepunkt (MS-D3): mehrere Messstellen je Schritt.
- **MS-O8:** Die Prüflisten selbst sind fachlich noch nicht geprüft (`project-checklists.json`, „review“).
