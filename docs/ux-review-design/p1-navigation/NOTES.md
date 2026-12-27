# P1 Navigation (Review-Punkt 14): Designvorschlag

Nur ein Vorschlag: kein App-Code, keine Änderung an `design/prototype` oder `design/reference`.
Die Quellen liegen unter `design/proposals/ux-review/p1-navigation/P1*.dc.html`. Gerendert wurde mit `design/proposals/ux-review/render.mjs` (390 × 844 @3x).
Neu rendern: im Ordner `design/proposals/ux-review/p1-navigation/` den Befehl `node ../render.mjs <Datei> <ios|android> <light|dark> <out.png>` ausführen. Das Arbeitsverzeichnis ist nötig, damit `dc-import name="P1IosHome"` die Datei findet.

## Tab-Leiste heute (geprüft in IosHome/AndHome, gleich in IosZeitplan, IosProfil, AndZeitplan, AndProfil)

Übersicht · Zeitplan · Abnahmen · Dokumente · Profil (5 Tabs).
Kosten ist nur von der Übersicht aus erreichbar: auf iOS als Zeile „Kosten · 202.520 € bezahlt“ unter „Dokumente“, auf Android als Fußzeile der Phasenkarte. Der Kosten-Screen ist bisher ein Unterscreen mit Zurück-Pfeil, auf iOS mit festem Button „Ausgabe hinzufügen“ unten.

## Vorschlag

- **Tabs (neu):** Übersicht · Zeitplan · **Kosten** · Abnahmen · Dokumente. Profil fällt aus der Leiste. Das Kosten-Icon ist der vorhandene Euro-Pfad aus der Kosten-Zeile.
- **Kopf jeder Tab-Wurzel:**
  - iOS: Zeile 1 ist der Projektwechsler „Einfamilienhaus · Musterweg 12 ⌄“ (15 pt/600, Textfarbe, Chevron in `accent`, Ziel ≥ 44 pt). Zeile 2 ist der große Titel (32 pt/700) mit den Seitenaktionen und dem Avatar rechts daneben (je 44 × 44). Das entspricht dem Muster aus App Store und Fitness: Avatar rechts neben dem Large Title.
  - Android: Small Top App Bar wie bisher, Titel 22 dp, darunter der Projektname 13 dp mit Chevron. Der ganze Titelblock (64 dp hoch) ist das Ziel für den Wechsler. Rechts stehen die Aktionen und der Avatar: Kreis 32 dp in einem 48-dp-Ziel, `primaryContainer`/`onPrimaryContainer`, wie der Avatar in AndProfil.
  - Avatar mit „MM“ (Max Mustermann aus IosProfil/AndProfil), aria-label „Profil, Max Mustermann“.
  - Wechsler-aria-label: „Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“. Auf Android steht der Screen-Titel davor.
- **Projektwechsler:** öffnet ein Sheet über der abgedunkelten Übersicht.
  - Inhalt aus ProjektWechseln: Überschrift und Zeile „3 Bauvorhaben, eines aktiv“, „Meine Bauvorhaben“ mit Haken am aktiven Bauvorhaben, als letzte Zeile der Liste „Neues Bauvorhaben anlegen“, darunter „Einladungen“.
  - iOS: Sheet mit Griff, Radius 14, `bg`, Gruppen in `surface`, „Fertig“ oben rechts. Stil wie IosEndpreis.
  - Android: M3 Modal Bottom Sheet mit Radius 28, `surfaceContainerLow`, Drag-Handle 32 × 4 und Scrim 0,32. Stil wie AndFotoQuelle/AndEndpreis.
- **Profil:**
  - iOS: modales Page-Sheet mit „Fertig“. Begründung: Profil gehört zu Konto und App, nicht zum Bauvorhaben. Ein Sheet lässt Tab und Navigationsstapel unberührt; so öffnen iOS-Apps das Konto vom Avatar aus.
  - Android: per Push mit Zurück-Pfeil in der Top App Bar, ohne Navigationsleiste. Begründung: Unterseiten werden auf Android gepusht, die System-Zurück-Geste passt dazu, und Profil hat Unterseiten (Bearbeiten, Bauvorhaben).
