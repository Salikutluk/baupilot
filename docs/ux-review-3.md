# UX-Review 3 · Entscheidungen zu den 16 offenen Punkten (30.12.2026)

## Anlass und Entscheidung

Am Ende der UX-Review 2 standen 16 offene Punkte, jeder mit einer Empfehlung. **Antwort des Nutzers vom 30.12.2026, 08:22 (Berlin):** „Use all recommendations on question 13. Don't do it“, gelesen als: für jeden offenen Punkt gilt die Empfehlung; Punkt 13 (Liste der Änderungen, die nicht gesendet werden konnten, mit „Verwerfen“) wird nicht gebaut.

Dieses Dokument ist die verbindliche Spezifikation für die Plattform-Umsetzung. Quelle der Wahrheit sind die geänderten bzw. neuen Prototypen unter `design/prototype/` und die Referenzen unter `design/reference/`. Galerie-Zustände einzeln unter `docs/ux-review-3/zustaende/<Name>_<Zustand>_<ios|android>_<light|dark>.png`; Seite-an-Seite-Bilder der Goldens unter `docs/ux-review-3/golden-<ios|android>/`.

| Punkt | Inhalt | Ergebnis |
|---|---|---|
| 1 | Rechtlicher Satz im Abnahmeprotokoll | **offen**: Wortlaut nur vom Nutzer oder einer Anwältin / einem Anwalt; nichts erfunden |
| 2 | Behobene Mängel und das unterschriebene Protokoll (FE-O1) | **gebaut**: UX3-2 |
| 3 | Standard-Gewerkeliste, Bauweise/Fertighaus | **offen**: fachliche Entscheidung |
| 4 | Grenzwerte für Messwerte (MS-O1) | **offen**: nur mit geprüften Werten und Quelle |
| 5 | Estrich-Heizplan und Druckprobe (MS-O2, MS-O3) | **gebaut**: UX3-5 |
| 6 | (laut Empfehlung später) | nicht gebaut |
| 7 | Fachliche Prüfung der Prüflisten (MS-O8) | **offen**: Fachleute |
| 8 | (laut Empfehlung später) | nicht gebaut |
| 9 | Belege als eigener Dokumenttyp (SC-O4) | nicht gebaut: Belege bleiben unter „Rechnungen“ |
| 10 | (Empfehlung: lassen) | nicht gebaut |
| 11 | Foto-Großansicht (FE-O2) | **gebaut**: UX3-11, neuer Screen 76 |
| 12 | „Beispiel ansehen“ im Leerzustand (ES-O6) | **gebaut**: UX3-12 |
| 13 | Liste fehlgeschlagener Änderungen mit „Verwerfen“ (ES-O2) | **nicht bauen** (Entscheidung des Nutzers) |
| 14 | Baubeginn in den Onboarding-Beispielen | **gebaut**: UX3-14, beide „März 2027“ |
| 15 | Chevron in „Heute wichtig“ (Android) | nicht gebaut: Android bleibt ohne Chevron |
| 16 | (Empfehlung: lassen) | nicht gebaut |

Für alle Punkte gilt: beide Plattformen, echte Bauvorhaben **und** Demo, „Sie“-Form, keine Schemaänderung, kein Backend-Code in diesem Paket. Toleranzen und Grenzen bleiben: jeder Screen höchstens 1,5 % (bzw. seine schon eingetragene Grenze vom 28.12.2026); ein Bild darüber wird zurückgehalten und gemeldet, keine Grenze wird angehoben oder neu eingetragen.

## UX3-2 · Bericht „Behobene Mängel“ je Gewerk

Ein unterschriebenes Abnahmeprotokoll wird **nie** verändert, ergänzt oder neu erzeugt (FE-O1 damit entschieden). Stattdessen gibt es einen getrennten Bericht je Gewerk.

**Inhalt (PDF, A4, wie das Protokoll mit dem vorhandenen PDF-Schreiber und den eingebetteten Schriften):**

