# P2 – Erster Start (Review-Punkt 15): „Erste Schritte“ und „Beispiel ansehen“

Nur Designvorschlag: keine App-Änderung, keine Tests, keine Referenzbilder. Prototypen unter
`design/proposals/ux-review/p2-first-run/`, gerendert mit `design/proposals/ux-review/render.mjs` (390 × 844 @3x).

## 1. Ist-Stand

### Wie das Demo-Projekt Musterweg 12 heute erreichbar ist

Ein Endnutzer mit Release-Build kommt **gar nicht** an das Demo-Projekt. Erreichbar ist es nur in Entwickler- und Testbuilds:

- **iOS, Debug-Build ohne Backend-IDs:** `AuthSelector.select` liefert `DemoAuth`, wenn `config.projectId == nil && isDebug`
  (`ios/Baupilot/Backend/AuthSelector.swift`). `DemoAuth.logIn` nimmt jede Eingabe an (`ios/Baupilot/Backend/DemoAuth.swift`).
  `AppServices.compose` setzt `seedsDemo = config.projectId == nil || isProbe` und lädt dann das Fixture `baupilot.json`
  in den lokalen Speicher (`ios/Baupilot/App/AppServices.swift`, Z. 195–200). Kurz: Anmelden mit beliebigen Daten zeigt Musterweg 12.
- **iOS-Startargumente (nur DEBUG):** `-BaupilotProbe` (In-Memory-Speicher, Demo-Login, Fixture),
  `-BaupilotScreen …` (reine Demo-Zusammenstellung `AppServices.demo`: `MockRepository` + `NoAppActions`), XCTest-Host
  ebenfalls `.demo` (`ios/Baupilot/App/AppEnvironment.swift`, `resolve`). `-BaupilotScreen` springt über
  `ios/Baupilot/Debug/DebugScreens.swift` direkt auf einzelne Screens.
- **iOS, Release mit Backend:** kein Demo-Projekt („M10 decision 3, 06.12.2026“, Kommentar in `AppServices.swift` Z. 195);
  Release ohne Backend-IDs: `UnconfiguredAuth`, niemand kommt hinein.
- **Android, Debug-Build ohne Backend:** `AuthSelector.select` → `DemoAuth` bei `isDebug && !config.isConfigured`
  (`android/app/src/main/java/de/baupilot/backend/AuthSelector.kt`, `DemoAuth.kt`: jedes Login klappt);
  `repository.seedsDemoProject = !config.isConfigured` (`android/app/src/main/java/de/baupilot/BaupilotApplication.kt`, Z. 101).
  Release mit Backend: kein Demo-Projekt; Release ohne Backend: `UnconfiguredAuth`.
- **Android Galerie:** eigene Debug-Activity (`android/app/src/debug/java/de/baupilot/gallery/GalleryActivity.kt`), zeigt Komponenten, nicht das Projekt.
- Ein Demo-Menü im Debug-Bereich, das in der laufenden App auf Musterweg 12 umschaltet, gibt es nicht. Auch „Bauvorhaben
  wechseln“ zeigt Musterweg 12 mit Backend nicht an.

Ob die App das Demo-Projekt zeigt, entscheidet `isDemoProject()` (iOS `ios/Baupilot/Data/BackendRepository.swift` Z. 33/51,
Android `AppData.kt` Z. 500). Daran hängen schon heute: kein „Heute wichtig“, keine Zeitplan-Karte, kein Sync-Banner, Platzhalter ohne Aktion.

### Die beiden bestehenden Karten

- **„Heute wichtig“** (MA-21a, `docs/ux-review-maengel.md`): ganz oben auf der Übersicht, nur echte Projekte, höchstens
  drei Einträge, ohne Einträge keine Karte. iOS `ios/Baupilot/Screens/Home/HomeScreen.swift` (`importantCard`, vor der
  Phasenkarte), Android `android/app/src/main/java/de/baupilot/screens/home/HomeScreen.kt` (`ImportantCard`).
- **„Zeitplan an Ihr Haus anpassen“** (OB-35a/b, `docs/ux-review-onboarding.md`): steht **im Zeitplan-Tab**, nicht auf der
  Übersicht (iOS `ios/Baupilot/Screens/Schedule/ScheduleScreen.swift` Z. 22, Android `.../screens/schedule/ScheduleScreen.kt` Z. 174).
  Zustand lokal je Projekt-ID: `HausPrefs.isSettled` (`ios/Baupilot/Schedule/HausPrefs.swift`), wahr nach „Übernehmen“
  **oder** „Nicht mehr anzeigen“ – die beiden Fälle werden heute nicht unterschieden.
