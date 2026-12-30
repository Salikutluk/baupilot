# UX-Review 2 · P5 Erster Start (Review-Punkt 15): „Erste Schritte“, „Beispiel ansehen“, Sync-Fehler

## Anlass

Review-Punkt 15: Wer ein neues Bauvorhaben anlegt, sieht danach dieselbe Übersicht wie im laufenden Bau und keinen Hinweis, was als Erstes zu tun ist. Das Beispielprojekt Musterweg 12 ist für Endnutzer gar nicht erreichbar (nur in Debug-Builds ohne Backend, siehe Entwurf). Und das Sync-Banner (FB-17b) schweigt über Änderungen, die endgültig nicht gesendet werden konnten (offene Entscheidung in [ux-review-feedback.md](ux-review-feedback.md), Punkt 17).

Entwurf und Ist-Stand: `docs/ux-review-design/p2-first-run/NOTES.md` und `design/proposals/ux-review/p2-first-run/` (Entwurfs-Branch `claude/ux-review-design`). Der Entwurf war nicht freigegeben; dieses Dokument übernimmt daraus, was zur Entscheidung passt, auf dem Stand nach P1–P4 (Tabs mit Kosten, Kopf mit Wechsler und Avatar, P2-Knöpfe und -Chips, P3-Karte „Heute wichtig“ und Badge im Demo, P4-Felder).

**Entscheidung des Nutzers vom 27.12.2026** („Do all of them with your recommendations“):

1. Karte „Erste Schritte“ auf der Übersicht eines **neuen echten** Bauvorhabens: drei bis vier antippbare Schritte mit Erledigt-Zustand, nur aus vorhandenen Daten abgeleitet (keine Schemaänderung), dazu „Ausblenden“. Solange sie sichtbar ist, ersetzt sie die Karte „Zeitplan an Ihr Haus anpassen“; „Heute wichtig“ bleibt darüber.
2. „Beispiel ansehen“ auf Login und Konto erstellen öffnet das Beispielprojekt ohne Konto, mit Kennzeichnung „Beispielprojekt“ und der Aktion „Eigenes Bauvorhaben anlegen“. Neue Installationen zeigen das Beispiel nie zwischen echten Bauvorhaben.
3. Das Sync-Banner meldet auch endgültig fehlgeschlagene Änderungen, mit „Erneut senden“.

Ebenfalls vom 27.12.2026: Jeder Android-Screen der Zeilen 1–34, dessen Referenz ersetzt wird, vergleicht künftig gegen ein App-Golden mit höchstens 1,5 % Abweichung.

Dieses Dokument ist die verbindliche Spezifikation für die Plattform-Umsetzung. Quelle der Wahrheit sind die geänderten Prototypen unter `design/prototype/` und die neuen Referenzen. Vorher/Nachher-Bilder: `docs/ux-review-2/erster-start/`, Galerie-Zustände einzeln unter `docs/ux-review-2/erster-start/zustaende/<Name>_<Zustand>_<ios|android>_<light|dark>.png`.

## Was Screen, was Galerie-Zustand

| Element | Gewählt | Begründung |
|---|---|---|
| „Beispiel ansehen“ auf Login (1) und Konto erstellen (51) | Standardzustand geändert, Referenzen ersetzt | Steht immer da, auch in Snapshots. |
| „Erste Schritte“ (Übersicht, 2) | Galerie-Zustand `state = 'schritte'` in `IosHome`/`AndHome` | Erscheint nur in neuen echten Bauvorhaben, nie im Demo-Projekt. Home-Referenzen bleiben. |
| Beispielmodus-Streifen (Übersicht, 2) | Galerie-Zustand `state = 'beispiel'` | Nur im Beispielmodus ohne Konto. Die Demo-Zusammenstellung der Snapshots, Galerie und Platzhalter-Tests zeigt ihn nicht; alle Demo-Referenzen bleiben. |
| Sync-Banner mit Fehlern (Übersicht, 2) | Galerie-Zustand `state = 'fehler'` | Wie FB-17b: Banner nur als Galerie-Zustand, nie im Demo (FB-17c). |
| Wechsler im Beispielmodus (36) | Galerie-Zustand `example = true` in `IosProjektWechseln`/`AndProjektWechseln` | Nur im Beispielmodus. |

Kein neuer Screen in `design/screens.md`.

## Entscheidungen

### ES-1 · Karte „Erste Schritte“ (Übersicht, Zeile 2)

Platz: im Inhalt der Übersicht direkt unter „Heute wichtig“ (ist „Heute wichtig“ leer, als erster Block unter dem Kopf), über der Phasenkarte. Abstand zu den Nachbarn wie die übrigen Blöcke (iOS 18, Android 16).

- **iOS** (Aufbau wie „Heute wichtig“, DM-2): Kopfzeile mit Innenabstand 0 4, Abstand 8: „Erste Schritte“ 13/600 `muted`, daneben „1 von 4 erledigt“ 13/400 `muted` (füllt die Breite), rechts Textschaltfläche „Ausblenden“ 13/600 `accent`, Trefferfläche ≥ 44 pt (−14 pt Rand oben/unten, die Zeile wird dadurch nicht höher). 6 pt darunter die Karte: `surface`, Radius 14. Je Schritt eine Zeile, min. 48 pt, Innenabstand 8 14, Abstand 10; ab der zweiten Zeile 1-pt-Linie `border` oben.
  - Symbol 22 × 22 pt: **erledigt** Kreis `oSoft` mit Haken 14 pt (Strich 3, `oFg`, `ic_check_w30`); **offen** Ring 2 pt `off`.
  - Titel 15/600: offen `text`; erledigt `muted` mit zweiter Zeile „Erledigt“ 13/400 `muted` (Abstand 2).
  - Rechts Chevron 16 pt `muted` (`ic_chevron_right_w22`).
