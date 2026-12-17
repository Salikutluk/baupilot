# Eigenleistung je Gewerk

Wunsch des Nutzers (17.12.2026): Gewerke selbst machen können, z. B. Elektro als Eigenleistung. Dann werden nur die Materialkosten erfasst. Baut auf docs/kosten-endpreis.md auf.

## Screens (freigegeben 17.12.2026)

| Nr. | Screen | Route | Inhalt |
|---|---|---|---|
| 47 | Gewerk-Menü (geändert) | `trade/{id}/menu` | neue zweite Zeile „Als Eigenleistung markieren“ (bei Eigenleistung: „Eigenleistung bearbeiten“), Icon Schraubenschlüssel. |
| 57 | Eigenleistung | `trade/{id}/self` | Schalter „Mache ich selbst“ (Ohne Firma, ohne Angebote und Endpreis), Feld „Geschätzte Materialkosten (optional)“ mit Hilfe „Fließt in die Prognose, bis das Material gekauft ist.“, Hinweis „Es zählen nur Materialkosten: Ausgaben mit Gewerk {Name}. Angebote bleiben gespeichert und zählen nicht mehr.“ Ausschalten macht das Gewerk wieder normal. |
| 58 | Gewerk in Eigenleistung | `trade/{id}` | Chip „Eigenleistung“; Kacheln Zeitfenster / Material bisher / Geschätzt; Abschnitt „Material“ mit Fortschritt („12 % von 3.500 €“) und den Ausgaben des Gewerks; Nächste Schritte „Als Eigenleistung markiert“, „Material kaufen und eintragen“, „Fertigstellen und abnehmen“; Knopf „Material hinzufügen“ öffnet „Ausgabe hinzufügen“ mit dem Gewerk vorausgewählt. |
| 53 | Kosten (geändert) | `costs` | Gewerk-Zeile „Material X von geschätzt Y“ mit Badge „Eigenleistung“; neuer Prognose-Teil „Eigenleistung, Material offen“. |

## Rechenregeln

- Eigenleistungs-Gewerk: kein Endpreis, kein Auftrag, kein günstigstes Angebot in der Prognose.
- Bezahlt enthält die Materialausgaben (sie sind normale Ausgaben mit Gewerk).
- „Eigenleistung, Material offen“ = Σ max(0, Schätzung − Material bisher) über Eigenleistungs-Gewerke; ohne Schätzung 0.
- Abnahme eines Eigenleistungs-Gewerks: kein Endpreis-Blatt.
- Demo-Projekt: Maler ist Eigenleistung, Schätzung 3.500 €, zwei Materialausgaben (OBI 289,90 €, Bauhaus 122,90 €). Dadurch ändern sich „Bezahlt“ (176.760 €), Prognose (286.948 €) und Puffer (405.052 €).

## Daten

- `trades`: neue Spalten `selfPerformed` (Boolean) und `materialEstimateCents` (Integer). Schreiben nur Bauherr und Bauleitung (wie `trades`).

## Entscheidungen

| # | Entscheidung | Quelle |
|---|---|---|
| EL-D1 | Umschalten über das Gewerk-Menü und eigenes Formular (Screen 57), nicht direkt im Menü, damit die Schätzung gleich miterfasst wird. | Claudes Vorschlag |
| EL-D2 | Angebote bleiben beim Umschalten erhalten (zählen nur nicht), damit man zurückwechseln kann. | Claudes Vorschlag |
| EL-D3 | Screens 57/58 und die geänderten 47/53 nach M10-D5 (Golden aus der App, ≤ 1,5 %). | wie M10 |

## Umsetzung Android (kleine Entscheidungen)

