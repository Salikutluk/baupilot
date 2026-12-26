# UX-Review Mängel und Abnahme – iOS

Umsetzung von MA-22a … MA-21c aus [../ux-review-maengel.md](../ux-review-maengel.md) in der iOS-App, mit den Entscheidungen von Android ([android.md](android.md)), wo sie passen. Hier stehen nur die kleinen Entscheidungen der Umsetzung (MA-I…), die Golden-Abweichungen, was ausgelassen ist, und die Tests.

## Kleine Entscheidungen

| # | Entscheidung |
|---|---|
| MA-I1 | „Vorlage einfügen“ (MA-22a): Akzent-Textknopf (Plus, 15 / 600, 44 hoch) über „Beschreibung“ in „Mangel erfassen“, nur in der laufenden App (`actions.live`). Die Wahl ist ein System-`Menu` mit den Vorlagentiteln in der Reihenfolge von Android MA-A1 (`TemplateOrder`): zuerst die des Gewerks (eigene nach `tradeId`, die des Prototyps nach „<Gewerk> · “), dann alle anderen, eigene jeweils zuerst. Die Vorlage füllt nur die Beschreibung: leer → der Text, sonst in einer neuen Zeile. `templates(projectId:)` liefert dafür auch die vorhandene Spalte `tradeId`; kein neues Datenfeld. |
| MA-I2 | Karten-Aktionen (MA-22b): in einem echten Projekt trägt jede offene Karte „Erinnern“ und „Als behoben markieren“ (`defectsBoardModel(real:)`). Die Demo behält Zeile 15 unverändert (nur die überfällige Karte), wie Android MA-A2. |
| MA-I3 | Bestätigung (MA-22c): Sheet (mittlere Höhe) „Mangel als behoben markieren?“ mit dem Titel des Mangels, der Zeile „Behoben am“ (heute; tippen öffnet die Datumsauswahl aus UX-5, `DateEntryButton`), „Als behoben markieren“ (gefüllt) und „Abbrechen“. Ein Tag nach heute (Europe/Berlin) wird unter der Zeile abgelehnt: „Bitte wählen Sie ein Datum bis heute.“ Gespeichert in `defects.resolvedAt`: heute = der Zeitpunkt wie bisher, ein früherer Tag = 12:00 Europe/Berlin (`DefectResolve`). Das Sheet erscheint auch in der Demo der laufenden App, nie in Snapshots. |
| MA-I4 | Foto bei der Behebung: ausgelassen, wie Android MA-A4 (kein Foto-Besitzer „Behebung“). |
| MA-I5 | Unterschrift Handwerker (MA-16a): im echten Projekt steht neben „Bauherr“ eine zweite, optionale Fläche (`SignatureCard .pending`, Überschrift „Handwerker“, darunter die Firma bzw. „Nicht benannt“). Pflicht bleibt nur die Bauherr-Unterschrift. Mit Strichen schreibt `saveSignOff` eine zweite Zeile in `signatures` mit `role = "craftsman"` (gleicher `signedAt`), sonst keine; im PDF bekommt der Handwerker-Block dann Striche und Zeit. Die Demo bleibt beim gezeichneten Muster. |
| MA-I6 | „Protokoll prüfen“ (MA-16b, Zeile 69, `AppRoute.signOffReview`): „Protokoll abschließen“ öffnet den Schritt über „Abnahme abschließen“; die Striche beider Flächen liegen im Zustand der Shell (nicht gespeichert). Inhalt wie Android MA-A6: „Prüfpunkte“ (echtes Projekt „12 von 14 geprüft“, Demo „13 geprüft“; darunter „in Ordnung · Mängel“), „Offene Mängel (n)“ mit den Zeilen von „Abnahme abschließen“, „Unterschriften“ (Handwerker, Bauherr: „vorhanden“ grün / „fehlt“ rot). Unten „Verbindlich abschließen“ (gefüllt) und „Zurück“ (Chip), je 50 hoch. Ohne Route-Text (`RouteParser`): der Schritt hängt an den Strichen und ist kein Link-Ziel. |
| MA-I7 | „Verbindlich abschließen“ ist nie deaktiviert: ohne Bauherr-Unterschrift kommt die bisherige Meldung „Bitte zuerst unterschreiben.“ und der Schritt bleibt offen. Nach dem Abschluss verlässt die App den Schritt und geht weiter wie bisher (Endpreis bzw. Ziel der Unterschrift); `finalPriceBase`/`closeFinalPrice` sehen dadurch unverändert „Abnahme abschließen“ unter sich. „Zurück“ führt zu „Abnahme abschließen“ mit den Strichen. |
| MA-I8 | Kein neuer Rechtstext (MA-16c): nur Überschriften und Zustände. |
| MA-I9 | „Heute wichtig“ (MA-21a), nur echte Projekte: Abschnitt unter der Kopfzeile von „Übersicht“ (13 / 600 `muted`, darunter eine r14-`surface`-Karte, je Eintrag eine Zeile ≥ 48 mit 8-pt-Punkt `err`, 15 / 600, Chevron), höchstens drei: überfällige Mängel (älteste Frist zuerst, „Mangel überfällig: <Titel>“, öffnet die Mängel-Ansicht), dann die fällige Abnahme („Abnahme fällig: <Gewerk>“, öffnet die Abnahme). „Fällig“ = Status `today`. Keine Einträge → kein Abschnitt. „Abschlag fällig“ ausgelassen (kein Fälligkeitsdatum), wie Android MA-A10. |
| MA-I10 | Badge (MA-21b), nur echte Projekte: `TabBar` bekommt `badges` (Text und Bedienhilfe-Label je Tab). Abnahmen = überfällige Mängel + fällige Abnahmen, ab 1, über 9 „9+“, Label „Abnahmen, <n> fällig“. Pille 18 hoch, `danger`/`onAccent`, 11 / 700, an der oberen rechten Ecke des Icons. Galerie: „TabBar · inspections selected · badge 9+“ in GalleryBars (statt der Leiste ohne Badge, damit die Seite einen Bildschirm hoch bleibt; Golden neu). |