- Überschrift „Behobene Mängel“
- „<Gewerk> · <Adresse des Bauvorhabens>“
- „Erstellt am <TT.MM.JJJJ HH:mm>“ (Europe/Berlin)
- je behobenem Mangel des Gewerks, neueste Behebung zuerst (wie Screen 44):
  - Titel (fett), darunter die Zeile wie in Screen 44 (Ort/Element · Firma, sofern vorhanden)
  - „Gemeldet am <TT.MM.JJJJ>“ – nur wenn die App das Anlegedatum des Mangels kennt (sonst entfällt die Zeile)
  - „Behoben am <TT.MM.JJJJ>“ (`defects.resolvedAt`)
  - das Foto der Behebung (`defects.resolvedPhotoId`), verkleinert wie die Fotos eigener Prüfpunkte im Protokoll, nur wenn die Datei auf dem Gerät ist; sonst nichts (kein Platzhaltertext)
- Seitenzahlen wie im Protokoll.
- **Keine** rechtliche Aussage, keine Unterschrift, keine Prüfsumme, kein Satz zur Abnahme oder zum Vorbehalt.

**Entstehung und Teilen:** Der Bericht entsteht beim Antippen auf dem Gerät aus den aktuellen Daten. Er wird nicht als Dokument gespeichert und nicht synchronisiert (keine Schemaänderung, kein Upload). Er öffnet im vorhandenen PDF-Viewer (Typ wie „Protokoll ansehen“) mit „Teilen“ wie das Protokoll. Offline möglich.

**Einstiege:**

1. **Behobene Mängel (44):** Aktion „Bericht“ im Kopf (iOS rechts in der Zurück-Zeile, 17 `accent`, Trefferfläche ≥ 44 pt; Android Text-Knopf rechts in der Top-App-Bar, 48 dp, Innenabstand 0 12, Radius 24, 14/500 `primary`, 4 dp Rand rechts). Nur sichtbar, wenn die Liste mindestens einen behobenen Mangel hat. Antippen: hat nur ein Gewerk behobene Mängel, öffnet der Bericht direkt; sonst eine Auswahl wie „Gewerk ändern“ in Dokumente: Titel „Bericht für welches Gewerk?“, je Gewerk mit behobenen Mängeln eine Zeile (Name, Phasenreihenfolge), „Abbrechen“. Referenzen 44 ersetzt.
2. **Gewerk-Menü (47):** Zeile „Behobene Mängel als PDF“ vor „Gewerk löschen“, nur wenn das Gewerk mindestens einen behobenen Mangel hat (Galerie-Zustand `report = true`, Bilder `GewerkMenue_Bericht_*`; das Demo-Gewerk Estrich hat keinen, die Referenz bleibt). Android mit dem Dokument-Symbol (`ic_document`), iOS wie die übrigen Zeilen in `accent`.

- Rollen: wer die Mängel sieht, sieht auch den Bericht (nur lesend).
- Accessibility: „Bericht“ mit Label „Bericht Behobene Mängel als PDF“; Kennungen `resolved.report`, `trade.menu.report`.
- Demo: im Demo-Projekt (Debug/Probe mit Aktionen) entsteht der Bericht aus `fixtures/baupilot.json` → `resolvedDefects`. Im Beispielmodus ohne Konto bleibt er wie alle schreibenden/erzeugenden Aktionen ohne Wirkung (ES-O5).

## UX3-5 · Heizplan als Dokument, Druckprobe mit Uhrzeit

Stand aus P7 (`docs/ux-review-2-messschritte.md`): Die Druckprobe hat schon zwei Messschritte „Manometer zu Beginn“ / „Manometer am Ende ablesen“ mit je einem Wert in bar (`steps.values.measured`, `unit`) und `capturedAt`; einen Zeitgeber gibt es in eigenen Bauvorhaben nicht. **Neu** sind nur die sichtbare Uhrzeit der Ablesung und der Heizplan als Dokument.

**Heizplan (Aufheizprotokoll, Schritt 1 „Plan vom Heizungsbauer erhalten“):**

