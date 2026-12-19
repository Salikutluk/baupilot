# Gewerke hinzufügen und löschen

Wunsch des Nutzers (18.12.2026): „We need a possibility to add and delete Gewerke.“ Design zur Freigabe: https://claude.ai/artifact/5xGYu6WFqtiMs4ANGJ1R4n (freigegeben 18.12.2026).

## Screens

| Nr. | Screen | Route | Inhalt |
|---|---|---|---|
| 3 | Zeitplan (geändert) | `schedule` | „+“ (aria-label „Gewerk hinzufügen“) rechts neben dem Titel. |
| 63 | Gewerk hinzufügen | `trade/new` | Name, Vorschläge (gelöschte Gewerke zuerst, dann fehlende Standard-Gewerke, dann Photovoltaik, Trockenbau, Bodenleger, Gerüstbau, Küche, Treppe), „Einordnen nach“, Beginn/Ende optional, Hinweis. iOS-Titel „Neues Gewerk“. |

## Löschen

- Bleibt im Gewerk-Menü (Screen 47). Neu: auch das Gewerk der aktuellen Phase ist löschbar; Phase und Fortschritt werden neu berechnet.
- Dialog: „Gewerk löschen?“ / „„{Name}“ verschwindet aus Zeitplan, Kosten und Abnahmen. Angebote und Dokumente bleiben unter Dokumente, Ausgaben unter Kosten. Über „Gewerk hinzufügen“ holen Sie es mit allen Daten zurück.“
- Verknüpfte Daten bleiben gespeichert: Dokumente/Angebote ohne Gewerk unter Dokumente, Ausgaben ohne Gewerk unter Kosten; Endpreis/Auftrag/Angebote zählen nicht mehr in der Prognose; Abnahmen und Mängel ausgeblendet.
- Wiederherstellen: ein gelöschtes Gewerk als Vorschlag wählen hebt den Tombstone auf (gleiche Id), alle Daten sind wieder da.

## Daten

Keine Schemaänderung. Neues Gewerk = `trades`-Datensatz mit Id `t_<zufall>`, Name, Phase (folgende Gewerke +1), `scheduleState` „planned“, optional `startDate`/`endDate`. Schreiben nur Bauherr und Bauleitung. Demo-Projekt unverändert.

## Umsetzung Android (kleine Entscheidungen)

| # | Entscheidung |
|---|---|
| GV-A1 | Der „+“ im Zeitplan ist immer sichtbar (wie im Prototyp), handelt aber nur live in einem echten Projekt über `RootActions`; im Demo-Projekt, in Snapshots und Galerie bleibt er ohne Aktion. |
| GV-A2 | Gleicher Name (ohne Groß-/Kleinschreibung, ohne Leerzeichen am Rand) wie ein gelöschtes Gewerk holt dieses zurück (gleiche Id, alle Daten); wie ein vorhandenes wird abgelehnt. |
| GV-A3 | Meldungen: „Gewerk hinzugefügt.“, „Gewerk mit allen Daten zurückgeholt.“, „Ein Gewerk mit diesem Namen gibt es in diesem Bauvorhaben schon.“, für Handwerker „Gewerke hinzufügen können Bauherr und Bauleitung.“. Leerer Name und ungültige Daten nutzen die bestehenden Meldungen. |
| GV-A4 | Zeitfenster: Beginn und Ende als Monate ab Baubeginn; nur eins davon ergibt einen Monat; ohne Daten folgt ein neues Gewerk dem gewählten Vorgänger für einen Monat, ein zurückgeholtes behält sein altes Fenster. |
| GV-A5 | Löschen und Hinzufügen nummerieren die Phasen der übrigen Gewerke 1…n neu (nur geänderte Datensätze werden geschrieben). Im Demo-Projekt bleibt das Gewerk der aktuellen Phase gesperrt wie bisher. |
| GV-A6 | Ein echtes Projekt ohne Gewerke zeigt Phase 0 von 0 ohne Titel statt abzustürzen; ein unbekanntes `tradeId` an Angeboten, Dokumenten oder Ausgaben bleibt ohne Gewerk. Mängel eines gelöschten Gewerks werden ausgeblendet. |
| GV-A7 | Screen-Nummer 63 (61/62 sind Abschläge). Zeitplan (3) wird wie die neuen Screens gegen ein Golden aus der App geprüft (M10-D5); die Referenz-PNGs wurden mit `scripts/render-prototype` neu gerendert, `scripts/design-v1.sha256` neu geschrieben. |
| GV-A8 | Neue Icons `ic_plus` (Strich 2) und `ic_arrow_drop_down` (Füllung); der Hinweis nutzt `ic_info`, der iOS-Pfeil `ic_chevron_down` (Aliasse in `scripts/icons.json`). Die Quellzeilen der Zeitplan-Icons rücken um 3 Zeilen. |
| GV-A9 | Design-System: `TextField` hat eine Farbe für das Trailing-Icon, `TopAppBar.Action.Icon` Größe und Farbe als Parameter (Standard unverändert). |
| GV-A10 | Das Feld „Einordnen nach“ trägt für TalkBack „Einordnen nach: {Gewerk}“. Die Icon-Galerie hat die zwei neuen Icons; nur deren Golden ist neu aufgenommen. |

