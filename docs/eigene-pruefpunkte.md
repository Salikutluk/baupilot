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
| Endpreis (55, neues Golden) | 1,01 % | 0,96 % | [Endpreis_android.png](eigene-pruefpunkte/Endpreis_android.png) |

Bilder: App hell, Vorlage hell, App dunkel, Vorlage dunkel (halbe Größe). Endpreis bekommt ein neues Golden (nach dem Merge von main mit Abschlägen erneut aufgenommen, GalleryIcons mit den Icons beider Zweige), weil unter dem Blatt jetzt Screen 14 mit 13 / 12 / 1 und dem eigenen Punkt liegt; verglichen mit der neu gerenderten Vorlage (7994957).

| # | Abweichung / Ausgleich |
|---|---|
| EP-A12 | Die neue Vorlage von Screen 14 ist mit dem aktuellen Renderer erzeugt: Zahlenkacheln 2 px höher, alles darunter 4 px tiefer (ohne Ausgleich 2,45 %). Screen 14 setzt unter die Kachelreihe 4/3 dp Abstand, zeichnet den Vorbehalt-Text 1 dp und die Überschrift „Eigene Prüfpunkte“ 2/3 dp tiefer; Screen 59 zeichnet „Fotos (2)“ 2/3 dp und den Hinweis 4/3 dp tiefer (ohne Ausgleich 1,53 %). Die gemeinsame Zahlenkachel bleibt unverändert. |
| EP-A13 | Die zwei Beispielfotos von Screen 59 zeigen in der Vorlage einen Rollladen in eigenen Farbverläufen (Hex-Werte nur im Prototyp). Neue Farb-Tokens bräuchten `scripts/tokens-supplement.json`, das in dieser Umsetzung nicht geändert wird; die Kacheln zeigen den vorhandenen Foto-Platzhalter (Fenster). Das ist der größte Teil der verbleibenden 1,4 %. |

## Umsetzung iOS

