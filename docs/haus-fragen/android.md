## Umsetzung Android (kleine Entscheidungen)

| # | Entscheidung |
|---|---|
| HF-A1 | Das Anlegen bleibt wie bisher (11 Standard-Gewerke). Nach Erfolg öffnen beide Einstiege („Bauvorhaben wechseln → Neues Bauvorhaben“ und der Leerzustand) Screen 65 statt der Übersicht. |
| HF-A2 | Die Antworten wirken erst bei „Zeitplan übernehmen“, in einer Transaktion: wegfallende Gewerke werden Tombstones (über „Gewerk hinzufügen“ mit allen Daten zurückholbar), neue sind `t_<zufall>`, dazu `optional`, Zeitfenster, Phasen 1…n und `projects.basement`; nur geänderte Datensätze werden geschrieben. Danach Übersicht. |
| HF-A3 | Screen 65 und 66 sind zwei Routen (`project/new/questions`, `project/new/plan`); die Frage ist Zustand von 65, die Antworten liegen über beiden Routen. „Zurück“ auf 66 führt zur letzten gestellten Frage, die Antworten bleiben; Systemzurück wirkt wie „Zurück“. |
| HF-A4 | Die Fragennummer ist fest („Frage 3 von 5“ nach „Ja, mit Keller“, Frage 2 entfällt dann, „Zurück“ springt darüber; seit UX-31 „Frage 2 von 4“, siehe [UX-Review](../ux-review-fixes/android.md)). „Zurück“ auf Frage 1 und „Überspringen“ gehen ohne Schreiben zur Übersicht (Standard-Zeitplan, `basement` bleibt leer). |
| HF-A5 | Fragen 1–4 ohne Vorauswahl, „Weiter“ bleibt ohne Aktion bis zur Antwort; Frage 5 steht auf Außenanlagen Ja, sonst Nein. Snapshot 65 = renderVals (Frage 1, „Nein, auf Bodenplatte“); Snapshot 66 = Plan aus Nein · Nein · Steildach · Vielleicht später · Bodenleger optional, das ergibt genau die Zeilen des Prototyps. |
| HF-A6 | Fallen Erdarbeiten oder Zimmerer weg, rücken alle späteren Gewerke um deren Dauer nach vorn; Monate auf zwei Nachkommastellen, nie vor den Baubeginn. Außenanlagen „Nein“ fällt ohne Verschiebung weg. Gründe auf Screen 66: „keine Erdarbeiten“, „Flachdach“, „nicht geplant“. |
| HF-A7 | Neue Gewerke dauern einen Monat ab dem Ende ihres Vorgängers und stehen direkt dahinter; Bodenleger und Küche beide ab Ende Maler, in dieser Reihenfolge. Sie schieben nichts. |
| HF-A8 | Untertitel von 66: „N Gewerke · davon k optional“, ohne optionales Gewerk nur „N Gewerke“. „Nicht im Zeitplan“ entfällt, wenn nichts wegfällt. |
| HF-A9 | Gewerk-Menü: dritte Zeile „Als optional markieren“ bzw. „Fest einplanen“ mit dem neuen Icon `ic_circle_dashed` (`scripts/icons.json`, AndGewerkMenue:36). Sie handelt nur in einem echten Projekt über `RootActions` (Demo, Snapshots, Galerie: ohne Aktion), nur für Bauherr und Bauleitung, sonst „Optionale Gewerke festlegen können Bauherr und Bauleitung.“. Meldungen „Als optional markiert.“ / „Fest eingeplant.“. |
| HF-A10 | Zeitplan: ein optionales Gewerk ist ein gestrichelter Umriss 1,5 `muted` ohne Füllung (Striche 3 × Breite), die Legende „Optional“ steht nur da, wenn es eins gibt; Demo und Zeitplan-Golden bleiben unverändert. Die Quellzeilen der Zeitplan-Icons in `scripts/icons.json` rücken um 5 Zeilen. |
| HF-A11 | Optionale Gewerke zählen nicht in „Phase n von N“ und Fortschritt; in Kosten fehlen sie in Übersicht und Prognose ganz (Ausgaben mit diesem Gewerk bleiben unter „Bezahlt“). Angebote, Anfragen, Dokumente und Abnahmen bleiben unverändert; „Phase n · Name“ im Gewerk bleibt die Position im Zeitplan. |
| HF-A12 | `projects.basement` „no“ blendet den Rohbau-Prüfpunkt Kellerabdichtung (`shell/basementSealing`) aus; „yes“, „open“ und leer zeigen ihn. |
| HF-A13 | Sync: `trades.optional` (Bool) und `projects.basement` (Text 8) sind `extraFields`, nicht im Fixture; das Demo-Projekt bleibt unverändert. |
| HF-A14 | Test-App: `TestBaupilotApplication` kann eine Rolle haben (`TestHandwerkerApplication` für die Ablehnung). |

### Golden-Abweichungen Android (M10-D5, Grenze 1,5 %)

| Screen | hell | dunkel | Bild |
|---|---|---|---|
| Fragen zum Bauvorhaben (65) | 1,01 % | 0,97 % | [HausFragen_android.png](haus-fragen/HausFragen_android.png) |
| Ihr Zeitplan (66) | 1,01 % | 0,99 % | [ZeitplanVorschau_android.png](haus-fragen/ZeitplanVorschau_android.png) |
| Gewerk-Menü (47) | 1,01 % | 0,95 % | [GewerkMenue_android.png](haus-fragen/GewerkMenue_android.png) |

Bilder: App hell, Vorlage hell, App dunkel, Vorlage dunkel. Zeitplan (3) rendert pixelgleich wie vorher (Golden unverändert).

### Tests Android

- `HouseQuestionsTest` (11): Standard = 11 Gewerke, Keller ja (Frage 2 entfällt), Keller nein/offen (Frage 2), keine Erdarbeiten (Wegfall und Verschiebung), Erdarbeiten offen (optional), Flachdach/Dach offen, Photovoltaik (1 Monat nach Dachdecker, schiebt nichts), Frage 5 (Einordnung), Außenanlagen nein ohne Verschiebung, Musterplan = Prototyp, Antworten überleben den Saver.
- `HousePlanWritesTest` (6): Übernehmen schreibt den Plan in einem Schritt, nur geänderte Datensätze, Überspringen schreibt nichts, optional nicht in Phase/Fortschritt/Prognose, Demo lehnt beide Schreibvorgänge ab, ohne Keller keine Kellerabdichtung.
- `HouseQuestionsUiTest` (5), `TradeOptionalUiTest` (3), `TradeOptionalRoleUiTest` (1) über `MainActivity` und die echten `RootActions`: „Weiter“ wartet auf eine Antwort, Antworten → Plan → „Zeitplan übernehmen“, „Zurück“ von 66 behält die Antworten, „Überspringen“ und „Zurück“ auf Frage 1 → Übersicht ohne Schreiben; Menü markiert optional und zurück (Phase 1 von 10), Legende „Optional“ nur mit optionalem Gewerk, Demo zeigt die Zeile ohne Aktion, Handwerker wird abgelehnt.
- Snapshots (Goldens) hell/dunkel für Screens 65, 66 und Gewerk-Menü; Galerie-Seite Icons neu aufgenommen (neues `ic_circle_dashed`).