- `fixtures/project-checklists.json`: der Schritt hat `"document": { "label": "Heizplan", "kind": "plan" }` (in diesem Commit). Decoder ignorieren unbekannte Schlüssel; ältere Versionen zeigen den Schritt wie bisher.
- Der Prüfschritt zeigt zwischen Text und Foto-Kacheln (Platz des Mess-Blocks, Screen 75):
  - ohne verknüpftes Dokument: „Heizplan hinzufügen“, derselbe Baustein wie „Tag n eintragen“ (iOS 44 pt, Rand 1,5 pt `accent`, `+` 18 pt, 16/600; Android Outlined 40 dp, Radius 20, 14/500 `primary`), Galerie-Zustand `art = 'heizplan'`;
  - mit Dokument: eine Zeile mit Dokument-Symbol und dem Titel des Dokuments (iOS `chip`, Radius 12, min. 44 pt, Innenabstand 0 14, Abstand 10, Symbol 20 pt `muted`, Titel 16 `text`, Chevron 16 pt `muted`; Android min. 48 dp, Abstand 16, Symbol 24 dp `muted`, Titel 16 `onSurface`, ohne Chevron), Galerie-Zustand `art = 'heizplanDoc'`. Antippen öffnet das Dokument (Screen 7). Accessibility „<Titel>, Dokument öffnen“; Kennungen `step.document.add`, `step.document.open`.
- „Heizplan hinzufügen“ öffnet den vorhandenen Ablauf „Dokument hinzufügen“ (74: Scannen, Foto, Datei). Das neue Dokument bekommt `kind = plan`, `tradeId` des Gewerks (Estrich) und den Titel „Heizplan“ (fragt der Ablauf nach einem Titel, ist er damit vorbelegt). Danach schreibt die App `steps.values.documentId = <id>` (ein `recordStep`, Status unverändert, Zusammenführen nach Schlüsseln). Das Dokument steht dadurch unter Dokumente („Pläne“, Estrich) wie jedes andere.
- Ist das verknüpfte Dokument gelöscht oder nicht (mehr) vorhanden, gilt der Schritt als ohne Dokument (wieder „Heizplan hinzufügen“). Ein Plan je Schritt; ersetzen heißt: unter Dokumente löschen und neu hinzufügen.
- Nach der Unterschrift des Gewerks (MS-D2) bleibt die Dokumentzeile zum Ansehen antippbar; „Heizplan hinzufügen“ entfällt.
- Kein Heizplan-Inhalt in der App (Temperaturen, Dauer), keine Belegreife-Grenzwerte (MS-O2 bleibt bei den Fachleuten für die Inhalte).

**Druckprobe (Messschritte mit `measure.time = true`):**

- `fixtures/project-checklists.json`: die beiden Druck-Schritte haben `"time": true` (in diesem Commit).
- Beim Sichern mit „In Ordnung“ oder „Mangel“ schreibt die App zusätzlich `values.measuredAt` (ISO-8601, UTC) – nur wenn `measured` neu gesetzt oder geändert wird; leeren schreibt `measuredAt = null`.
- Erledigte Zeile: Wert und Uhrzeit, „10,0 bar · 10:02 Uhr“ (HH:mm, Europe/Berlin), mit Fotos „10,0 bar · 10:02 Uhr · 1 Foto“. Galerie-Zustand `art = 'druck'`.
- Abnahmeprotokoll (MS-D1, nur neue Protokolle): die Messwert-Zeile bekommt Datum und Uhrzeit, „– Druckprobe Trinkwasser · Manometer zu Beginn: 10,0 bar · 30.12.2026, 10:02 Uhr“.
- **Kein** Zeitgeber, **keine** Bewertung (kein Vergleich Beginn/Ende, kein „Druck gefallen“).

## UX3-11 · Foto ansehen (neuer Screen 76)

Eine gemeinsame Vollbild-Ansicht je Plattform für **jedes** Foto der App. Prototypen `IosFotoAnsicht` / `AndFotoAnsicht` (+ `…Dark`-Hüllen), Referenzen `FotoAnsicht_{light,dark}`, Zeile 76 in `design/screens.md` (Meilenstein `UX-3`). Inhalt des Prototyps: Demo-Mangel „Ortgang links nicht verklebt“ (2 Fotos), Foto 1.

