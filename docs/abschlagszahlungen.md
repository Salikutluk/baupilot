# Abschlagszahlungen je Gewerk

Wunsch des Nutzers (18.12.2026): Abschlagszahlungen erfassen können, z. B. 30 % der Auftragssumme, wenn das Material auf die Baustelle geliefert wird, oder beim Rohbau ein Abschlag je fertigem Geschoss. Gehört zu Kosten und Ausgaben. Baut auf docs/kosten-endpreis.md (dort unter „Bewusst nicht“ zurückgestellt) und docs/eigenleistung.md auf.

## Screens (Entwurf, Freigabe ausstehend)

| Nr. | Screen | Route | Inhalt |
|---|---|---|---|
| 61 | Abschläge | `trade/{id}/payments` | Titel Gewerk, Unterzeile „{Firma} · Auftrag {Summe}“; Karte „Bisher bezahlt“ (Summe, „70 % des Auftrags · 2 von 3 Abschlägen“, Balken, Zeile „Noch offen“); Abschnitt „Abschläge“ mit „N % verplant“ und je Zeile Haken (bezahlt) oder Kreis (offen), Bezeichnung, „30 % · bezahlt am 02.10.2026“ bzw. „· noch offen“, Betrag; Zeile „Endpreis“ (öffnet Screen 55); Hinweis „Nach der Abnahme bleibt nur die Schlusszahlung: Endpreis minus Abschläge.“; Knopf „Abschlag hinzufügen“. |
| 62 | Abschlag | `trade/{id}/payments/new` | „Wofür?“ (Freitext, Pflicht) mit Vorschlägen „Anzahlung“, „Material geliefert“, „Geschoss fertig“, „Nach Abnahme“; Umschalter „% vom Auftrag“ / „Fester Betrag“, Feld mit Umrechnung „= 14.720 € von 36.800 € (Auftrag …)“; Schalter „Bezahlt“ (Zählt dann zu „Bezahlt“ in den Kosten) mit „Bezahlt am“ (heute vorbefüllt); Hinweis „Steht so im Vertrag? Beim Rohbau z. B. je Geschoss einen Abschlag anlegen.“ Antippen einer Zeile in Screen 61 öffnet denselben Screen zum Bearbeiten/Löschen. |
| 53 | Kosten (geändert) | `costs` | Gewerk mit Abschlägen: Unterzeile „2 von 3 Abschlägen bezahlt“, Badge „70 % bezahlt“. Zeilen beauftragter Gewerke (mit oder ohne Endpreis) öffnen Screen 61; Gewerke ohne Auftrag weiter „Endpreis eintragen“, Eigenleistung weiter Screen 58. |
| 55 | Endpreis eintragen (geändert) | `trade/{id}/final-price` | Bei Abschlägen zusätzlich Kasten „Schon bezahlt (N Abschläge) … / Schlusszahlung …“. |

## Rechenregeln

- Betrag eines Abschlags = Anteil × Auftragssumme (beauftragtes Angebot), gerundet auf Cent; oder fester Betrag.
- Gewerk mit Auftrag, ohne Endpreis: Bezahlt += Σ bezahlte Abschläge; Noch offen = max(0, Auftrag − Σ bezahlte Abschläge).
- Gewerk mit Endpreis: Bezahlt = Endpreis (wie bisher); Schlusszahlung = Endpreis − Σ bezahlte Abschläge.
- Prognose und Puffer ändern sich durch Abschläge nicht (Geld wandert von „Noch offen“ nach „Bezahlt“).
- „N % verplant“ = Σ Anteile (feste Beträge umgerechnet); über 100 % ist erlaubt, Hinweis im Formular.
- Abschläge nur für Gewerke mit Auftrag und nicht für Eigenleistung.
- Demo-Projekt: Fenster & Türen (Auftrag 36.800 €) mit Anzahlung 30 % (bezahlt 02.10.2026), Material geliefert 40 % (bezahlt 28.11.2026), Nach Abnahme 30 % (offen). Rohbau mit Abschlägen je Geschoss, alle bezahlt (Endpreis vorhanden, ändert keine Summen). Dadurch: Bezahlt 202.520 €, Beauftragt, noch offen 32.640 €; Prognose 286.948 € und Puffer 405.052 € bleiben.

## Daten (Backend, Freigabe ausstehend)

- Neue Tabelle `payments`: `id`, `tradeId`, `title`, `percentBp` (Integer, optional, 4000 = 40 %), `amountCents` (Integer, optional, bei festem Betrag), `paidAt` (ISO-Datum, optional), `createdBy`, plus Standardspalten (`projectId`, `sortKey`, `stamps`, `deleted`). Rechte wie `expenses`: nur Bauherr und Bauleitung lesen und schreiben.

## Entscheidungen

| # | Entscheidung | Quelle |
|---|---|---|
| AZ-D1 | Abschläge als Zahlungsplan je Gewerk (geplant + bezahlt), nicht als einzelne Ausgaben, damit Anteile aus dem Vertrag und offene Raten sichtbar sind. | Claudes Vorschlag |
| AZ-D2 | Mit Endpreis gilt das Gewerk weiter als ganz bezahlt; die Abschläge zeigen nur, wie viel davon schon geflossen ist (Schlusszahlung). | Claudes Vorschlag |
| AZ-D3 | Einstieg nur über Kosten (Gewerk-Zeile), keine neue Zeile im Gewerk-Menü. | Claudes Vorschlag |
| AZ-D4 | Screens 61/62 und die geänderten 53/55 nach M10-D5 (Golden aus der App, ≤ 1,5 %). Nummern 59/60 sind für eigene Prüfpunkte reserviert. | wie M10 |