- **Android** (Aufbau wie `ImportantCard`, DM-2): Karte `surfaceContainer`, Radius 16, Innenabstand 8 oben/unten. Kopfzeile Innenabstand 0 4 0 16, Abstand 8: „Erste Schritte“ 14/500 `primary`, „1 von 4 erledigt“ 14/400 `muted`, rechts Text-Knopf „Ausblenden“ 14/500 `primary`, 48 dp hoch, Innenabstand 0 12, Radius 24 (−10 dp Rand oben/unten). Je Schritt eine Zeile, Innenabstand 0 16, Abstand 16, **ohne** Chevron (wie „Heute wichtig“ in der App):
  - offen: min. 48 dp, Ring 24 dp, 2 dp `outline`, Titel 16/400 `onSurface`;
  - erledigt: min. 56 dp, Kreis 24 dp `primary` mit Haken 16 dp (Strich 2,2, `onPrimary`, `ic_check_w22`), Titel 16/24 und darunter „Erledigt“ 14/20, beide `muted`.
- Zustand nie nur über Farbe (FA-2): Haken bzw. Ring **und** die Zeile „Erledigt“.
- Accessibility: Karte als Gruppe „Erste Schritte, <n> von 4 erledigt“; Zeilen „Erledigt: <Titel>“ bzw. „Offen: <Titel>“ (Rolle Schaltfläche); „Ausblenden“ mit Label „Erste Schritte ausblenden“.
- Kennungen: `home.firstSteps`, `home.firstSteps.<1…4>`, `home.firstSteps.hide`.
- Prototyp: `state = 'schritte'` zeigt den Stand am Tag 1 (Schritt 1 erledigt, nach dem Anlegen mit Haus-Fragen → „Ihr Plan steht“ → „Zur Übersicht“), mit den Demo-Daten darum herum. In der App stehen dort die Daten des neuen Bauvorhabens.

### ES-2 · Die vier Schritte, ihr Erledigt-Zustand und ihr Ziel

Reihenfolge fest. Erledigte Zeilen bleiben antippbar und öffnen dasselbe Ziel. Alle Zustände kommen aus Daten, die es schon gibt; **keine Schemaänderung**.

| # | Titel | erledigt, wenn | Ziel |
|---|---|---|---|
| 1 | Fragen zum Haus beantworten | `projects.basement` ist nicht leer (wird nur von „Zeitplan übernehmen“ geschrieben, synchronisiert) | wie „Fragen beantworten“ der Zeitplan-Karte (OB-35a/e): Haus-Fragen, Frage 1 bzw. der gespeicherte Entwurf |
| 2 | Erste Firma hinzufügen | mindestens eine nicht gelöschte Zeile in `firms` des Bauvorhabens | „Firma hinzufügen“ (Zeile 49) des ersten Gewerks in Phasenreihenfolge, das nicht erledigt, nicht in Eigenleistung und ohne Firma ist; gibt es keins, der Tab Zeitplan |
| 3 | Beteiligte einladen | mehr als eine nicht gelöschte Zeile in `members` **oder** auf diesem Gerät wurde für das Bauvorhaben eine Einladung erfolgreich verschickt (lokaler Merker, ES-3) | „Beteiligte einladen“ (Zeile 37) |
| 4 | Erstes Dokument hinzufügen | mindestens eine nicht gelöschte Zeile in `documents` | der Dokument-Import wie „+“ in Dokumente (iOS) bzw. „Dokument hinzufügen“ (Android); Prototyp-Ziel: Dokumente |

- Schritt 1 und Android: Heute schreibt Android `projects.basement` nur, wenn Frage 1 beantwortet ist (`HouseQuestions.kt`, `basement = ""` bei übersprungener Frage). iOS schreibt dann `"open"` (`HausAnswers.basementValue`). **Android gleicht sich iOS an** und schreibt `"open"`, wenn Frage 1 übersprungen wurde. Damit heißt „`basement` nicht leer“ auf beiden Plattformen „Haus-Fragen übernommen“.
- Schritt 3, Merker: Offene Einladungen sind Appwrite-Team-Mitgliedschaften und offline nicht sichtbar; ohne den Merker bliebe der Schritt nach dem Einladen offen, bis jemand annimmt. Gesetzt nach erfolgreichem `invite` (iOS `RootActions.invite`, Android `ProjectService.invite` über `AppActions.invite`).
- Sobald alle vier erledigt sind, verschwindet die Karte (ES-3).

### ES-3 · Wann die Karte erscheint und wann sie verschwindet

Sichtbar, wenn **alle** gelten:

- echtes Bauvorhaben (nicht Demo-Projekt, nicht Beispielmodus; `isDemoProject()` falsch);
- Rolle Bauherr, Bauleitung/Architekt oder unbekannt (dieselbe Regel wie OB-35a);
- das Bauvorhaben wurde **auf diesem Gerät** über „Bauvorhaben anlegen“ (Zeile 35) angelegt, nach diesem Update: Bei Erfolg von `createProject` schreibt die App den lokalen Zustand `open`. Ältere Bauvorhaben und Bauvorhaben, denen man über eine Einladung beitritt, zeigen die Karte nie;
- Zustand ist `open` und nicht alle vier Schritte sind erledigt.

Verschwindet und kommt nicht zurück:

- **alle vier erledigt** → Zustand `done` (bleibt weg, auch wenn später z. B. das einzige Dokument gelöscht wird);
- **„Ausblenden“** → Zustand `hidden`, ohne Rückfrage. Kein Weg zurück; die Profilzeile „Fragen zum Bauvorhaben“ (OB-35c) und die übrigen Ziele bleiben erreichbar.