- **Einstiege (Antippen eines Fotos):** Fotos eines Mangels (Mangel erfassen 13, Mängel-Details), Foto der Behebung (Vorschaubild in 44, Vorschau im Dialog 73), Fotos eines Prüfschritts (12, 75, Raumprüfungen mit Foto-Kacheln), Fotos eigener Prüfpunkte (59). Eine Kachel „Foto“ / „+“ zum Aufnehmen bleibt die Aufnahme; nur ein vorhandenes Foto öffnet die Ansicht.
- **iOS:** `bg`; Kopfzeile ab 50 pt, 44 pt hoch, Innenabstand 0 20: Mitte „Foto <i> von <n>“ 17/600 `text`, rechts „Fertig“ 17/600 `accent` (Trefferfläche ≥ 44 pt). 10 pt darunter die Bildfläche über die volle Breite, 560 pt hoch, `well`; das Foto wird eingepasst (ganz sichtbar, Seitenverhältnis bleibt). Darunter Punkte (8 pt, Abstand 8, aktiv `accent`, sonst `off`) in einer 28-pt-Zeile, dann Innenabstand 6 20 0: Titel 17/600 `text`, Abstand 4, Unterzeile 14 `muted`.
- **Android:** `bg`; Top-App-Bar 64 dp (32 dp Rand oben, Innenabstand 0 4): Schließen-Symbol (`ic_x`, 48 dp, Label „Schließen“), Titel „Foto <i> von <n>“ 22. Bildfläche volle Breite, 560 dp, `well`, Foto eingepasst. Punkte (8 dp, Abstand 8, aktiv `primary`, sonst `outlineVariant`) in einer 32-dp-Zeile, dann Innenabstand 4 16 0: Titel 16/500, Abstand 4, Unterzeile 14 `muted`.
- **Titel und Unterzeile:** Titel = der Gegenstand (Mangel-Titel, Schritt-Titel, Prüfpunkt-Titel); Unterzeile = Art des Fotos und Gewerk: „Foto vom Mangel · <Gewerk>“, „Foto der Behebung · <Gewerk>“, „Foto zum Prüfschritt · <Gewerk>“, „Foto zum Prüfpunkt · <Gewerk>“.
- **Gesten:** Wischen nach links/rechts wechselt zwischen den Fotos **desselben** Gegenstands (Zähler und Punkte folgen); Aufziehen mit zwei Fingern zoomt 1–4×, Doppeltippen wechselt zwischen 1× und 2,5×; gezoomt verschiebt Ziehen das Bild statt zu blättern; beim Blättern wird der Zoom zurückgesetzt. Schließen: „Fertig“ / Schließen-Symbol, Android auch die System-Zurück-Geste.
- Ein Foto: Zähler „Foto 1 von 1“, keine Punkte.
- **Datei fehlt** auf dem Gerät (noch nicht geladen, Demo-Fixture ohne Dateien): die Fläche zeigt das Bild-Symbol (48, `muted`) wie FE-8 – genau der Zustand der Referenz.
- **Accessibility:** Bild mit Label „Foto <i> von <n>: <Titel>“; iOS als einstellbares Element („Nächstes Foto“ / „Vorheriges Foto“ durch Wischen nach oben/unten mit VoiceOver), Android mit den Bedienhilfe-Aktionen „Nächstes Foto“ / „Vorheriges Foto“; Punkte sind für die Bedienhilfe ausgeblendet. Kennungen `photo.viewer`, `photo.viewer.close`, `photo.viewer.image`.
- Nur ansehen: kein Löschen, kein Teilen in diesem Paket.

## UX3-12 · „Beispiel ansehen“ im Leerzustand (Screen 50)

Nach dem P5-Entwurf (`design/proposals/ux-review/p2-first-run/P2*Leerzustand`, Branch `claude/ux-review-design`), aber **ohne** Augen-Symbol, wie „Beispiel ansehen“ auf Login und Konto erstellen (ES-5: kein passendes Icon, kein neues Asset).

