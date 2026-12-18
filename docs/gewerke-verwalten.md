# Gewerke hinzufügen und löschen

Wunsch des Nutzers (18.12.2026): „We need a possibility to add and delete Gewerke.“ Design zur Freigabe: https://claude.ai/artifact/5xGYu6WFqtiMs4ANGJ1R4n (Stand: wartet auf Freigabe).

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