- Übersicht eines frischen echten Projekts heute: dieselbe Gliederung wie die Demo, Phase 1 von 11, „Als Nächstes benötigt“
  mit den nächsten Gewerken („Noch keine Angebote“ · „Anfragen“, `RealProject.homeTrades()` in `ios/Baupilot/App/AppData.swift`
  Z. 1991), Dokumente 0. Es gibt keinen Hinweis, was als Erstes zu tun ist.

## 2. Vorschlag

### a) Karte „Erste Schritte“ (echte Projekte)

- Vier Schritte, jeweils eine antippbare Zeile (iOS ≥ 52 pt, Android ≥ 56 dp, Chevron):
  1. **Fragen zum Bauvorhaben beantworten** → Haus-Fragen, Frage 1 (wie „Fragen beantworten“ der Zeitplan-Karte).
  2. **Erstes Angebot hinzufügen** → Gewerk-Seite des ersten offenen Gewerks (wie „Angebote für … einholen“ in „Ihr Plan steht“).
  3. **Bauleitung oder Handwerker einladen** → „Beteiligte einladen“.
  4. **Erste Abnahme vorbereiten** → Abnahme des Gewerks der aktuellen Phase.
- Zustand nie nur über Farbe: erledigt = Häkchen im Kreis **und** zweite Zeile „Erledigt“, Titel gedämpft; offen = leerer
  Ring. Screenreader: „Erledigt: …“ / „Offen: …“; Kartenlabel „Erste Schritte, 1 von 4 erledigt“.
- Kopf: „Erste Schritte“, rechts „Ausblenden“ (Textschaltfläche, ≥ 44/48), darunter Fortschrittsbalken und „1 von 4“.
- Erledigte Zeilen bleiben antippbar (öffnen dasselbe Ziel), damit jede Zeile gleich funktioniert.
- Verschwindet, wenn alle vier erledigt sind oder „Ausblenden“ gewählt wurde; kommt nicht zurück.
- Nur Rolle Bauherr/Architekt oder unbekannte Rolle (gleiche Regel wie OB-35a); nie im Demo-Projekt.
- Optik aus vorhandenen Bausteinen: iOS r18-`surface`-Karte wie die Phasenkarte, Zeilen wie die Gewerkliste, „Erledigt“-Grün
  = `oFg`/`oSoft`; Android `surfaceContainer`-Karte wie „Heute wichtig“, Titel in `primary`, Häkchen auf `primary`.
  Neue Farben: keine (alle Werte aus vorhandenen Prototyp-Themes: iOS `danger`, `oSoft`, `oFg`; Android `outlineVariant`, `onPrimary`, `okFg`).

### Vorrangregel (keine drei Karten übereinander)

Reihenfolge oben auf der Übersicht, höchstens **eine volle Karte plus eine Zeile**:

| Lage | Oben auf der Übersicht |
|---|---|
| „Heute wichtig“ hat Einträge | 1. „Heute wichtig“ (voll) · 2. „Erste Schritte“ **kompakt**: eine Zeile „Erste Schritte“ / „Weiter: <nächster offener Schritt>“ mit Kachel „2/4“, öffnet den nächsten offenen Schritt |
| „Heute wichtig“ leer, Schritte offen | „Erste Schritte“ voll |
| alles erledigt oder ausgeblendet | nichts davon (heutiger Zustand) |
| Demo-Projekt | nur das Banner „Beispielprojekt“ |

- Begründung: „Heute wichtig“ ist zeitkritisch (überfällige Mängel, fällige Abnahme), „Erste Schritte“ ist Orientierung –
  Dringendes gewinnt, Orientierung bleibt mit einer Zeile erreichbar.
- „Zeitplan an Ihr Haus anpassen“ bleibt, wo es ist (Zeitplan-Tab); auf der Übersicht übernimmt Schritt 1 diese Rolle.
  Beide hängen am selben Zustand: wer die Fragen übernimmt, hakt Schritt 1 ab und die Zeitplan-Karte verschwindet.
  „Nicht mehr anzeigen“ (Zeitplan) und „Ausblenden“ (Übersicht) wirken jeweils nur auf ihre eigene Karte.
- Das Sync-Banner (FB-17b) ist ein Statusstreifen, keine Karte, und steht unabhängig davon ganz oben.

### b) „Beispiel ansehen“ und Beispielmodus

- **Login:** iOS unter „Neu hier? Konto erstellen“ die Zeile „Erst umschauen? Beispiel ansehen“ (≥ 44 pt);
  Android unter „Konto erstellen“ eine Textschaltfläche mit Augensymbol „Beispiel ansehen“ (48 dp).
