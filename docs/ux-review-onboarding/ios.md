## Umsetzung iOS (Gruppe C, Onboarding)

Umgesetzt: OB-35a … OB-35e, OB-36, OB-38, OB-39, OB-40, OB-41a, OB-41b ([Entscheidungen](../ux-review-onboarding.md)). Kein Schemafeld: genutzt werden `trades.optional`, `projects.basement`, `scheduleState` (erledigt/läuft) und die vorhandenen Tabellen.

| # | Entscheidung |
|---|---|
| OB-I1 | Karte und Profil-Zeile nur in echten Projekten (`AppData.realProject`, `actions.live`). Demo-Zeitplan und Demo-Profil bleiben pixelgleich; im Prototyp `IosZeitplan.dc.html` steht die Karte in `<sc-if value="{{hausCard}}">` mit `hausCard: false`. Die Karte: `Card(.standard)`, Titel 17/600, Text 15 `muted` (Zeilenhöhe 1,4), „Fragen beantworten“ 44 hoch auf `accent` (Radius 12), „Nicht mehr anzeigen“ 15/600 `accent`, beide ≥ 44 pt. |
| OB-I2 | Gerätespeicher (OB-35b/e): `HausPrefs` in `UserDefaults`, Schlüssel `hausFragen.settled.<Projekt-ID>` und `hausFragen.draft.<Projekt-ID>` (JSON aus Antworten, angezeigter Frage, „Ihr Zeitplan“ offen). „Zeitplan übernehmen“ setzt die Karte erledigt und löscht den Entwurf, „Nicht mehr anzeigen“ setzt nur die Karte (und lädt neu). Probe und In-Memory-Store nutzen eine eigene Suite, die bei jedem Start leer ist (`-BaupilotKeepHausPrefs` behält sie für einen Neustart im UI-Test). |
| OB-I3 | „Später“/„Überspringen“ gehen zurück, woher die Fragen kamen (`navigation.pop()`: Zeitplan, Profil, nach „Anlegen“ die Übersicht); „Zur Übersicht“ zeigt die Übersicht, „Angebote für … einholen“ die Gewerk-Seite (Übersicht darunter). |
| OB-I4 | Frage 6 (OB-36): die Liste sind die Gewerke des entstehenden Plans (fest und optional, Planreihenfolge) als 48 pt hohe Zeilen auf `surface`, gewählt `aSoft` mit Haken `accent` (wie die Antwortkarten). Fällt das gewählte Gewerk durch geänderte Antworten weg, gilt wieder „Wir haben noch nicht begonnen“. Beim Übernehmen bekommen die Gewerke davor `scheduleState` „done“ (ohne Verschiebe-Dialog, Termine und Fenster bleiben), das gewählte „running“; schon erledigte werden nie angefasst. Auch geschützte Gewerke davor werden erledigt (nur der Status, Daten bleiben). |
| OB-I5 | Geschützt (OB-35d) heißt: erledigt; Firma = vergebenes Angebot oder eine Firma mit diesem Gewerk; Angebote; Zahlungen = Abschläge, Ausgaben oder Endpreis; Abnahmen = Prüfschritte, Mängel, Unterschriften oder Protokolle; Dokumente. Ein geschütztes Gewerk wird weder entfernt noch optional gesetzt, verschiebt beim Entfernen anderer nichts und zeigt keine Auswahl (OB-39). Unter dem Namen steht der Hinweis 13 `muted`. |
| OB-I6 | Verwaltet werden die 11 Standard-Gewerke und die Zusatz-Gewerke der Fragen (Photovoltaik, Bodenleger, Trockenbau, Küche, Treppe). Ein erneutes Übernehmen holt gewünschte Standard-Gewerke zurück (gelöschter Datensatz desselben Namens, sonst neu an der Standardstelle) und nutzt vorhandene Zusatz-Gewerke nach Namen. Eigene Gewerke außerhalb dieser Liste behalten auch ihr „Optional“. |
| OB-I7 | Monate (OB-38): erster Monat = abgerundeter Beginn, letzter = aufgerundetes Ende − 1 (mindestens der erste). Kürzel aus dem Zeitplan („Mär“), ausgeschrieben in „Letztes Gewerk endet voraussichtlich …“. Die Monatsangabe liegt 1 pt tiefer als die Zeilenmitte, wo Chrome den 13er-Text zeichnet (Name 16 bleibt mittig); ohne das lag „Ihr Zeitplan“ hell bei 1,59 %. |
| OB-I8 | Auswahl (OB-39) per `confirmationDialog` mit Titel = Gewerkname; auch die Zeilen unter „Nicht im Zeitplan“ sind antippbar und holen ein Gewerk zurück. „Nicht einplanen“ führt das Gewerk dort mit „nicht geplant“. Die Wahl steht in `HausAnswers.overrides` (Name klein) und überlebt Zurückgehen; verschwindet ein Gewerk aus dem Plan (z. B. Zusatz-Gewerk auf „Nein“), verschwindet seine Wahl mit. „+ Gewerk“ zeigt die Vorschläge von „Gewerk hinzufügen“ ohne die schon gelisteten (auch nicht die unter „Nicht im Zeitplan“). |
| OB-I9 | Kosten (OB-40): die Zeile 13 `muted` (Zeilenhöhe 1,4) direkt unter der Prognose, „ab“ mit dem günstigsten Angebot im Prognose-Format. Im Prototyp `IosKosten.dc.html` als `sc-if` mit leerem `optionalLine` (Demo ohne optionale Gewerke). |
| OB-I10 | „Ihr Plan steht“ (OB-41a) im Leerzustand-Layout: Kachel 96 `oSoft`, Haken 48 `oFg` (Stroke 2), Titel 26/700, Text 16 `muted` (Zeilenhöhe 1,45), unten die M10-Leiste mit Haupt- und Nebenaktion. Prototyp `IosPlanSteht.dc.html` / `IosPlanStehtDark.dc.html` mit `next = 'Rohbau'`. |
| OB-I11 | `design/screens.md` Zeile 67: Meilenstein „M10“ statt „UX-C“, weil `scripts/lib/screens.mjs` genau 34 Nicht-M10-Zeilen erwartet (sonst scheitern `node --test` und `gen-tokens`). |
| OB-I12 | Probe-Modus: `ProbeActions` reicht jetzt `hausPlan`, `applyHausPlan` (Logzeile `hausPlan <erstes offenes Gewerk>`), `dismissHausCard`, `hausDraft`, `saveHausDraft` und `loadTradeSuggestions` an `RootActions` durch; vorher lief die Haus-Fragen-Strecke im Probe-Modus ins Leere. |

