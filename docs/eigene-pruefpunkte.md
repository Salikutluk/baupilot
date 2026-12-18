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

## Umsetzung iOS

| # | Entscheidung |
|---|---|
| EP-I1 | Foto-Quelle (Screen 60) ist ein eigenes Aktionsblatt über der ganzen App (`ActionSheet` im Design-System), kein `confirmationDialog`: so sieht es aus wie der Prototyp, und App und Snapshot zeigen dieselbe Ansicht. Ohne Kamera (Simulator) öffnet sofort „Aus Fotos wählen“. Die Auswahl ist `PhotosPicker` (keine Fotos-Erlaubnis nötig), das Foto wird wie Kamerafotos als JPEG ohne Metadaten gespeichert. |
| EP-I2 | Kamera-Erlaubnis: beim ersten Mal fragt das System; abgelehnt oder gesperrt zeigt „Kein Zugriff auf die Kamera. Du kannst ihn in den Einstellungen erlauben.“ mit „Einstellungen“ (öffnet die App-Einstellungen) und „Abbrechen“. `AppAlert.noCamera` entfällt. |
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
| EP-I14 | Offen: Der M10-Screen Endpreis liegt über „Abnahme abschließen“; seine Vorlage (`design/reference/ios/Endpreis_*.png`) zeigt noch 14 ohne eigene Prüfpunkte. Mit dem neuen Abschnitt weicht die App 1,74 %/1,66 % (mit Demo-Prüfpunkt) bzw. 1,61 %/1,55 % (ohne) von der Vorlage ab, über der Grenze 1,5 %. Das Golden `Endpreis` (1,42 %/1,39 %) bleibt daher unverändert, `M10SnapshotTests.testM10Light/Dark` schlagen für Endpreis fehl. Lösung braucht eine Entscheidung: Vorlage Endpreis mit neuem Screen 14 neu erzeugen (design/) oder Abweichung freigeben (`acceptedAbove`). |
| EP-I15 | Galerie: die Icon-Seite zeigt sieben statt sechs Icons pro Zeile, damit 86 Icons (fünf neue aus dem gemeinsamen Commit) in 844 pt passen; `GalleryIcons` hell/dunkel neu aufgenommen. `GalleryStatusInput`/`GalleryTiles` driften wie in M4 bekannt und wurden nicht neu aufgenommen. Das Fixture legt den Demo-Prüfpunkt samt zwei Foto-Zeilen (ohne Datei) an; zwei `CaptureRepositoryTests` rechnen damit. |

### Golden-Abweichungen iOS (iPhone 15, Grenze 1,5 %)

| Screen | hell | dunkel | Bild |
|---|---|---|---|
| Abnahme abschließen (14) | 1,08 % | 0,97 % | [AbnSignatur_ios.png](eigene-pruefpunkte/AbnSignatur_ios.png) |
| Eigener Prüfpunkt (59) | 0,80 % | 0,78 % | [EigenerPruefpunkt_ios.png](eigene-pruefpunkte/EigenerPruefpunkt_ios.png) |
| Foto hinzufügen (60) | 0,70 % | 0,73 % | [FotoQuelle_ios.png](eigene-pruefpunkte/FotoQuelle_ios.png) |

Bilder: App hell, Vorlage hell, App dunkel, Vorlage dunkel.
