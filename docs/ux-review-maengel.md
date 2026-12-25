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
| MA-21c | Karte und Badge nur in echten Projekten; im Demo-Projekt nicht (die Tab-Leiste steht auf jedem Screen, sonst änderten sich alle Goldens). Ob das Demo beides zeigen soll, ist eine offene Entscheidung. |

## Screens und Referenzen

Sichtbar geändert im Demo: die Mangelkarten (MA-22b) und, falls im Demo erreichbar, das Mangel-Formular (MA-22a), die Abnahme-Unterschrift (MA-16a) und der neue Prüfschritt (MA-16b, neuer Screen 69 „Protokoll prüfen“, Meilenstein `UX-F`, Prototypen Ios/AndProtokollPruefen.dc.html). Regel wie bisher: Golden aus der App, höchstens 1,5 % gegen die neue Vorlage; Android-Zeilen 1–34 mit direktem Vergleich 0,5 % – schafft ein Screen das nicht, bleibt seine sichtbare Änderung weg und steht unter „Offene Entscheidungen“.

## Offene Entscheidungen

- MA-16c: Wortlaut zur Abnahme (rechtlich).
- MA-21c: Karte „Heute wichtig“ und Badge auch im Demo-Projekt zeigen?
- (weitere bei der Umsetzung)
