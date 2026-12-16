# Endpreis bei der Abnahme · Kostenübersicht · Ausgaben

Wunsch des Nutzers (16.12.2026): Bei der finalen Abnahme eines Gewerks den tatsächlich bezahlten Endpreis eintragen, vorbefüllt aus dem Angebot (der Preis ändert sich oft während des Baus). Dazu eine Übersicht, wie viel schon bezahlt ist, und eigene Ausgaben mit Freitext (z. B. Einkäufe bei Bauhaus oder OBI).

## Neue Screens (Entwurf, Freigabe ausstehend)

| Nr. | Screen | Route | Inhalt |
|---|---|---|---|
| 53 | Kosten | `costs` | „Bisher bezahlt“ (groß), Balken bezahlt/erwartet, „Noch offen“, „Gesamt erwartet“, Hinweis Mehr-/Minderkosten gegenüber den Angeboten; Liste „Gewerke“ (Angebot, Endpreis, Δ-Badge oder „Offen“), Liste „Weitere Ausgaben“; Knopf „Ausgabe hinzufügen“. |
| 54 | Ausgabe hinzufügen | `costs/expense/new` | Was wurde gekauft? (Freitext, Pflicht), Wo? (Freitext, optional), Betrag (Pflicht), Datum (heute vorbefüllt), Gewerk (optional). Antippen einer Ausgabe in „Kosten“ öffnet denselben Screen zum Bearbeiten/Löschen. |
| 55 | Endpreis eintragen | `trade/{id}/final-price` | Sheet über „Abnahme & Unterschrift“ nach „Protokoll abschließen“. Feld „Endpreis (brutto)“, vorbefüllt mit dem beauftragten Angebot (sonst dem günstigsten mit Preis, sonst leer); Zeile „Vorbefüllt aus dem Auftrag: …“; Hinweis „N € mehr/weniger als im Angebot“, sobald abweichend. „Speichern und abschließen“ / „Später eintragen“. Aus „Kosten“ über die Gewerk-Zeile jederzeit wieder erreichbar. |

Einstieg: Übersicht bekommt eine Kachel „Kosten · N € bezahlt“ (iOS unter den Dokument-Kacheln, Android als Zeile in der Phasen-Karte). Das ändert die freigegebene Referenz „Übersicht“ (Nr. 2) und braucht deshalb die Freigabe des Nutzers.

## Rechenregeln

- Bezahlt = Summe der Endpreise + Summe der Ausgaben.
- Noch offen = Summe der beauftragten Angebote von Gewerken ohne Endpreis.
- Gesamt erwartet = Bezahlt + Noch offen.
- Mehr-/Minderkosten = Summe (Endpreis − Angebotspreis) über Gewerke mit beiden Werten.
- Beträge in Cent als Ganzzahl; Anzeige deutsch („176.348 €“ in Summen, „86,40 €“ bei Ausgaben und im Eingabefeld).

## Daten (Backend, Freigabe ausstehend)

- `trades`: neue Spalten `finalPriceCents` (Integer, optional) und `finalPriceAt` (ISO-Datum, optional). Am Gewerk statt an `inspections`, weil die Abnahmezeile erst mit der Unterschrift entsteht und der Preis auch später nachgetragen werden kann.
- Neue Tabelle `expenses`: `id`, `title`, `vendor`, `amountCents`, `date`, `tradeId` (optional), `createdBy`, plus die Standardspalten (`projectId`, `sortKey`, `stamps`, `deleted`), Zeilenrechte wie `defects`.
- Rechte: Endpreis und Ausgaben dürfen Bauherr und Bauleitung schreiben (wie Angebotspreise, I-D58); Handwerker sehen die Kosten nicht.
- Demo-Projekt: Fixture bekommt Endpreise für Erdarbeiten, Rohbau, Zimmerer, Dachdecker und drei Ausgaben (Werte wie im Prototyp).

## Bewusst nicht (später möglich)

- Abschlagszahlungen je Gewerk (Teilzahlungen vor der Abnahme). Bis dahin zählt ein Gewerk erst mit Endpreis als bezahlt.
- Foto des Kassenbons an der Ausgabe.
- Budget/Finanzierungsrahmen.
