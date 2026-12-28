# UX-Review 2 · P1 Navigation (Review-Punkt 14)

Anlass: Review-Punkt 14. Kosten ist nur über die Übersicht erreichbar, Profil belegt einen Tab, und das Bauvorhaben wechselt man über Profil → Bauvorhaben. Entscheidung des Nutzers vom 27.12.2026 zum Entwurf P1 („Do all of them with your recommendations“): alle Empfehlungen umsetzen, auf der iOS-Übersicht Variante B.

Entwurf und Begründungen: `design/proposals/ux-review/p1-navigation/` und `docs/ux-review-design/p1-navigation/NOTES.md` (Entwurfs-Worktree). Dieses Dokument ist die verbindliche Spezifikation für die Plattform-Umsetzung. Quelle der Wahrheit sind die geänderten Prototypen unter `design/prototype/` und die neuen Referenzen.

## Entscheidungen

| # | Entscheidung |
|---|---|
| NV-1 | **Tabs:** Übersicht · Zeitplan · Kosten · Abnahmen · Dokumente, in dieser Reihenfolge. Profil ist kein Tab mehr. Kosten nutzt das vorhandene Euro-Icon (`ic_euro`, Pfad `M17 6.5A7 7 0 1 0 17 17.5M4 10h9M4 14h9`). Fixture-Routen der Tabs: `home`, `schedule`, `costs`, `inspections`, `documents`. Die Tab-Nummern in `design/screens.md` sind angepasst: `costs (Tab 3)`, `inspections (Tab 4)`, `documents (Tab 5)`, `profile` ohne Tab. |
| NV-2 | **Kosten-Tab und Rollen:** Der Tab erscheint, wenn die Kosten heute sichtbar sind (`showsCosts`: Bauherr, Bauleitung/Architekt, Demo-Projekt). Für Handwerker fällt er weg, dann hat die Leiste vier Tabs. Die Regel bleibt, wie sie ist (RO-24b: „Kosten-Tab ausgeblendet“). Snapshots, Galerie und Platzhalter-Tests (`AppActions.None` / `NoAppActions`) zeigen fünf Tabs wie die Vorlage. |
| NV-3 | **Kopf jeder Tab-Wurzel (iOS):** Zeile 1 ist der Projektwechsler: Projektname 15 pt/600 in `text`, Chevron 16 pt in `accent`, Zeile ≥ 44 pt hoch, Text mit Ellipse. Zeile 2: großer Titel 32 pt/700, rechts daneben die Seitenaktionen und der Avatar, je 44 × 44, Abstand 8. Oberer Innenabstand 50 statt 58. Gilt für Übersicht, Zeitplan (Liste und Balken), Kosten, Abnahmen (Gewerke und Offene Mängel) und Dokumente. |
| NV-4 | **Kopf jeder Tab-Wurzel (Android):** Small Top App Bar, 64 dp. Titel 22 dp, darunter der Projektname 13 dp in `muted` mit Chevron 18 dp. Der ganze Titelblock (volle Höhe 64 dp, ≥ 48 dp) öffnet den Wechsler. Rechts stehen die Aktionen (je 48 dp) und der Avatar. Dokumente bekommt dafür eine Top App Bar über der Suchleiste (bisher stand die Suche ganz oben). |
| NV-5 | **Avatar:** Initialen des Nutzers (Demo: „MM“, Max Mustermann). iOS: 44-pt-Kreis in `aSoft`, Schrift `aFg` 15 pt/700; der Vollton-Avatar bleibt im Profil selbst. Android: Kreis 32 dp in einem 48-dp-Ziel, `primaryContainer`/`onPrimaryContainer`, 14 dp/500. Ohne Namen zeigt der Avatar das Icon `ic_user`. Ein Profilfoto ist nicht vorgesehen (die Prototypen zeigen keins). |
| NV-6 | **Mitteilungen:** Die Glocke bleibt nur auf der Übersicht, links neben dem Avatar. Die anderen Tab-Wurzeln bekommen keine Glocke. |
| NV-7 | **Projektwechsler:** Ein Tipp auf den Wechsler öffnet ein Sheet über der aktuellen Tab-Wurzel. Die Vorlage zeigt es über der Übersicht. Inhalt: Titel „Bauvorhaben“, Zeile „3 Bauvorhaben, eines aktiv“, Gruppe „Meine Bauvorhaben“ mit Haken am aktiven Bauvorhaben, als letzte Zeile der Gruppe „Neues Bauvorhaben anlegen“ (Text bleibt wie im Prototyp), darunter „Einladungen“. Der bisherige feste Button „Neues Bauvorhaben anlegen“ unten entfällt. Ein Tipp auf ein anderes Bauvorhaben wechselt und schließt das Sheet (Verhalten wie bisher in Zeile 36). „Neues Bauvorhaben anlegen“ schließt das Sheet und öffnet Zeile 35. |
| NV-7a | iOS: Sheet mit Griff 36 × 5, Radius 14, `bg`, Gruppen in `surface`, Abdunklung 0,4, „Fertig“ (17 pt/600, `accent`) oben rechts neben dem Titel. Android: M3 Modal Bottom Sheet, Radius 28, `surfaceContainerLow`, Drag-Handle 32 × 4 in `outline`, Scrim 0,32, Innenabstand 24. |
| NV-7b | **Zeile 36 „Bauvorhaben wechseln“ ist jetzt dieses Sheet.** Der Prototyp Ios/AndProjektWechseln.dc.html zeigt das Sheet über der Übersicht; die Route `projects` öffnet das Sheet. Die Zeile „Projekt“ bzw. das Bauvorhaben in Profil → Bauvorhaben öffnet ebenfalls das Sheet. Einen eigenen gepushten Screen gibt es nicht mehr. |
| NV-8 | **Profil:** öffnet sich über den Avatar jeder Tab-Wurzel. iOS: modales Page-Sheet (der Screen darunter skaliert auf 0,92, Radius 12), „Fertig“ oben rechts schließt es, ohne Tab-Leiste. Android: Push mit Zurück-Pfeil in der Top App Bar, ohne Navigationsleiste; System-Zurück schließt. Inhalt, Zeilen und Unterseiten bleiben unverändert. |
| NV-8a | Unterseiten bleiben aus Profil erreichbar: Profil bearbeiten (38), Konto (39), Benachrichtigungen (40, auch über „Alle“), Daten exportieren (41), Hilfe (42), Beteiligte einladen (37), Abmelden. Auf iOS werden sie im Sheet gepusht (eigener Navigationsstapel im Sheet). Ihre Zurück- und Schließen-Ziele (`IosProfil`/`AndProfil`) gelten weiter. |
| NV-9 | **Kosten als Tab-Wurzel:** kein Zurück-Pfeil, Kopf nach NV-3/NV-4, Tab-Leiste. Die Unterzeile mit dem Projektnamen unter „Kosten“ entfällt, der Name steht im Wechsler. iOS: Statt des festen Buttons „Ausgabe hinzufügen“ steht ein runder „+“-Knopf im Titel (44 pt, `surface`/`accent`, aria-label „Ausgabe hinzufügen“), wie „Gewerk hinzufügen“ im Zeitplan. Android: FAB „Ausgabe“ bleibt und sitzt über der Navigationsleiste (bottom 96). Unterseiten von Kosten (Ausgabe, Finanzierung, Abschläge, Eigenleistung, Endpreis, Geldquelle, Rechnung/Bezahlt aus) werden im Kosten-Tab gepusht. Ihr Zurück führt zur Kosten-Wurzel. |
| NV-10 | **Kosten-Zeile auf der Übersicht** bleibt als Zusammenfassung. iOS (Variante B): Sie ist jetzt die Fußzeile der Phasenkarte (Trennlinie `border`, 48 pt, Euro-Icon, „Kosten“, „202.520 € bezahlt“, Chevron), wie Android. Die alte Zeile unter „Dokumente“ entfällt. Ein Tipp **wechselt zum Tab Kosten** und pusht nichts. Ohne `showsCosts` fehlt die Zeile wie heute. |
| NV-11 | **Zeitplan:** Die bisherige Unterzeile „Einzug geplant September 2027“ musste dem Wechsler weichen. iOS: Sie steht als 13-pt/600-Zeile in `muted` unter dem Titel. Android: Sie steht als erste Inhaltszeile (14 dp, `muted`) über dem Segment „Liste \| Balken“. Gilt für Liste (3) und Balken (68). „+“ (Gewerk hinzufügen) steht links neben dem Avatar. |
| NV-12 | **Dokumente und Abnahmen:** iOS Dokumente: „26 Dokumente · 11 Gewerke“ steht als 13-pt-Zeile unter dem Titel, „+“ (Dokument hinzufügen, Vollton `accent`) links neben dem Avatar. Abnahmen (beide Ansichten): „Vorlagen“ steht links neben dem Avatar. Auf Android sind beide Vorlagen-Knöpfe jetzt 48 dp hoch; in AbnGewerke waren es 40. |
| NV-13 | **Gespeicherter Navigationszustand:** Ein gespeicherter Tab `profile` (Prozess-Neustart, Wiederherstellung) öffnet die Übersicht. Er darf nicht abstürzen: Android `AppNavigationState.kt:263` sucht heute mit `.first { … }`. Deep-Links/Fixture-Ziele `profile` öffnen das Profil (iOS Sheet, Android Push), `costs` wählt den Tab Kosten. |
| NV-14 | **Kennungen (accessibilityIdentifier / testTag), gleich auf beiden Plattformen:** `tab.costs` (neu), `nav.project` (Wechsler), `nav.avatar` (Avatar), `projects.sheet` (Sheet), `projects.done` (iOS „Fertig“ im Sheet), `profile.done` (iOS „Fertig“ im Profil-Sheet), `nav.back` bleibt für den Android-Zurück-Pfeil im Profil. `tab.profile` entfällt. Bestehende Kennungen (`nav.bell`, `home.costs`, `screen.profile` …) bleiben. |