- **iOS:** unter dem Text eine Nebenschaltfläche „Beispiel ansehen“: min. 44 pt, −2 pt Rand oben (Stapelabstand 14), Innenabstand 0 16, Radius 12, `surface`, Rand 1 pt `border`, 16/600 `accent`, so breit wie der Text. Die Leiste unten bleibt („Bauvorhaben anlegen“, „Abmelden“).
- **Android:** Outlined Button 40 dp, Innenabstand 0 24, Radius 20, Rand 1 dp `outline`, 14/500 `primary`, Trefferfläche 48 dp, Stapelabstand 16.
- Ziel: der Beispielmodus (ES-6) wie von Login, hier **mit** Konto. „Eigenes Bauvorhaben anlegen“ im Streifen/Wechsler beendet den Modus und öffnet direkt „Bauvorhaben anlegen“ (35) über dem Leerzustand (kein „Konto erstellen“); Abbrechen dort zeigt den Leerzustand. „Abmelden“ im Beispielmodus meldet ab, wie sein Text sagt (→ Login). Neustart → Leerzustand. Nichts wird gespeichert, kein Netzaufruf.
- Kennung `empty.example`; Accessibility Rolle Schaltfläche, Label „Beispiel ansehen“.
- Referenzen 50 ersetzt (M10-Zeile → App-Golden ≤ 1,5 %).

## UX3-14 · Baubeginn „März 2027“ in den Onboarding-Beispielen

Mit der Empfehlung hat der Nutzer die Änderung des freigegebenen Android-Entwurfs angenommen.

- `AndHausFragen`: Beispielwert Frage 6 „März 2027“, Frage 7 „Mai 2028“ (wie iOS).
- `AndZeitplanVorschau`: alle Monatsbereiche ein Jahr später (Rohbau „Mär – Sep 2027“ … Außenanlagen „Mai – Jul 2028“), „Letztes Gewerk endet voraussichtlich Juli 2028“, Zustand „Einzug vor Planende“ mit „Mai 2028“ (wie iOS).
- Referenz `android/ZeitplanVorschau_{light,dark}` ersetzt; `android/HausFragen` unverändert (zeigt Frage 1). Zustandsbilder `docs/ux-review-2/felder/zustaende/HausFragen_Frage6_android_*`, `…_Frage7_android_*`, `ZeitplanVorschau_Einzug_android_*` neu gerendert.
- Das Beispielprojekt selbst (Bauvorhaben anlegen 35 „März 2026“, Wechsler, Profil) bleibt auf beiden Plattformen unverändert. Echte Bauvorhaben nutzen ihren eigenen Monat.
- Android-App: die Beispiel-/Snapshot-Werte von Haus-Fragen und Zeitplan-Vorschau auf März 2027 umstellen; App-Goldens 65/66 neu (≤ 1,5 % gegen Referenz bzw. Zustandsbild).

## Ersetzte und neue Bilder

| Bild | Art |
|---|---|
| `reference/{ios,android}/FotoAnsicht_{light,dark}` | neu (76) |
| `reference/{ios,android}/Leerzustand_{light,dark}` | ersetzt (50) |
| `reference/{ios,android}/BehobeneMaengel_{light,dark}` | ersetzt (44) |
| `reference/android/ZeitplanVorschau_{light,dark}` | ersetzt (66) |
| `docs/ux-review-3/zustaende/Messschritt_{Heizplan,HeizplanDok,Druck}_*` | neue Zustände (75) |
| `docs/ux-review-3/zustaende/GewerkMenue_Bericht_*` | neuer Zustand (47) |
| `docs/ux-review-2/felder/zustaende/BehobeneMaengel_Foto_*` | neu gerendert (Kopf mit „Bericht“) |
| `docs/ux-review-2/felder/zustaende/{HausFragen_Frage6,HausFragen_Frage7,ZeitplanVorschau_Einzug}_android_*` | neu gerendert (2027) |

Alle übrigen Referenzen unverändert (Prototypen 47 und 75 rendern im Standardzustand byte-gleich). `scripts/design-v1.sha256` neu geschrieben; `scripts/icons.json` nur Zeilennummern der Quellen nachgeführt.