Speicherung lokal je Projekt-ID, neben den Haus-Fragen-Merkern (kein Schema, nicht synchronisiert):

- **iOS:** `HausPrefs` (UserDefaults) bekommt `firstSteps.<projectId>` (`open` / `hidden` / `done`) und `firstSteps.invited.<projectId>` (Bool). Probe und UI-Tests nutzen dieselben flüchtigen Defaults wie heute (`HausPrefs.probe`).
- **Android:** Tabelle `state` wie `HOUSE_DONE_PREFIX`: `firstSteps:<projectId>` (`open` / `hidden` / `done`) und `firstStepsInvited:<projectId>` (`1`).
- Lebensdauer wie die Haus-Fragen-Merker. Auf einem zweiten Gerät erscheint die Karte nicht (kein lokaler Zustand `open`).

### ES-4 · Verhältnis zu „Heute wichtig“ und zur Zeitplan-Karte

- „Heute wichtig“ (MA-21a, FE-5) bleibt immer darüber; Dringendes vor Orientierung. Keine kompakte Variante (der Entwurf schlug eine vor; nicht übernommen).
- **Zeitplan-Karte „Zeitplan an Ihr Haus anpassen“** (OB-35a, Zeitplan-Tab): Solange „Erste Schritte“ sichtbar ist, zeigt der Zeitplan sie **nicht**; Schritt 1 übernimmt ihre Rolle. Nach „Ausblenden“ erscheint sie wieder, wenn die Haus-Fragen noch offen sind.
- **Mehrdeutigkeit von `HausPrefs.isSettled` behoben:** Bisher hieß der lokale Merker „übernommen **oder** Nicht mehr anzeigen“. Neu gilt:
  - „übernommen“ = `projects.basement` nicht leer (ES-2, synchronisiert, auch auf anderen Geräten richtig);
  - der lokale Merker (`hausFragen.settled.<id>` bzw. `houseQuestions:<id>`) zählt nur noch als „Nicht mehr anzeigen“ (er wird beim Übernehmen weiter gesetzt, das schadet nicht).
  - Zeitplan-Karte sichtbar = echtes Bauvorhaben **und** Rolle wie OB-35a **und** `basement` leer **und** kein lokaler Merker **und** „Erste Schritte“ nicht sichtbar. Stellen: iOS `LocalRepository.hausCard()` (`ios/Baupilot/Persistence/LocalRepository.swift:186`), Android `LocalRepository.houseQuestionsOpen()` (`android/app/src/main/java/de/baupilot/data/local/LocalRepository.kt:1124`).
- „Nicht mehr anzeigen“ (Zeitplan) wirkt nicht auf „Erste Schritte“, „Ausblenden“ (Übersicht) nicht auf den lokalen Haus-Merker.

### ES-5 · „Beispiel ansehen“ auf Login und Konto erstellen (Zeilen 1 und 51)

- **iOS Login** (`Main.dc.html`): unter „Neu hier? Konto erstellen“ die Zeile „Erst umschauen? Beispiel ansehen“: 14 `muted`, Link 600 `accent`, zentriert, min. 44 pt, −6 pt Rand oben (sichtbar 4 pt unter der Zeile darüber).
- **Android Login** (`AndLogin.dc.html`): unter „Konto erstellen“ Text-Knopf „Beispiel ansehen“: 48 dp, Radius 24, 15/500 `primary`, zentriert, −8 dp Rand oben (sichtbar 4 dp unter „Konto erstellen“). Kein Symbol (es gibt kein passendes Icon; kein neues Asset).
- **iOS Konto erstellen** (`IosRegistrieren.dc.html`): unter der Datenschutz-Zustimmung dieselbe Zeile wie im Login (min. 44 pt, Stapelabstand 16 der Seite).
- **Android Konto erstellen** (`AndRegistrieren.dc.html`): unter der Datenschutz-Zustimmung Text-Knopf „Beispiel ansehen“, 48 dp, Innenabstand 0 12, Radius 24, 14/500 `primary`, zentriert (Stapelabstand 16).
- Ziel: Übersicht des Beispielprojekts im Beispielmodus (ES-6). Prototyp-Ziel: `IosHome.dc.html` / `AndHome.dc.html`.
- Kennungen: `login.example`, `register.example`. Accessibility: Rolle Schaltfläche, Label „Beispiel ansehen“.
- Ohne Konto und ohne Netz nutzbar; der Knopf erscheint immer (auch im Release-Build).

### ES-6 · Beispielmodus

**Daten und Verhalten**

- Inhalt ist das Demo-Projekt Musterweg 12 aus dem gebündelten `fixtures/baupilot.json`, so wie es Snapshots und Galerie heute zeigen (inklusive „Heute wichtig“ und Badge, P3/P4). Kein Konto, kein Backend-Aufruf, kein Schreiben in den lokalen Speicher des Nutzers.
- Zusammenstellung: iOS wie `AppServices.demo(fixture:)` (`MockRepository` + `NoAppActions`, `ios/Baupilot/App/AppServices.swift:171`), Android das Gegenstück (`MockRepository` + `AppActions.None`), jeweils mit einem Merker „Beispielmodus“, der auch im Release-Build verfügbar ist. Der Merker schaltet nur den Streifen (unten), die Wechsler-Variante (ES-7) und die zwei Aktionen „Eigenes Bauvorhaben anlegen“ und „Abmelden“ frei.
- Navigation zwischen Tabs und Unterseiten funktioniert wie im Demo. Schreibende Aktionen haben keine Wirkung (wie heute mit `NoAppActions` / `AppActions.None`; CLAUDE.md, Ausnahme M8/M9). „Hier wird nichts gespeichert“ steht im Wechsler (ES-7).
- Kein Sync-Banner, keine Profilzeile „Zuletzt synchronisiert“ (FB-17c), keine „Erste Schritte“.
- Der Beispielmodus wird nicht gespeichert: Nach Prozessende oder Neustart startet die App wieder im Login.
- Ist ein Nutzer angemeldet, gibt es keinen Beispielmodus (die Einstiege liegen nur auf Login und Konto erstellen).

