# Eigene Prüfpunkte · Fotos aus Kamera oder Fotos-App

Wunsch des Nutzers (18.12.2026): Bei der Abnahme eigene Abnahmeschritte hinzufügen, mit freiem Text und Fotos, protokolliert wie die anderen Prüfpunkte. Dazu: Fotos konnten nur mit der Kamera aufgenommen werden (iOS-Simulator: ohne Kamera passierte nichts); man soll auch aus der Fotos-App wählen können, und die Kamera-Erlaubnis wird abgefragt.

Entwurf zur Freigabe: https://claude.ai/artifact/NNaCRTPx4qUrGSavwAAU5X

## Screens (Entwurf)

| Nr. | Screen | Route | Inhalt |
|---|---|---|---|
| 14 | Abnahme abschließen (geändert) | `inspection/{id}/sign` | neuer Abschnitt „Eigene Prüfpunkte“: je Punkt Zeile (Status, Bezeichnung, „In Ordnung · 2 Fotos“), darunter „Prüfpunkt hinzufügen“. Statistik zählt eigene Punkte mit. |
| 59 | Eigener Prüfpunkt | `inspection/{id}/own/{pointId}` | „Was wurde geprüft?“, „Beschreibung“, „Fotos (n)“ mit Kacheln + „Foto“, Hinweis „Kommt mit Text und Fotos ins Abnahmeprotokoll.“; unten „Mangel“ / „In Ordnung“; bei bestehendem Punkt „Löschen“ (iOS) bzw. Papierkorb (Android). |
| 60 | Foto hinzufügen | Blatt | iOS: Aktionsblatt „Foto aufnehmen“ / „Aus Fotos wählen“ / „Abbrechen“; Android: Bottom Sheet „Foto aufnehmen“ / „Aus Galerie wählen“. Ohne Kamera direkt die Auswahl. |

## Verhalten (Vorschlag)

- „In Ordnung“ / „Mangel“ speichert. „Mangel“ öffnet danach „Mangel erfassen“ mit Bezeichnung und Beschreibung vorbefüllt.
- Speicherung ohne Schemaänderung: Tabelle `steps`, `stepKey = {tradeId}/own/{pointId}`, `values = {"title": …, "text": …}` (Spalte 2048 Zeichen → Beschreibung max. 1.000 Zeichen), Fotos wie bisher am Schritt.
- PDF-Protokoll: Abschnitt „Eigene Prüfpunkte“ mit Bezeichnung, Ergebnis, Beschreibung und bis zu 4 Fotos je Punkt als Vorschaubild.
- Eigene Projekte: Punkte zusätzlich in der Prüfungsliste des Gewerks.
- Fotos überall (Prüfschritte, Mangel, eigene Punkte): Quelle wählen, Kamera-Erlaubnis beim ersten Mal, bei Ablehnung Hinweis mit Link zu den Einstellungen; Kacheln zeigen das echte Foto.

## Umsetzung Android

