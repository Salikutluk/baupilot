# UX-Review Mängel und Abnahme – Android

Umsetzung von MA-22a … MA-21c aus [../ux-review-maengel.md](../ux-review-maengel.md) in der Android-App. Hier stehen nur die kleinen Entscheidungen der Umsetzung (MA-A…), die Golden-Abweichungen, was ausgelassen ist, und die Tests.

## Kleine Entscheidungen

| # | Entscheidung |
|---|---|
| MA-A1 | „Vorlage einfügen“ (MA-22a): Outlined-Button (kompakt, 48) über „Beschreibung“ in „Mangel erfassen“, nur in der laufenden App (`actions.live`). Die Wahl ist die vorhandene Listen-Auswahl (`ChoiceDialog`, Titel „Vorlage einfügen“): zuerst die Vorlagen des Gewerks (eigene nach `tradeId`, die des Prototyps nach ihrem Präfix „<Gewerk> · “), dann alle anderen; eigene jeweils vor denen des Prototyps (`app/TemplateOrder.kt`). Das Formular hat kein Titelfeld (der Titel kommt vom Prüfpunkt), also füllt die Vorlage nur die Beschreibung: leer → der Text, sonst in einer neuen Zeile angehängt. Kein neues Datenfeld. |
| MA-A2 | Karten-Aktionen (MA-22b): in einem echten Projekt trägt jede offene Karte „Erinnern“ und „Als behoben markieren“. Die Demo behält Zeile 15 unverändert (nur die überfällige Karte, „Behoben prüfen“), siehe offene Entscheidung 1. „Erinnern“ ist die vorhandene Aktion (`remindDefect`). Behobene Mängel stehen nicht auf der Tafel, haben also keine Aktionen. |
| MA-A3 | Bestätigung (MA-22c): M3-Dialog „Mangel als behoben markieren?“, darunter die Zeile „Behoben am“ (heute; tippen öffnet die Datumsauswahl aus UX-5), Buttons „Als behoben markieren“ und „Abbrechen“. Ein Tag nach heute wird abgelehnt („Bitte wählen Sie ein Datum bis heute.“, Muster von FieldRules). Gespeichert in das vorhandene Feld `defects.resolvedAt` (keine Schemaänderung): heute = der Zeitpunkt wie bisher, ein früherer Tag = 12:00 Europe/Berlin dieses Tages. Die Zeile ist kein Textfeld, weil Compose in Tests nie ruht, solange ein Textfeld in einem Dialogfenster steht. Der Dialog erscheint auch in der Demo der laufenden App (dort ist `RootActions` aktiv), nie in Snapshots. |
| MA-A4 | „Foto hinzufügen“ im Dialog: ausgelassen. Fotos hängen an Prüfschritten oder Mangel-Entwürfen (`PhotoOwner.Step`/`DefectDraft`); einen Besitzer „Behebung“ gibt es nicht. Siehe offene Entscheidung 3. |
| MA-A5 | Unterschrift Handwerker/Firma (MA-16a): in einem echten Projekt zeigt „Abnahme abschließen“ statt des Demo-Musters eine zweite Unterschriftsfläche „Handwerker · <Firma>“. Sie ist optional (die bestehende Bedingung bleibt: nur die Bauherr-Unterschrift ist Pflicht). Gespeichert als zweite Zeile in `signatures` mit `role = "craftsman"` (Spalte `role` ist schon `varchar(16)`, keine Schemaänderung); im PDF bekommt der Handwerker-Block dann Striche und Zeit (vorher nur Text, D18). Die Demo bleibt beim gezeichneten Muster. |
| MA-A6 | „Protokoll prüfen“ (MA-16b, Zeile 69, Route `inspection/{trade}/review`, `AppRoute.SignOffReview`): „Protokoll abschließen“ öffnet den Schritt; die Zeichnungen wandern über den Zustand der Shell mit (nicht gespeichert: nach einer Neuerstellung des Prozesses zeigt der Schritt „fehlt“ und „Verbindlich abschließen“ meldet die leere Unterschrift wie bisher). Inhalt: „Prüfpunkte“ (echtes Projekt „12 von 14 geprüft“, die Demo kennt keine Gesamtzahl und zeigt die erste Kachel „13 geprüft“; darunter „in Ordnung · Mängel“), „Offene Mängel (n)“ mit den Zeilen von „Abnahme abschließen“, „Unterschriften“ (Handwerker, Bauherr: „vorhanden“ grün / „fehlt“ rot). Unten „Verbindlich abschließen“ (filled) und „Zurück“ (outlined), je volle Breite, 48. |
| MA-A7 | „Verbindlich abschließen“ ist nie deaktiviert, weil „Protokoll abschließen“ es heute auch nie ist: ohne Bauherr-Unterschrift meldet es wie bisher die leere Unterschrift (Toast `EMPTY_SIGNATURE`) und bleibt auf dem Schritt. Nach dem Abschluss geht es vom Zustand der Unterschrift aus weiter wie bisher (Endpreis bzw. Ziel der Unterschrift). |
| MA-A8 | Kein neuer Rechtstext (MA-16c): nur Überschriften und Zustände. |
| MA-A9 | „Heute wichtig“ (MA-21a), nur echte Projekte: Karte ganz oben in „Übersicht“ (Fläche `surfaceContainer`, Titel 14 / 500 `primary`, je Eintrag eine 48 hohe Zeile), höchstens drei Einträge: überfällige Mängel (älteste Frist zuerst, „Mangel überfällig: <Titel>“, öffnet die Mängel-Ansicht), dann die fällige Abnahme („Abnahme fällig: <Gewerk>“, öffnet die Abnahme). „Fällig“ = eine Abnahme mit Status `today` (begonnen bzw. laut Zeitplan dran); es gibt kein eigenes Fälligkeitsdatum. Keine Einträge → keine Karte. |
| MA-A10 | „Abschlag fällig“: ausgelassen. Abschläge haben kein Fälligkeitsdatum (`payments`: Titel, Anteil/Betrag, `paidAt`); siehe offene Entscheidung 2. |
| MA-A11 | Badge (MA-21b), nur echte Projekte: `BaupilotNavigationBar` bekommt `badges` (Text und Accessibility-Label je Tab); Abnahmen = überfällige Mängel + fällige Abnahmen, ab 1, über 9 „9+“, Label „Abnahmen, <n> fällig“. Badge 16 hoch, `error`/`onError`, 11 / 500, an der oberen Ecke des Icons. Galerie: `GalleryBarsMore` zeigt die Leiste mit „9+“ (Golden neu). |