**Streifen „Beispielprojekt“** (Kennzeichnung): über dem Kopf **jeder Tab-Wurzel** (Übersicht, Zeitplan Liste und Balken, Kosten, Abnahmen beide Ansichten, Dokumente), an der Stelle des Sync-Banners (FB-17b; der erscheint im Beispielmodus nie). Nicht auf gepushten Unterseiten (wie das Sync-Banner).

- **iOS:** volle Breite, färbt die Statusleiste mit (Prototyp: 47 pt oben, wie `SyncBannerSlot`), `aSoft`; Innenabstand 0 12 0 20, Abstand 8. Links „Beispielprojekt“ 13/600 `aFg`. Rechts Schaltfläche „Eigenes Bauvorhaben anlegen“: Trefferfläche ≥ 44 pt, sichtbar Kapsel 32 pt hoch, Innenabstand 0 12, Radius 16, `accent`, Text 13/600 `onAccent`. Der Titel der Tab-Wurzel beginnt 8 pt unter dem Streifen (wie beim Sync-Banner).
- **Android:** unter der Statusleiste, über der Top App Bar, volle Breite, min. 48 dp, `primaryContainer`; Innenabstand 0 8 0 16, Abstand 8. Links „Beispielprojekt“ 14/500 `onPrimaryContainer`. Rechts Knopf „Eigenes Bauvorhaben anlegen“: Trefferfläche 48 dp, sichtbar 32 dp, Innenabstand 0 12, Radius 16, `primary`, Text 14/500 `onPrimary`.
- Accessibility: Streifen Rolle Status mit Label „Beispielprojekt“; Knopf Rolle Schaltfläche. Kennungen `example.banner`, `example.create`.

**„Eigenes Bauvorhaben anlegen“** (Streifen und Wechsler): beendet den Beispielmodus und öffnet „Konto erstellen“ (Zeile 51). Dessen „Abbrechen“ / Schließen führt wie heute zum Login. Nach erfolgreichem Registrieren öffnet die App direkt „Bauvorhaben anlegen“ (Zeile 35) über dem Leerzustand (Zeile 50); Zurück/Abbrechen dort zeigt den Leerzustand. Das so angelegte Bauvorhaben bekommt „Erste Schritte“ (ES-3).

**Profil im Beispielmodus:** Der Avatar („MM“, Fixture) öffnet das Profil mit den Demo-Daten. „Abmelden“ beendet den Beispielmodus und zeigt den Login. Die übrigen Profil-Zeilen verhalten sich wie im Demo.

### ES-7 · Wechsler und Demo-Projekt

- **Echte Konten:** Das Sheet „Bauvorhaben“ (Zeile 36, NV-7) listet nur echte Bauvorhaben. Das Demo-Projekt wird mit Backend nie in den lokalen Speicher gesät (`seedsDemo` nur ohne Backend-IDs oder in Probe/Debug, `AppServices.swift:197`; Android `seedsDemoProject = !config.isConfigured`, `BaupilotApplication.kt:101`) und erscheint nie in der Liste. Eine neue Installation mit Konto und ohne Bauvorhaben zeigt den Leerzustand (Zeile 50), nicht Musterweg 12. „Beispiel ansehen“ steht nicht im Sheet.
- **Beispielmodus** (Galerie-Zustand `example = true`, über der Übersicht im Zustand `beispiel`):
  - Unterzeile „Beispiel ohne Konto. Hier wird nichts gespeichert.“ statt „3 Bauvorhaben, eines aktiv“;
  - ohne Gruppenüberschrift „Meine Bauvorhaben“; eine Zeile „Einfamilienhaus Musterweg 12“ mit Unterzeile „Beispielprojekt · Baubeginn März 2026“ und Haken „Aktiv“;
  - letzte Zeile „Eigenes Bauvorhaben anlegen“ (gleiche Zeile wie „Neues Bauvorhaben anlegen“, Ziel ES-6) statt „Neues Bauvorhaben anlegen“;
  - keine Gruppe „Einladungen“.
  - Maße unverändert (NV-7a).

### ES-8 · Sync-Zustände (FB-17b erweitert)

Quelle bleibt, was die Sync-Schicht schon weiß; das Protokoll ändert sich nicht (FB-17c). Neu gezählt werden die Einträge der Outbox im Zustand **fehlgeschlagen** (iOS `OutboxState.failed`, Android `OutboxState.FAILED`: endgültige Fehler wie `notFound`, `conflict`, `permanent`, ungültige Daten; `SyncEngine.pushAll`). Geparkte Einträge (fehlende Berechtigung, 403) zählen nicht: Sie werden beim nächsten Anmelden wieder eingereiht (`requeueParked`).

Ein Banner zur Zeit, nach dieser Reihenfolge:

| Lage | Text | Farbe |
|---|---|---|
| offline, wartende Änderungen | „Offline. 3 Änderungen werden gesendet, sobald Sie wieder Netz haben.“ (Einzahl „1 Änderung wird gesendet, …“) | wie heute (iOS `wSoft`/`wFg`, Android `warnBg`/`warnFg`) |
| offline, nichts wartet | „Offline. Änderungen werden gesendet, sobald Sie wieder Netz haben.“ | wie heute |
| online, wartende Änderungen | „3 Änderungen werden gesendet …“ (Einzahl „1 Änderung wird gesendet …“) | wie heute (iOS `iSoft`/`iFg`, Android `infoBg`/`infoFg`) |
| **neu:** online, nichts wartet, fehlgeschlagene > 0 | „2 Änderungen konnten nicht gesendet werden.“ (Einzahl „1 Änderung konnte nicht gesendet werden.“) und Schaltfläche „Erneut senden“ | iOS `eSoft`/`eFg`, Android `errBg`/`errFg` |
| online, nichts wartet, nichts fehlgeschlagen | kein Banner | – |