| # | Entscheidung |
|---|---|
| EP-A1 | Screen 14 „Abnahme & Unterschrift“ zeigt jetzt den Abschnitt „Eigene Prüfpunkte“ (Demo: „Rollladen Wohnen läuft leise“, Statistik 13 / 12 / 1). Sein Snapshot folgt deshalb M10-D5: Golden aus der App, geprüft gegen die neue Vorlage (≤ 1,5 %). Die übrigen 33 Screens bleiben gegen die Referenz-PNGs geprüft. |
| EP-A2 | Leere Bezeichnung: „Mangel“ und „In Ordnung“ bleiben aktiv (Vorlage zeigt keinen deaktivierten Zustand); ein Tipp ohne Bezeichnung speichert nicht und zeigt den Toast „Bitte eingeben, was geprüft wurde.“ |
| EP-A3 | Die Demo-Fotos (Fixture `ownPoints`, `photos: 2`) haben keine Datei. Der Seeder legt die Zahl als `values.samplePhotos` am Schritt ab, das MockRepository liefert sie direkt; die Kacheln zeigen dafür den vorhandenen Foto-Platzhalter. Echte Fotos zeigen das Bild (verkleinert dekodiert, EXIF-Drehung beachtet). |
| EP-A4 | Eigene Punkte sind `steps`-Zeilen (`{tradeId}/own/op_…`, Status ok/defect, `values = {"title","text"}`, Bezeichnung max. 120, Beschreibung max. 1.000 Zeichen). Sie werden aus der Schrittliste der bisherigen Prüflogik herausgefiltert und nur über `OwnPoints` gezählt: geprüft + n, in Ordnung + ok-Punkte; ein Mangel-Punkt zählt über den angelegten Mangel. Ein Gewerk mit nur eigenen Punkten erscheint unter den Abschlüssen. |
| EP-A5 | „Löschen“ (Papierkorb, nur bei gespeichertem Punkt) fragt im System-Dialog „Prüfpunkt löschen?“ mit „Löschen“ / „Abbrechen“ und setzt Schritt und Fotos als gelöscht (Sync wie jede Löschung). Ein neuer Punkt, der ohne Speichern verlassen wird, nimmt seine schon aufgenommenen Fotos mit (gleiche Löschung, nur ohne Status). |
| EP-A6 | „Mangel“ speichert den Punkt als Mangel und öffnet „Mangel erfassen“ für das Gewerk: Befund = Bezeichnung, Beschreibung = Text, Fotos leer (neuer Entwurf), Verantwortlich = Handwerker der Abnahme. Nach „Sichern“ geht es zurück hinter den Punkt (Abnahme abschließen bzw. Prüfungsliste). |
| EP-A7 | Screen 60 ist eine eigene Route (`photo:source`) als Blatt über dem Screen darunter, wie „Endpreis“; nur mit echten Aktionen (`AppActions.live`). Ohne Kamera (`FEATURE_CAMERA_ANY`) öffnet „Foto“ direkt die Auswahl. Die Kamera bleibt der `TakePicture`-Intent ohne `CAMERA`-Berechtigung; die Auswahl ist der System-Fotopicker (`PickVisualMedia`, nur Bilder). |
| EP-A8 | Ein gewähltes Bild wird in den Foto-Speicher kopiert: JPEG unverändert (GPS wird wie bei Kamerafotos beim Speichern entfernt), andere Formate als JPEG (Qualität 90, in Zweierschritten verkleinert, längste Kante unter 6.000 px). Nicht lesbar → Toast „Das Bild konnte nicht gelesen werden.“ |
| EP-A9 | Eigene Projekte: die Prüfungsliste des Gewerks zeigt „Eigene Prüfpunkte“ (Überschrift wie „Einstellungen“-Abschnitte) mit „Prüfpunkt hinzufügen“, solange nicht abgeschlossen; „x von y geprüft“ zählt die gespeicherten Punkte mit. |
| EP-A10 | PDF: `ProtocolDocument.ownPoints` (Bezeichnung, Ergebnis, Text, SHA-256 der Fotos) wird nur geschrieben, wenn es Punkte gibt; Protokolle ohne eigene Punkte behalten JSON und Hash. Abschnitt „Eigene Prüfpunkte“ nach Vorbehalt: fett „Bezeichnung · Ergebnis“, Text umbrochen, bis zu 4 Fotos je Punkt (JPEG ≤ 960 px, 114 pt breit, Abstand 9 pt, DCTDecode). Demo-Fotos ohne Datei fehlen im PDF. |
| EP-A11 | Das Beschreibungsfeld von Screen 59 ist der vorhandene `BaupilotOutlinedTextArea` mit neuem Aussehen `FieldLook.Idle` (1 dp `outline`, Label `muted`, min. 120 dp, wächst mit); „Was wurde geprüft?“ ist das vorhandene Textfeld. Keine neuen Farb-Tokens. |

### Golden-Abweichungen Android (M10-D5, Grenze 1,5 %)

| Screen | hell | dunkel | Bild |
|---|---|---|---|
| Abnahme & Unterschrift (14) | 1,11 % | 1,06 % | [AbnSignatur_android.png](eigene-pruefpunkte/AbnSignatur_android.png) |
| Eigener Prüfpunkt (59) | 1,39 % | 1,38 % | [EigenerPruefpunkt_android.png](eigene-pruefpunkte/EigenerPruefpunkt_android.png) |
| Foto hinzufügen (60) | 0,99 % | 0,98 % | [FotoQuelle_android.png](eigene-pruefpunkte/FotoQuelle_android.png) |
| Endpreis (55, neues Golden) | 0,95 % | 0,91 % | [Endpreis_android.png](eigene-pruefpunkte/Endpreis_android.png) |

Bilder: App hell, Vorlage hell, App dunkel, Vorlage dunkel (halbe Größe). Endpreis bekommt ein neues Golden, weil unter dem Blatt jetzt Screen 14 mit 13 / 12 / 1 und dem eigenen Punkt liegt; verglichen mit der neu gerenderten Vorlage (7994957).

| # | Abweichung / Ausgleich |
|---|---|
| EP-A12 | Die neue Vorlage von Screen 14 ist mit dem aktuellen Renderer erzeugt: Zahlenkacheln 2 px höher, alles darunter 4 px tiefer (ohne Ausgleich 2,45 %). Screen 14 setzt unter die Kachelreihe 4/3 dp Abstand, zeichnet den Vorbehalt-Text 1 dp und die Überschrift „Eigene Prüfpunkte“ 2/3 dp tiefer; Screen 59 zeichnet „Fotos (2)“ 2/3 dp und den Hinweis 4/3 dp tiefer (ohne Ausgleich 1,53 %). Die gemeinsame Zahlenkachel bleibt unverändert. |
| EP-A13 | Die zwei Beispielfotos von Screen 59 zeigen in der Vorlage einen Rollladen in eigenen Farbverläufen (Hex-Werte nur im Prototyp). Neue Farb-Tokens bräuchten `scripts/tokens-supplement.json`, das in dieser Umsetzung nicht geändert wird; die Kacheln zeigen den vorhandenen Foto-Platzhalter (Fenster). Das ist der größte Teil der verbleibenden 1,4 %. |
