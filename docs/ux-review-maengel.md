# UX-Review Gruppe F: Mängel und Abnahme (Review-Punkte 22, 16, 21)

Auftrag des Nutzers (24.12.2026): „Implement your findings.“ und (25.12.2026 09:01 Berlin): „Can you tackle the bigger changes today?“ Gestapelt auf Gruppe E (Rückmeldungen und Zustände).

Plattform-Entscheidungen, Golden-Abweichungen und Tests: [Android (MA-A1 …)](ux-review-maengel/android.md), [iOS (MA-I1 …)](ux-review-maengel/ios.md).

## Entscheidungen

### Punkt 22 – Mängel erfassen und schließen

| # | Entscheidung |
|---|---|
| MA-22a | Mangel-Formular: Schaltfläche „Vorlage einfügen“ über dem Beschreibungsfeld. Sie öffnet die vorhandenen Vorlagen (zuerst die des Gewerks, dann alle). Gewählt: Titel und Beschreibung werden in leere Felder eingesetzt; steht schon Text in der Beschreibung, wird die Vorlage in einer neuen Zeile angehängt. Kein neues Datenfeld. |
| MA-22b | Jede offene Mangelkarte trägt dieselben zwei Aktionen „Erinnern“ und „Als behoben markieren“ (wie heute nur die überfällige Karte). Behobene Karten haben keine Aktionen. „Erinnern“ nutzt die bestehende Erinnern-Aktion. |
| MA-22c | „Als behoben markieren“ fragt nach: Titel „Mangel als behoben markieren?“, Feld „Behoben am“ (Standard heute, Datumspicker aus UX-5), Schaltflächen „Als behoben markieren“ und „Abbrechen“. Optional „Foto hinzufügen“, nur wenn die vorhandenen Felder ein Foto zum Schließen speichern können. Kann das Datum nicht gespeichert werden, entfällt das Feld und die Nachfrage bleibt als reine Bestätigung; der Rest steht unter „Offene Entscheidungen“. |

### Punkt 16 – Abnahme in echten Projekten

| # | Entscheidung |
|---|---|
| MA-16a | Unterschrift „Handwerker/Firma“ auch in echten Projekten (heute nur im Demo, `craftsmanSample`), wenn das bestehende Datenmodell sie speichern kann (wie das Demo). Sonst entfällt sie und steht unter „Offene Entscheidungen“. |
| MA-16b | Vor dem Abschluss ein Prüfschritt „Protokoll prüfen“: Prüfpunkte („12 von 14 geprüft“), offene Mängel (Anzahl und Liste), Unterschriften (Bauherr, Handwerker/Firma: vorhanden / fehlt), dann „Verbindlich abschließen“ und „Zurück“. „Protokoll abschließen“ öffnet diesen Schritt statt sofort abzuschließen. Die bestehenden Voraussetzungen für den Abschluss bleiben; „Verbindlich abschließen“ ist gesperrt, wo heute der Abschluss gesperrt ist. |
| MA-16c | Kein neuer Rechtstext zur Abnahme. Formulierung (z. B. Wirkung der Abnahme, Vorbehalte) ist eine offene Entscheidung des Nutzers. |

### Punkt 21 – Was heute wichtig ist

| # | Entscheidung |
|---|---|
| MA-21a | Übersicht: Karte „Heute wichtig“ ganz oben, höchstens drei Einträge in dieser Reihenfolge: überfällige Mängel (älteste zuerst, „Mangel überfällig: <Titel>“), fällige Abnahme der aktuellen Phase („Abnahme fällig: <Gewerk>“), fälliger Abschlag (unbezahlt, fällig in den nächsten 7 Tagen oder überfällig: „Abschlag fällig: <Gewerk> · <Betrag>“). Jeder Eintrag öffnet sein Ziel. Ohne Einträge keine Karte. |
| MA-21b | Abnahmen-Tab: Zahl-Badge mit überfälligen Mängeln + fälligen Abnahmen (ab 1; über 9 „9+“), Accessibility-Label „Abnahmen, <n> fällig“. |
| MA-21c | ~~Karte und Badge nur in echten Projekten.~~ Ersetzt durch Entscheidung B des Nutzers vom 27.12.2026: auch das Demo-Projekt zeigt Karte und Badge, siehe [ux-review-2-demo.md](ux-review-2-demo.md) DM-2 bis DM-4. |

## Screens und Referenzen