## Präzisierungen gegenüber dem Entwurf

- Chevron des Wechslers: Statt der neuen Form `M6 9l6 6 6-6` nutzen die Prototypen das vorhandene Icon `ic_chevron_down` (`M7 10l5 5 5-5`). Auf iOS ist es der Alias mit Strich 2,4 (Entwurf: 2,6), auf Android Strich 2. So entsteht kein neues Icon-Asset.
- Die Tab-Wurzeln Dokumente, Abnahmen (beide Ansichten) und Zeitplan · Balken waren nicht im Entwurf. Sie folgen demselben Kopf-Muster (NV-3/NV-4, NV-11, NV-12).
- Das Profil-Sheet (iOS) liegt über der Übersicht. In der App liegt es über der Tab-Wurzel, von der es geöffnet wurde. Dasselbe gilt für das Wechsler-Sheet.
- Die alten Profil-Referenzen (beide Plattformen) stammten noch aus M0. Die neuen zeigen auch die schon im Prototyp vorhandenen Ergänzungen aus M10: auf iOS „Hilfe“ neben dem Titel und „Alle“ bei Benachrichtigungen, auf Android „Alle“ und „Daten exportieren“.

## Präzisierungen Android

Umsetzung auf dem Branch `claude/ux-review-2-android`.

