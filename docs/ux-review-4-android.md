# UX-Review 4 · Umsetzung Android

Spezifikation: `docs/ux-review-4.md`. Branch `claude/ux-review-4-android`. Der fachliche Inhalt von UX4-A und UX4-B ist **VORLÄUFIG** (im Code so kommentiert, `HouseQuestions.kt`, `strings.xml`).

## UX4-A · Fertighaus

- **Wann:** `HousePlanInput.prefab` = echtes Projekt und `projects.construction` „Fertighaus“ (`BackendRepository.construction()`, im Demo leer). Massiv, Holz, Demo und Beispielmodus unverändert (`HouseQuestions.plan` ohne `prefab` ist bitgleich zu vorher, Test `massivAndHolzStayAsBefore`).
- **Frage:** `HouseAnswers.prefab` (0 Ausbauhaus … 4 Weiß ich noch nicht, −1 unbeantwortet = Hülle). Schritt `PREFAB_STEP = 9` wie im Prototyp, damit 1–8 bleiben; `first/next/previous/position/asked` nehmen `prefab`. „Später“ steht auf Position 1 (also auf der Fertighaus-Frage), „Zurück“ ab Frage 1 führt zu ihr zurück. „Weiter“ wartet wie bei 1–4 auf eine Antwort. „Überspringen“ schreibt wie bisher nichts (also auch keinen Hausanbieter).
- **Plan** (`HouseQuestions.prefabricate`, nach den Standardgewerken, vor den neuen Gewerken): Bodenplatte/Keller am bisherigen Rohbau-Beginn (`base`), Rohbau, Zimmerer, Dachdecker, Fenster & Türen auf einem Monat danach, alle späteren Standardgewerke um (Ende letztes Hüllen-Gewerk − Ende Hausmontage) nach vorn; die neuen Gewerke ordnen sich danach ein (HF-A7). Bodenplatte/Keller ist auf 66 wie jedes neue Gewerk wählbar; „Nicht einplanen“ legt die Hausmontage an den Rohbau-Beginn. Ohne ein Hüllen-Gewerk im Plan passiert nichts.
- **Zuordnung** (`covered`): `PlanTrade.provider` = „Hausmontage · über Hausanbieter“ / „über Hausanbieter“, nur für Gewerke ohne OB-35d-Grund. Optionale Gewerke der Stufe im Plan zählen mit (Spezifikation: „wenn sie im Plan sind“).
- **Screen 66:** die Zeile bleibt 36 hoch, Name 15 und Hinweis 13 `muted` mit 6 unten stehen zentriert darüber (wie der Prototyp, `wrapContentHeight(unbounded)`); der OB-35d-Hinweis bleibt wie bisher.
- **Übernehmen** (`LocalRepository.applyHousePlan` → `awardProvider`, in derselben Transaktion): ein `firms`-Eintrag „Hausanbieter“ (`tradeId` = erstes zugeordnetes Gewerk), je Gewerk ein `offers`-Eintrag (`price` „“, `meta` „über Hausanbieter“, `state` awarded, `awardedAt`), `statusLabel` „Beauftragt“ am Gewerk. Kein `outgoing`-Eintrag, keine Mail, keine Mitteilung. Der Hausanbieter wird über seine Angebote mit `meta` „über Hausanbieter“ gefunden (`providerOf`); ein erneutes Übernehmen nutzt ihn (auch umbenannt) und vergibt nur Gewerke ohne Vergabe (die schon vergebenen sind dann OB-35d „Firma beauftragt“).
- **Kosten** (`CostModel.trade`): ein beauftragtes Angebot ohne Preis macht das Gewerk `Open` mit `cents = null` („–“, Badge „Beauftragt“), `offerAwarded`, `offerFirm` „Hausanbieter“, Abschläge zählen; nicht in der Prognose, nicht unter „fehlt“. Vergleich (nur bepreiste Angebote), Zeitplan und Gewerk-Seite (Angebot ohne Betrag) unverändert lauffähig. **Grenze:** Abschläge in Prozent haben ohne Auftragssumme keine Basis (0 €); feste Beträge gehen.
- **Hausanbieter bearbeiten:** `AppData.provider` (`Provider`: Firma, Felder, Gewerke). Gewerk-Menü: „Hausanbieter bearbeiten“ in dessen Gewerken (gleiches Symbol, Tag `trade.menu.firm`), öffnet Screen 49 mit `provider` (Titel „Hausanbieter“, Felder vorbelegt, keine Gewerk-Chips, Hinweis). „Sichern“ → `RootActions.saveProvider` (Name Pflicht, E-Mail geprüft wie bei „Firma hinzufügen“) → `LocalRepository.saveProvider`: `firms`-Eintrag und `firm` aller Angebote mit dessen `firmId`.
- **Weggelassen (bräuchte ein neues Feld):** Gesamtpreis des Hausanbieters, gespeicherte Ausbaustufe (wie in der Spezifikation).

## UX4-B · vier Zeilen in Frage 5