Sichtbar geändert im Demo: die Mangelkarten (MA-22b) und, falls im Demo erreichbar, das Mangel-Formular (MA-22a), die Abnahme-Unterschrift (MA-16a) und der neue Prüfschritt (MA-16b, neuer Screen 69 „Protokoll prüfen“, Meilenstein `UX-F`, Prototypen Ios/AndProtokollPruefen.dc.html). Regel wie bisher: Golden aus der App, höchstens 1,5 % gegen die neue Vorlage; Android-Zeilen 1–34 mit direktem Vergleich 0,5 % – schafft ein Screen das nicht, bleibt seine sichtbare Änderung weg und steht unter „Offene Entscheidungen“.

## Präzisierungen nach der Umsetzung

- MA-22a: Das Mangel-Formular hat kein Titelfeld; die Vorlage füllt nur die Beschreibung (leer → einsetzen, sonst neue Zeile).
- MA-22b: Seit Entscheidung B (27.12.2026) tragen auch in der Demo alle offenen Karten beide Aktionen, siehe [ux-review-2-demo.md](ux-review-2-demo.md) DM-1. Früherer Stand: In der Demo (Zeile 15, Abnahme-Mängel) blieben die Karten wie im Design-Canvas („Behoben prüfen“ nur an der überfälligen Karte). Die sichtbare Änderung bräuchte dort eine Golden-Ausnahme wie bei Zeitplan/Gewerk (direkter Vergleich ergab 1,65 % bei 0,5 % Grenze); siehe „Offene Entscheidungen“. In echten Projekten gelten MA-22b/c voll.
- MA-22c: „Foto hinzufügen“ entfällt; eine Behebung hat keinen Foto-Besitzer. *Überholt durch [ux-review-2-felder.md](ux-review-2-felder.md) FE-6 bis FE-8 (`defects.resolvedPhotoId`, 27.12.2026).* „Behoben am“ wird in `defects.resolvedAt` gespeichert (heute = genauer Zeitpunkt, früherer Tag = 12:00 Europe/Berlin); ein Tag nach heute wird mit „Bitte wählen Sie ein Datum bis heute.“ abgelehnt.
- MA-16a: Handwerker-Unterschrift als zweite Zeile in `signatures` mit `role = "craftsman"` (vorhandene Spalte, kein Schema).
- MA-16b: „Verbindlich abschließen“ ist nie deaktiviert; fehlt die Bauherren-Unterschrift, erscheint der heutige Hinweis und der Schritt bleibt offen.
- MA-21a: „Abnahme fällig“ = Abnahme mit Status `today` (es gibt kein eigenes Fälligkeitsdatum). „Abschlag fällig“ entfällt: Abschläge haben kein Fälligkeitsdatum. *Überholt durch [ux-review-2-felder.md](ux-review-2-felder.md) FE-4/FE-5 (`payments.dueDate`, 27.12.2026).*

- MA-16b: „Protokoll prüfen“ ist kein Link-Ziel (die Unterschriften liegen nur im Speicher der laufenden Sitzung); nach einem Neustart der App zeigt der Schritt „fehlt“ (Android) bzw. ist nicht direkt erreichbar (iOS).

## Offene Entscheidungen

- MA-16c: Wortlaut zur Abnahme (rechtlich).
- ~~MA-21c: Karte „Heute wichtig“ und Badge auch im Demo-Projekt zeigen?~~ Ja (Entscheidung B, 27.12.2026, [ux-review-2-demo.md](ux-review-2-demo.md)).
- ~~Zeile 15 (Abnahme-Mängel) in der Demo: Aktionen an jeder Karte nur mit einer Golden-Ausnahme wie bei Zeitplan/Gewerk.~~ Entschieden am 27.12.2026: Aktionen an jeder Karte, Android-Golden aus der App ≤ 1,5 % ([ux-review-2-demo.md](ux-review-2-demo.md) DM-1).
- ~~„Abschlag fällig“ in „Heute wichtig“: braucht ein Fälligkeitsdatum je Abschlag (Schemaänderung an `payments`).~~ Entschieden am 27.12.2026: [ux-review-2-felder.md](ux-review-2-felder.md) FE-5.
- ~~Foto zur Behebung: braucht eine Schemaänderung oder eine neue Besitzer-Art für `photos`.~~ Entschieden am 27.12.2026: [ux-review-2-felder.md](ux-review-2-felder.md) FE-6 bis FE-9 (Protokoll-PDF offen, FE-O1).