- Offline wird ein Fehler nicht gemeldet (Erneut senden ginge ohnehin nicht); während gesendet wird, auch nicht. Danach erscheint er wieder, solange es fehlgeschlagene Einträge gibt.
- Gezählt wird über alle Bauvorhaben wie bei den wartenden Änderungen (`pendingCount` / `observePending`).
- Neue Abfragen: iOS `LocalStore.failedCount()` (wie `pendingCount`, `ios/Baupilot/Persistence/LocalStore.swift:229`), Android `OutboxDao.observeFailed()` (wie `observePending`). `SyncStatus` bekommt `failed: Int`; `SyncText.banner(offline:pending:failed:)`.

### ES-9 · Banner mit „Erneut senden“

- **iOS** (`SyncBanner`): volle Breite, färbt die Statusleiste mit, `eSoft`; Innenabstand 0 12 0 20, Abstand 8. Text 13 / Zeilenhöhe 1,4 `eFg`, Innenabstand 7 0, bricht um. Rechts Schaltfläche „Erneut senden“: Trefferfläche ≥ 44 pt, sichtbar Kapsel 32 pt, Innenabstand 0 12, Radius 16, Rand 1 pt `eFg`, Text 13/600 `eFg`.
- **Android** (`SyncBanner`): unter der Statusleiste, min. 48 dp, `errBg`; Innenabstand 0 4 0 16, Abstand 8. Text 13/18 `errFg`, Innenabstand 7 0. Rechts Text-Knopf „Erneut senden“: 48 dp, Innenabstand 0 12, Radius 24, 14/500 `errFg`.
- „Erneut senden“ setzt alle fehlgeschlagenen Einträge auf „wartet“ (Versuche und letzter Fehler bleiben stehen, wie `requeueParked`) und stößt den Abgleich an (`requestSync`). Das Banner wechselt sofort auf „N Änderungen werden gesendet …“. Schlagen sie erneut fehl, kommt der Fehler-Text zurück. Kein „Verwerfen“ in diesem Paket.
- Accessibility: Banner Rolle Status wie heute (iOS `.updatesFrequently` und Ansage bei neuem Text, Android Live Region höflich); Schaltfläche Rolle Schaltfläche, Label „Erneut senden“. Kennungen `sync.banner` (bleibt), `sync.retry`.
- Nie im Demo-Projekt und nie im Beispielmodus (FB-17c).
- Ersetzt die offene Entscheidung „Sollen fehlgeschlagene sichtbar werden …“ in [ux-review-feedback.md](ux-review-feedback.md).

## Galerie-Zustände (ohne eigenen Screen)

Der Standardzustand der Screens ändert sich nicht; der Zustand entsteht im Prototyp über eine Konstante in `renderVals()`. Bilder je Zustand und Modus unter `docs/ux-review-2/erster-start/zustaende/`.

| Screen | Zustand | Konstante | Bilder |
|---|---|---|---|
| 2 Übersicht | „Erste Schritte“, Tag 1 | `state = 'schritte'` | `Home_Schritte_*` |
| 2 Übersicht | Beispielmodus | `state = 'beispiel'` | `Home_Beispiel_*` |
| 2 Übersicht | Sync-Banner mit Fehlern | `state = 'fehler'` | `Home_SyncFehler_*` |
| 36 Bauvorhaben wechseln | Beispielmodus | `example = true` (darunter Übersicht mit `state = 'beispiel'`) | `ProjektWechseln_Beispiel_*` |

Der Streifen (ES-6) und das Fehler-Banner (ES-9) sitzen auf allen Tab-Wurzeln an derselben Stelle; die Bilder zeigen sie stellvertretend auf der Übersicht.

## Ersetzte Referenzen

8 PNGs ersetzt, keine neu; `scripts/design-v1.sha256` neu geschrieben. Gerendert mit `scripts/render-prototype`; ersetzt nur, wo das neue Render vom alten (selber Renderer, Stand 62054cf) in Farbe oder Alpha abweicht.

| Nr. | Screen | iOS | Android | Ursache |
|---|---|---|---|---|
| 1 | Login | hell, dunkel | hell, dunkel | ES-5 |
| 51 | Konto erstellen | hell, dunkel | hell, dunkel | ES-5 |

- **iOS (4):** Login, Registrieren, je `_light` und `_dark`.
- **Android (4):** dieselben Namen.
- **Unverändert trotz geändertem Prototyp:** Home und ProjektWechseln (beide Plattformen; neue Zustände nur über Konstanten), iOS Profil (bindet Home ein). Dunkel-Hüllen unverändert.

Vorher/Nachher: `docs/ux-review-2/erster-start/Login_<ios|android>.png`, `Registrieren_<ios|android>.png` (alt/neu, hell/dunkel); Zustände: `Home_Zustaende_<ios|android>.png` (hell: Standard, Erste Schritte, Beispielmodus, Sync-Fehler), `Home_Zustaende_<ios|android>_dunkel.png`, `ProjektWechseln_Beispiel_<ios|android>.png`.

## Was die Plattform-Agenten bauen und testen

**Beide Plattformen**

1. **Design-System** (zuerst, je mit Galerie-Snapshot hell/dunkel):
   - `FirstStepsCard` (ES-1): Kopf mit Fortschritt und „Ausblenden“, Zeilen offen/erledigt;
   - `ExampleBanner` (ES-6): Streifen mit „Eigenes Bauvorhaben anlegen“;
   - `SyncBanner` um die Fehler-Variante mit „Erneut senden“ erweitern (ES-9).
