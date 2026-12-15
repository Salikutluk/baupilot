# Gewerk erledigt markieren · Plan anpassen

Wunsch des Nutzers (15.12.2026): Ein Gewerk als erledigt markieren können, auch vor dem geplanten Beginn (Beispiel: Aushub ab 01.01.2027 geplant, schon fertig), und der weitere Plan passt sich an. Ebenso häufig: ein Gewerk dauert länger als geplant; auch das muss den Plan verschieben.

## Entscheidungen

| # | Entscheidung | Quelle |
|---|---|---|
| GE-D1 | Nach „Als erledigt markieren“ und nach einer Änderung des Endes in „Termine bearbeiten“ **fragt die App jedes Mal**, ob die folgenden offenen Gewerke mitwandern (Dialog „Plan anpassen“). Nicht automatisch, nicht nie. | Karte, Nutzer 15.12.2026 („Ask each time“) |
| GE-D2 | Gewerk-Menü bekommt als erste Zeile „Als erledigt markieren“ (Haken-Icon `ic_check`); bei einem erledigten Gewerk heißt sie „Wieder öffnen“. Neuer Dialog „Plan anpassen“ (screens.md Zeile 52, `trade/{id}/replan`) als In-App-Overlay über dem Gewerk-Screen, damit er wie das Gewerk-Menü einen Snapshot hat. | Entwurf vom Nutzer freigegeben (Karte, 15.12.2026) |
| GE-D3 | Kein neues Backend-Feld: erledigt = `scheduleState: "done"`, Fertigdatum = `endDate`; der Plan steckt in `window` (Monate ab Baubeginn) und den Terminen `startDate`/`endDate`/`acceptanceDate`. Alles sind bestehende Spalten der Tabelle `trades`. | Claudes Entscheidung (klein, umkehrbar) |
| GE-D4 | Der Zeitplan nimmt „erledigt“ nur noch aus `scheduleState` (oder unterschriebener Abnahme), nicht mehr aus „Ende liegt vor heute“. Ein Gewerk, dessen Ende vorbei ist und das nicht erledigt ist, ist **überfällig**: Balken vom Beginn bis heute in `warnFg`, Name fett. Für das Demo-Projekt (Fixture) ändert sich nichts, weil dort genau die vergangenen Gewerke `done` sind. | Claudes Entscheidung (klein, umkehrbar) |
| GE-D5 | „Termine bearbeiten → Sichern“ schreibt Beginn/Ende auch in `window` um, damit der Zeitplan die Termine zeigt (der Hinweis im Screen verspricht das schon: „Der Zeitplan verschiebt … mit“). | Claudes Entscheidung |

## Verhalten

**Umrechnung Monat ↔ Datum** (Baubeginn `constructionStart`, z. B. „Januar 2027“ → Monatsindex `s = Jahr·12 + Monat−1`, wie `RealProject.month`): Datum(m) = 1. des Monats `s + floor(m)` plus `(m − floor(m)) · Tage des Monats`; Monat(d) = `(d.Jahr·12 + d.Monat−1 − s) + (d.Tag−1) / Tage des Monats`. Ohne lesbaren Baubeginn: keine Fenster-Änderung, nur Termine.

**Effektives Ende** eines Gewerks: `endDate`, sonst Datum(`window.endMonth`). Effektiver Beginn entsprechend.

**Als erledigt markieren** (nur echte Projekte, Rolle wie bei „Gewerk löschen“):
1. `scheduleState = "done"`, `endDate = heute`, `window.endMonth = max(0, Monat(heute))`, `window.startMonth = min(startMonth, endMonth)`; `startDate` bleibt, oder wird heute, wenn er in der Zukunft liegt.
2. Δ = heute − altes effektives Ende (Tage). Ist |Δ| ≥ 1 und gibt es folgende offene Gewerke, öffnet „Plan anpassen“. Sonst Toast „Als erledigt markiert“.
3. Statuslabel wird „Erledigt“ (Abnahme unterschrieben bleibt „Abgenommen“). Der Phasen-Fortschritt zählt erledigte Gewerke wie abgenommene.

**Wieder öffnen**: `scheduleState = "planned"` (bzw. „running“ wenn Beginn ≤ heute), Termine bleiben. Kein Dialog.

**Termine bearbeiten → Sichern**: wie bisher, zusätzlich `window` aus Beginn/Ende. Hat sich das effektive Ende um Δ ≠ 0 Tage geändert und gibt es folgende offene Gewerke, öffnet „Plan anpassen“.

**Folgende offene Gewerke**: höhere `phase`, nicht erledigt, nicht abgenommen.

**Plan anpassen** – Texte (Δ < 0 = früher, Δ > 0 = später; Dauer: < 7 Tage „N Tage“/„1 Tag“, sonst gerundet „N Wochen“/„1 Woche“; Namen: bis drei „A, B und C“, mehr „A, B und N weitere Gewerke“):
- früher: Titel „Folgende Gewerke vorziehen?“, Text „{Gewerk} ist am {dd.MM.yyyy} fertig, {Dauer} früher als geplant. {Namen} auch {Dauer} früher einplanen?“, Knöpfe „Plan lassen“ / „Vorziehen“.
- später: Titel „Folgende Gewerke verschieben?“, Text „{Gewerk} endet jetzt am {dd.MM.yyyy}, {Dauer} später als geplant. {Namen} auch {Dauer} später einplanen?“, Knöpfe „Plan lassen“ / „Verschieben“.
- „Vorziehen“/„Verschieben“: jedes folgende offene Gewerk um Δ Tage: `window` (über Datum umgerechnet, Start nicht unter 0), gesetzte `startDate`/`endDate`/`acceptanceDate` ebenfalls. Toast „Plan angepasst“. „Plan lassen“ schließt nur.

Snapshot/Golden: „Plan anpassen“ mit der Fixture Estrich (früher-Variante, Texte wie im Prototyp) und das Gewerk-Menü mit vier Zeilen, nach M10-D5 (Golden aus der App, ≤ 1,5 % gegen die Vorlage, Seite-an-Seite-Bild).