- **Kosten als Tab-Wurzel:**
  - Kein Zurück-Pfeil mehr, dafür Kopf-Muster und Tab-Leiste.
  - iOS: Der feste Button „Ausgabe hinzufügen“ würde mit der Tab-Leiste kollidieren. Er wird ein runder „+“-Knopf im Titel (aria-label „Ausgabe hinzufügen“), genau wie „Gewerk hinzufügen“ im Zeitplan.
  - Android: Der FAB „Ausgabe“ bleibt und sitzt über der Navigationsleiste (bottom 96, wie der FAB „Dokument“ auf der Übersicht).
  - Die Unterzeile mit dem Projektnamen unter „Kosten“ entfällt, weil der Projektname im Wechsler steht.
- **Zeitplan:** Die bisherige Unterzeile „Einzug geplant September 2027“ musste dem Projektwechsler weichen.
  - iOS: Sie steht jetzt als 13-pt-Zeile unter dem Titel.
  - Android: Sie steht als erste Inhaltszeile (14 dp) über dem Segmentschalter.
  - „+“ (Gewerk hinzufügen) steht neben dem Avatar.

## Entscheidungen

1. **Reihenfolge Übersicht · Zeitplan · Kosten · Abnahmen · Dokumente.**
   - Zeit und Geld sind die zwei Planungsgrößen, die Bauherren am häufigsten prüfen; sie stehen nebeneinander.
   - Kosten liegt in der Mitte, also im besten Daumenbereich.
   - Abnahmen und Dokumente behalten ihre Reihenfolge zueinander.
   - Nachteil: Abnahmen rückt von Platz 3 auf Platz 4.
2. **Avatar-Farbe auf iOS: `aSoft`/`aFg` statt Vollton `accent`.** Der Avatar steht auf jeder Tab-Wurzel; ein voller orangefarbener Kreis würde mit den Primäraktionen konkurrieren. Im Profil selbst bleibt der volle Avatar.
3. **Projektwechsler über dem Titel (iOS).** Ein erster Versuch mit Wechsler, Glocke und Avatar in einer Zeile kürzte den Namen auf „Musterweg…“. Deshalb sitzen die Knöpfe jetzt in der Titelzeile.
4. **„Neues Bauvorhaben anlegen“** übernimmt den vorhandenen Prototyp-Text (die Aufgabe nannte „Bauvorhaben anlegen“).
5. **Einladungen** bleiben im Sheet, sonst wären sie nur noch über Umwege erreichbar.
6. **Kosten-Zeile auf der Übersicht bleibt** als Zusammenfassung. Ein Tipp **wechselt zum Tab Kosten** und pusht nicht.

## Variante B (nur iOS-Übersicht)

- Variante A lässt die Kosten-Zeile, wo sie ist: unter der Überschrift „Dokumente“. Das ist inhaltlich falsch gruppiert. Außerdem schiebt der neue zweizeilige Kopf (~21 pt höher) die Zeile im Ruhezustand halb unter die Tab-Leiste.
- Variante B legt „Kosten · 202.520 € bezahlt ›“ als Fußzeile in die Phasenkarte (Trennlinie, 48 pt hoch). Android macht das schon heute so. Damit sind beide Plattformen gleich, die Dokumente-Gruppe ist sauber, und alles passt über die Tab-Leiste.
- **Empfehlung: B.** Android braucht keine Variante.

## Bilder

| Datei | Inhalt |
|---|---|
| `01-Home_ios.png` | Übersicht iOS: vorher/nachher hell/dunkel und Variante B hell/dunkel (6 Spalten) |
| `01-Home_android.png` | Übersicht Android: neuer Kopf (Wechsler, Glocke, Avatar), Navigationsleiste mit Kosten |
| `02-Kosten_ios.png` | Kosten als Tab-Wurzel iOS: ohne Zurück, „+“ im Titel, Tab-Leiste statt festem Button |
| `02-Kosten_android.png` | Kosten als Tab-Wurzel Android: ohne Zurück, FAB über der Navigationsleiste |
| `03-ProjektWechseln_ios.png` | vorher: Bauvorhaben-Screen (Push aus Profil); nachher: Sheet über der Übersicht |
| `03-ProjektWechseln_android.png` | vorher: Bauvorhaben-Screen; nachher: M3 Modal Bottom Sheet über der Übersicht |
| `04-Profil_ios.png` | vorher: Profil-Tab; nachher: Page-Sheet mit „Fertig“, ohne Tab-Leiste |
| `04-Profil_android.png` | vorher: Profil-Tab; nachher: gepusht mit Zurück-Pfeil, ohne Navigationsleiste |
| `05-Zeitplan_ios.png` | Zeitplan iOS: Kopf-Muster, Einzug-Zeile unter dem Titel |
| `05-Zeitplan_android.png` | Zeitplan Android: Kopf-Muster, Einzug-Zeile über dem Segmentschalter |