- **Konto erstellen:** dieselbe Zeile unter der Datenschutz-Zustimmung (iOS 44 pt, Android 48 dp).
- **Leerzustand ohne Bauvorhaben:** unter dem Text eine Nebenschaltfläche „Beispiel ansehen“ (iOS weiße Fläche mit Rahmen,
  44 pt; Android Outlined Button 40 dp mit 48-dp-Trefferfläche). Die Hauptaktion „Bauvorhaben anlegen“ bleibt unten.
- **Übersicht im Beispielmodus:** Banner unter der Kopfzeile (iOS `aSoft`/`aFg`, Android `tertiaryContainer`, damit es sich
  von der Phasenkarte abhebt), Rolle „status“: Symbol ⓘ, „Beispielprojekt“, „Ein Haus mitten im Bau, mit Musterdaten. Hier wird
  nichts gespeichert.“ und die volle Schaltfläche **„Eigenes Bauvorhaben anlegen“**:
  ohne Konto → „Konto erstellen“, danach Leerzustand → „Bauvorhaben anlegen“; mit Konto (aus dem Leerzustand) → direkt „Bauvorhaben anlegen“.
- Die übrigen Tabs im Beispielmodus: Vorschlag schmaler Streifen „Beispielprojekt · Eigenes anlegen“ in derselben Position
  wie das Sync-Banner (nicht gerendert, siehe offene Fragen).

## 3. Entscheidungen und warum

- **Vorher-Bild der Übersicht:** für alle drei Übersicht-Bilder der heutige Prototyp `IosHome`/`AndHome` (Musterweg 12),
  weil `design/prototype` keinen Zustand „frisches Projekt“ hat. Der Leerzustand wäre der Bildschirm *vor* dem Anlegen, nicht
  die Übersicht danach. Das Nachher-Bild „neu“ zeigt deshalb auch geänderte Daten (Lindenweg 3, Phase 1, 0 Dokumente) –
  abgeleitet aus `RealProject` (`AppData.swift`) und dem UI-Test-Projekt „Haus Lindenweg“ (`AppServices.swift` Z. 205 ff.).
- **Tag 1 = Schritt 1 erledigt:** Wer ein Bauvorhaben anlegt, läuft heute durch Haus-Fragen → „Ihr Plan steht“ → „Zur Übersicht“.
- **Kompakt statt Weglassen**, wenn „Heute wichtig“ da ist: sonst verschwände der Fortschritt genau dann, wenn das Projekt anläuft.
- **Kachel „2/4“** im Kompaktmodus statt eines Rings: dasselbe Muster wie die KW-Kachel (iOS) bzw. der Initialen-Avatar (Android).
- **Kein Konto für das Beispiel:** die Demo-Zusammenstellung gibt es schon (iOS `AppServices.demo` mit `MockRepository` und
  `NoAppActions`; Fixture ist in beiden Apps gebündelt). Sie wäre im Release-Build als „Beispielmodus“ freizugeben.
- **Banner nur im Beispielmodus**, nicht in der Demo-Zusammenstellung der Snapshots/Galerie: so bleiben die Home-Referenzen
  und -Goldens unverändert.
- **Wortlaut „Beispiel ansehen“** auf beiden Plattformen gleich; iOS mit Vorsatz „Erst umschauen?“ analog zu „Neu hier?“.

## 4. Bilder

Nebeneinander (Vorher hell · Nachher hell · Vorher dunkel · Nachher dunkel):

- `01-HomeNeu_ios.png` – Übersicht, neues Bauvorhaben Tag 1, „Erste Schritte“ voll (1 von 4), iOS
- `01-HomeNeu_android.png` – dasselbe, Android
- `02-HomeLaufend_ios.png` – laufendes Projekt: „Heute wichtig“ oben, „Erste Schritte“ kompakt (2/4), iOS
- `02-HomeLaufend_android.png` – dasselbe, Android
- `03-HomeDemo_ios.png` – Übersicht im Beispielmodus mit Banner und „Eigenes Bauvorhaben anlegen“, iOS
- `03-HomeDemo_android.png` – dasselbe, Android
- `04-Login_ios.png` – Login mit „Erst umschauen? Beispiel ansehen“, iOS
- `04-Login_android.png` – Login mit „Beispiel ansehen“, Android
- `05-Registrieren_ios.png` – Konto erstellen mit „Beispiel ansehen“, iOS
- `05-Registrieren_android.png` – dasselbe, Android
- `06-Leerzustand_ios.png` – Leerzustand ohne Bauvorhaben mit „Beispiel ansehen“, iOS
- `06-Leerzustand_android.png` – dasselbe, Android

