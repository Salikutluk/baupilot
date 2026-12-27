# UX-Review Gruppe G: Rollen und E-Mails (Review-Punkte 24, 23)

Auftrag des Nutzers (24.12.2026): „Implement your findings.“ und (25.12.2026 09:01 Berlin): „Can you tackle the bigger changes today?“ Gestapelt auf Gruppe F (Mängel und Abnahme).

Plattform-Entscheidungen, Golden-Abweichungen und Tests: [Android (RO-A1 …)](ux-review-rollen/android.md), [iOS (RO-I1 …)](ux-review-rollen/ios.md).

## Entscheidungen

### Punkt 24 – Nur zeigen, was die Rolle darf

Heute sieht jede Rolle alle Bedienelemente; erst der Tipp meldet „… können Bauherr und Bauleitung.“ (Alert bzw. Hinweis). Künftig:

| # | Entscheidung |
|---|---|
| RO-24a | Gilt nur in echten Projekten mit bekannter Rolle (`cachedUser().role`). Ist die Rolle unbekannt, bleibt alles wie heute. Die Demo (Bauherr) ändert sich nicht. Die bestehenden Prüfungen in `RootActions` bleiben als letzte Sicherung. |
| RO-24b | Schaltflächen auf einem Screen, deren Aktion die Rolle nicht darf (Gewerk hinzufügen, Gewerk ändern, Gewerk löschen, Optional-Schalter, Kosten ändern, Abschlag, Budget, Angebot mit Preis): deaktiviert, darunter eine stille Zeile mit dem heutigen Text, z. B. „Optionale Gewerke festlegen können Bauherr und Bauleitung.“ Stehen mehrere gesperrte Elemente in einem Abschnitt, erscheint die Zeile einmal am Abschnittsende. Kein Alert mehr bei diesen Elementen. |
| RO-24c | Einträge in Menüs (⋯, Kontextmenü, Wischaktionen), die die Rolle nicht darf: ausgeblendet. Bleibt ein Menü leer, entfällt sein Auslöser. |
| RO-24d | „Beteiligte einladen“ für alle, die das Bauvorhaben nicht angelegt haben: ausgeblendet; an seiner Stelle die stille Zeile „Einladen kann nur, wer das Bauvorhaben angelegt hat.“ |
| RO-24e | Vorhandene Texte werden wörtlich übernommen (`AppAlerts` / `RootActions`-Konstanten); neue Texte nur in RO-24f. |
| RO-24f | Beteiligte einladen: unter der Rollen-Auswahl eine Zeile zur gewählten Rolle, wechselt mit der Auswahl: Bauherr → „Plant mit Ihnen Gewerke, Kosten und Budget.“ · Bauleitung → „Plant Gewerke und Termine, trägt Kosten und Angebote ein.“ · Handwerker → „Sieht Zeitplan, Dokumente und Mängel, aber keine Kosten.“ |

### Punkt 23 – Vorschau, bevor eine E-Mail in Ihrem Namen rausgeht

Heute schreibt die App bei „Erinnern“ (Mangel), „Erinnern“ (Angebot) und „Beauftragen“ sofort eine `outgoing`-Zeile; die Funktion `firm-mail` setzt den Text selbst (`composeMail`, Arten `defect-reminder`, `offer-reminder`, `award`). Ein eigener Text ist im Backend nicht vorgesehen.

| # | Entscheidung |
|---|---|
| MA-23a | Überall dort, wo heute eine `outgoing`-Zeile entsteht, und nur dort, erscheint vorher die Vorschau (neuer Screen 70 „E-Mail-Vorschau“, Blatt): „An“ (Firmenname und Adresse), „Betreff“, „Text“, Schaltflächen „Senden“ und „Abbrechen“. Erst „Senden“ schreibt die Zeile. „Abbrechen“ schreibt nichts. |
| MA-23b | Der Text ist schreibgeschützt: das Backend übernimmt keinen eigenen Text, und eine neue Spalte wäre eine Schemaänderung (siehe „Offene Entscheidungen“). Unter dem Text die stille Zeile „Baupilot sendet diesen Text in Ihrem Namen an die Firma.“ |
| MA-23c | Betreff und Text erzeugt die App mit derselben Vorlage wie `composeMail` (Anrede, Adresse in Klammern, Frist bzw. Preis nur, wenn vorhanden, Gruß „Mit freundlichen Grüßen / Ihr Bauherr über Baupilot“). Jede Plattform hat einen Test, der für die drei Arten genau die Texte erwartet, die `backend/appwrite/test/firm-mail.test.mjs` mit denselben Daten erzeugt. Ändert sich `composeMail`, schlägt dieser Test fehl. |
| MA-23d | Hat die Firma keine E-Mail-Adresse, bleibt das heutige Verhalten (keine Vorschau, dieselbe Meldung wie heute). |
| MA-23e | Mehrere Erinnerungen an einem Screen (z. B. „Alle erinnern“, falls vorhanden): eine Vorschau je E-Mail nacheinander, keine Sammelvorschau. |

