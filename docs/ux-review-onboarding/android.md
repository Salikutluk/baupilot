# UX-Review Onboarding – Android

Umsetzung von OB-35a … OB-41b aus [../ux-review-onboarding.md](../ux-review-onboarding.md) in der Android-App. Hier stehen nur die kleinen Entscheidungen der Umsetzung (OB-A…), die Golden-Abweichungen und die Tests.

## Kleine Entscheidungen

| # | Entscheidung |
|---|---|
| OB-A1 | Karte im Zeitplan und Profil-Zeile „Fragen zum Bauvorhaben“ nur in echten Projekten, für Bauherr und Architekt (dieselbe Rolle wie „Zeitplan übernehmen“, `RootActions.mayPlan`). Das Demo-Projekt zeigt beides nicht; Zeitplan- und Profil-Snapshots (Zeilen 1–34) bleiben pixelgleich. Die Karte hat keine eigene Vorlage: sie nutzt Card `primaryContainer`, Titel 16/500, Text 14/20, „Fragen beantworten“ (gefüllt, volle Breite) und „Nicht mehr anzeigen“ (Textschaltfläche) untereinander. |
| OB-A2 | Merker je Projekt in `sync_state` unter `houseQuestions:<projectId>`, gesetzt durch „Zeitplan übernehmen“ und „Nicht mehr anzeigen“. Kein Outbox-Eintrag, kein Schemafeld. Die Profil-Zeile bleibt immer. |
| OB-A3 | Frage 6 setzt die Gewerke vor dem gewählten nur auf `scheduleState = done` (und das gewählte auf `running`); Fenster, Start- und Enddatum bleiben („Termine bleiben“). „Als erledigt markieren“ würde das Enddatum auf heute setzen und das Fenster kürzen, das widerspräche OB-36. Erledigte Gewerke werden nie zurückgesetzt. |
| OB-A4 | Schutz (OB-35d): Firma = Firma mit diesem Gewerk oder beauftragtes Angebot; Zahlungen = Abschläge, Ausgaben oder Endpreis; Abnahmen = abgehakte Prüfpunkte, Mängel oder unterschriebene Abnahme. Ein geschütztes Gewerk behält Fenster und Optional-Status, nur seine Reihenfolge folgt dem Plan. Eigene Gewerke außerhalb der Standardliste bleiben ohne Hinweis und ohne Auswahl. |
| OB-A5 | „Nicht einplanen“ verschiebt keine Folgegewerke (nur Antworten wie Flachdach/keine Erdarbeiten tun das wie bisher). Zeilen unter „Nicht im Zeitplan“ sind ebenfalls antippbar, damit eine eigene Wahl zurückgenommen werden kann. Ein früher neu angelegtes Gewerk (z. B. Photovoltaik), das wieder herausfällt, wird gelöscht (Grabstein) und beim nächsten Übernehmen mit derselben ID wiederbelebt. |
| OB-A6 | Pixel-Ausrichtung in „Ihr Zeitplan“: Monatsbereich 0,5 dp tiefer, „+ Gewerk“ 1 dp tiefer (wie `TextLink`), Fußzeile 1 dp Abstand oben – so liegen die Zeilen wie in der Vorlage (Chrome rundet zentrierte Zeilenboxen anders). |
| OB-A7 | Frage 6 hat keinen Untertitel (die Spezifikation nennt keinen); „Weiter“ ist auf Frage 5 und 6 immer möglich (Standard „noch nicht begonnen“). |
| OB-A8 | Route `project/new/done` bzw. `project/new/done:<tradeId>`; „Ihr Plan steht“ zeigt den Namen aus den geladenen Gewerken. Zurück = „Zur Übersicht“. |
| OB-A9 | Script-Anpassung: `scripts/lib/screens.mjs` und `scripts/lib/prototype.mjs` behandeln die Meilenstein-Spalte `UX-C` (Zeile 67) wie `M10` (neue Screens mit App-Golden), sonst zählten die Skripte 35 statt 34 Basiszeilen. |

## Referenzen und Goldens (≤ 1,5 % mittlere Kanalabweichung)

| Screen | Referenz | hell | dunkel | Seite an Seite |
|---|---|---|---|---|
| HausFragen | ersetzt | 1,05 % | 1,02 % | [HausFragen_android.png](HausFragen_android.png) |
| ZeitplanVorschau | ersetzt | 1,05 % | 1,04 % | [ZeitplanVorschau_android.png](ZeitplanVorschau_android.png) |
| PlanSteht | neu | 0,46 % | 0,43 % | [PlanSteht_android.png](PlanSteht_android.png) |
| ProjektAnlegen | ersetzt | 1,00 % | 0,94 % | [ProjektAnlegen_android.png](ProjektAnlegen_android.png) |

Die Golden-Datei von Frage 6 gibt es nicht als eigenen Screen (OB: Variante von Screen 65); Frage 6 ist in den UI-Tests abgedeckt.

## Tests

- `app/OnboardingPlanTest`: Frage 6 (vorher erledigt, erstes offenes), Monatsbereiche über den Jahreswechsel, Dauern ohne Baubeginn, Fußzeile, eigene Wahl schlägt Antwort solange das Gewerk im Plan bleibt, „+ Gewerk“ (Standardstelle / Ende 1 Monat), Vorschläge, geschützte und eigene Gewerke, wiederholtes Übernehmen ohne Doppelte.
- `app/HouseQuestionsTest`: Zähler 5/6, Positionen, Speichern/Lesen mit Wahlen, Fortschritt und Zusätzen.
- `data/local/HousePlanWritesTest`: erneutes Übernehmen behält Gewerk mit Angebot, Wiederbelebung derselben ID, Grund-Reihenfolge, Frage 6 erledigt/läuft ohne Terminänderung, Merker je Projekt (nicht im Demo, kein Outbox-Eintrag), Kosten-Zeile für optionale Gewerke.
- `app/HouseQuestionsUiTest`: Fragen bis „Ihr Plan steht“ mit Zähler 6/5, Fehlschlag und Wiederholen.
- `app/OnboardingUiTest` (MainActivity, echte RootActions): Karte → Fragen → Plan (Wahl, „+ Gewerk“, zurück und wieder vor) → Übernehmen → „Ihr Plan steht“ → Gewerk; „Nicht mehr anzeigen“; Demo ohne Karte und Profil-Zeile; Profil-Zeile öffnet die Fragen.
- Snapshots: `M10LightSnapshotTest`/`M10DarkSnapshotTest` mit PlanSteht, `M10DesignCheckTest`, `ScreenCatalogTest` (32 neue Zeilen).
