# Eigenleistung je Gewerk

Wunsch des Nutzers (17.12.2026): Gewerke selbst machen können, z. B. Elektro als Eigenleistung. Dann werden nur die Materialkosten erfasst. Baut auf docs/kosten-endpreis.md auf.

## Screens (Entwurf, Freigabe ausstehend)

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