2. **ES-1–ES-4:** Schritte aus den Daten (ES-2), lokaler Zustand (ES-3), Platz unter „Heute wichtig“ (iOS `ios/Baupilot/Screens/Home/HomeScreen.swift`, Android `android/app/src/main/java/de/baupilot/screens/home/HomeScreen.kt`), Ziele der Zeilen über `RootActions`/`AppActions` (mit `NoAppActions` / `AppActions.None` ohne Aktion). Zustand `open` beim Anlegen (iOS `RootActions.createProject`, `ios/Baupilot/App/RootActions.swift:1436`; Android `AppActions.createProject`), Merker „eingeladen“ nach `invite`. Zeitplan-Karte nach ES-4 (iOS `LocalRepository.hausCard()`, Android `LocalRepository.houseQuestionsOpen()`).
3. **Android:** `HouseQuestions.kt` (`basement`): `"open"` statt `""` bei übersprungener Frage 1 (ES-2).
4. **ES-5:** „Beispiel ansehen“ auf Login (iOS `ios/Baupilot/Screens/Login/LoginScreen.swift`, Android `android/app/src/main/java/de/baupilot/screens/login/LoginScreen.kt`) und Konto erstellen (iOS `M10Screens.swift`, Android `screens/projects/RegisterScreen.kt`).
5. **ES-6/ES-7:** Beispielmodus im Release-Build: iOS `AppEnvironment`/`AppServices` (Demo-Zusammenstellung mit Merker), Android `BaupilotApplication`/`BaupilotRoot` (Gegenstück). Streifen auf allen Tab-Wurzeln (iOS `AppShell` neben `SyncBannerSlot`, Android `AppShell.kt:255` neben `SyncBanner`), Wechsler-Variante, „Eigenes Bauvorhaben anlegen“ → Konto erstellen → Bauvorhaben anlegen, „Abmelden“ → Login. Das gesäte Demo-Projekt bleibt Debug/Probe ohne Backend vorbehalten.
6. **ES-8/ES-9:** `failedCount` / `observeFailed`, `requeueFailed` (iOS `LocalStore`, Android `OutboxDao`), `SyncStatus`/`SyncText` (iOS `ios/Baupilot/App/SyncStatus.swift`, Android `android/app/src/main/java/de/baupilot/app/SyncStatus.kt`), Aktion „Erneut senden“ im Banner (iOS `AppShell`/`AppServices.swift:303`, Android `BaupilotRoot.kt:206`).

**Tests (mindestens), echtes Bauvorhaben und Demo/Beispiel**

- Erste Schritte, echtes Bauvorhaben: frisch angelegt → Karte mit 0 bzw. nach „Zeitplan übernehmen“ 1 von 4; jeder Schritt wird erledigt durch seine Daten (`basement`, `firms`, `members` > 1 oder Merker nach `invite`, `documents`); alle vier → Karte weg und bleibt weg (auch nach Löschen eines Dokuments); „Ausblenden“ → weg und bleibt weg (Neustart); Ziele der vier Zeilen (Schritt 2 mit und ohne passendes Gewerk); Rolle Handwerker → keine Karte; beigetretenes oder altes Bauvorhaben → keine Karte; zweites Gerät ohne lokalen Zustand → keine Karte; Reihenfolge unter „Heute wichtig“, wenn beide da sind.
- Zeitplan-Karte: verborgen, solange „Erste Schritte“ sichtbar; nach „Ausblenden“ sichtbar, wenn `basement` leer und kein Merker; `basement` gesetzt (auch von einem anderen Gerät) → keine Karte; „Nicht mehr anzeigen“ → keine Karte, „Erste Schritte“ unberührt. Android: übersprungene Frage 1 schreibt `"open"`.
- Demo-Projekt (Snapshots, Galerie, Debug ohne Backend): nie „Erste Schritte“, nie Streifen, nie Sync-Banner; Home- und ProjektWechseln-Snapshots unverändert gegen ihre Goldens.
- Beispielmodus: „Beispiel ansehen“ von Login und von Konto erstellen öffnet die Übersicht mit Streifen; Streifen auf jeder Tab-Wurzel, nicht auf Unterseiten; kein Netzaufruf, kein Schreiben in den lokalen Speicher (Speicher vor/nach gleich); Wechsler nach ES-7; „Eigenes Bauvorhaben anlegen“ → Konto erstellen → nach Registrieren Bauvorhaben anlegen; „Abmelden“ → Login; Neustart → Login. Release-Konfiguration: Einstieg vorhanden.
- Echte Konten: neue Installation mit Konto ohne Bauvorhaben → Leerzustand; mit Bauvorhaben listet der Wechsler kein Musterweg 12.
- Sync: `SyncText.banner` für alle Zeilen der Tabelle ES-8 inkl. Einzahl; fehlgeschlagene zählen, geparkte nicht; „Erneut senden“ setzt fehlgeschlagene auf wartend und stößt den Abgleich an; erneuter Fehler → Fehler-Text zurück; Demo/Beispiel ohne Banner.
- Accessibility-Labels aus den Prototypen; Touch-Ziele ≥ 44 pt / 48 dp („Ausblenden“, „Erneut senden“, „Eigenes Bauvorhaben anlegen“, „Beispiel ansehen“, Schrittzeilen).

**Snapshots und Goldens**

