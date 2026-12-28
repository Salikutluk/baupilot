# UX-Review Gruppe D: Zeitplan als Liste (Review-Punkt 13)

Auftrag des Nutzers (24.12.2026): „Implement your findings.“ und (25.12.2026 09:01 Berlin): „Can you tackle the bigger changes today?“ Gestapelt auf Gruppe C (Onboarding).

Befund: Der Zeitplan ist auf beiden Plattformen ein einziges, nicht antippbares Bild. Eine Gewerk-Seite erreicht man nur über Umwege (Übersicht, „Beauftragte Firmen“, Dokumente → Nach Gewerk); Screenreader bekommen ein Bild.

Plattform-Entscheidungen, Golden-Abweichungen und Tests: [Android (ZP-A1 …)](ux-review-zeitplan/android.md), [iOS (ZP-I1 …)](ux-review-zeitplan/ios.md).

## Entscheidungen

| # | Entscheidung |
|---|---|
| ZP-1 | Standardansicht des Zeitplans ist eine Liste aller Gewerke in Planreihenfolge (feste und optionale; Gewerke „Nicht im Zeitplan“ erscheinen nicht). Oben unter dem Titel ein Segment „Liste \| Balken“; „Liste“ ist vorgewählt. Die Wahl gilt für die laufende Sitzung (nicht gespeichert). |
| ZP-2 | Zeile: Statusmarke links (erledigt = Haken, läuft = gefüllter Punkt in Akzentfarbe, sonst leerer Kreis), Gewerkname, darunter Monatsbereich („Mär – Apr 2027“, Format wie OB-38; ohne Termine „Noch ohne Termin“) und Firma („Noch keine Firma“, wenn keine beauftragt; bei Eigenleistung „Eigenleistung“), rechts Status-Chip und Chevron. Tippen öffnet die Gewerk-Seite. |
| ZP-3 | Status-Chip, genau einer, Vorrang in dieser Reihenfolge: „Erledigt“, „Läuft“, „Optional“, „Eigenleistung“, „Geplant“. Farben nur aus bestehenden Tokens (z. B. die Chips der Übersicht/Abnahmen). Überfällige Gewerke (Ende vorbei, nicht erledigt) zeigen „Läuft“ wie im Balken. „Läuft“ ist ein umrandeter Chip, weil die getönte Zeile (ZP-4) dieselbe Farbe hat. |
| ZP-4 | Die aktuelle Phase (läuft) ist hervorgehoben: getönter Zeilenhintergrund wie die aktive Antwortkarte der Haus-Fragen. |
| ZP-5 | Trennlinie „Heute“ zwischen dem letzten Gewerk, das vor dem heutigen Monat endet, und dem ersten, das danach endet; nur wenn ein Baubeginn lesbar ist und heute im Planzeitraum liegt. Maßgeblich ist das letzte Gewerk in Planreihenfolge, das vor dem heutigen Monat endet; ist noch keins beendet, steht „Heute“ oben. |
| ZP-6 | „Balken“ zeigt den bisherigen Zeitplan unverändert unter dem Segment. „+“ (Gewerk hinzufügen) und „Beauftragte Firmen“ bleiben in beiden Ansichten an ihrer Stelle erreichbar. Die Re-Entry-Karte aus OB-35a steht in beiden Ansichten über dem Inhalt, ebenso die bestehende Karte „Jetzt Handwerker anfragen“ (zwischen Segment und Inhalt). |
| ZP-7 | Barrierefreiheit: jede Zeile ist ein Element mit Label „<Gewerk>, <Status>, <Monatsbereich>, <Firma>“ und Aktion „Öffnet die Gewerk-Seite“; „Heute“ ist eine Überschrift. Touch-Ziele ≥ 44 pt / 48 dp. |

## Screens und Referenzen

| Nr. | Screen | Referenz | Hinweis |
|---|---|---|---|
| 3 | Zeitplan (Liste, neu Standard) | reference/{ios,android}/Zeitplan_{light,dark}.png | **ersetzt**, Prototyp Ios/AndZeitplan.dc.html zeigt die Liste mit dem Demo-Projekt |
| 68 | Zeitplan · Balken | reference/{ios,android}/ZeitplanBalken_{light,dark}.png | neu: bisheriger Zeitplan + Segment, Prototypen Ios/AndZeitplanBalken.dc.html, Route `schedule?view=bars`, Meilenstein `UX-D` |

Golden-Regel: Zeitplan nutzt auf beiden Plattformen schon App-Goldens (Android GV-A7, iOS snapshot-goldens.md); auf Android seit 27.12.2026 auch Home, Profil, Dokumente, AbnGewerke und AbnMaengel (Entscheidung B, `docs/ux-review-2-navigation.md` NV-A8); neue Goldens höchstens 1,5 % gegen die neue Vorlage. Meilenstein `UX-D` zählt in den Skripten wie `UX-C`/M10.

Die Listenzeilen berechnen ihre Texte (Monatsbereich, Firma, Status); die renderVals-Prüfung (AC3, `scripts/lib/fixture-check.mjs`) nimmt dafür nur die Schlüssel `sub`, `label`, `status` der Zeitplan-Prototypen aus, Gewerknamen werden weiter geprüft.

## Nicht umgesetzt

- Nichts bekannt. Falls ein Status (z. B. Eigenleistung) in echten Projekten nicht lesbar ist, entfällt der Chip und steht hier.

## Präzisierungen nach der Umsetzung

- ZP-2: Auf iOS steht die Liste auf einer `surface`-Karte (Radius 16), wie die gruppierten iOS-Listen; Android ohne Karte. Die laufende Zeile trägt den Namen in 600.
- ZP-7: Wie die Zeile zu einem Element wird, wählt die Plattform (iOS `accessibilityRepresentation`, Android `mergeDescendants`).

## Zur Prüfung durch den Nutzer

- iOS: zehn neue Einträge in der Audit-Allowlist (`AccessibilityAuditUITests`, ZP-I10): Kontrast der Tab-Beschriftungen beim Öffnen des Zeitplans, weil die Listentexte durch die zu 95 % deckende Tab-Leiste scheinen. Nach dem Scrollen kein Befund. Ohne Token-Änderung nicht zu beheben.