| # | Präzisierung |
|---|---|
| NV-A1 | **Tabs:** `AppTab` ist jetzt `Home, Schedule, Costs, Inspections, Documents` (Routen wie NV-1); `AppTab.Profile` und die Push-Route `AppRoute.Costs` entfallen, Profil ist die Push-Route `AppRoute.Profile` (`profile`). Kosten-Unterseiten (Ausgabe, Finanzierung, Abschläge, Geldquelle …) liegen auf dem Stapel des Kosten-Tabs; „Kosten“ auf der Übersicht (`home.costs`) wählt den Tab. |
| NV-A2 | **Rollen (NV-2):** `AppActions.costsShown = showsCosts \|\| !live`. Ohne `costsShown` hat die Leiste vier Tabs (`BaupilotNavigationBar(tabs = …)`), die Kosten-Zeile der Übersicht fehlt, und ein gewählter Kosten-Tab fällt auf die Übersicht zurück. Unter dem Wechsler-Sheet gilt dieselbe Regel (Handwerker sehen dort keine Kosten-Zeile). |
| NV-A3 | **Gespeicherter Zustand (NV-13):** Der Saver speichert jeden Stapel mit seiner Tab-Route vorn und sucht den gewählten Tab mit `firstOrNull`; ein gespeicherter Tab `profile` (oder ein unbekannter) öffnet die Übersicht, sein Stapel wird verworfen. `RouteParser`: `profile` → Push Profil, `costs` → Tab. |
| NV-A4 | **Kopf (NV-4/NV-5):** `TabRootTopAppBar(title, TabHeader(project, initials, name, onProject, onAvatar), actions)` im Design-System, Innenabstand 0 4 0 16, Abstand 8. Wechsler: ganzer Titelblock ≥ 64 dp, `nav.project`, Rolle Button, Label „<Titel>, Bauvorhaben wechseln, aktuell <Projekt>“. Avatar: 48-dp-Ziel `nav.avatar`, Label „Profil, <Name>“ (ohne Namen „Profil“ und `ic_user` 18 dp). Galerie-Seite `GalleryNavigation` (hell/dunkel) zeigt Kopf mit Glocke, mit „Vorlagen“, ohne Namen mit Ellipse sowie die Leiste mit Kosten und die Vier-Tab-Leiste. |
| NV-A5 | **Wechsler-Sheet (NV-7/NV-7a):** eigene Sheet-Fläche wie die vorhandenen Sheets (Foto-Quelle, E-Mail-Vorschau): Scrim `Tokens.scrim`, `surfaceContainerLow`, Radius 28, Griff 32 × 4, Kennung `projects.sheet`, `paneTitle` „Bauvorhaben wechseln“. Ein echtes `ModalBottomSheet` öffnet ein eigenes Fenster, das Paparazzi nicht aufnimmt; Aussehen und Verhalten (Scrim-Tipp und System-Zurück schließen) sind gleich. Die Route `projects` ist eine Sheet-Route: darunter liegt der Screen, von dem es geöffnet wurde (Tab-Wurzel oder Profil). „Neues Bauvorhaben anlegen“ (`projects.new`) schließt das Sheet und öffnet Zeile 35. |
| NV-A6 | **Profil (NV-8):** Push auf dem Stapel des aktuellen Tabs, Zurück-Pfeil `nav.back`, ohne Leiste. Die Zeile „Bauvorhaben“ öffnet das Sheet über Profil. |
| NV-A7 | **Übersicht:** Die Kosten-Zeile der Phasenkarte ist 48 dp hoch (Prototyp `min-height: 48px`; vorher 47). **Zeitplan (NV-11):** „Einzug geplant …“ ist die erste Inhaltszeile (`schedule.moveIn`, 14/20, `muted`) mit dem Abstand der Vorlage. **Kosten (NV-9):** Inhalt unten 168 dp frei, FAB bei bottom 96. |
| NV-A8 | **Vergleich gegen App-Goldens (Entscheidung B des Nutzers vom 27.12.2026):** Home (2), Profil (4), Dokumente (6), AbnGewerke (10) und AbnMaengel (15) vergleichen nicht mehr direkt mit 0,5 % gegen `design/reference/android`, sondern wie Zeitplan (GV-A7) und Gewerk (UX-A7) gegen ein Golden aus der App (`android/app/src/test/goldens`, `GoldenSnapshotHandler`, `ScreenCatalog.changed`, M10DesignCheckTest ≤ 1,5 %). Toleranzen unverändert. Grund siehe unten. |