### Golden-Abweichungen Android (M10-D5, Grenze 1,5 %)

| Screen | hell | dunkel | Bild |
|---|---|---|---|
| Gewerk hinzufügen (63) | 1,11 % | 1,08 % | [GewerkHinzufuegen_android.png](gewerke-verwalten/GewerkHinzufuegen_android.png) |
| Zeitplan (3) | 1,33 % | 1,25 % | [Zeitplan_android.png](gewerke-verwalten/Zeitplan_android.png) |

Bilder: App hell, Vorlage hell, App dunkel, Vorlage dunkel.

### Tests Android

- `TradeWritesTest` (8): einfügen nach Dachdecker, Zeitfenster aus Daten, Duplikat, Demo abgelehnt, Gewerk der Phase löschen, Estrich zurückholen, Reihenfolge der Vorschläge, Kosten ohne gelöschtes Gewerk.
- `TradeManageUiTest` (3): „+“ fügt Trockenbau hinzu, leerer Name und Duplikat abgelehnt, Erdarbeiten löschen mit neuem Dialogtext.
- Snapshots (Goldens) hell/dunkel für Screen 63 und Zeitplan, M10-Designprüfung.
- Voller Lauf `:app:testDebugUnitTest`: 1295 Tests; die 4 Fehler des ersten Laufs (Label von „Einordnen nach“ in der Accessibility-Prüfung, Icon-Galerie) sind behoben und einzeln nachgeprüft.
- `scripts/test` 151/151, `gen-icons --check`, `gen-tokens --check`, `lint-hex`, `design-freeze --check` (492 Dateien) grün.

## Umsetzung iOS

Gleiche Regeln wie Android (GV-A1 bis GV-A6), dazu:

| # | Entscheidung |
|---|---|
| GV-I1 | Screen 63 ist ein M10-Screen (`gewerkHinzufuegen`, Titel „Neues Gewerk“, „Abbrechen“ links, „Hinzufügen“ rechts). |
| GV-I2 | iOS löschte ein Gewerk bisher ohne Rückfrage; jetzt erscheint derselbe Dialog wie auf Android („Gewerk löschen?“ mit dem neuen Text, „Löschen“ destruktiv). |
| GV-I3 | „Einordnen nach“ ist ein `Menu` mit `ic_chevron_down`; Beginn/Ende sind Textfelder mit Platzhalter „offen“ (TT.MM.JJJJ wie die übrigen Datumsfelder). |
| GV-I4 | Der Zeitplan-Kopf ist rund 1 pt höher als im neuen Prototyp (gemeinsamer Titel-Baustein unverändert, damit die übrigen Screens gleich bleiben); deshalb liegt Zeitplan knapp unter der Grenze. |
| GV-I5 | Die M10-Designprüfung schlägt für Endpreis (7,49 % / 4,63 %) schon auf `main` fehl: die Referenz wurde mit den Abschlägen geändert, das iOS-Golden kommt erst mit dem iOS-PR der Abschläge. Nicht Teil dieser Änderung. |
| GV-I6 | Die Icon-Galerie zeigt 7 statt 6 Icons je Zeile, weil die zwei neuen Icons die Seite sonst über 844 pt verlängern. Nur deren Golden ist neu aufgenommen. |

### Golden-Abweichungen iOS (iPhone 15, Grenze 1,5 %)

| Screen | hell | dunkel | Bild |
|---|---|---|---|
| Gewerk hinzufügen (63) | 1,33 % | 1,32 % | [GewerkHinzufuegen_ios.png](gewerke-verwalten/GewerkHinzufuegen_ios.png) |
| Zeitplan (3) | 1,49 % | 1,48 % | [Zeitplan_ios.png](gewerke-verwalten/Zeitplan_ios.png) |

### Tests iOS

- `TradeWritesTests` (5): einfügen nach Dachdecker, Duplikat, Gewerk der Phase löschen, Estrich zurückholen (Vorschläge), Kosten ohne gelöschtes Gewerk.
- Snapshots (Goldens) hell/dunkel für Screen 63 und Zeitplan, M10-Designprüfung.
- Voller Lauf `BaupilotTests` (iPhone 15, iOS 26.2): 1000 Tests; rot nur die bekannten `ScreenSnapshotTests` (66, Zeitplan ist jetzt ein Golden), die Endpreis-Designprüfung (GV-I5) sowie `SyncSchemaTests` und `DebugScreensTests`, die auf `main` ohne die iOS-Abschläge (Tabelle `payments`, Screens 61/62) schon rot sind.