- Login (1) und Konto erstellen (51) neu aufnehmen, hell und dunkel; dazu die vier Galerie-Zustände (Bilder unter `zustaende/`) als Screen-Snapshots und die drei Design-System-Bausteine als Galerie-Snapshots. Jedes neue Golden ≤ 1,5 % gegen seine Referenz bzw. das Zustandsbild, mit Seite-an-Seite-Bild (`docs/snapshot-goldens.md`, M10-D5). Toleranzen (iOS precision 0.995 / perceptualPrecision 0.98, Android maxPercentDifference 0.5) werden nicht gelockert.
- **Golden-Regel Android, Zeilen 1–34 (Entscheidung vom 27.12.2026):** Login (Zeile 1) wechselt vom direkten Vergleich gegen `design/reference/android` auf ein App-Golden unter `android/app/src/test/goldens` (≤ 1,5 % gegen die neue Referenz, dokumentiert, mit Seite-an-Seite-Bild). Konto erstellen (51) und alle iOS-Screens (Zeilen 1–34 nach `docs/snapshot-goldens.md`, sonst M10-D5) vergleichen ohnehin gegen App-Goldens.

## Umsetzung Android

- ES-1–ES-4: `FirstStepsCard` (Design-System, Galerie `GalleryFirstRun`), `LocalRepository.firstSteps()` aus `projects.basement`, `firms`, `members` > 1 bzw. Merker `firstStepsInvited:<id>`, `documents`; Zustand `firstSteps:<id>` (`open` aus `RootActions.createProject`, `hidden`, `done`). Ziele: Haus-Fragen, `TradeFirm` des ersten passenden Gewerks (sonst Tab Zeitplan), `Invite`, Dokument-Import. Zeitplan-Karte: `basement` leer, kein lokaler Merker, „Erste Schritte“ nicht sichtbar. Übersprungene Frage 1 schreibt `"open"`.
- ES-5–ES-7: „Beispiel ansehen“ (`login.example`, `register.example`, auch im Release-Build); Beispielmodus = gebündelte Fixture über `fixtureRepository()` mit `AppActions.None` (Abmelden beendet ihn), Merker nur im Prozess (`AppServices.example`). Streifen `ExampleBanner` auf jeder Tab-Wurzel und unter dem Wechsler, Wechsler-Variante, „Eigenes Bauvorhaben anlegen“ → Konto erstellen → nach Registrieren direkt „Bauvorhaben anlegen“. Demo-Projekt wird mit Backend weiterhin nicht gesät (`seedsDemoProject`).
- ES-8/ES-9: `OutboxDao.observeFailed()`/`requeueFailed()`, `SyncStatus.failed`, `SyncText.banner(offline, pending, failed)`, `SyncBanner` mit „Erneut senden“ (`sync.retry`). Streifen und Banner sitzen jetzt unter der Statusleiste; die Top App Bar darunter beginnt bei 0 (`LocalStatusBarInset`).

### App-Goldens Android (27.12.2026)

- Login (Zeile 1) vergleicht jetzt gegen ein App-Golden (`ScreenCatalog.changed`): hell 0,487 % / dunkel 0,481 %. Konto erstellen (51): 0,975 / 0,934.
- Zustände (gegen `zustaende/`): Home_Schritte 1,330 / 1,234, ProjektWechseln_Beispiel 1,183 / 1,085. Zurückgehalten (> 1,5 %, Renderer-Drift wie das Home-Golden; Streifen- und Bannerhöhe pixelgleich): Home_Beispiel 1,794 / 1,668, Home_SyncFehler 1,851 / 1,728.
- Galerie: `GalleryFirstRun` (neu).
- Weiter zurückgehalten (neu gemessen am Ende von P5): Home 1,645 / 1,548, AbnMaengel 1,966 / 1,900, Rohbau 1,857 / 1,764, ZeitplanBalken hell 1,538, MailVorschau hell 1,531.
- Seite-an-Seite-Bilder: `docs/ux-review-2/erster-start/golden-android/`.

## Daten und Skripte (in diesem Commit)

- `fixtures/baupilot.json`: unverändert (das Demo-Projekt hat keine „Erste Schritte“; Streifen und Banner sind Galerie-Zustände).
- `scripts/test/fixture.test.mjs`: Texte der drei Home-Zustände als UI-Chrome in `CHROME` für IosHome/AndHome.
- `scripts/icons.json`: Quellzeilen der verschobenen Icons nachgeführt; kein neues Icon (Haken `ic_check_w30`/`ic_check_w22`, Chevron `ic_chevron_right_w22`).
- `design/screens.md`: unverändert (kein neuer Screen).

## Präzisierungen iOS