| # | Entscheidung |
|---|---|
| EL-A1 | Wert eines Eigenleistungs-Gewerks in der Kosten-Zeile = max(Schätzung, Material bisher); ohne Schätzung das Material. So passt „3.500 €“ aus dem Prototyp, und ein überschrittenes Budget zeigt den echten Betrag. |
| EL-A2 | Zeitfenster: im Demo-Projekt der Wert des Prototyps („KW 30–32“), in echten Projekten aus dem Zeitfenster des Gewerks ab Baubeginn („KW a–b“). |
| EL-A3 | Meldungen nach „Sichern“: „Eigenleistung gesichert.“ bzw. beim Ausschalten „Eigenleistung aufgehoben.“ Ein ungültiger Betrag zeigt die bestehende Meldung „Bitte einen Betrag eingeben, z. B. 86,40 €.“ |
| EL-A4 | Schreiben nur Bauherr und Bauleitung (gleiche Prüfung wie bei Kosten). Ausschalten löscht die Schätzung, Angebote bleiben (EL-D2). |
| EL-A5 | Kosten: Unterzeile einer Ausgabe nennt das Gewerk nur bei Eigenleistungs-Gewerken („OBI · 14.12.2026 · Maler“), wie im Prototyp. Der vierte Prognose-Teil erscheint nur, wenn es ein Eigenleistungs-Gewerk gibt. |
| EL-A6 | Die Kosten-Zeile eines Eigenleistungs-Gewerks öffnet Screen 58 statt „Endpreis eintragen“. |
| EL-A7 | Der Android-Prototyp von Screen 58 hat keine „Nächsten Schritte“; Android zeigt sie daher nicht (iOS schon, laut iOS-Prototyp). |
| EL-A8 | Das Schätzungsfeld ist immer sichtbar, auch wenn der Schalter aus ist; beim Sichern mit Schalter aus wird es ignoriert. |
| EL-A9 | Das Formular öffnet immer mit Schalter „an“ (wie im Prototyp); ausschalten und sichern hebt die Eigenleistung auf. |
| EL-A10 | Die Icon-Galerie zeigt 6 statt 5 Icons je Zeile, weil die zwei neuen Icons (Einkaufstasche, Schraubenschlüssel) die Seite sonst über 844 dp verlängern. Nur deren Golden ist neu aufgenommen. |

### Golden-Abweichungen Android (M10-D5, Grenze 1,5 %)

| Screen | hell | dunkel | Bild |
|---|---|---|---|
| Kosten (53) | 0,84 % | 0,78 % | [Kosten_android.png](eigenleistung/Kosten_android.png) |
| Gewerk-Menü (47) | 0,96 % | 0,90 % | [GewerkMenue_android.png](eigenleistung/GewerkMenue_android.png) |
| Eigenleistung (57) | 0,53 % | 0,53 % | [Eigenleistung_android.png](eigenleistung/Eigenleistung_android.png) |
| Gewerk in Eigenleistung (58) | 0,70 % | 0,68 % | [GewerkEigen_android.png](eigenleistung/GewerkEigen_android.png) |

Bilder: App hell, Vorlage hell, App dunkel, Vorlage dunkel.

## Umsetzung iOS

Gleiche Regeln wie Android (EL-A1 bis EL-A6, EL-A8, EL-A9), dazu:

| # | Entscheidung |
|---|---|
| EL-I1 | Screen 58 zeigt „Nächste Schritte“ wie im iOS-Prototyp; der erste Schritt ist erledigt, die beiden anderen offen. Der „+“-Knopf („Dokument hinzufügen“) bleibt ohne Aktion. |
| EL-I2 | Auf Screen 58 haben Chip-Zeile (27,73 pt) und Kachel-Streifen (64,67 pt) die CSS-Höhe als feste Höhe, weil der gemeinsame Streifen auf ganze Punkte rundet (sonst 2,1 % statt 0,7 %). Der gemeinsame Baustein bleibt unverändert, damit die übrigen Screens gleich bleiben. |
| EL-I3 | Das Menü öffnet Screen 57 als eigenen M10-Screen (`eigenleistung`); Screen 58 ist der Gewerk-Screen selbst. `gewerkEigen` gibt es als M10-Fall nur für Galerie und Snapshot. |

### Golden-Abweichungen iOS (iPhone 15, Grenze 1,5 %)

| Screen | hell | dunkel | Bild |
|---|---|---|---|
| Kosten (53) | 1,25 % | 1,09 % | [Kosten_ios.png](eigenleistung/Kosten_ios.png) |
| Gewerk-Menü (47) | 1,23 % | 1,10 % | [GewerkMenue_ios.png](eigenleistung/GewerkMenue_ios.png) |
| Eigenleistung (57) | 0,80 % | 0,77 % | [Eigenleistung_ios.png](eigenleistung/Eigenleistung_ios.png) |
| Gewerk in Eigenleistung (58) | 0,74 % | 0,67 % | [GewerkEigen_ios.png](eigenleistung/GewerkEigen_ios.png) |