- `HouseQuestions.EXTRAS`/`EXTRA_DEFAULTS` mit Innenputz, Außenputz/Fassade, Innentüren, Garage/Carport (Nein). Einordnung je 1 Monat: nach Sanitär & Heizung, nach Fenster & Türen, nach Maler hinter Bodenleger und Küche (`behind` ist jetzt eine Liste), nach Außenanlagen. Keine Prüflisten.
- `HouseAnswers.decode` liest 5 bis 9 Zeilen; fehlende Zeilen bekommen ihren Standard (Nein). Neu im gespeicherten Zustand: `f:<Ausbaustufe>`.

## UX4-C · Hinweis im Protokoll-PDF

- String `protocol_note` (ein Eintrag in `strings.xml`), `ProtocolExporter(note = …)` aus `BaupilotApplication` (`getString`), `ProtocolPdf.render(note)` schreibt ihn 11 pt direkt vor die Unterschriften. Nicht Teil von `ProtocolDocument`, also nicht im Inhalts-Hash; gespeicherte PDFs bleiben unverändert. Nicht im Bericht „Behobene Mängel“, auf keinem Screen.
- Test `ProtocolPdfTest.theNoteStandsDirectlyBeforeTheSignatures` liest den Satz aus `strings.xml` und prüft Wortlaut, 11 pt, Position vor „Bauherr“ und den unveränderten Hash.

## Goldens (mittlere Abweichung gegen den Zustand, Grenze 1,5 %)

| Zustand | hell | dunkel |
|---|---|---|
| HausFragen_Ausbaustufe (65) | 1,284 % | 1,253 % |
| HausFragen_Frage5 (65) | 1,249 % | 1,214 % |
| ZeitplanVorschau_Fertighaus (66) | 1,163 % | 1,144 % |
| GewerkMenue_Hausanbieter (47) | 0,938 % | 0,892 % |
| FirmaHinzufuegen_Hausanbieter (49) | 0,441 % | 0,444 % |

`StateCatalog.picture` liest die UX-4-Zustände aus `docs/ux-review-4/zustaende/`. Seite-an-Seite-Bilder: `docs/ux-review-4/golden-android/`. Die Standard-Goldens (65, 66, 47, 49) bleiben unverändert (pixelgleich, Snapshot-Tests grün). Nichts zurückgehalten, keine Grenze geändert.

## Tests

`UxReview4Test` (9: Prototyp-Plan, Stufen, Bodenplatte/Keller, Hausmontage-Verschiebung, Massiv unverändert, Fragenfolge, neue Zeilen, altes Format, Kosten ohne Preis), `HausanbieterWritesTest` (5: Vergaben ohne Mail, erneutes Übernehmen ohne zweiten Hausanbieter und mit OB-35d, Umbenennen, Kosten, Massiv/Demo), `UxReview4UiTest` (2, über `MainActivity` und die echten `RootActions`: Fertighaus-Weg bis „Zeitplan übernehmen“, „Hausanbieter bearbeiten“), `ProtocolPdfTest` (+1). `HouseQuestionsTest.answersSurviveTheSaver` auf 9 Zeilen.

## UX4-D · Protokoll-Wortlaut (eigener Commit, einzeln zurücknehmbar)

- `review_finish` (Screen 69): „Verbindlich abschließen“ → „Protokoll abschließen“.
- `ProjectInspections.kt` (echtes Projekt, Screen 14): Titel „Abnahme abschließen“ → „Protokoll abschließen“, Vorbehaltssatz → „Die aufgeführten Mängel und Fristen wurden gemeinsam festgehalten.“ Beides stand dort als Literal, nicht als String-Ressource; geändert an Ort und Stelle (`// UX4-D`).
- Bleibt: „Abnahmeprotokoll“ und jedes andere „Abnahme“, u. a. der Knopf `inspection_abnahme_abschliessen` (Screen 13, nicht in der Tabelle), „Vorbehaltene Mängel“, der PDF-Abschnitt „Vorbehalt“. Schon unterschriebene Protokolle behalten ihren gespeicherten Vorbehaltstext (er steht im gespeicherten Dokument, nichts wird neu geschrieben).
- `AppDataTest` auf die neuen Texte.

| Golden (gegen die neue Vorlage) | hell | dunkel |
|---|---|---|
| AbnSignatur | 1,097 % | 1,050 % |
| ProtokollPruefen | 0,727 % | 0,712 % |
| Endpreis (zeigt Screen 14 dahinter; gegen die neue Vorlage aus 1ab7d8a, gegen die alte 1,311 / 1,261 %) | 1,006 % | 0,955 % |

Neu aufgenommen; EigenerPruefpunkt und FotoQuelle neu aufgenommen und pixelgleich. Vorher lag das alte AbnSignatur-Golden gegen die neue Vorlage bei 1,550 % (deshalb rot). Seite-an-Seite: `docs/ux-review-4/golden-android/{AbnSignatur,ProtokollPruefen,Endpreis}.png`. Nichts zurückgehalten, keine Grenze geändert.

**Gesamtlauf** (nach UX4-D und dem Merge mit 1ab7d8a): `:app:testDebugUnitTest :app:compileReleaseKotlin` — 1668 Tests, 0 Fehlschläge, 0 Fehler, 0 übersprungen; Release-Kompilierung grün.