- **Design-System:** `FirstStepsCard` (`ios/Baupilot/DesignSystem/Components/FirstStepsCard.swift`), `ExampleBanner` und `ExampleLink` (`ExampleBanner.swift`), `SyncBanner` mit `onRetry` (Fehler-Variante). Galerie: neue Seite `GalleryFirstStart` (Karte, Streifen, Link); die Fehler-Variante steht auf `GalleryStates` bei den übrigen Banner-Varianten. Die Kapsel von „Erneut senden“ hat runde Enden (`Capsule(style: .circular)`); mit dem Standardstil zeichnete der 1-pt-Rand seitliche Striche.
- **ES-2/ES-3:** `LocalRepository.firstSteps()`: nur mit lokalem Zustand `open` (`HausPrefs`, Schlüssel `firstSteps.<id>`, gesetzt in `RootActions.createProject`), nie im Demo. Erledigt: `basement` nicht leer · eine Firma · mehr als ein Mitglied oder Merker `firstSteps.invited.<id>` (nach `invite`) · ein Dokument. Alle vier → Zustand `done`, die Karte kommt nicht wieder. „Ausblenden“ → `hidden`. Sichtbar nur mit Live-Aktionen, echtem Projekt und Kosten-Rolle (Handwerker: keine Karte). Ziele: 1 Fragen zum Bauvorhaben (65), 2 das erste Gewerk ohne Firma in Zeitplan-Reihenfolge mit „Firma hinzufügen“ (sonst der Zeitplan), 3 Beteiligte einladen, 4 Dokument importieren (Art Plan).
- **ES-4:** `hausCard()` verlangt zusätzlich ein leeres `basement`; solange „Erste Schritte“ da ist, zeigt der Zeitplan die Karte nicht.
- **ES-5/ES-6:** „Beispiel ansehen“ setzt die Umgebung `openExample` (nur abgemeldet, `RootView`). Der Beispielmodus ist ein eigener Zustand in `RootView`: Demo-Daten aus dem gebündelten Fixture (`MockRepository.bundled()`), eigene Navigation, `NoAppActions`, Umgebung `exampleMode`. Nichts wird gespeichert; ein Neustart zeigt den Login. „Eigenes Bauvorhaben anlegen“ beendet den Modus und öffnet „Konto erstellen“ mit dem Merker `AppNavigation.createsProject`, den der Leerzustand nach der Anmeldung einmal liest und dann „Bauvorhaben anlegen“ öffnet. „Abmelden“ im Profil beendet den Modus. Kennungen `login.example`, `register.example`, `example.banner`, `example.create`; im Wechsler behält die letzte Zeile die Kennung `projects.new`.
- **Streifen über den Tab-Wurzeln:** `SyncBannerSlot` schob die Tab-Wurzel mit `padding` nach unten. Das wirkte nicht, weil `ScreenScaffold` (und Kosten) die Safe Areas ignorieren und SwiftUI sie durch eine äußere Polsterung wachsen lässt; der Streifen lag über dem Kopf. Jetzt gibt der Slot den Platz über die Umgebung `tabRootStrip` weiter, die das Gerüst zu seinem oberen Abstand addiert. Die Statusleiste kommt aus der Safe Area, in Snapshots (ohne Safe Area) 47 pt wie im Prototyp. Die Höhe des Streifens beginnt bei 44 pt, so stimmt schon der erste Layout-Durchgang.
- **Konto erstellen:** Die Zeile „Erst umschauen?“ hat 2 pt mehr Abstand oben. Das ist das `padding-top` der Datenschutz-Zeile, das die Zeile darüber auslässt (siehe Kommentar dort).
- **ES-8/ES-9:** `LocalStore.failedCount()` und `requeueFailed()` (Versuche und letzter Fehler bleiben), `SyncStatus.failed`, `SyncText.banner(offline:pending:failed:)`, `RootActions.retrySync()` (umreihen, `requestSync`).
- **Galerie-Zustände als Screen-Snapshots** (`FirstStartSnapshotTests`, echte `AppContent` mit Umgebung `shellStates` bzw. `exampleMode`). Gemessen gegen das Zustandsbild, hell / dunkel %: Home_Schritte 1,42 / 1,30 · Home_Beispiel 1,55 / 1,44 · Home_SyncFehler 1,46 / 1,37 · ProjektWechseln_Beispiel 1,28 / 1,29.
- **Neu aufgenommen:** Registrieren 1,43 / 1,34 und Login 1,98 / 1,86 (gegen die neue Referenz), dazu die Galerie-Goldens. Seite-an-Seite: `docs/ux-review-2/erster-start/golden-ios/`.
- **Über der Grenze durch P5** (1,5 %, nicht erhöht; seit 28.12.2026 je eine eigene Grenze, Entscheidung des Nutzers, docs/ux-review-2-farbe.md „Eigene Grenzen“):
  - Login 1,98 / 1,86: seit P2 über der Grenze (1,89 / 1,78). Neu kommt die Zeile „Erst umschauen?“ dazu: Chromes Zeilenbox für „Neu hier?“ ist 16,94 pt hoch, die App rechnet 16 pt, deshalb sitzen beide Zeilen 1–2 px höher.
  - Home_Beispiel hell 1,55: Es ist der Rumpf von Home (seit P4 bei 1,53 %). Dazu kommt der Text im Streifen, 2 px höher als in Chrome.
- **Audit:** keine neuen Einträge. Zum offenen Befund für Home siehe docs/ux-review-2-felder.md.

## Offene Entscheidungen

- **ES-O1:** Geparkte Änderungen (fehlende Berechtigung) erscheinen nicht im Banner; sie warten auf die nächste Anmeldung. Sollen sie gemeldet werden, braucht es einen eigenen Text.
- **ES-O2:** Kein „Verwerfen“ und keine Liste der fehlgeschlagenen Änderungen; scheitert eine Änderung dauerhaft, bleibt das Banner. Bei Bedarf neue Entscheidung (z. B. Liste im Profil).
- **ES-O3:** „Erste Schritte“ nur auf dem Gerät, auf dem das Bauvorhaben angelegt wurde, und nur nach diesem Update. Soll die Karte geräteübergreifend oder auch in älteren Bauvorhaben erscheinen, bräuchte es ein Anlegedatum oder ein Feld am Projekt (Schemaänderung).
- **ES-O4:** Schritt 1 heißt kürzer „Fragen zum Haus beantworten“ (Screen 65 heißt „Fragen zum Bauvorhaben“), damit die Zeile einzeilig bleibt.
- **ES-O5:** Schreibende Aktionen im Beispielmodus bleiben stumm (wie im Demo). Ein Hinweis beim Antippen wäre neuer Text.
- **ES-O6:** „Beispiel ansehen“ im Leerzustand (50) und im Wechsler echter Konten schlug der Entwurf vor; nicht Teil der Entscheidung, daher nicht umgesetzt.
- **ES-O7:** Android-Streifen in `primaryContainer` hat dieselbe Farbe wie die Phasenkarte darunter (getrennt durch Kopf und „Heute wichtig“). Alternative wäre `tertiaryContainer`, das aber dem Offline-Banner (`warnBg`) ähnelt.
