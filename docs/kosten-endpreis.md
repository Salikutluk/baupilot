# Endpreis bei der Abnahme · Kostenübersicht · Ausgaben

Wunsch des Nutzers (16.12.2026, Entwurf freigegeben 19:27 UTC mit zwei Ergänzungen: Prognose aus günstigsten und vergebenen Angeboten, verfügbares Budget aus Eigenkapital und Finanzierung): Bei der finalen Abnahme eines Gewerks den tatsächlich bezahlten Endpreis eintragen, vorbefüllt aus dem Angebot (der Preis ändert sich oft während des Baus). Dazu eine Übersicht, wie viel schon bezahlt ist, und eigene Ausgaben mit Freitext (z. B. Einkäufe bei Bauhaus oder OBI).

## Neue Screens (Entwurf, Freigabe ausstehend)

| Nr. | Screen | Route | Inhalt |
|---|---|---|---|
| 53 | Kosten | `costs` | Karte „Budget“ (Summe, Quellen, „Bearbeiten“), gestapelter Balken und Zeilen Bezahlt / Beauftragt, noch offen / Günstigste Angebote, „Prognose gesamt“, „Puffer“ (grün, rot wenn negativ); Hinweis Gewerke ohne Angebot und Mehr-/Minderkosten; Liste „Gewerke“ (Endpreis mit Δ-Badge, „Offen“, „Prognose“, „Fehlt“), Liste „Weitere Ausgaben“; Knopf „Ausgabe hinzufügen“. |
| 54 | Ausgabe hinzufügen | `costs/expense/new` | Was wurde gekauft? (Freitext, Pflicht), Wo? (Freitext, optional), Betrag (Pflicht), Datum (heute vorbefüllt), Gewerk (optional). Antippen einer Ausgabe in „Kosten“ öffnet denselben Screen zum Bearbeiten/Löschen. |
| 55 | Endpreis eintragen | `trade/{id}/final-price` | Sheet über „Abnahme & Unterschrift“ nach „Protokoll abschließen“. Feld „Endpreis (brutto)“, vorbefüllt mit dem beauftragten Angebot (sonst dem günstigsten mit Preis, sonst leer); Zeile „Vorbefüllt aus dem Auftrag: …“; Hinweis „N € mehr/weniger als im Angebot“, sobald abweichend. „Speichern und abschließen“ / „Später eintragen“. Aus „Kosten“ über die Gewerk-Zeile jederzeit wieder erreichbar. |
| 56 | Budget | `costs/budget` | Eigenkapital, Finanzierung (Bank), Weitere Mittel (optional), Zeile „Gesamt verfügbar“; Hinweis „Budget und Kosten sehen nur Bauherr und Bauleitung.“ Ohne Budget zeigt die Karte „Budget eintragen“ statt Summe und Puffer. |

Einstieg: Übersicht bekommt eine Kachel „Kosten · N € bezahlt“ (iOS unter den Dokument-Kacheln, Android als Zeile in der Phasen-Karte). Das ändert die freigegebene Referenz „Übersicht“ (Nr. 2) und braucht deshalb die Freigabe des Nutzers.

## Rechenregeln

- Bezahlt = Summe der Endpreise + Summe der Ausgaben.
- Noch offen = Summe der beauftragten Angebote von Gewerken ohne Endpreis.
- Günstigste Angebote = je Gewerk ohne Endpreis und ohne Auftrag das günstigste Angebot mit Preis.
- Prognose gesamt = Bezahlt + Noch offen + Günstigste Angebote. Gewerke ohne Angebot zählen nicht und werden im Hinweis genannt.
- Budget = Eigenkapital + Finanzierung + weitere Mittel; Puffer = Budget − Prognose.
- Mehr-/Minderkosten = Summe (Endpreis − Angebotspreis) über Gewerke mit beiden Werten.
- Beträge in Cent als Ganzzahl; Anzeige deutsch („176.348 €“ in Summen, „86,40 €“ bei Ausgaben und im Eingabefeld).

## Daten (Backend, Freigabe ausstehend)

- `trades`: neue Spalten `finalPriceCents` (Integer, optional) und `finalPriceAt` (ISO-Datum, optional). Am Gewerk statt an `inspections`, weil die Abnahmezeile erst mit der Unterschrift entsteht und der Preis auch später nachgetragen werden kann.
- Neue Tabelle `budget` (eine Zeile je Projekt, id `budget`): `ownCents`, `loanCents`, `otherCents`; nur Bauherr und Bauleitung lesen und schreiben.
- Neue Tabelle `expenses`: `id`, `title`, `vendor`, `amountCents`, `date`, `tradeId` (optional), `createdBy`, plus die Standardspalten (`projectId`, `sortKey`, `stamps`, `deleted`), Zeilenrechte wie `defects`.
- Rechte: Endpreis und Ausgaben dürfen Bauherr und Bauleitung schreiben (wie Angebotspreise, I-D58); Handwerker sehen die Kosten nicht.
- Demo-Projekt: Fixture bekommt Endpreise für Erdarbeiten, Rohbau, Zimmerer, Dachdecker und drei Ausgaben (Werte wie im Prototyp).

## Bewusst nicht (später möglich)

- Abschlagszahlungen je Gewerk (Teilzahlungen vor der Abnahme). Bis dahin zählt ein Gewerk erst mit Endpreis als bezahlt.
- Foto des Kassenbons an der Ausgabe.

## Entscheidungen

| # | Entscheidung | Quelle |
|---|---|---|
| KO-D1 | Entwurf (Screens 53–56, Einstieg auf der Übersicht) freigegeben, ergänzt um Prognose und Budget. | Nutzer, 16.12.2026 19:27 UTC („looks great“) |
| KO-D2 | Die Referenzen der Übersicht (`Home_{light,dark}.png`, beide Plattformen) bleiben unverändert, wie bei A-P1 (Profil). Der Einstieg „Kosten“ erscheint nur mit `RootActions` (laufende App, auch im Demo-Projekt), nicht im Snapshot mit `AppActions.None`/`NoAppActions`. Der Prototyp zeigt ihn. | Claudes Entscheidung (klein, umkehrbar) |
| KO-D3 | Screens 53–56 folgen M10-D5: Golden aus der App, ≤ 1,5 % gegen die Vorlage, Seite-an-Seite-Bild. | wie M10 |
| KO-D4 | Endpreis am Gewerk (`trades.finalPriceCents`), nicht an `inspections`; Budget und Ausgaben in eigenen Tabellen, die nur Bauherr und Bauleitung lesen. | Claudes Entscheidung |