| # | Entscheidung |
|---|---|
| EP-I1 | Foto-Quelle (Screen 60) ist ein eigenes Aktionsblatt über der ganzen App (`ActionSheet` im Design-System), kein `confirmationDialog`: so sieht es aus wie der Prototyp, und App und Snapshot zeigen dieselbe Ansicht. Ohne Kamera (Simulator) öffnet sofort „Aus Fotos wählen“. Die Auswahl ist `PhotosPicker` (keine Fotos-Erlaubnis nötig), das Foto wird wie Kamerafotos als JPEG ohne Metadaten gespeichert. |
| EP-I2 | Kamera-Erlaubnis: beim ersten Mal fragt das System; abgelehnt oder gesperrt zeigt „Kein Zugriff auf die Kamera. Sie können ihn in den Einstellungen erlauben.“ (Sie-Form seit UX-3) mit „Einstellungen“ (öffnet die App-Einstellungen) und „Abbrechen“. `AppAlert.noCamera` entfällt. |
| EP-I3 | Leere Bezeichnung: die Knöpfe bleiben aktiv, das Tippen zeigt „Bitte eingeben, was geprüft wurde.“ (kein ausgegrauter Zustand, den der Prototyp nicht hat). Bezeichnung max. 120, Beschreibung max. 1.000 Zeichen (Eingabe wird abgeschnitten). |
| EP-I4 | Fotos eines neuen Punkts sind Entwurfsfotos mit eigener Entwurfs-ID je Besuch von Screen 59; „In Ordnung“/„Mangel“ hängt sie in derselben Transaktion an den Schritt und reiht sie zum Hochladen ein. Verlassen ohne Speichern verwirft sie. |
| EP-I5 | Ein Punkt mit „Mangel“ zeigt in der Liste denselben 22-pt-Kreis in `err` mit Ausrufezeichen (der Prototyp zeigt nur den grünen Haken). |
| EP-I6 | „Mangel“ speichert den Punkt und öffnet „Mangel erfassen“ mit „{Gewerk} · Eigener Prüfpunkt“, Bezeichnung als Befund, Beschreibung vorbefüllt; der Mangel bekommt die Bezeichnung als Titel und den `stepKey` des Punkts. Nach „Sichern“ geht es zurück zu Screen 14 bzw. zur Prüfungsliste. |
| EP-I7 | „Löschen“ fragt „Prüfpunkt löschen?“ (System-Dialog mit „Löschen“ / „Abbrechen“); ein gespeicherter Punkt wird mit seinen Fotos als gelöscht markiert und synchronisiert, ein neuer nur verlassen. |
| EP-I8 | Screen 14 ist jetzt ein App-Golden (M10-D5) statt Referenz-Snapshot; die Screens 14, 59, 60 prüft `OwnPointSnapshotTests` (Toleranzen unverändert) und gegen die Vorlage (≤ 1,5 %). |
| EP-I9 | Demo: der Fixture-Punkt „Rollladen Wohnen läuft leise“ wird als Schritt mit zwei Fotos ohne Datei angelegt; die Kacheln zeigen dafür die Platzhalter des Prototyps (Rollladen auf Verlauf). Statistik 12/11/1 + Punkt = 13/12/1. |
| EP-I10 | Echte Projekte: „Eigene Prüfpunkte“ unter den Prüfungen des Gewerks, zählen in „x von y geprüft“ (Kopf und Liste der Gewerke); nach der Unterschrift ohne „Prüfpunkt hinzufügen“. |
| EP-I11 | PDF: Abschnitt „Eigene Prüfpunkte“ nach den Mängeln: „Bezeichnung · Ergebnis“ fett, Beschreibung, bis zu 4 Fotos nebeneinander (114 pt breit, Seitenverhältnis bleibt, JPEG ≤ 360 px als `DCTDecode`). Im JSON steht `ownPoints` (`title`, `result`, `text`, `photos` = SHA-256 der Fotodateien) nur, wenn es Punkte gibt; der Hash älterer Protokolle bleibt gleich. Fotos ohne Datei (Demo) fehlen im PDF. |
| EP-I12 | Neue Farb-Tokens (scripts/tokens-supplement.json, nur iOS): `actionSheet`, `actionSheetSep` (Screen 60) und die Platzhalter-Verläufe `ownPhoto1*`, `ownPhoto2*`, `ownPhotoSlat` (Screen 59). |
| EP-I13 | Gemessene Korrekturen für die Goldens: über dem Feld „Was wurde geprüft?“ und unter „Eigene Prüfpunkte“ 5 statt 6 pt Abstand (die 13-pt-Zeile ist in SwiftUI dort 1 pt höher), Textabstand im Feld 15 pt (14 Innenabstand + 1 pt Rand). Die gemeinsamen Bausteine bleiben für die übrigen Screens unverändert (neue Parameter mit altem Standard). |
| EP-I14 | Der M10-Screen Endpreis liegt über „Abnahme abschließen“ (Prototyp bindet AbnSignatur per dc-import ein). Seine Vorlagen waren veraltet und wurden auf `claude/eigene-pruefpunkte` (7994957) neu gerendert; danach Golden `Endpreis` hell/dunkel mit Demo-Prüfpunkt neu aufgenommen: 1,39 %/1,40 % (vorher 1,42 %/1,39 % gegen die alte Vorlage). Nach dem Merge von main (Abschläge, Screens 61/62) zeigt die Endpreis-Vorlage auch die Abschläge; das iOS-Golden dazu, die Galerie-Icons (ic_check_w24), `payments` im Sync-Schema und die Zeilen 61/62 kommen mit dem iOS-PR der Abschläge (#90), nach dessen Merge (#91) ist Endpreis mit Abschlägen und Demo-Prüfpunkt neu aufgenommen (1,43 %/1,42 %), GalleryIcons mit den Icons aller Zweige. `ic_plus` ist das von main (Zeitplan, `miter`), das Plus auf Screen 14 Android ein Alias darauf. |
| EP-I15 | Galerie: die Icon-Seite zeigt sieben statt sechs Icons pro Zeile, damit 86 Icons (fünf neue aus dem gemeinsamen Commit) in 844 pt passen; `GalleryIcons` hell/dunkel neu aufgenommen. `GalleryStatusInput`/`GalleryTiles` driften wie in M4 bekannt und wurden nicht neu aufgenommen. Das Fixture legt den Demo-Prüfpunkt samt zwei Foto-Zeilen (ohne Datei) an; zwei `CaptureRepositoryTests` rechnen damit. |

### Golden-Abweichungen iOS (iPhone 15, Grenze 1,5 %)

| Screen | hell | dunkel | Bild |
|---|---|---|---|
| Abnahme abschließen (14) | 1,08 % | 0,97 % | [AbnSignatur_ios.png](eigene-pruefpunkte/AbnSignatur_ios.png) |
| Eigener Prüfpunkt (59) | 0,80 % | 0,78 % | [EigenerPruefpunkt_ios.png](eigene-pruefpunkte/EigenerPruefpunkt_ios.png) |
| Foto hinzufügen (60) | 0,70 % | 0,73 % | [FotoQuelle_ios.png](eigene-pruefpunkte/FotoQuelle_ios.png) |
| Endpreis (M10, über 14, mit Abschlägen) | 1,43 % | 1,42 % | [Endpreis_ios.png](eigene-pruefpunkte/Endpreis_ios.png) |

Bilder: App hell, Vorlage hell, App dunkel, Vorlage dunkel.