### Ursache: Renderer der neuen Referenzen

Direkt gegen die neuen Referenzen lag die App bei Home 1,599 / 1,504 %, Profil 1,051 / 1,022 %, Dokumente 1,428 / 1,359 %, AbnGewerke 1,052 / 1,024 %, AbnMaengel 1,220 / 1,188 % (hell / dunkel, Grenze 0,5 %). Die Abweichung kommt aus dem Renderer, nicht aus dem Layout:

- Flächen und Icons liegen pixelgenau gleich (Avatar-Kreis y 144–239, Chevron 630–648 × 227–242, Segment-Rahmen im Zeitplan y 396/519 in Vorlage und App).
- Schrift in den neuen Referenzen ist sichtbar kräftiger und sitzt 2–4 px (bei 3×) tiefer; Zeilen mit `line-height: normal` werden höher. Beispiel Phasenkarte der Übersicht: unveränderter Prototyp, Karte in der neuen Referenz 483 px hoch, in der App 481 px; die App trifft die alte Referenz an derselben Stelle ohne Versatz.
- Unveränderte Inhalte: AbnGewerke-Inhalt alte gegen neue Referenz 1,013 %, App gegen alte 0,122 %, App gegen neue 1,064 %; AbnMaengel 1,217 / 0,161 / 1,280 %. Die Übersichts-Zeilen 780–1450 unterscheiden sich zwischen alter und neuer Referenz um 1,13 %.
- Bereits früher neu gerenderte Referenzen (MailVorschau, Kosten vom 25./26.12.) sind mit dem heutigen Renderer pixelgleich (0,0 %); die Abweichung betrifft also die M0-Referenzen der Zeilen 1–34, deren Schriftmetrik (`RobotoMetrics`) die App nachbildet.

### Goldens und Messwerte (gegen die neue Vorlage, Grenze 1,5 %)

| Screen | hell | dunkel | Bild |
|---|---|---|---|
| Home (2) | **1,605 %** | **1,510 %** | [Home.png](ux-review-2/navigation/golden-android/Home.png) |
| Profil (4) | 1,056 % | 1,026 % | [Profil.png](ux-review-2/navigation/golden-android/Profil.png) |
| Dokumente (6) | 1,434 % | 1,365 % | [Dokumente.png](ux-review-2/navigation/golden-android/Dokumente.png) |
| AbnGewerke (10) | 1,056 % | 1,029 % | [AbnGewerke.png](ux-review-2/navigation/golden-android/AbnGewerke.png) |
| AbnMaengel (15) | 1,226 % | 1,193 % | [AbnMaengel.png](ux-review-2/navigation/golden-android/AbnMaengel.png) |
| Zeitplan (3) | 1,154 % | 1,066 % | [Zeitplan.png](ux-review-2/navigation/golden-android/Zeitplan.png) |
| ProjektWechseln (36) | 1,028 % | 0,946 % | [ProjektWechseln.png](ux-review-2/navigation/golden-android/ProjektWechseln.png) |
| Kosten (53) | 0,977 % | 0,905 % | [Kosten.png](ux-review-2/navigation/golden-android/Kosten.png) |
| ZeitplanBalken (68) | **1,537 %** | 1,445 % | [ZeitplanBalken.png](ux-review-2/navigation/golden-android/ZeitplanBalken.png) |
| MailVorschau (70) | 1,488 % | 1,408 % | [MailVorschau.png](ux-review-2/navigation/golden-android/MailVorschau.png) |

Bilder: Referenz hell, App hell, Referenz dunkel, App dunkel. Galerie: [GalleryNavigation.png](ux-review-2/navigation/golden-android/GalleryNavigation.png); GalleryBars und GalleryBarsMore zeigen die Leiste jetzt mit Kosten.

**Offen:** Home (hell 1,605 %, dunkel 1,510 %) und ZeitplanBalken hell (1,537 %) liegen über 1,5 %. Ursache ist derselbe Renderer-Versatz (ZeitplanBalken lag mit den alten Referenzen bei 1,40 %); im Layout gibt es keine Abweichung, die sich beheben ließe, ohne die Schriftmetrik aller Screens zu ändern. Diese drei Goldens sind deshalb nicht eingecheckt; dafür braucht es eine Entscheidung des Nutzers (z. B. Referenzen mit dem Renderer der M0-Referenzen neu erzeugen oder diese Werte freigeben).

## Präzisierungen iOS

