## Umsetzung iOS

Gleiche Regeln wie Android (gemeinsame Entscheidungen: Projekt wird wie bisher mit den 11 Standard-Gewerken angelegt, die Antworten wirken erst bei „Zeitplan übernehmen“ in einer Transaktion; „Überspringen“ und „Zurück“ auf Frage 1 → Übersicht ohne Schreiben; feste Fragennummer; Frage 1–4 ohne Vorauswahl; Gründe „keine Erdarbeiten“, „Flachdach“, „nicht geplant“; Meldungen „Als optional markiert.“, „Fest eingeplant.“, „Optionale Gewerke festlegen können Bauherr und Bauleitung.“), dazu:

| # | Entscheidung |
|---|---|
| HF-I1 | Screens 65 und 66 sind M10-Screens (`hausFragen`, `zeitplanVorschau`). Nach „Anlegen“ (aus dem Profil wie aus dem Leerzustand) öffnet die App `m10(.hausFragen)` über der Übersicht; ein Ablauf (`HausFragenFlow`) hält Antworten und Seite, Screen 66 ist dessen zweite Ansicht. Fertig, „Überspringen“ und „Zurück“ auf Frage 1 setzen die Navigation auf die Übersicht zurück. |
| HF-I2 | Die Regeln stehen als reine Funktion `HausPlan.make` (Schedule/HausPlan.swift); Screen 66 zeigt genau den Plan, den `applyHausPlan` schreibt. Entfernte Gewerke werden Tombstones wie bei „Gewerk löschen“ und stehen unter „Gewerk hinzufügen“ wieder zur Wahl; neue Gewerke `t_<zufall>`. |
| HF-I3 | „Weiter“ ohne Antwort ist gesperrt und mit 40 % Deckkraft gezeichnet (der Prototyp zeigt nur den beantworteten Zustand). |
| HF-I4 | Der Fragetitel bricht wie Chrome gierig um (`GreedyLabel`: „… einen / Keller?“). Seit 31.12.2026 (docs/ux-review-4-ios.md, „Ursache HF-I4“): die Zurück-Zeile ist die gemeinsame `BackBar` mit dem 12×20-Pfeil des Prototyps (`arrow: true`), die Zeilen von 65/66 stehen wie in den 3×-Vorlagen (`browserLineMetrics()`), die untere Leiste ist mit ihrer Linie 97 pt hoch. Vorher: 24-pt-Chevron und Zeilenbox auf CSS-Pixeln, Schrift rund 1 pt zu hoch. |
| HF-I5 | Optionale Gewerke: `Accepted.full["optional"]` fällt in `SnapshotAssembler.realPhase` aus Phase und Fortschritt heraus; `AppData` nimmt sie aus den Kosten-Eingaben (weder Liste noch Prognose, Ausgaben zählen weiter) und gibt sie dem Zeitplan als gestrichelten Rahmen (1,5 pt `muted`, Strich 3/3). Die Legende „Optional“ erscheint nur, wenn es eins gibt; Demo und Zeitplan-Golden bleiben unverändert. |
| HF-I6 | Gewerk-Menü: neue Zeile zwischen „Als Eigenleistung markieren“ und „Termine bearbeiten“; sie handelt nur live (`RootActions.setTradeOptional`), im Demo-Projekt ohne Wirkung und ohne Meldung, in Snapshots ohne Aktion. Die Prüfung der Rolle liest wie „Gewerk löschen“ die zwischengespeicherte Rolle. |
| HF-I7 | `basement` = „no“ nimmt in `ProjectChecklists.hidingBasementSealing` die Prüfung `shell/basementSealing` aus Abnahmen; die übrigen Rohbau-Prüfungen bleiben. |
| HF-I8 | Das neue Icon `ic_circle_dashed` (Android-Menü) erzeugt `gen-icons` auch für iOS; iOS nutzt es nicht, die Icon-Galerie zeigt es (Golden siehe Tests). |

### Golden-Abweichungen iOS (iPhone 15, iOS 26.2, Grenze 1,5 %)

| Screen | hell | dunkel | Bild |
|---|---|---|---|
| Fragen zum Bauvorhaben (65) | 0,49 % (vorher 1,24) | 0,50 % (vorher 1,17) | [HausFragen_ios.png](haus-fragen/HausFragen_ios.png) |
| Ihr Zeitplan (66) | 1,08 % (vorher 1,31) | 1,02 % (vorher 1,25) | [ZeitplanVorschau_ios.png](haus-fragen/ZeitplanVorschau_ios.png) |
| Gewerk-Menü (47) | 1,06 % | 0,97 % | [GewerkMenue_ios.png](haus-fragen/GewerkMenue_ios.png) |

Bilder: App hell, Vorlage hell, App dunkel, Vorlage dunkel. Zeitplan (3) unverändert 1,49 % / 1,48 % (Golden byte-gleich).

### Tests iOS

- `HausFragenTests` (14): Keller ja (Frage 2 entfällt), keine Erdarbeiten (Wegfall und Verschiebung), Erdarbeiten offen (optional), Flachdach/Dach offen, Photovoltaik ja/später/nein, Frage 5 (Einordnung, Außenanlagen nein/optional), Musterplan = Prototyp, Standard-Gewerke des Speichers, nur „Übernehmen“ schreibt, Übernehmen schreibt Gewerke/Phasen/optional/basement (Phase 1 von 10 bei 12 Gewerken, Erdarbeiten zurückholbar), optional gestrichelt und nicht in Kosten/Prognose (und „Fest einplanen“ zurück), ohne Keller keine Kellerabdichtung, Menü nur für Bauherr/Bauleitung, Demo weder geplant noch umgeschaltet.
- `AppAlertTests` mit den drei neuen Meldungen; `SyncSchemaTests` mit `trades.optional` und `projects.basement`.
- Snapshots (Goldens) hell/dunkel für Screens 65, 66 und Gewerk-Menü, M10-Designprüfung; Galerie-Seite Icons neu aufgenommen (neues `ic_circle_dashed`); `DebugScreensTests` zählt 29 M10-Zeilen.
