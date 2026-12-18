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