## Screens und Referenzen

| Nr. | Screen | Änderung |
|---|---|---|
| 35+ | Beteiligte einladen (MitgliedEinladen) | Rollen-Zeile (RO-24f): Prototyp, Referenzen und Golden neu, höchstens 1,5 % gegen die neue Vorlage. |
| 70 | E-Mail-Vorschau (neu, UX-G) | Prototyp, Referenzen und Golden neu; Standardzustand: Mangel-Erinnerung an „Fensterbau Weber GmbH“ aus den Fixtures. |

RO-24b–d ändern die Standardzustände nicht (Demo = Bauherr); sie werden in Galerie-Snapshots (gesperrte Schaltfläche mit Zeile) und UI-Tests mit Rolle Handwerker geprüft.

## Präzisierungen nach der Umsetzung

- RO-24a: Gesperrt wird nur für die Rolle Handwerker; Bauherr und Bauleitung dürfen alle genannten Aktionen.
- RO-24b: Kosten ändern, Abschlag und Budget sind für Handwerker schon heute nicht erreichbar (Kosten-Tab ausgeblendet); dort ändert sich nichts. Beim Angebot mit Preis steht nur der zweite Satz der heutigen Meldung („Angebote mit Preis eintragen können Bauherr und Bauleitung.“), weil „Das Dokument ist zugeordnet.“ erst nach dem Speichern stimmt.
- RO-24d: „Angelegt hat“ = Mitglied mit der Team-Rolle `owner`. Die Liste der Beteiligten bleibt sichtbar; nur Formular und „Senden“ weichen der Zeile. Solange die eigene Mitgliedschaft nicht geladen ist, bleibt das Formular wie heute.
- MA-23a: Beim Beauftragen kommt zuerst die bestehende Bestätigung, dann die Vorschau; beauftragt wird erst bei „Senden“. Ohne E-Mail-Adresse der Firma wird wie heute nach der Bestätigung beauftragt, ohne Vorschau.
- RO-24f: Stille Zeilen 13/18 (Schriftgröße/Zeilenhöhe), gedämpft. iOS: Die Rollen-Zeile steht nur im laufenden Formular, nicht im Standardzustand von „Beteiligte einladen“; mit ihr läge das iOS-Golden bei 1,82 % über dem akzeptierten Wert 1,8 % (siehe „Offene Entscheidungen“). Android zeigt sie auch im Standardzustand (1,00 / 0,98 %).
- MA-23a: Die geöffnete Vorschau muss einen Neustart der App nicht überstehen (iOS: Sitzungszustand; Android speichert die Route).

## Offene Entscheidungen

- Eigener E-Mail-Text: braucht eine Spalte `outgoing.content` (Schemaänderung) und eine Änderung in `firm-mail`. Nicht gebaut.
- Wortlaut der drei Rollen-Zeilen (RO-24f) ist Fachinhalt: bitte bestätigen oder ändern.
- ~~Bleibt „Firma hinzufügen“ im ⋯-Menü des Gewerks für Handwerker?~~ Nein (Entscheidung G, 27.12.2026): für Handwerker entfallen Eintrag und ⋯-Auslöser, siehe [ux-review-2-demo.md](ux-review-2-demo.md) DM-6.
- Beauftragen: Soll die Vorschau die Bestätigung ersetzen statt ihr zu folgen?
- ~~iOS „Beteiligte einladen“ mit Rollen-Zeile im Standardzustand: braucht `acceptedAbove` 1,9 % statt 1,8 %?~~ Ja (Entscheidung F, 27.12.2026): 1,9 % nur für diesen Screen, Rollen-Zeile im Standardzustand, siehe [ux-review-2-demo.md](ux-review-2-demo.md) DM-7.
