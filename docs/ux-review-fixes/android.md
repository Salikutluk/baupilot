## Umsetzung Android (UX-Review, Paket 1, Phase A)

Spezifikation: [docs/ux-review-fixes.md](../ux-review-fixes.md).

| # | Entscheidung |
|---|---|
| UX-A1 | „Mit Google anmelden“ (Login) nur mit `baupilot.googleSignIn=true` (Gradle-Property oder `android/local.properties`) → `BuildConfig.GOOGLE_SIGN_IN`, Standard aus. Die 412-Prüfung (`AppwriteAuth.providerDisabled`) bleibt dahinter; sie lief schon auf `Dispatchers.IO` (geprüft, unverändert). „Konto erstellen“ (51) hat auf Android keinen Google-Knopf. Prototyp AndLogin: Property `googleSignIn` (Standard `false`), Knopf in `<sc-if>`; Login bleibt direkt gegen die neu gerenderte Referenz geprüft (0,47 % / 0,46 %, Grenze 0,5 %). |
| UX-A2 | Konto (39): die Zeile „Mit Google anmelden · Verbunden“ entfällt (Prototyp und App). |
| UX-A3 | Login: „Neues Bauvorhaben anlegen“ → „Konto erstellen“ (Fixture `screens.Login.android.create`, Prototyp-Link auf AndRegistrieren). „Behoben?“ gibt es auf Android nicht (AndAbnMaengel:40 heißt „Behoben prüfen“), unverändert. Keine Du-Form in Android-Texten gefunden. |
| UX-A4 | Hilfe: Hinweis „Baupilot 1.0 (M10) · Prüfinhalte nach DIN und VOB/C“, Kontakt „hilfe@mybaupilot.app“ (eine Konstante, `ScreenCopy.Einstellungen.HELP_CONTACT_SUB`). Anleitung: „Prüfinhalte nach gängiger Praxis entworfen.“ |
| UX-A5 | Übersicht „Alle“ öffnet den Zeitplan-Tab (wie der iOS-Link) – reine Navigation wie die Kacheln, auch in Demo und Snapshots. Der FAB „Dokument“ importiert wie „Hochladen“ mit „Alle“ (`importDocument(null, "plan")`); mit `AppActions.None` ohne Wirkung. |
| UX-A6 | Die vier Dokument-Kacheln öffnen Dokumente mit dem Chip ihrer Kategorie: `AppNavigationState.documentsKind` (gesetzt von `showDocuments(kind)`, gelöscht bei jedem Tab-Wechsel, nicht im Saver), `DocumentsScreen(kind)` wählt `DocumentsModel.filterOf(kind)`; ohne Kachel behält der Tab wie bisher seinen zuletzt gewählten Chip. |
| UX-A7 | Gewerk (5, Zeile 1–34): ohne die Tabs Termine/Notizen (kein Inhalt: keine Notizen; Termine stehen in der Faktenkarte und unter „Termine bearbeiten“), Kopfzeile „Angebote (3)“ (echtes Projekt: „Angebote (n)“), unten „Angebot hinzufügen“ (tonale 48er-Pille mit Büroklammer) über „Angebote vergleichen“. Prototyp AndGewerk geändert, Referenz neu gerendert. Direkt gegen die Referenz lag die App bei 0,95 % / 0,90 % (Grenze 0,5 %; Abweichung über den unveränderten Texten, Browser-Glyphen). **Entscheidung des Nutzers vom 25.12.2026** („Yes, accept new references“): nur Android-Gewerk wird wie der Zeitplan (GV-A7) gegen ein Golden aus der App geprüft (`ScreenCatalog.changed`, `GoldenSnapshotHandler`, M10DesignCheckTest ≤ 1,5 %); Toleranzen und alle anderen Screens unverändert. |
| UX-A8 | Fragen zum Bauvorhaben (65): kein Leistentitel; auf Frage 1 die neue Leisten-Navigation `Nav.Text` („Später“, 14 / 500 `primary`, 48 hoch, Galerie BarsMore), ab Frage 2 der Pfeil. „Frage n von N“ über `HouseQuestions.asked` / `position`. „Weiter“ ohne Antwort 40 % Deckkraft und ohne Klick. |
| UX-A9 | Texte: Frage 1 Hinweise „Keine Kellerabdichtung zu prüfen“ / „Kellerabdichtung bleibt vorerst in den Abnahmen“ (entspricht HF-A12: `basement` „no“ blendet `shell/basementSealing` aus, „open“ zeigt ihn). Frage 2 „Vergeben Sie die Erdarbeiten an eine eigene Firma?“, Antworten „Ja, eigene Firma“ / „Nein, macht die Rohbaufirma mit“ / „Weiß ich noch nicht“; der Untertitel behält nur den ersten Satz („Zum Beispiel Mutterboden abtragen oder Aushub für Bodenplatte und Leitungen.“), der Satz mit „wählen Sie „Nein““ steckt jetzt in der Antwort. Frage 5: „Vielleicht“ statt „Optional“. |
| UX-A10 | „Zeitplan ansehen“ rechnet auf Android synchron (keine Arbeit, kein Fortschritt nötig). „Zeitplan übernehmen“: während des Schreibens „Zeitplan wird übernommen …“ mit 40 % und ohne Klick (kein Spinner: eine endlose Animation hält die Compose-Tests nicht im Leerlauf); scheitert es, steht „Der Zeitplan konnte nicht übernommen werden.“ (`error`, Live-Region) über „Erneut versuchen“. `AppActions.applyHouseAnswers` hat dafür `onFailed`; der Toast mit dem Grund aus `RootActions.store` bleibt. Beide Zustände sind nicht im Prototyp. |