Einzelbilder in `renders/`: `<Screen>_<ios|android>_<light|dark>.png`; Vorher `…_vorher.png`. Für die drei
Übersicht-Varianten gibt es ein gemeinsames Vorher `Home_<plattform>_<modus>_vorher.png`.

## 5. Offene Fragen

1. „Ausblenden“ endgültig, oder über Profil wieder einblendbar? (Vorschlag: endgültig; Profilzeile „Fragen zum Bauvorhaben“ bleibt ohnehin.)
2. In **bestehenden** echten Projekten zeigen? Schritte werden aus Daten abgeleitet, viele alte Projekte wären fast fertig. Alternative: nur Projekte, die nach dem Update angelegt werden (braucht ein Anlegedatum oder ein lokales Merkmal „auf diesem Gerät angelegt“).
3. Zählt für Schritt 3 auch eine angelegte Firma (`firms`), oder nur eine Einladung in die App?
4. Schritt 2: Ziel Gewerk-Seite oder direkt Dokumentimport mit Kategorie „Angebot“?
5. Beispielmodus: auf allen Tabs ein Streifen, oder nur auf der Übersicht? Darf man im Beispiel Formulare öffnen (heute Platzhalter ohne Aktion)?
6. MA-21c ist noch offen („Heute wichtig“ auch im Demo-Projekt?). Dieser Vorschlag zeigt im Beispielmodus kein „Heute wichtig“.
7. Soll „Beispiel ansehen“ auch in „Bauvorhaben wechseln“ stehen (für Nutzer mit eigenem Projekt)?
8. Handwerker-Rolle: statt „Erste Schritte“ eine eigene, kürzere Liste – oder gar nichts (Vorschlag: nichts)?

## 6. Was eine Umsetzung ändern würde

- **Login** (Zeile 1, `Main.dc.html`, `AndLogin.dc.html`): neue Prototypen und Referenzen `reference/{ios,android}/Login_{light,dark}.png`.
  iOS Zeilen 1–34 → App-Golden ≤ 1,5 % gegen die neue Vorlage (`docs/snapshot-goldens.md`); Android Zeilen 1–34 direkter Vergleich 0,5 % gegen die neue Referenz.
- **Konto erstellen** (Zeile 51, `IosRegistrieren`/`AndRegistrieren`) und **Leerzustand** (Zeile 50, `IosLeerzustand`/`AndLeerzustand`):
  neue Prototypen, Referenzen und Goldens nach M10-Regel (≤ 1,5 %, Seite-an-Seite-Bild).
- **Übersicht** (Zeile 2, `IosHome`/`AndHome`): Referenzen bleiben – „Erste Schritte“ erscheint nur in echten Projekten, das
  Banner nur im Beispielmodus. Neue Design-System-Bausteine mit Galerie-Snapshot: „Erste Schritte“ (voll und kompakt) und „Beispielprojekt-Banner“.
- Code: `HomeScreen` (iOS/Android) um zwei optionale Bereiche; `AppEnvironment`/`AppServices` (iOS) bzw. `BaupilotApplication` (Android) um einen Beispielmodus im Release-Build; Login-, Registrieren- und Leerzustand-Screens um die Aktion.

## 7. Backend / Schema

Kein neues Schemafeld nötig. Ableitung der Schritte aus vorhandenen Daten:

| Schritt | erledigt, wenn | Quelle |
|---|---|---|
| 1 Fragen beantworten | Haus-Fragen übernommen | heute nur lokal: `HausPrefs.isSettled` – vermischt „übernommen“ und „Nicht mehr anzeigen“. Braucht einen zweiten lokalen Schlüssel „übernommen“ (kein Schema). Nicht synchronisiert: auf einem zweiten Gerät bleibt Schritt 1 offen – wer das nicht will, braucht ein Feld an `projects` (z. B. `planApplied`), das wäre die einzige Schemaänderung. |
| 2 Erstes Angebot | mindestens ein Angebot im Projekt | Tabelle `offers` |
| 3 Einladen | mehr als ein Eintrag in `members` oder eine offene Einladung | `members`; offene Einladungen sind Appwrite-Team-Mitgliedschaften (`Teams.createMembership`, siehe `backend/appwrite/functions/projects/src`), offline nicht sichtbar → offline zählen nur angenommene Mitglieder |
| 4 Erste Abnahme vorbereiten | eine Abnahme begonnen (Status ≠ offen) oder ein Prüfschritt abgehakt | Tabellen `inspections`, `steps` |
| „Ausblenden“ | – | lokal je Projekt-ID, wie OB-35b (kein Schema) |

Beispielmodus: rein lokal aus dem gebündelten Fixture, kein Backend-Aufruf, kein Konto.