## Referenzen und Goldens

| Screen | hell | dunkel | Seite an Seite |
|---|---|---|---|
| ProtokollPruefen (69, neu) | 0,73 % | 0,72 % | [ProtokollPruefen_android.png](ProtokollPruefen_android.png) |

Prototypen `AndProtokollPruefen.dc.html` und `…Dark.dc.html`, Referenzen gerendert, App-Golden aufgenommen (≤ 1,5 %). `scripts/design-v1.sha256` neu geschrieben. Galerie: `GalleryBarsMore_light/dark` neu (Badge). Beim Aufnehmen umgeschrieben und zurückgesetzt: ProfilBearbeiten und GallerySettings (Avatar-Rendering, ohne Bezug).

Nicht geändert: AbnMaengel (Zeile 15). Mit den Aktionen auf allen drei Karten (Prototyp angepasst, Referenz neu gerendert) wich die App 1,65 % ab (Toleranz direkt 0,5 %): dieselben 1–2 px Versatz der Button-Texte, die bei einer Karte noch unter der Toleranz bleiben, zählen dreifach. Prototyp, Referenz und Demo bleiben deshalb wie bisher (offene Entscheidung 1). Mangel erfassen (Zeile 13) und Abnahme abschließen (Golden) sehen in der Demo gleich aus: der Button „Vorlage einfügen“ und die Handwerker-Fläche gibt es nur in der laufenden App bzw. im echten Projekt.

## Offene Entscheidungen

1. Zeile 15 „Offene Mängel“ in der Demo: Aktionen auf jeder Karte und „Als behoben markieren“ statt „Behoben prüfen“ brauchen eine Ausnahme wie Zeitplan/Gewerk (Liste `changed`, App-Golden gegen die neue Vorlage, ≤ 1,5 %). Bis dahin nur im echten Projekt.
2. „Abschlag fällig“ (MA-21a, Eintrag 3): braucht ein Fälligkeitsdatum je Abschlag (Schemaänderung `payments`).
3. „Foto hinzufügen“ beim Behoben-Markieren (MA-22c): braucht einen Foto-Besitzer für die Behebung (Schemaänderung oder neue Art in `photos`).
4. MA-21c: ob die Demo Karte und Badge zeigen soll (alle Tab-Goldens würden sich ändern).
5. MA-16c: Wortlaut eines rechtlichen Hinweises (keiner geschrieben).

## Tests

- `app/MaengelLogicTest`: Heute wichtig (Reihenfolge, höchstens drei, nichts → leer), Badge-Zahl, „9+“, Label; Vorlagen-Reihenfolge und Einfügen.
- `app/MaengelUiTest`: echtes Projekt mit einem überfälligen und einem späteren Mangel: Karte, Badge-Label, beide Karten mit Aktionen, Dialog (Titel, heute, Abbrechen, Bestätigen), danach keine Karte und kein Badge; Demo ohne Karte und Badge, nur die späte Karte mit Aktionen.
- `app/MaengelScreensTest`: „Protokoll prüfen“ (vorhanden/fehlt, Prüfpunkte, Mängel, Abschluss), „Vorlage einfügen“ füllt die Beschreibung.
- `capture/CaptureRepositoryTest`: `resolvedAt` mit früherem Tag und heute; Handwerker-Unterschrift als zweite `signatures`-Zeile mit eigenem Upsert.
- Angepasst: Abläufe mit „Protokoll abschließen“ tippen danach „Verbindlich abschließen“ (InspectionFlow, CaptureFlow – leere Unterschrift bleibt auf dem Schritt –, Costs, OwnProject – prüft dort auch vorhanden/fehlt und die Handwerker-Fläche –, M8Actions); „Als behoben markieren“ bestätigt jetzt im Dialog (M9Actions W4, M10OpenPoints); `ScreenCatalogTest` 34 neue Zeilen.