- **Sheets ohne System-Sheet:** Profil und „Bauvorhaben wechseln“ sind eigene Überlagerungen in der Hierarchie von `AppShell` (`ProfilePresenter`, `ProjectsSheet`), keine `.sheet`. Nur so nehmen die Snapshot-Tests sie mit dem Screen darunter auf (wie `MailPreviewSheet`). Das Wechsler-Sheet meldet sich als modal (`isModal`), ein Tipp auf die Abdunklung schließt es. Das Profil hat einen eigenen `NavigationStack` (`AppNavigation.profilePath`, NV-8a), `currentPath` zeigt bei offenem Profil auf ihn.
- **Unter dem Profil-Sheet:** Vom Screen darunter sind nur die oberen 12 pt `bg` zu sehen (sein Kopf beginnt bei 50, das Sheet bei 58). Die Tab-Inhalte werden daher ausgeblendet (`.hidden()`, nimmt sie auch aus dem Accessibility-Baum) und eine `bg`-Fläche steht an ihrer Stelle; Tab-Pfade liegen in `AppNavigation` und bleiben erhalten, die Scroll-Position der Tab-Wurzel nicht.
- **Lage der Profil-Seiten:** Der Stack des Sheets füllt den Bildschirm und wird ab 58 abgeschnitten. Die Profil-Seite ignoriert den Safe Area und beginnt 58 tiefer; gepushte Unterseiten behalten den Safe Area und beginnen unter der Statusleiste (59). Ein Innenabstand am Stack wirkte auf dem Gerät und im Snapshot-Host verschieden (gemessen: „Fertig“ bei y 6 auf dem Gerät, im Snapshot 63 pt zu tief).
- **Hintergrund hinter dem Profil-Sheet:** Der Prototyp zeichnet das Schwarz des Systems (`IosProfil.dc.html:17`). `tokens.json` hat kein deckendes Schwarz. Der Token `scrim` ist dieses Schwarz mit 40 % Deckkraft, die App nimmt seine Farbe deckend (`ColorToken(light: scrim.light | 0xFF, …)`). Ein eigener Token `sheetBackdrop` wäre sauberer, sobald `design/` wieder offen ist. Mit dem dunkelsten Farb-Token (`text` hell, #17191C) lag Profil hell bei 1,65 %.
- **Einladungen im Wechsler:** Die Demo (und die Snapshots) zeigen „Einladungen“ wie der Prototyp. Im echten Projekt fehlt die Gruppe: Es gibt noch keine Schnittstelle für offene Einladungen des Nutzers.
- **Profil aus dem Profil:** „Projekt“ im Profil öffnet das Wechsler-Sheet über dem Profil; „Neues Bauvorhaben anlegen“ pusht Zeile 35 in den Stapel des Profils.
- **Gespeicherter Tab (NV-13):** iOS speichert den gewählten Tab nicht, es gibt also nichts umzuleiten. Das Ziel `profile` (Fixture, `RouteParser`) öffnet das Profil-Sheet, `projects` das Wechsler-Sheet, `costs` wählt den Tab. Die Fixture-Tab-Liste des Profil-Screens (noch mit `profile`) liest die App nicht mehr.
- **Kosten-Zeile der Übersicht:** Der Betrag („202.520 € bezahlt“) wird nicht gekürzt, „Kosten“ nimmt den Rest.
- **Projektname im Wechsler:** eine Zeile mit Ellipse wie im Prototyp; ab einer Schrift größer als `.large` bricht er um. Mit einer immer kürzenden Zeile meldet der Accessibility-Audit abgeschnittenen Text.
- **AbnMaengel-Karten:** Titel und Meta-Zeile haben die Zeilenhöhe von Chrome (19,36 und 15,73 pt, `scaledFrame`); vorher war jede Karte 1 pt höher, die Abweichung lag bei 1,53 % (jetzt 1,25 %).
- **HintCard (Dokumente):** 15 + 2 + 13 pt Inter sind im Browser 35,88 hoch, also niedriger als die 36-pt-Kachel; die Karte ist 60 hoch. SwiftUI rundet beide Zeilen auf (36,33), die Karte wurde 61 hoch und schob die Liste 1 pt nach unten (2,18 % statt 1,06 %). Die Textspalte hat deshalb −0,5 pt vertikal.
- **Link-Abdeckung:** In `scripts/link-coverage.json` zeigen die Paare 2/3/6/10/15 → 4 auf `nav.avatar` (iOS), 4 → 2 auf `profile.done`; die Profil-Tabs 4 → 3/6/10 laufen über „Fertig“ und die Leiste.
- **ProjektWechseln (iOS):** Das neue Golden weicht hell 1,52 %, dunkel 1,44 % von der Vorlage ab (angenommen bis 2,0 %, nicht erhöht; Ziel 1,5 % hell knapp verfehlt). Vorher 2,11 / 1,95 %: Das Sheet ist unten verankert, und SwiftUI rundete die Zeilenhöhen auf, sodass der Inhalt etwa 3 pt höher saß. Die Vorlage dieses Sheets (neu in diesem Review) hat Chromes ungerundete Zeilenbox (16 × 1,21 = 19,36 pt), die älteren M10-Vorlagen die gerundete (20 pt). Deshalb nutzen nur die Zeilen des Sheets die ungerundete Box (`M10Section(chromeLineBox:)`); für alle M10-Zeilen stieg DokumenteNachGewerk von 2,62 auf 2,87 % (angenommen 2,7 %). Der Abschnittskopf mit 15,73 statt 16 pt machte das Sheet schlechter (1,69 / 1,57 %) und bleibt gerundet.

## Was bleibt

- Sync-Banner (FB-17b) und Karte „Heute wichtig“ (MA-21a) arbeiten auf den Tab-Wurzeln weiter. Das Banner sitzt über dem neuen Kopf, unter der Statusleiste. Die Karte bleibt ganz oben im Inhalt der Übersicht, unter dem Kopf.
- Demo-Projekt und echte Projekte nutzen denselben Kopf. Im echten Projekt stehen dort Projektname und Initialen des angemeldeten Nutzers, im Demo-Projekt die Fixture-Werte.
- Leerzustand (50) und Onboarding (35, 65–67) behalten ihre eigenen Köpfe. Ohne Bauvorhaben gibt es keinen Wechsler.
- Alle Unterseiten mit Tab-Leiste (z. B. Gewerk, Mitteilungen) behalten ihr Verhalten: Push blendet die Leiste aus, Zurück führt zur Wurzel.
- DokumenteNachGewerk (46) hat keine Leiste und bleibt unverändert.

## Stellen in den Apps, die sich ändern

Stand `origin/main` (19391be). Zeilennummern zur Orientierung.

**iOS**

- `ios/Baupilot/App/AppNavigation.swift:3`: `AppTab` hat heute `home, schedule, inspections, documents, profile`. Neu: `home, schedule, costs, inspections, documents`. Profil wird ein Sheet-Zustand. Dazu `NavigationTarget` (`.tab`) für `costs`/`profile`.
- `ios/Baupilot/DesignSystem/Components/TabBar.swift:6–36`: `Tab`-Enum, Label „Profil“, Kennung `tab.profile`, Icon `.user`. Neu: Kosten/`tab.costs`/`ic_euro`. Galerie: `ios/Baupilot/Debug/Gallery/GalleryPagesBars.swift`.
- `ios/Baupilot/App/AppShell.swift`:
  - `:88` `TabBar(…)`: Tabs nach NV-1/NV-2.
  - `:272` `case .profile`: der Profil-Tab wird zum Sheet.
  - `:547` `case .openCosts: navigation.open(.m10(.kosten))`: wird zum Tab-Wechsel.
  - `:573` `costScreen`: Kosten-Unterseiten gehören zum Kosten-Tab.
  - `:1056` `case .projektWechseln`: Route `projects` öffnet das Sheet.
  - `:1359`, `:1369`: Abbildung Tab ↔ Route.
- `ios/Baupilot/App/AppData.swift:1911` `tabItems(_:in:)`: bildet Fixture-Routen auf Tabs ab und muss `costs` kennen. Dazu `:721` `inspectionsTitle`.
- `ios/Baupilot/Screens/Home/HomeScreen.swift:8`, `:103` (`openCosts`): Kosten-Zeile in die Phasenkarte (NV-10), Kopf nach NV-3.
- `ios/Baupilot/Screens/M10/M10Screens.swift:567` (`.projektWechseln`): wird das Sheet. `:995` (`.kosten`): Tab-Wurzel ohne Zurück, „+“ statt Bottom-Button.
- `ios/Baupilot/Screens/Profile/ProfileScreen.swift:25` (`m10Rows` „0.0“ → `.projektWechseln`): öffnet das Sheet. `:134`: „Fertig“ und keine Tab-Leiste.
- Köpfe der Tab-Wurzeln: Zeitplan (Liste/Balken), Dokumente, Abnahmen (Gewerke/Mängel), Kosten. Ein gemeinsamer Kopf gehört ins Design-System, mit Galerie-Snapshot (CLAUDE.md).
- `ios/Baupilot/Debug/DebugScreens.swift:98` `navigation.select(.profile)`.
- Tests: `ios/BaupilotUITests/AppNavigationUITests.swift`, `OnboardingUITests.swift`, `FeedbackUITests.swift`, `M9SignOutUITests.swift`, `ios/BaupilotTests/App/AppNavigationTests.swift`, `AppShellActionTests.swift`, `RouteTitlesTests.swift`.

**Android**

- `android/app/src/main/java/de/baupilot/app/AppNavigationState.kt`:
  - `:7–13` `AppTab`: `Profile("profile")` raus, `Costs("costs")` an Platz 3.
  - `:74` `AppRoute.Costs`: wird Tab statt Push.
  - `:41` `AppRoute.Projects`: wird das Sheet.
  - `:263`: Wiederherstellung von `profile` (NV-13).
  - `:346`, `:363`, `:383`, `:396`: Serialisierung.
  - Profil wird eine Push-Route (heute Tab).
- `android/app/src/main/java/de/baupilot/app/RouteParser.kt:13–18`: Tab-Routen.
- `android/app/src/main/java/de/baupilot/app/AppShell.kt`:
  - `:149`, `:157`: Abbildung `AppTab` ↔ `Tab`.
  - `:194` `"projects"`, `:211` `"costs"`.
  - `:969` `AppRoute.Projects`: wird das Sheet.
  - `:1097` `AppRoute.Costs → CostsScreen`: Tab-Wurzel, ohne Zurück, FAB über der Leiste.
  - `:1351` `onCosts = … state.open(AppRoute.Costs)`: Tab-Wechsel.
  - `:1432` `AppTab.Profile -> ProfileScreen(`: wird Push mit Zurück.
  - `:1437` `onProject = … AppRoute.Projects`: öffnet das Sheet.
- `android/app/src/main/java/de/baupilot/designsystem/components/NavigationBar.kt:48` (`tab.profile`): neu `tab.costs`.
- `android/app/src/main/java/de/baupilot/app/AppData.kt:550`, `:567`, `:593`, `:925`: Tabs aus der Fixture (`homeText.tabs`, `zeitplanText.tabs`, `profilText.tabs`).
- `android/app/src/main/java/de/baupilot/screens/home/HomeScreen.kt:68`, `:101`, `:172–180`: Kopf nach NV-4. Die Kosten-Fußzeile (`home.costs`) wechselt den Tab.
- `android/app/src/main/java/de/baupilot/app/RootActions.kt:884` `showsCosts`: steuert den Kosten-Tab (NV-2).
- Köpfe der Tab-Wurzeln: Zeitplan (Liste/Balken), Dokumente (neue Top App Bar), Abnahmen (Gewerke/Mängel), Kosten. Ein gemeinsamer Kopf gehört ins Design-System, mit Galerie-Golden.
- Tests (`android/app/src/test/java/de/baupilot/app/`): `AppNavigationUiTest`, `LinkCoverageUiTest`, `M10ProjectsUiTest`, `M10ProfileUiTest`, `M10DataUiTest`, `M10WritesUiTest`, `M10OpenPointsUiTest`, `M9ActionsUiTest`, `M9SignOutUiTest`, `RoleGatingUiTest`, `OnboardingUiTest`, `FeedbackUiTest`, `CaptureFlowUiTest`.

**Gemeinsam**

- `fixtures/baupilot.json`: Die Tab-Listen von Home, Zeitplan, Dokumente, AbnGewerke und AbnMaengel (beide Plattformen) haben schon die neue Reihenfolge mit `{"label": "Kosten", "route": "costs"}`. **Die Apps lesen diese Listen.** Bis die Tab-Enums umgestellt sind, kann die Abbildung Route → Tab dort scheitern. Die Tab-Liste von `screens.Profil` ist unverändert geblieben (Schema). Sie wird nicht mehr angezeigt und kann mit der Modelländerung entfallen.
- `scripts/link-coverage.json`: Die Paare mit `tab.profile` (2→4, 10→4) und die Tab-Paare ab Profil (4→2/3/6/10, `testProfileTabsOpenEveryTab`) beschreiben die alte Leiste. Sie brauchen neue Elemente (`nav.avatar`, `tab.costs`) und passende Tests. Die Paarliste stammt aus den Link-Zeilen in `docs/milestones/M2–M6.md`. Wie sie angepasst wird, stimmen beide Plattformen gemeinsam ab.

## Barrierefreiheit

- Wechsler: ein Element, Rolle Button. iOS-Label „Bauvorhaben wechseln, aktuell <Projektname>“. Android-Label „<Screen-Titel>, Bauvorhaben wechseln, aktuell <Projektname>“, weil der Titel im selben Ziel liegt. Ziel ≥ 44 pt / ≥ 48 dp (Android: ganze Höhe der App Bar).
- Avatar: Label „Profil, <Name>“, Rolle Button, 44 × 44 pt bzw. 48 × 48 dp.
- „+“ in Kosten (iOS): Label „Ausgabe hinzufügen“. Android-FAB: sichtbarer Text „Ausgabe“.
- Sheets: iOS `role=dialog`, Label „Bauvorhaben wechseln“ bzw. „Profil“; „Fertig“ ist erreichbar und schließt. Android: Modal Bottom Sheet mit Label „Bauvorhaben wechseln“; Zurück und Scrim schließen. Aktives Bauvorhaben: „ausgewählt“ (Haken). Der Fokus geht beim Öffnen auf den Sheet-Titel und beim Schließen zurück auf den Wechsler bzw. den Avatar.
- Tab „Kosten“: Label „Kosten“, ausgewählt-Status wie die anderen Tabs.
- Alle Labels stammen aus den aria-labels der Prototypen.

## Referenzen

Alle Bilder wurden mit `scripts/render-prototype` neu gerendert, `scripts/design-v1.sha256` ist neu geschrieben. Die Bilder „vorher/nachher“ (hell/dunkel) liegen unter `docs/ux-review-2/navigation/<Name>_<ios|android>.png`.

| Nr. | Screen | Referenz (ersetzt) | Prototyp | Änderung |
|---|---|---|---|---|
| 2 | Übersicht | reference/{ios,android}/Home_{light,dark}.png | Ios/AndHome | Kopf mit Wechsler/Glocke/Avatar, neue Tabs; iOS: Kosten-Zeile in der Phasenkarte (Variante B) |
| 3 | Zeitplan | reference/{ios,android}/Zeitplan_{light,dark}.png | Ios/AndZeitplan | Kopf, Einzug-Zeile (NV-11), neue Tabs |
| 4 | Profil & Einstellungen | reference/{ios,android}/Profil_{light,dark}.png | Ios/AndProfil | iOS Page-Sheet mit „Fertig“, Android Push mit Zurück, keine Leiste |
| 6 | Dokumente | reference/{ios,android}/Dokumente_{light,dark}.png | Ios/AndDokumente | Kopf; Android neue Top App Bar über der Suche |
| 10 | Abnahmen je Gewerk | reference/{ios,android}/AbnGewerke_{light,dark}.png | Ios/AndAbnGewerke | Kopf, neue Tabs |
| 15 | Offene Mängel & Fristen | reference/{ios,android}/AbnMaengel_{light,dark}.png | Ios/AndAbnMaengel | Kopf, neue Tabs |
| 36 | Bauvorhaben wechseln | reference/{ios,android}/ProjektWechseln_{light,dark}.png | Ios/AndProjektWechseln | Sheet über der Übersicht (NV-7b) |
| 53 | Kosten | reference/{ios,android}/Kosten_{light,dark}.png | Ios/AndKosten | Tab-Wurzel, iOS „+“, Android FAB über der Leiste |
| 68 | Zeitplan · Balken | reference/{ios,android}/ZeitplanBalken_{light,dark}.png | Ios/AndZeitplanBalken | Kopf, Einzug-Zeile, neue Tabs |
| 70 | E-Mail-Vorschau | reference/{ios,android}/MailVorschau_{light,dark}.png | unverändert (importiert AbnMaengel) | Hintergrund zeigt den neuen Kopf von AbnMaengel |

Dunkel-Hüllen (`*Dark.dc.html`) sind unverändert.

## Golden-Regel

- **iOS:** Alle betroffenen iOS-Screens prüfen gegen App-Goldens (`ios/BaupilotTests/Snapshots/Goldens`). Das gilt für die Zeilen 1–34 (Home, Zeitplan, Profil, Dokumente, AbnGewerke, AbnMaengel; `docs/snapshot-goldens.md`) und für M10/UX (ProjektWechseln, Kosten, ZeitplanBalken, MailVorschau). Toleranzen wie immer. Jedes neue Golden darf höchstens 1,5 % von der neuen Vorlage abweichen und braucht ein Seite-an-Seite-Bild.
- **Android, M10/UX-Zeilen** (ProjektWechseln 36, Kosten 53, ZeitplanBalken 68, MailVorschau 70) und **Zeitplan (3)**, das schon App-Goldens nutzt (GV-A7): App-Golden unter `android/app/src/test/goldens`, höchstens 1,5 % gegen die neue Vorlage, Seite-an-Seite-Bild.
- **Android, Zeilen 1–34 mit direktem Vergleich (maxPercentDifference 0.5 gegen `design/reference/android`):** Home (2), Profil (4), Dokumente (6), AbnGewerke (10), AbnMaengel (15). Diese Snapshots müssen die neue Referenz direkt mit 0,5 % treffen. Schafft ein Screen das nicht, kommt er mit Messwert und Ursache in die Plattform-Doku und auf die Liste für den App-Bild-Vergleich nach M10-D5. Dafür braucht es eine Entscheidung des Nutzers, wie beim Zeitplan (GV-A7). Die Toleranz wird nicht gelockert. Bekanntes Risiko: Profil zeigt jetzt auch die M10-Zeilen „Alle“ und „Daten exportieren“.
- **Stand 27.12.2026 (Entscheidung B des Nutzers):** Keiner der fünf Screens traf die neue Referenz direkt (Renderer-Versatz, Messwerte unter „Präzisierungen Android“, NV-A8). Home, Profil, Dokumente, AbnGewerke und AbnMaengel prüfen auf Android deshalb wie Zeitplan (GV-A7) gegen App-Goldens, höchstens 1,5 % gegen die neue Vorlage, mit Seite-an-Seite-Bild unter `docs/ux-review-2/navigation/golden-android/`.
- Die Sheets (36, iOS 4) werden als ganzes Bild mit dem abgedunkelten bzw. verkleinerten Screen darunter aufgenommen, wie in der Vorlage.

## Daten und Skripte (in diesem Commit)

- `design/screens.md`: Routen `profile`, `costs (Tab 3)`, `inspections (Tab 4)`, `documents (Tab 5)`, `projects` (Blatt).
- `fixtures/baupilot.json`: Tab-Listen nach NV-1 (siehe oben).
- `scripts/test/fixture.test.mjs`:
  - Die Fixture-Routen werden gegen alle Zeilen von `screens.md` geprüft (`includeNew`), weil `costs` Zeile 53 ist.
  - Die Labels von Wechsler und Avatar der Übersicht stehen als UI-Chrome in `CHROME`.
- `scripts/icons.json`: Die Quellzeilen der verschobenen Icons sind nachgeführt. `ic_user` wird jetzt in MitgliedEinladen gezeigt. Kein neues Icon, `scripts/gen-icons --check` ist grün.

## Offene Entscheidungen

- Keine. Die offenen Fragen aus dem Entwurf sind mit den Empfehlungen entschieden (NOTES.md, Fragen 1–8):
  - Reihenfolge NV-1.
  - Variante B NV-10.
  - „+“ in Kosten NV-9.
  - Einzug-Zeile NV-11.
  - Android-Titelblock NV-4.
  - Zeile 36 als Sheet NV-7b.
  - Avatar ohne Foto NV-5.
  - Glocke nur auf der Übersicht NV-6.
- Nur falls ein Android-Screen der Zeilen 1–34 die 0,5 % nicht erreicht: Freigabe des App-Bild-Vergleichs für diesen Screen (siehe Golden-Regel).