### Golden-Abweichungen Android (M10-D5, Grenze 1,5 %)

| Screen | hell | dunkel | Bild |
|---|---|---|---|
| Konto (39) | 0,38 % | 0,39 % | [Konto_android.png](Konto_android.png) |
| Hilfe (42) | 0,36 % | 0,35 % | [Hilfe_android.png](Hilfe_android.png) |
| Anleitung (45) | 0,93 % | 0,92 % | [Anleitung_android.png](Anleitung_android.png) |
| Fragen zum Bauvorhaben (65) | 1,05 % | 1,02 % | [HausFragen_android.png](HausFragen_android.png) |
| Gewerk (5, App-Golden seit 25.12.2026, UX-A7) | 0,95 % | 0,90 % | [Gewerk_android.png](Gewerk_android.png) |
| Gewerk-Menü (47, über dem Gewerk) | 1,02 % | 0,95 % | [GewerkMenue_android.png](GewerkMenue_android.png) |
| Plan anpassen (52, über dem Gewerk) | 0,73 % | 0,70 % | [PlanAnpassen_android.png](PlanAnpassen_android.png) |
| Login (1, direkt gegen die Referenz, Grenze 0,5 %) | 0,47 % | 0,46 % | [Login_android.png](Login_android.png) |

Bilder: App hell, Vorlage hell, App dunkel, Vorlage dunkel (halbe Größe). Neu gerendert mit `scripts/render-prototype`: Login, Konto, Hilfe, Anleitung, HausFragen, Gewerk sowie GewerkMenue und PlanAnpassen (beide binden AndGewerk ein), je hell/dunkel. Galerie BarsMore neu aufgenommen (`Nav.Text`).

### Tests Android

- `LoginGoogleFlagTest` (3): Flag im Test-Build aus, ohne Flag kein Google-Knopf, mit Flag meldet er sich an. `M9StepsUiTest#w19GoogleIsHiddenWithoutTheBuildFlag` über `MainActivity`.
- `HouseQuestionsTest#theCounterCountsOnlyAskedQuestions`: N = 4 nach „Ja, mit Keller“ (Positionen 1–4), sonst 5.
- `HouseQuestionsUiTest`: ohne Titel, „Weiter“ ohne Klick, „Frage 2 von 4“ / „Frage 1 von 4“ / „Frage 2 von 5“ mit den neuen Texten (`weiterWaits…`), „Frage 4 von 4“ nach Zurück vom Plan, `spaeterOnTheFirstQuestionGoesHome`, `aFailedApplyOffersARetry` (Meldung, „Erneut versuchen“, zweiter Versuch → Übersicht).
- `LinkCoverageUiTest#homeDocumentTilesOpenDocuments`: jede Kachel wählt den Chip ihrer Kategorie (auch nach Rückkehr über den Tab). `AppNavigationUiTest#homeAllOpensTheSchedule`, `M8ActionsUiTest#homeFabImportsADocument`.
- Angepasst: `PlaceholderUiTest` (Login ohne Google-Knopf), `scripts/link-coverage.json` (Home „Alle“ / „Dokument“ sind keine Platzhalter mehr, W19-Test).
- `AppDataTest#gewerkOffersHeaderComesFromTheAndroidScreenText` (ersetzt den Tab-Test); `GewerkLight/DarkSnapshotTest` gegen das App-Golden, `M10DesignCheckTest` mit Gewerk.
- Snapshots: Goldens Konto, Hilfe, Anleitung, HausFragen, GalleryBarsMore, Gewerk, GewerkMenue und PlanAnpassen neu; Login weiter gegen `design/reference/android/Login_*.png`.
