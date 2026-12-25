# UX-Review Gruppe C: Onboarding (Review-Punkte 35, 36, 38, 39, 40, 41)

Auftrag des Nutzers (24.12.2026): „Implement your findings.“ und (25.12.2026 09:01 Berlin): „Can you tackle the bigger changes today?“ Ergänzt [haus-fragen.md](haus-fragen.md). Gestapelt auf Paket 1 B (#104).

Plattform-Entscheidungen, Golden-Abweichungen und Tests: [Android (OB-A1 …)](ux-review-onboarding/android.md), [iOS (OB-I1 …)](ux-review-onboarding/ios.md).

## Entscheidungen

| # | Punkt | Entscheidung |
|---|---|---|
| OB-35a | 35 | Wiedereinstieg im Zeitplan: Karte oben im Zeitplan, Titel „Zeitplan an Ihr Haus anpassen“, Text „Ein paar Fragen zu Keller, Dach und Ausbau. Danach passt der Plan zu Ihrem Haus.“, Schaltfläche „Fragen beantworten“ (öffnet Frage 1), Textlink „Nicht mehr anzeigen“. Ohne eigenen Prototyp: aus bestehenden Komponenten gebaut (Karte, volle Schaltfläche, Textschaltfläche); keine Referenz, da im Demo-Projekt nicht sichtbar. Nur für Rolle Bauherr/Architekt (oder unbekannte Rolle), dieselbe Regel wie für die Kosten; ebenso die Profilzeile aus OB-35c. |
| OB-35b | 35 | Die Karte erscheint in jedem echten Projekt (auch bestehenden), bis die Fragen übernommen oder „Nicht mehr anzeigen“ gewählt wurde. Gespeichert lokal auf dem Gerät je Projekt-ID (kein Schemafeld). Im Demo-Projekt Musterweg 12 erscheint die Karte nicht (Demo-Zeitplan bleibt pixelgleich). |
| OB-35c | 35 | Zweiter Weg, bleibt immer: Zeile „Fragen zum Bauvorhaben“ im Profil im Bereich des Projekts. Schafft eine Plattform das nur durch eine Regel- oder Toleranzänderung, bleibt die Zeile dort weg und steht unter „Offene Entscheidungen“; die Zeitplan-Karte reicht dann als Weg zurück. |
| OB-35d | 35 | Wiederholtes Übernehmen in einem Projekt mit Daten löscht kein Gewerk mit Angeboten, Firma, Zahlungen/Abschlägen/Ausgaben, Dokumenten, Abnahmen/Mängeln oder Status erledigt. Solche Gewerke bleiben (Status und Daten unverändert) und tragen in „Ihr Zeitplan“ den Hinweis „bleibt, weil bereits Angebote vorliegen“ bzw. „… eine Firma beauftragt ist“, „… Zahlungen erfasst sind“, „… Dokumente vorliegen“, „… Abnahmen erfasst sind“, „… es erledigt ist“ (erster zutreffender Grund in dieser Reihenfolge: erledigt, Firma, Angebote, Zahlungen, Abnahmen, Dokumente). Gewerke ohne solche Daten werden wie beim ersten Mal angepasst. Gewerke, die der Nutzer selbst angelegt hat und die nicht zur Standardliste gehören, bleiben immer. |
| OB-35e | 35 | iOS: angefangene Antworten überleben das Schließen der App (wie Android `rememberSaveable`). |
| OB-36 | 36 | Neue letzte Frage „Wie weit sind Sie?“: Auswahl „Wir haben noch nicht begonnen“ (Standard) oder unter der Überschrift „Aktuell läuft:“ je Gewerk des entstehenden Plans eine Zeile (nur feste und optionale, in Planreihenfolge). Kein Untertitel; „Weiter“ auf Frage 5 und 6 immer aktiv. Zähler: N = 5 mit Keller, sonst 6. Beim Übernehmen bekommen alle Gewerke vor dem gewählten nur den Status erledigt (wie „Als erledigt markieren“, aber ohne Verschiebe-Dialog und ohne das Ende auf heute zu setzen: Termine und Fenster bleiben); das gewählte läuft (aktuelle Phase). Bereits erledigte Gewerke werden nie zurückgesetzt. Auch durch OB-35d geschützte Gewerke vor dem gewählten werden erledigt (nur der Status, ihre Daten bleiben). |
| OB-38 | 38 | „Ihr Zeitplan“: jede Zeile zeigt rechts neben dem Namen ihren Monatsbereich: „Mär – Apr 2027“, ein Monat „Mär 2027“, über den Jahreswechsel „Dez 2026 – Jan 2027“ (Monatskürzel wie im Zeitplan). Unter der Liste eine Zeile „Letztes Gewerk endet voraussichtlich Oktober 2027“ (Monat ausgeschrieben). Ohne lesbaren Baubeginn: statt Monaten die Dauer („1 Monat“, „2 Monate“) und darunter „Mit einem Baubeginn zeigen wir hier Monate statt Dauern.“ Das Wort „Einzug“ kommt nicht vor. |
| OB-39 | 39 | Zeilen in „Ihr Zeitplan“ sind antippbar: Auswahl (Sheet/Dialog) mit Titel = Gewerkname und „Fest einplanen“, „Optional“, „Nicht einplanen“, „Abbrechen“. Am Listenende „+ Gewerk“ → bestehende Vorschläge von „Gewerk hinzufügen“ (nur Gewerke, die nicht schon im Plan sind); ein so gewähltes Gewerk kommt fest an seine Standardstelle (sonst ans Ende, 1 Monat). Manuelle Wahl schlägt die Antwort: geht der Nutzer zurück und ändert Antworten, bleiben seine Wahlen für Gewerke, die im Plan noch vorkommen. Ein durch OB-35d geschütztes Gewerk zeigt die Auswahl nicht (nur den Hinweis). „Nicht einplanen“ verschiebt keine folgenden Gewerke; Zeilen unter „Nicht im Zeitplan“ sind ebenfalls antippbar, so lässt sich eine Wahl zurücknehmen. Eine Antwort wie „Nein, macht die Rohbaufirma mit“ rückt folgende Gewerke dagegen weiter nach vorn (haus-fragen.md). |
| OB-40 | 40 | Kosten: unter der Prognose eine Zeile „Optional, nicht eingerechnet: Photovoltaik ab 12.400 €, Küche“ – je optionales Gewerk Name, mit „ab <günstigstes Angebot>“ nur wenn ein Angebot existiert, mehrere mit „, “ getrennt, Betragsformat wie die Prognose. Ohne optionale Gewerke keine Zeile (Demo-Kosten bleiben pixelgleich). Prognosezahl unverändert. |
| OB-41a | 41 | Nach „Zeitplan übernehmen“ neuer Abschluss „Ihr Plan steht“ (Screen 67, Route `project/new/done`): Titel „Ihr Plan steht“, Text „Als Nächstes holen Sie Angebote für das erste offene Gewerk ein.“, Hauptaktion „Angebote für <erstes offenes Gewerk> einholen“ (öffnet dessen Gewerk-Seite), Nebenaktion „Zur Übersicht“. Erstes offenes Gewerk = aktuelle Phase aus OB-36, sonst das erste nicht erledigte feste Gewerk. Gibt es keins: Text „Alle Gewerke sind erledigt.“ und nur „Zur Übersicht“. |
| OB-41b | 41 | Hinweis in „Bauvorhaben anlegen“: „Sie legen das Bauvorhaben als Bauherr an. Danach passen Sie den Zeitplan an Ihr Haus an.“ (Einladen geht weiter über Profil, steht nicht mehr als nächster Schritt da). |

## Neue Screens

| Nr. | Screen | Prototypen | Referenz | Route |
|---|---|---|---|---|
| 67 | Ihr Plan steht | prototype/IosPlanSteht.dc.html, prototype/AndPlanSteht.dc.html | reference/{ios,android}/PlanSteht_{light,dark}.png | `project/new/done` |

Die neue Frage 6 nutzt das Layout von Screen 65 (eigene Varianten im Prototyp, kein eigener Screen-Eintrag). Meilenstein-Spalte `UX-C`; die Skripte (`scripts/lib/screens.mjs`, `scripts/lib/prototype.mjs`) zählen sie wie M10. Die Regel gilt auch für die neu gerenderten Vorlagen von 35, 65 und 66. Golden-Regel wie Screens 65/66: Golden aus der App, höchstens 1,5 % gegen die (neue) Vorlage.

## Nicht umgesetzt (offene Entscheidungen für den Nutzer)

- Punkt 37: „geplanter Einzug“ abfragen braucht ein neues gespeichertes Feld (Schema). Bauweise/Fertighaus soll die Gewerkliste ändern: fachliche Entscheidung.
- Prüfung der Standard-Gewerkliste (Innenputz, Außenputz/Fassade, Innentüren, Gerüst, Garage/Carport): fachliche Entscheidung.