## Referenzen und Goldens

| Screen | hell | dunkel | Seite an Seite |
|---|---|---|---|
| ProtokollPruefen (69, neu) | 0,96 % | 0,86 % | [ProtokollPruefen_ios.png](ProtokollPruefen_ios.png) |

Prototypen `IosProtokollPruefen.dc.html` und `…Dark.dc.html` (Aufbau von IosAbnSignatur, Farben wie dort), Referenzen gerendert, App-Golden aufgenommen (≤ 1,5 %, `ProtocolReviewSnapshotTests`, DebugScreens.extra „ProtokollPruefen“). `scripts/design-v1.sha256` neu geschrieben. Galerie: `GalleryBars_light/dark` neu (Badge).

Nicht geändert: AbnMaengel (Zeile 15), Mangel erfassen (Zeile 13) und Abnahme abschließen (Zeile 14) sehen in der Demo gleich aus; „Vorlage einfügen“, die Handwerker-Fläche, „Heute wichtig“ und das Badge gibt es nur in der laufenden App bzw. im echten Projekt.

`DebugScreensTests` zählt wie Android alle „UX-*“-Zeilen (67 ff.) zu den neuen Screens. Zeile 68 (ZeitplanBalken) kommt erst mit dem iOS-Zweig von Gruppe D; bis zu dessen Merge fehlt ihre Referenz auf diesem Zweig.

## Tests

- `BaupilotTests/Maengel/MaengelLogicTests`: Reihenfolge und Grenze von „Heute wichtig“, Badge-Zahl, „9+“, Label; Vorlagen-Reihenfolge und Einfügen; „Behoben am“ (heute, früherer Tag 12:00 Berlin, morgen abgelehnt); „Protokoll prüfen“ in Demo und echtem Projekt; Handwerker-Striche im Protokoll.
- `CaptureRepositoryTests`: `resolvedAt` mit gewähltem Tag; zweite Unterschriftszeile `craftsman` (leer → keine).
- `AppShellActionTests.testSignOffFromTheReviewLeavesTheReview`: nach dem Abschluss verlässt die App „Protokoll prüfen“, bei Ablehnung bleibt der Schritt.
- `ProtocolReviewSnapshotTests`: Golden hell/dunkel und ≤ 1,5 % gegen die Referenz.
- `MaengelUITests`: Accessibility-Audit von Screen 69 hell und dunkel (er steht nicht in der Liste der 34).
- UI: `OwnProjectUITests.testHeuteWichtigBadgeTemplateAndResolve` (Vorlage, Badge „Abnahmen, 1 fällig“, „Heute wichtig“ öffnet die Abnahme, Karten-Aktion mit Bestätigung); `testATradeIsInspectedAndSignedOff` mit Handwerker-Unterschrift und „Protokoll prüfen“; `InspectionFlowUITests`, `CostsUITests`, `M8ActionsUITests` (Meldung auf „Protokoll prüfen“) und `M9ActionsUITests` (W4 mit Bestätigung) gehen über die neuen Schritte.

## Lauf (CI-artig, ohne `Local.xcconfig`)

Unit 1076 Tests, 2 Fehler: `DebugScreensTests.testHas34NamesInScreensMdOrder` (Referenz ZeitplanBalken, Zeile 68, kommt mit Gruppe D) und `GalleryLayoutTests` (GalleryBars 912 pt hoch; behoben, indem das Badge in die zweite Leiste wanderte, danach grün). UI 146 Tests, 12 Fehler, alle „Audit failed to complete in time“ (-56): Audit MaRaum hell, Home dunkel; LargeText AbnElemente, ElVerteiler, EsEbenheit, EsUebersicht, FlBad, Gewerk, Zimmerer. Einzeln wiederholt: alle grün.