## Was die Plattformen bauen und testen

1. UX3-2: Bericht-Erzeugung (reine Funktion Daten → PDF-Inhalt, dann PDF), PDF-Viewer-Quelle „Bericht“, Einstiege 44 und 47 mit Sichtbarkeitsregel, Auswahl bei mehreren Gewerken.
2. UX3-5: `document` und `measure.time` aus der Fixture lesen; Dokument-Block im Prüfschritt, Verknüpfung über `steps.values.documentId`; `measuredAt` speichern und anzeigen; Protokoll-Zeile mit Datum/Uhrzeit.
3. UX3-11: Design-System-Baustein Foto-Ansicht (Galerie-Snapshot hell/dunkel) und Screen 76; Einstiege an allen Foto-Vorschauen.
4. UX3-12: „Beispiel ansehen“ im Leerzustand, Beispielmodus mit Konto, Ausgänge wie oben.
5. UX3-14 (nur Android): Beispielwerte März 2027.

**Tests (mindestens):** Bericht: nur Mängel des Gewerks, Reihenfolge, „Gemeldet am“ nur mit Datum, Foto nur mit Datei, kein Protokoll verändert, Sichtbarkeit der Einstiege, Auswahl bei zwei Gewerken. Heizplan: Hinzufügen verknüpft (`documentId`, Dokument `plan`/Estrich unter Dokumente), Zeile öffnet das Dokument, gelöschtes Dokument → wieder „Heizplan hinzufügen“, nach Unterschrift nur ansehen. Druckprobe: `measuredAt` gesetzt/geändert/geleert, Zeile „10,0 bar · 10:02 Uhr“, Protokoll mit Datum/Uhrzeit, kein Zeitgeber. Foto-Ansicht: jeder Einstieg öffnet das richtige Foto mit richtigem Zähler, Blättern, fehlende Datei → Symbol, Labels/Aktionen der Bedienhilfe, Schließen. Leerzustand: „Beispiel ansehen“ öffnet den Beispielmodus mit Konto, „Eigenes Bauvorhaben anlegen“ → Bauvorhaben anlegen, Abbrechen → Leerzustand, Speicher vorher/nachher gleich. Snapshots: 44, 50, 76 (und Android 66) gegen die neuen Referenzen; Zustände 47, 75 und die neu gerenderten Zustandsbilder; alle übrigen unverändert.

**Goldens:** App-Goldens nach M10-D5 / `docs/snapshot-goldens.md` mit Seite-an-Seite-Bild; höchstens 1,5 % gegen die Vorlage bzw. die vom Nutzer am 28.12.2026 eingetragene Grenze des Screens. Darüber: Golden zurückhalten und melden.

## Umsetzung (30.12.2026)

- Android: [ux-review-3-android.md](ux-review-3-android.md), Seite-an-Seite-Bilder `docs/ux-review-3/golden-android/`. Alle neuen und geänderten Goldens ≤ 1,5 %.
- iOS: [ux-review-3-ios.md](ux-review-3-ios.md), Seite-an-Seite-Bilder `docs/ux-review-3/golden-ios/`.
- **Zurückgehalten (iOS):** `BehobeneMaengel_Foto` hell, 2,58 % gegen das neu gerenderte Zustandsbild (Grenze 2,55 % vom 28.12.2026). Das Golden im Repo ist das alte; die Abweichung kommt aus Listenzeilen, die schon vorher anders umbrechen (alt 2,54 %), nicht aus „Bericht“. Deshalb schlägt `FieldsSnapshotTests.testEveryGoldenIsWithinOnePointFivePercentOfItsDesign` für dieses eine Bild fehl. Keine Grenze geändert; Entscheidung des Nutzers offen.
- Demo: Der Bericht entsteht auf beiden Plattformen auch im Demo-Projekt (Zeilen aus Screen 44, so viele wie `resolvedDefects` zählt). Heizplan und Uhrzeit der Druckprobe gibt es, wie alle Messschritte (P7, MS-7), nur in eigenen Bauvorhaben; die Demo-Screens 26 und 30 bleiben unverändert.