### Golden-Abweichungen iOS (iPhone 15, iOS 26.2, Grenze 1,5 %)

| Screen | hell | dunkel | Bild |
|---|---|---|---|
| Fragen zum Bauvorhaben (65) | 1,25 % | 1,17 % | [HausFragen_ios.png](HausFragen_ios.png) |
| Ihr Zeitplan (66) | 1,24 % | 1,19 % | [ZeitplanVorschau_ios.png](ZeitplanVorschau_ios.png) |
| Ihr Plan steht (67, neu) | 0,59 % | 0,54 % | [PlanSteht_ios.png](PlanSteht_ios.png) |
| Bauvorhaben anlegen (35) | 1,37 % | 1,31 % | [ProjektAnlegen_ios.png](ProjektAnlegen_ios.png) |

Bilder: App hell, Vorlage hell, App dunkel, Vorlage dunkel. Alle Vorlagen sind reine Renders (`scripts/render-prototype`). Zeitplan, Profil und Kosten: Demo unverändert, Goldens byte-gleich.

### Tests iOS

- `OnboardingTests` (neu, 21): Frage 6 und laufendes Gewerk, Übernehmen mit laufendem Gewerk (erledigt davor, Termine bleiben, Phase), erledigte bleiben, Monatsbereiche und Jahreswechsel, Dauern ohne Baubeginn, Vorschau aus dem Baubeginn, Wahl schlägt Antwort, „Nicht einplanen“ und zurück, „+ Gewerk“ an Standardstelle/Ende, geschützte Gewerke und Reihenfolge der Gründe, Gründe aus dem Store, erneutes Übernehmen mit Daten, Kosten-Zeile, Karte nur im echten Projekt, Profil-Zeile, Entwurf je Projekt, `RootActions` (Übernehmen setzt Karte und löscht Entwurf, „Nicht mehr anzeigen“).
- Geänderte Erwartungen: `HausFragenTests` (Zähler von 6 bzw. 5, `applyHausPlan` liefert `HausApplied?`), `ProjectsTests.testANewProjectShowsNoDemoData` (Profil-Zeile), `DebugScreensTests.testM10ScreensAreScreensMdRows` (30 M10-Zeilen).
- UI (`OnboardingUITests`, neu): Karte → Fragen 1–6 → „Ihr Zeitplan“ (Monate, Wahl „Optional“ übersteht Zurück, „+ Gewerk“) → „Zeitplan übernehmen“ → „Ihr Plan steht“ → Gewerk-Seite, Karte danach weg; „Nicht mehr anzeigen“ und die Profil-Zeile (mit „Später“ zurück ins Profil); Antworten überleben einen Neustart.