Einzelbilder: `renders/<Screen>_<ios|android>_<light|dark>[_B|_vorher].png` (42 Dateien).

## Offene Fragen an den Owner

1. Tab-Reihenfolge: Kosten in der Mitte (Vorschlag) oder an Platz 4 vor Dokumente?
2. iOS-Übersicht: Variante A oder B (Empfehlung B)?
3. iOS-Kosten: Reicht „+“ im Titel für „Ausgabe hinzufügen“? Alternative: der feste Button über der Tab-Leiste; das kostet ~78 pt Höhe.
4. Zeitplan: Bleibt „Einzug geplant September 2027“ dort (so gerendert) oder reicht die Angabe auf der Übersicht?
5. Android: Darf der ganze Titelblock den Wechsler öffnen, oder nur die Unterzeile? Die Unterzeile allein erreicht keine 48 dp, ohne die Titelzeile zu überlappen.
6. Bleibt der eigene Screen „Bauvorhaben wechseln“ (Zeile 36), zum Beispiel aus Profil → Bauvorhaben → Projekt? Oder öffnet auch diese Zeile das neue Sheet und Zeile 36 entfällt?
7. Avatar ohne Profilfoto: immer Initialen, bei fehlendem Namen ein Personen-Icon?
8. Mitteilungen auch auf den anderen Tab-Wurzeln (Glocke) oder nur auf der Übersicht (so gerendert)?

## Was eine Umsetzung ändern würde

Die Tab-Leiste erscheint auf jeder Tab-Wurzel. Neue Reihenfolge der Tabs, Kopf mit Wechsler und Avatar:

- **Tab-Wurzeln mit Leiste (Prototyp + Referenz hell/dunkel, iOS + Android):**
  - Home (Zeile 2), Zeitplan (3), Dokumente (6), AbnGewerke (10), AbnMaengel (15), ZeitplanBalken (68). Alle tragen heute `nav aria-label="Hauptnavigation"`.
  - Profil (4) verliert die Leiste und wird Sheet bzw. Push-Screen.
  - Kosten (53) bekommt die Leiste und verliert Zurück-Pfeil und Bottom-Button.
- **Davon abhängig:** MailVorschau (70) importiert AbnMaengel und ändert sich mit.
- **Geändert oder ersetzt:** ProjektWechseln (36) wird zum Sheet (siehe Frage 6).
- **Neu:** Sheet „Bauvorhaben wechseln“ über der Übersicht. Eventuell eigene Referenzen für Profil als Sheet bzw. gepusht.
- **Betroffene Referenzbilder:** `design/reference/{ios,android}/{Home,Zeitplan,Dokumente,AbnGewerke,AbnMaengel,ZeitplanBalken,Profil,Kosten,ProjektWechseln,MailVorschau}_{light,dark}.png`. Außerdem die zugehörigen App-Goldens:
  - iOS-Zeilen 1–34: `ios/BaupilotTests/Snapshots/Goldens`
  - M10-Zeilen 35–50 (ProjektWechseln, DokumenteNachGewerk): Android `android/app/src/test/goldens`
  - Zeilen 53 und 68–70 nach dem jeweils geltenden Verfahren.
- **Navigation im Code:**
  - `RootView`/`RootActions` (iOS) bzw. Root-Navigation (Android): Tab-Enum (Profil raus, Kosten rein), Profil als Sheet/Route.
  - Kosten-Zeile auf der Übersicht: Tab-Wechsel statt Push.
  - Routen in `design/screens.md`: `profile (Tab 5)` wird zur Route `profile`, `costs` wird `costs (Tab 3)`. Die Tab-Nummern von Abnahmen und Dokumente verschieben sich.
- **DokumenteNachGewerk (46)** hat keine Leiste und ändert sich nicht.
