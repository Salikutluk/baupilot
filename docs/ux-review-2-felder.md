# UX-Review 2 · P4 Neue Felder (Baubeginn/Einzug, Fälligkeit, Foto zur Behebung)

## Anlass

Drei Wünsche aus dem Review scheiterten bisher an fehlenden gespeicherten Feldern:

- Punkt 37 / OB-38 ([ux-review-onboarding.md](ux-review-onboarding.md)): „geplanter Einzug“ fehlte als Frage, die Zeitplan-Vorschau konnte nicht mit dem Einzug vergleichen.
- MA-21a ([ux-review-maengel.md](ux-review-maengel.md)): „Abschlag fällig“ in „Heute wichtig“ entfiel, weil Abschläge kein Fälligkeitsdatum hatten.
- MA-22c: „Foto hinzufügen“ beim Schließen eines Mangels entfiel, weil eine Behebung keinen Foto-Besitzer hatte.

**Schema:** Der Nutzer hat am 27.12.2026 die Spalten aus PR #112 freigegeben (noch nicht gemergt): `payments.dueDate` (varchar 10, ISO-Datum), `defects.resolvedPhotoId` (fileId einer `photos`-Zeile mit `ownerTable = "defects"`), `expenses.documentId`. `projects.moveIn` (varchar 32) und `projects.constructionStart` (varchar 32, der Baubeginn) gibt es schon in `backend/appwrite/appwrite.config.json`; es kommt keine weitere Spalte dazu. `expenses.documentId` nutzt dieses Paket nicht. Die Plattform-Umsetzung setzt #112 voraus.

**Entscheidung des Nutzers vom 27.12.2026** („Do all of them with your recommendations“):

1. Haus-Fragen bekommen zwei Fragen: „Wann soll es losgehen?“ (Baubeginn, Monat) und „Wann möchten Sie einziehen?“ (optional, `projects.moveIn`). Die Zeitplan-Vorschau vergleicht mit dem Plan und warnt, wenn der Plan nach dem Einzugsmonat endet.
2. Abschlag-Formular: Feld „Fällig am“; „Heute wichtig“ zeigt „Abschlag fällig: …“, wenn ein Abschlag fällig ist.
3. „Als behoben markieren“: optional „Foto hinzufügen“; das Foto steht beim behobenen Mangel und im Abnahmeprotokoll.

Ebenfalls vom 27.12.2026: Jeder Android-Screen der Zeilen 1–34, dessen Referenz ersetzt wird, vergleicht künftig gegen ein App-Golden mit höchstens 1,5 % Abweichung.

Dieses Dokument ist die verbindliche Spezifikation für die Plattform-Umsetzung. Quelle der Wahrheit sind die geänderten und neuen Prototypen unter `design/prototype/` und die neuen Referenzen. Vorher/Nachher-Bilder: `docs/ux-review-2/felder/` (je Screen und Plattform), Galerie-Zustände einzeln unter `docs/ux-review-2/felder/zustaende/<Name>_<Zustand>_<ios|android>_<light|dark>.png`.

## Entscheidungen

### FE-1 · Frage „Wann soll es losgehen?“ (Screen 65, neue Frage 6)

- Neue Frage 6 nach „Was gehört noch dazu?“, vor „Wie weit sind Sie?“ (die bisherige Frage 6 wird Frage 8, sonst unverändert). Zähler: N = 7 mit Keller (Frage 2 entfällt), sonst 8. Der Standardzustand von Screen 65 zeigt deshalb „Frage 1 von 8“ (Referenz neu).
- Titel „Wann soll es losgehen?“, Untertitel „Ab diesem Monat zeigen wir Ihren Zeitplan in Monaten. Sie können den Baubeginn später ändern.“
- Ein Monatsfeld „Baubeginn“ im Stil von „Bauvorhaben anlegen“ (Screen 35):
  - **iOS:** Beschriftung 13/600 `muted`, 6 pt darüber; Feld 48 pt hoch, Radius 12, Rand 1 pt `fieldBorder`, `surface`, Innenabstand 0 14, Text 16 `text`. Antippen öffnet den Monatspicker aus UX-5 (`DateEntry.month(removable: true)`).
  - **Android:** Outlined-Feld 56 dp, Radius 4, Rand `outline`, schwebende Beschriftung 12 `muted`, Text 16 `onSurface`, 8 dp über dem Feld; Antippen öffnet den Monatspicker aus UX-5.
  - Ohne Wert steht „Monat wählen“ in `muted`. Accessibility-Label „Baubeginn, <Wert oder Monat wählen>“.
- Vorbelegung: `projects.constructionStart`, wenn lesbar (`RealProject.month` bzw. das Android-Gegenstück); sonst leer. „Weiter“ ist immer aktiv; ein leeres Feld heißt „kein Baubeginn“ (Vorschau zeigt Dauern, OB-38).
- Prototyp: `step = 6` (Galerie-Zustand). iOS-Beispielwert „März 2027“, Android „März 2026“ (wie die jeweilige Vorschau).

### FE-2 · Frage „Wann möchten Sie einziehen?“ (Screen 65, neue Frage 7)

- Titel „Wann möchten Sie einziehen?“, Untertitel „Optional. Wir vergleichen den Monat mit dem Ende Ihres Zeitplans.“
- Monatsfeld „Einzug“, Maße wie FE-1; Picker mit „Entfernen“ (optional). Ohne Wert „Monat wählen“. „Weiter“ immer aktiv.
- Vorbelegung: `projects.moveIn`, wenn lesbar; sonst leer.
- Prototyp: `step = 7` (Galerie-Zustand). Beispielwert iOS „Mai 2028“, Android „Mai 2027“.

**Datenregeln FE-1/FE-2**

| Feld | Spalte | Format | Pflicht | Gespeichert |
|---|---|---|---|---|
| Baubeginn | `projects.constructionStart` | Monatsname und Jahr wie `DateEntry.month` („März 2027“) | nein | beim „Zeitplan übernehmen“, nur wenn geändert; geleert → `""` |
| Einzug | `projects.moveIn` | ebenso („Mai 2028“, wie die Fixture „September 2027“) | nein | beim „Zeitplan übernehmen“, nur wenn geändert; geleert → `""` |

- „Überspringen“ und „Später“ speichern nichts (wie heute). Beide Antworten gehören zum Entwurf (OB-35e: übersteht das Schließen der App).
- Vergangene Monate sind erlaubt (Bau läuft schon, vgl. Frage 8). Ein Einzug vor dem Baubeginn wird nicht abgelehnt; FE-3 warnt dann.
- Alte Projekte ohne Wert: Felder leer, keine Warnung. Bestehende Werte in anderer lesbarer Schreibweise (z. B. „01.01.2027“) werden als Monat gezeigt und nur bei Änderung neu geschrieben.
- Folgen: Übersicht und Zeitplan zeigen „Einzug geplant …“ über die vorhandenen `moveInLabel` (bisher in echten Projekten immer leer, weil `moveIn` nie geschrieben wurde). Wochen („KW …“) und Monatsachsen rechnen wie heute aus `constructionStart`.
- Offline/Sync: normale Feld-Änderung am Projekt über den lokalen Speicher und die Outbox wie die übrigen Haus-Antworten (`basement`, `construction`); Konflikte wie bei jeder Projektspalte (Stempel je Feld).
- Demo: Die Haus-Fragen laufen im Demo-Projekt nicht (OB-35b); `fixtures/baupilot.json` bleibt dafür unverändert.

### FE-3 · Zeitplan-Vorschau vergleicht mit dem Einzug (Screen 66)

- Die Zeile „Letztes Gewerk endet voraussichtlich <Monat Jahr>“ (OB-38) bleibt, wie sie ist.
- **Warnung**, direkt unter dieser Zeile: „Ihr Zeitplan endet nach dem geplanten Einzug im <Monat Jahr>.“ (Monat ausgeschrieben, wie gespeichert, z. B. „im Mai 2028“).
- Regel: nur wenn Baubeginn und Einzug lesbar sind und der Endmonat (dieselbe Rechnung wie die End-Zeile, `HausPlan.endLine` bzw. Android-Gegenstück, alle Zeilen der Liste) **später** als der Einzugsmonat ist. Gleicher Monat oder früher: keine Warnung. Ohne Baubeginn (Dauern statt Monate) oder ohne Einzug: keine Warnung. Die Warnung folgt den aktuellen Antworten und Wahlen (OB-39) sofort.
- Kein Hinweis, wenn alles passt; das Wort „Einzug“ steht nur in der Warnung (ersetzt insoweit OB-38 „Das Wort Einzug kommt nicht vor“).
- **iOS:** Banner wie der Info-Hinweis der Seite, aber Rolle Warnung (FA-2): Innenabstand 12 14, Radius 12, `wSoft`, Text 14 / Zeilenhöhe 1,4 `wFg`, Icon `ic_alert_triangle_w22` 20 pt, Abstand 10. Abstand zur End-Zeile 12 (Stapelabstand der Seite).
- **Android:** Innenabstand 16, Radius 12, `warnBg`, Text 14 / 1,43 `warnFg`, Icon `ic_alert_triangle` 20 dp, Abstand 12, 4 dp zusätzlich über dem Banner (Stapelabstand 8).
- Accessibility: als Text gelesen, Rolle Status (kein eigener Fokusstopp nötig).
- Standardzustand von Screen 66 unverändert (kein Einzug): Referenz bleibt. Galerie-Zustand „Einzug vor Planende“: `moveIn = 'Mai 2028'` (iOS) bzw. `'Mai 2027'` (Android).

### FE-4 · Abschlag: „Fällig am“ (Screen 62)

- **iOS:** neue erste Zeile der Karte mit „Bezahlt“: „Fällig am“ links (16 `text`), Datum rechts (15 `muted`, Format wie „Bezahlt am“: „Fr, 27.11.2026“); min. 46 pt, Innenabstand 8 14. Die Zeile „Bezahlt“ bekommt die 1-pt-Linie `border` oben. Ohne Datum steht rechts „Optional“ (`muted`).
- **Android:** Outlined-Feld „Fällig am“ (56 dp, wie „Bezahlt am“) direkt unter „Anteil“/Betrag und dessen Hilfetext, Stapelabstand 16 + 8 dp. Wert „27.11.2026“; leer zeigt das Feld nur die Beschriftung.
- Picker: Tagespicker aus UX-5 mit „Entfernen“ (`DateEntry.day(removable: true)` bzw. Android-Gegenstück). Kein Sternchen: optional. Keine Prüfung gegen „Bezahlt am“.
- Speicherung `payments.dueDate` als ISO `yyyy-MM-dd`; leer → `""`/`null` wie die übrigen optionalen Textspalten. Bearbeiten zeigt den gespeicherten Wert. Schalter „Bezahlt“ ändert `dueDate` nicht.
- **Abschläge (Screen 61):** Ein unbezahlter Abschlag mit Fälligkeit zeigt in der Unterzeile „<Anteil> · fällig am <TT.MM.JJJJ>“ statt „<Anteil> · noch offen“ (iOS `CostsScreens.swift:201`, Android `ScreenCopy.paymentSub`). Ohne Fälligkeit bleibt „noch offen“, bezahlt bleibt „bezahlt am …“. Farbe unverändert `muted` (die Dringlichkeit trägt „Heute wichtig“).
- Alte Abschläge ohne Fälligkeit: wie bisher, keine Zeile in „Heute wichtig“.

### FE-5 · „Heute wichtig“: „Abschlag fällig“ (Screen 2)

- **Regel:** Ein Abschlag ist fällig, wenn `dueDate` gesetzt ist, `dueDate` ≤ heute (Europe/Berlin, „heute“ des Repositorys wie für „Behoben am“) und `paidAt` leer ist (nicht gelöscht, Gewerk nicht gelöscht). Bewusst enger als der frühere MA-21a-Wortlaut („in den nächsten 7 Tagen“): nur heute fällig oder überfällig.
- **Text:** „Abschlag fällig: <Gewerk> · <Betrag>“ (Format aus MA-21a; Betrag wie in der Liste Abschläge, z. B. „11.040 €“). Ist kein Betrag berechenbar (kein Auftrag), nur „Abschlag fällig: <Gewerk>“.
- **Reihenfolge:** überfällige Mängel (älteste zuerst), die fällige Abnahme, dann fällige Abschläge (ältestes `dueDate` zuerst, dann `sortKey`); höchstens drei Zeilen insgesamt (`TodayImportant.max`).
- **Ziel:** Abschläge des Gewerks (Screen 61, `trade/{id}/payments`).
- **Badge** am Abnahmen-Tab unverändert (nur Mängel und Abnahmen, MA-21b).
- Aufbau wie die bestehenden Zeilen in `TodayImportant.swift`/`.kt` (`ImportantItem(text, target)`); `items` bekommt die Abschläge (mit Gewerk-Namen und Betrag) als dritten Eingang. Maße der Zeilen wie DM-2 (iOS Punkt `err`, Text 15/600, Chevron; Android Zeile 48 dp, 16/400, ohne Chevron).
- **Demo:** `fixtures/baupilot.json` bekommt `costs.payments[pay-windows-3].dueDate = "2026-12-18"` (= `meta.now`; „Nach Abnahme“, unbezahlt). Die Demo-Karte hat damit drei Zeilen: „Mangel überfällig: Riss in Kellerwand Nord“, „Abnahme fällig: Fenster & Türen“, „Abschlag fällig: Fenster & Türen · 11.040 €“. Badge bleibt 2.

### FE-6 · Neuer Screen 73 „Als behoben markieren“

Der Dialog aus MA-22c hatte keinen Prototyp; mit dem Foto bekommt er einen (wie Screen 70 E-Mail-Vorschau: Blatt bzw. Dialog über „Offene Mängel“). Inhalt und Maße folgen dem heutigen App-Code (iOS `ResolveDefectSheet.swift`, Android `ResolveDefectDialog` in `Pickers.kt`) plus der Foto-Zeile.

- **iOS** (Sheet, `.medium`, 422 pt hoch, Radius 14 oben, `bg`, Innenabstand 24 20, Stapelabstand 16, über `IosAbnMaengel` mit Scrim 40 %): Titel „Mangel als behoben markieren?“ 20/700, darunter der Mangel-Titel 15 `muted` (Abstand 4); Zeile „Behoben am“ (min. 50, Radius 14, `surface`, Innenabstand 0 14, Wert 16 `accent`); **neu** Zeile „Foto hinzufügen“ (min. 50, Radius 14, `surface`, Innenabstand 0 14, `+` 20 pt Strich 2,4 `accent`, Abstand 10, Text 16/600 `accent`; die Listen-Hinzufügen-Zeile aus FA-7); dann Primär „Als behoben markieren“ und Sekundär „Abbrechen“ (je 50 pt, Radius 14, Abstand 8; FA-6).
- **Android** (AlertDialog, 39 dp Rand, Innenabstand 24, Radius 28, `surfaceContainerHigh`, Scrim 32 %): Titel 24/32; Zeile „Behoben am“ (min. 48, Beschriftung 12 `muted`, Wert 16); **neu** 8 dp darunter Zeile „Foto hinzufügen“ (48 dp, `+` 20 dp Strich 2,2, Abstand 8, 14/500 `primary`; FA-7-Listenzeile); 24 dp darunter Text-Knöpfe „Abbrechen“, „Als behoben markieren“ (40 dp, Innenabstand 0 12, Abstand 8, rechtsbündig).
- „Foto hinzufügen“ öffnet „Foto hinzufügen“ (Screen 60, Kamera/Mediathek). Höchstens ein Foto.
- **Mit Foto** (Galerie-Zustand `photo = true`): die Zeile zeigt ein Vorschaubild (iOS 56 × 56 pt, Radius 10; Android 56 × 56 dp, Radius 12; bis zum Laden Platzhalter `chip` bzw. `surfaceContainer` mit Bild-Icon 22 `muted`), „Foto der Behebung“ 16, rechts „Foto entfernen“ (iOS 44 × 44 pt mit × 20 pt; Android 48 × 48 dp mit × 24 dp, `muted`). iOS: Zeile min. 72 pt, Innenabstand 8 6 8 8.
- Accessibility: Vorschaubild „Foto der Behebung“, Knopf „Foto entfernen“, Datum „Behoben am, <Datum>“.
- Verhalten von „Behoben am“ (Standard heute, kein Tag nach heute, Fehlertext) unverändert aus MA-22c.
- Screen 73 ist kein Link-Ziel von außen; er öffnet sich nur aus „Als behoben markieren“ an einer Mangelkarte (Zeile 15). Route-Name für Tests und Galerie: `defects/{id}/resolve`.

### FE-7 · Daten des Behebungsfotos

- „Als behoben markieren“ mit Foto schreibt zusätzlich zu `status`/`resolvedAt`/`resolvedBy`: eine `photos`-Zeile (`ownerTable = "defects"`, `ownerId` = Mangel-ID, `fileId`, `sha256`, `takenAt`, `bytes`) und `defects.resolvedPhotoId = fileId`. Ohne Foto bleibt `resolvedPhotoId` leer.
- „Abbrechen“ oder „Foto entfernen“ vor dem Bestätigen verwirft das Foto (keine Zeile, keine Datei im Upload).
- Offline: wie die übrigen Fotos (`LocalStore+Capture` bzw. Android-Gegenstück): Datei lokal, Upload über die vorhandene Warteschlange, Zeilen über die Outbox. Ein Gerät ohne die Datei zeigt den Platzhalter, bis sie geladen ist.
- Wo die Apps `resolvedAt`/`resolvedBy` zurücksetzen (falls ein Mangel wieder geöffnet wird), wird `resolvedPhotoId` ebenso geleert; die `photos`-Zeile bleibt.
- Kein nachträgliches Ändern des Fotos in diesem Paket.
- Alte behobene Mängel: `resolvedPhotoId` leer → Darstellung wie bisher.

### FE-8 · Foto am behobenen Mangel (Screen 44 „Behobene Mängel“)

- Eine Zeile mit `resolvedPhotoId` zeigt links das Vorschaubild statt des Haken-Symbols: **iOS** 44 × 44 pt, Radius 10 (statt der 32-pt-Kachel; die Zeile wird höher); **Android** 48 × 48 dp, Radius 12 (statt des 22-dp-Hakens). Platzhalter bis zum Laden wie FE-6. Accessibility-Label „Foto der Behebung“.
- Der Zustand bleibt über den Chip „behoben TT.MM.“ lesbar (FA-2: nie nur Farbe/Icon).
- Antippen: keine Aktion (die Apps haben keine Foto-Großansicht; siehe offene Entscheidungen).
- Standardzustand von Screen 44 unverändert (die Beispielzeilen haben kein Foto): Referenz bleibt. Galerie-Zustand „mit Foto“: `photoRow = 0`.

### FE-9 · Foto im Abnahmeprotokoll

Gefunden: Das „Abnahmeprotokoll“ ist kein Screen, sondern das PDF aus `ProtocolPDFWriter.swift` / `ProtocolPdf.kt`. Es entsteht bei der Unterschrift und listet unter „Mängel“ die Mängel der Abnahme, die zu diesem Zeitpunkt offen sind. Ein später behobener Mangel kommt im schon erzeugten, unterschriebenen Protokoll nicht mehr vor; „Protokoll prüfen“ (Screen 69) zeigt nur offene Mängel.

- Regel für den Fall, dass ein im Protokoll aufgeführter Mangel beim Erzeugen bereits mit Foto behoben ist: Zeile „– <Titel> · <Meta> · behoben am <TT.MM.JJJJ>“, darunter das Foto wie die Fotos eigener Prüfpunkte (114 pt breit, Seitenverhältnis bleibt, JPEG ≤ 360 px, `DCTDecode`; ohne Bild auf dem Gerät entfällt es; docs/eigene-pruefpunkte.md).
- Ob ein unterschriebenes Protokoll nachträglich ergänzt oder neu erzeugt werden darf, berührt seinen Beweiswert (rechtlich) und ist eine offene Entscheidung (FE-O1). **Bis dahin bauen die Plattformen am PDF nichts.**

## Neue Screens

| Nr. | Screen | Prototypen | Referenz | Route |
|---|---|---|---|---|
| 73 | Als behoben markieren | prototype/IosBehobenMarkieren.dc.html, prototype/AndBehobenMarkieren.dc.html (+ `…Dark.dc.html`-Hüllen) | reference/{ios,android}/BehobenMarkieren_{light,dark}.png | `defects/{id}/resolve` (Blatt/Dialog) |

Meilenstein-Spalte `UX-2`; die Skripte zählen sie wie M10 (`startsWith('UX-')`). Golden-Regel wie Screen 70: Golden aus der App, höchstens 1,5 % gegen die Referenz.

## Galerie-Zustände (ohne eigenen Screen)

Der Standardzustand des jeweiligen Screens ändert sich nicht oder nur am Zähler; der Zustand entsteht im Prototyp über eine Konstante in `renderVals()`. Bilder je Zustand und Modus unter `docs/ux-review-2/felder/zustaende/`.

| Screen | Zustand | Konstante | Bilder |
|---|---|---|---|
| 65 Fragen zum Bauvorhaben | Frage 6 Baubeginn | `step = 6` | `HausFragen_Frage6_*` |
| 65 Fragen zum Bauvorhaben | Frage 7 Einzug | `step = 7` | `HausFragen_Frage7_*` |
| 66 Ihr Zeitplan | Einzug vor Planende | `moveIn = 'Mai 2028'` (iOS) / `'Mai 2027'` (Android) | `ZeitplanVorschau_Einzug_*` |
| 44 Behobene Mängel | mit Foto | `photoRow = 0` | `BehobeneMaengel_Foto_*` |
| 73 Als behoben markieren | mit Foto | `photo = true` | `BehobenMarkieren_Foto_*` |

## Ersetzte Referenzen

20 PNGs ersetzt, 4 neu; `scripts/design-v1.sha256` neu geschrieben. Gerendert mit `scripts/render-prototype`; ersetzt nur, wo das neue Render vom alten (selber Renderer, Stand e207f32, pixelgleich mit den bisherigen Referenzen) abweicht.

| Nr. | Screen | iOS | Android | Ursache |
|---|---|---|---|---|
| 2 | Übersicht (Home) | hell, dunkel | hell, dunkel | FE-5 (dritte Zeile im Demo) |
| 36 | Bauvorhaben wechseln | hell, dunkel | hell, dunkel | FE-5 (Home unter dem Blatt) |
| 61 | Abschläge | hell, dunkel | hell, dunkel | FE-4 („fällig am 18.12.2026“) |
| 62 | Abschlag | hell, dunkel | hell, dunkel | FE-4 („Fällig am“) |
| 65 | Fragen zum Bauvorhaben | hell, dunkel | hell, dunkel | FE-1/FE-2 (Zähler „von 8“) |
| 73 | Als behoben markieren | neu hell, dunkel | neu hell, dunkel | FE-6 |

- **iOS (10 ersetzt + 2 neu):** Abschlaege, Abschlag, HausFragen, Home, ProjektWechseln, je `_light` und `_dark`; neu BehobenMarkieren `_light`, `_dark`.
- **Android (10 ersetzt + 2 neu):** dieselben Namen.
- **Unverändert trotz geändertem Prototyp:** ZeitplanVorschau und BehobeneMaengel (beide Plattformen; neue Zustände nur über Konstanten), iOS Profil (das Sheet verdeckt die Karte von Home). AbnMaengel und MailVorschau sind nicht geändert.

Vorher/Nachher: `docs/ux-review-2/felder/<Name>_<ios|android>.png` (alt/neu, hell/dunkel) für Home, ProjektWechseln, Abschlaege, Abschlag, HausFragen; `HausFragen_Fragen6-7_*`, `ZeitplanVorschau_Einzug_*`, `BehobeneMaengel_Foto_*`, `BehobenMarkieren_*` für Zustände und den neuen Screen.

## Was die Plattform-Agenten bauen und testen

**Beide Plattformen**

1. Schema aus #112 in Sync und lokalem Speicher: `payments.dueDate` (Text 10), `defects.resolvedPhotoId` (Text 64); Fixture-Modell `Payment.dueDate` (optional). **Android zuerst:** `MockRepository` liest die Fixture mit `ignoreUnknownKeys = false`; ohne das Feld scheitert das Laden des Demo-Projekts.
2. FE-1/FE-2: zwei Fragen im Haus-Fragen-Fluss (iOS `HausFragenScreen.swift`, Android `HouseQuestions.kt` und Screen), Zähler 7/8, Vorbelegung, Entwurf, Schreiben beim Übernehmen nur bei Änderung.
3. FE-3: Warnung in der Vorschau aus derselben Endmonat-Rechnung wie die End-Zeile (`HausPlan.swift` bzw. Android-Gegenstück).
4. FE-4: Feld „Fällig am“ (iOS `PaymentScreens.swift`/`CostsScreens.swift`, Android `PaymentScreens.kt`), Unterzeile der Liste.
5. FE-5: `TodayImportant.items` mit fälligen Abschlägen, Ziel Abschläge des Gewerks; Demo liefert drei Einträge, Badge 2.
6. FE-6/FE-7: Foto-Zeile im Dialog (iOS `ResolveDefectSheet.swift`, Android `ResolveDefectDialog`), „Foto hinzufügen“-Blatt, Aktion „Behoben“ mit optionalem Foto (`AppActions`), Foto-Zeile `ownerTable = "defects"`.
7. FE-8: Vorschaubild in „Behobene Mängel“ (iOS `M10Screens.swift`, Android `M10ListScreens.kt`).
8. FE-9: nichts bauen (offene Entscheidung).
9. Design-System: keine neue Komponente nötig. Verwendet werden Monatsfeld/`DateEntry` (UX-5), `AddRow` (FA-7), `PrimaryButton`/`SecondaryButton` (FA-6), Warn-Banner (Rolle Warnung, wie `HintCard`/`InfoCallout` mit `wSoft`/`warnBg`; fehlt die Warn-Variante, zuerst im Design-System anlegen, mit Galerie-Snapshot), Foto-Vorschaubild mit Platzhalter.

**Tests (mindestens)**

- Haus-Fragen: Zähler mit/ohne Keller; Vorbelegung aus `constructionStart`/`moveIn`; leer bleibt leer; Übernehmen schreibt nur geänderte Felder im Format „März 2027“; „Überspringen“ schreibt nichts; Entwurf enthält beide.
- Vorschau-Warnung: Endmonat später → Warnung mit Text; gleicher Monat → keine; ohne Einzug oder ohne Baubeginn → keine; ändert sich mit „Nicht einplanen“.
- Fälligkeit: Speichern/Laden ISO; Entfernen leert; Liste „fällig am …“ nur unbezahlt mit Datum.
- „Heute wichtig“: fällig heute/überfällig/künftig/bezahlt/gelöscht; Reihenfolge und Höchstzahl 3; Text ohne Betrag; Ziel; Badge unverändert; Demo = drei Einträge aus FE-5.
- Behebung mit/ohne Foto (Zeilen, `resolvedPhotoId`), Abbrechen verwirft, offline gespeichert und später hochgeladen; Zeile in „Behobene Mängel“ mit/ohne Foto.
- Accessibility-Labels aus den Prototypen; Touch-Ziele ≥ 44 pt / 48 dp (auch „Foto entfernen“, Datumszeilen).

**Snapshots und Goldens**

- Alle Screens der Tabelle „Ersetzte Referenzen“ neu aufnehmen, dazu Screen 73 und die fünf Galerie-Zustände (hell und dunkel). Jedes neue Golden ≤ 1,5 % gegen seine Referenz bzw. das Zustandsbild unter `zustaende/`, mit Seite-an-Seite-Bild (`docs/snapshot-goldens.md`, M10-D5). Toleranzen (iOS precision 0.995 / perceptualPrecision 0.98, Android maxPercentDifference 0.5) werden nicht gelockert.
- **Golden-Regel Android, Zeilen 1–34 (Entscheidung vom 27.12.2026):** Von den hier ersetzten Referenzen liegt nur Home (Zeile 2) in den Zeilen 1–34; Home vergleicht seit P3 (DM) schon gegen ein App-Golden und bekommt ein neues (≤ 1,5 % gegen die neue Referenz). Die übrigen Zeilen (36, 61, 62, 65, 73) und alle iOS-Screens vergleichen ohnehin gegen App-Goldens.

## Umsetzung Android

- Modell und Schema: `PaymentRecord.dueDate`, `SyncSchema` `payments.dueDate` (Text 10) und `defects.resolvedPhotoId` (Text 64). `SyncSchemaTest.configDeclaresEverySchemaColumn` braucht die Spalten aus PR 112 in `backend/appwrite/appwrite.config.json` (auf `main` gemergt, in diesem Zweig noch nicht).
- FE-1/FE-2: `HouseAnswers.start`/`moveIn` (`null` = unberührt, dann gilt der gespeicherte Wert als Monat), Fragen 6 und 7 als `PickerField` mit `MonthYearDialog` („Entfernen“), Zähler 7/8; `LocalRepository.applyHousePlan` schreibt `constructionStart`/`moveIn` nur bei Änderung.
- FE-3: `HousePlan.endMonth`/`late`, Warnung über `Note(warn = true)` mit `AlertTriangle` (Tag `house.plan.late`).
- FE-4/FE-5: Feld „Fällig am“ (`BaupilotDateField`, optional), `ScreenCopy.Costs.paymentSub` mit „fällig am“, `TodayImportant.duePayments` (Zeilen nur für Rollen mit Kosten).
- FE-6/FE-7: Route `AppRoute.ResolveDefect` (`defects/resolve:<id>`), Dialog im Layout über „Offene Mängel“ samt Navigationsleiste; das Foto wird gehalten (`RootActions.resolutionPhoto`), „Abbrechen“, „Zurück“ und „Foto entfernen“ löschen die Datei, „Als behoben markieren“ schreibt `photos`-Zeile, Upload und `resolvedPhotoId` in einer Transaktion. Seit 29.12.2026 steht das gehaltene Foto (Foto-Id, Projekt-Id) in `CaptureSession.resolutionPhotos` und kommt nach einem Prozess-Neustart zurück, auch wenn der Prozess bei offener Kamera endet (Test `RootActionsGuardTest.aHeldResolutionPhotoSurvivesAProcessDeath`).
- FE-8: `Leading.Photo` (48, Radius 12, Platzhalter `PhotoTile`) in „Behobene Mängel“.
- FE-9: nichts gebaut (FE-O1).

### App-Goldens Android (27.12.2026)

- Neu oder neu aufgenommen, ≤ 1,5 %: Abschlaege hell 0,937 % / dunkel 0,957 %, Abschlag 1,095 / 1,056 (neu aufgenommen nach `pay-windows-2.dueDate`, zeigt „Fällig am 27.11.2026“), HausFragen 1,137 / 1,103, ProjektWechseln 0,827 / 0,775, BehobenMarkieren (Zeile 73) 0,922 / 0,888.
- Galerie-Zustände (Golden `<Screen>_<Zustand>`, geprüft gegen `zustaende/` durch `StateDesignCheckTest`): HausFragen_Frage6 0,412 / 0,403, HausFragen_Frage7 0,345 / 0,336, ZeitplanVorschau_Einzug 0,926 / 0,895, BehobeneMaengel_Foto 0,614 / 0,591, BehobenMarkieren_Foto 0,861 / 0,827.
- Zeilen 1–34: nur Home ist betroffen und vergleicht schon gegen ein App-Golden; das neue Home-Golden (dritte Zeile) liegt bei hell 1,645 % / dunkel 1,548 % und bleibt zurückgehalten (Renderer-Drift der Referenz, Inhalt stimmt).
- Weiter zurückgehalten (neu gemessen am Ende von P4, gegen die aktuellen Referenzen): AbnMaengel hell 1,966 % / dunkel 1,900 %, Rohbau 1,857 / 1,764, ZeitplanBalken hell 1,538, MailVorschau hell 1,531. Ursache Renderer-Drift, Inhalt stimmt.
- Nicht Teil von P4: Die mitgemergten P6/P7-Entwürfe ersetzen die Ausgabe-Referenz (Beleg) und fügen die Zeilen 74 und 75 hinzu; das Ausgabe-Golden liegt dadurch hell bei 1,99 % (`M10DesignCheckTest` rot, bis P6 gebaut ist), `ScreenCatalogTest` lässt 74/75 bis dahin aus.
- Seite-an-Seite-Bilder: `docs/ux-review-2/felder/golden-android/`.

## Daten und Skripte (in diesem Commit)

- `fixtures/baupilot.json`: `costs.payments` → `pay-windows-3.dueDate = "2026-12-18"` (FE-5).
- `fixtures/baupilot.json`: `costs.payments` → `pay-windows-2.dueDate = "2026-11-27"` (bezahlt; nur damit der Abschlag-Screen „Fällig am 27.11.2026“ wie in der Vorlage zeigt; keine Zeile in „Heute wichtig“, 27.12.2026).
- `scripts/test/fixture.test.mjs`: `dueDate` als ISO-Datums-Schlüssel; „Abschlag fällig: Fenster & Türen · 11.040 €“ als zusammengesetzter Text in `CHROME` für IosHome/AndHome.
- `scripts/icons.json`: Quellzeilen der verschobenen Icons nachgeführt; kein neues Icon (Warn-Banner nutzt `ic_alert_triangle`/`_w22`, die Foto-Platzhalter das vorhandene Bild-Icon, × das vorhandene Schließen-Icon).
- `design/screens.md`: Zeile 73.

## Präzisierungen iOS

- **Schema:** Die Backend-Spalten kommen mit PR #112; der Integrationszweig ändert `backend/` nicht (eine frühere Übernahme ist zurückgenommen). `SyncSchemaTests` bleibt rot, bis #112 in main ist und main hier gemergt wird. iOS liest und schreibt `payments.dueDate` (Text 10, ISO) und `defects.resolvedPhotoId` (Text 64); `expenses.documentId` bleibt ungenutzt.
- **FE-1/FE-2:** `HausAnswers.start`/`moveIn`, Fragen 6 und 7 als Monatsfelder (`monthQuestions = [6, 7]`), Fortschritt ist Frage 8 und immer die letzte. Zähler 8 mit Keller, 7 ohne. Vorbelegung aus `constructionStart`/`moveIn` des Projekts; leer bleibt leer. `HausAnswers.changes()` liefert nur Monate, die einen anderen Monat nennen; `applyHausPlan` schreibt nur sie, im Format „März 2027“.
- **FE-3:** `HausPlan.late` aus derselben Endmonat-Rechnung wie die End-Zeile (`lastEnd`, `endMonth`) gegen `moveInMonth`; ohne Einzug oder ohne Baubeginn keine Warnung.
- **FE-4:** `PaymentRecord.dueDate`, Zeile „Fällig am“ im Abschlag-Formular (Monat und Tag wie die übrigen Datumszeilen); Unterzeile „fällig am TT.MM.JJJJ“ in der Liste nur bei unbezahlten Abschlägen mit Datum.
- **Abschlag-Formular und Tastatur:** Mit „Fällig am“ liegt der Schalter „Bezahlt“ unter der Dezimaltastatur, weil der Rahmen die Safe Area der Tastatur ignoriert. Wer das Formular zieht, schließt jetzt die Tastatur (`scrollDismissesKeyboard(.immediately)`, nur auf diesem Formular; auf allen M10-Formularen brach es `CostsUITests.testFinalPriceExpenseAndBudget`). `CostsUITests` wischt dafür nach unten, bevor es den Schalter antippt.
- **FE-5:** `TodayImportant.payments` (fällig heute oder überfällig, unbezahlt, ältestes zuerst) hängt hinten an, höchstens drei Zeilen insgesamt; nur Rollen mit Kosten-Tab (`AppData.importantWithCosts`, Bauleitung/Handwerker sehen die zwei Einträge ohne Abschlag). Ziel `.payments(tradeId:)` → Abschläge des Gewerks. Badge der Abnahmen unverändert 2. Die Zeilen von „Heute wichtig“ haben jetzt oben 1 pt Abstand ab der zweiten Zeile: CSS zählt den 1-pt-Trennrand zur Zeilenhöhe (border-box), sonst rutschte die dritte Zeile 1 pt zu hoch (Home vorher 2,62 %).
- **FE-6/FE-7 (Screen 73):** Der Dialog ist ein eigenes Overlay (Abdunklung `scrim`, Panel 422 pt, oben Radius 14, `isModal`), kein System-Sheet mit `.medium`-Höhe: das System-Sheet zeichnet Griff und Höhe selbst und traf die Vorlage nicht. Das Foto liegt bis „Behoben“ nur im Speicher (`Data`); „Abbrechen“ und × verwerfen es. Mit Foto schreibt `LocalStore.captureResolution` Foto-Zeile (`ownerTable = "defects"`), Upload, Outbox und `resolvedPhotoId` in einer Transaktion; scheitert sie, wird die Datei gelöscht. Ohne Foto unverändert.
- **FE-8:** Zeilen in „Behobene Mängel“ mit Foto zeigen ein 44-pt-Vorschaubild (Radius 10) statt des Icons; fehlt die Datei auf dem Gerät, einen Platzhalter mit Bild-Icon. Ohne Aktion (FE-O2).
- **FE-9 / FE-O1:** nicht gebaut.
- **Allowlist AbnMaengel dunkel (P3):** Ursache behoben statt Eintrag. Stand 28.12.2026: Der Bedienhilfe-Rahmen des Projekt-Labels im Kopf der Tab-Wurzeln (`TabRootHeader`, `nav.project`) ist wieder volle 44 pt hoch (Regel ≥ 44 pt; die frühere 32/44-Form ließ `TouchTargetUITests` rot). Mit dem mittigen 44-pt-Rahmen meldete der Audit auf AbnMaengel dunkel nach dem Wischen in 3 von 3 Läufen „Contrast failed“ für das Label: gescrollt liegt der obere Teil des Rahmens unter der Statusleiste mit der Uhr. Jetzt liegt der Rahmen bis Schriftgröße `.large` 12 pt tiefer als der mittige Trefferbereich (`contentShape(.accessibility, Rectangle().offset(y: 12))`); größer bleibt er mittig, weil der wachsende Titel sonst in den Rahmen reicht (mit 12 pt auch bei XL: `LargeTextUITests` meldete die Überlappung mit „Übersicht“). Layout und Pixel unverändert. In 3 Läufen danach: `TouchTargetUITests` und XL-Test grün, das Label ohne Befund. Kein Allowlist-Eintrag.
- **Audit Home (offen):** Seit der dritten Zeile ist Home höher. Die deckende Statusleiste der Tab-Wurzeln (docs/ux-review-2-farbe.md FA-4a) hält Text von der Uhr fern. Der zweite Audit-Durchlauf scrollt jetzt ohne Schwung. Trotzdem meldete der Audit auf Home in 1 von 3 Läufen (28.12.2026, nach dem 44-pt-Rahmen erneut in 2 von 3) „Contrast failed“ für drei Chips (Kontrast 8–10 : 1) und zweimal „Potentially inaccessible text“. Kein Wisch-Effekt: Der Bildschirm war vor dem Audit ruhig (zwei gleiche Bildschirmfotos), und das Bildschirmfoto des Befunds zeigt die Chips vollständig und unbewegt. Ein längeres Warten hilft also nicht. Kein Allowlist-Eintrag; offener Punkt auf der Liste des Nutzers.
- **Neue Goldens** (Golden ↔ Vorlage bzw. Zustandsbild, hell / dunkel %): BehobenMarkieren 1,30 / 1,28 · BehobenMarkieren_Foto 1,35 / 1,31 · HausFragen_Frage6 0,85 / 0,80 · HausFragen_Frage7 0,84 / 0,78 · ZeitplanVorschau_Einzug 1,32 / 1,23 · BehobeneMaengel_Foto 2,54 / 2,23 · Abschlaege 1,38 / 1,30 · HausFragen 1,23 / 1,16 · ProjektWechseln 1,52 / 1,45 (angenommen 2,0). Seite-an-Seite: `docs/ux-review-2/felder/golden-ios/`. Prüfung in `FieldsSnapshotTests` bzw. `M10SnapshotTests`.
- **Über der Grenze durch P4** (1,5 %, nicht erhöht): Home 1,53 / 1,42 (vorher 1,23 / 1,14; die dritte, zweizeilige Zeile: Chromes Zeilenbox 18,33 gegen 18,15 pt, 1 px Rest) · Abschlag 1,57 / 1,50 (vorher 1,46; die neue Zeile „Fällig am“ trägt den schon bestehenden 1-pt-Versatz des Kopfes nach unten) · BehobeneMaengel_Foto 2,54 / 2,23 (neuer Zustand; der Grund-Screen BehobeneMaengel liegt selbst bei 2,53 / 2,22, angenommen 2,6; für neue Zustände gilt 1,5 %). `testEveryGoldenIsWithinOnePointFivePercentOfItsDesign` ist dafür rot. Seit 28.12.2026 mit eigener Grenze (Entscheidung des Nutzers, docs/ux-review-2-farbe.md „Eigene Grenzen“).

## Offene Entscheidungen

- **FE-O1 (rechtlich):** Soll ein schon unterschriebenes Abnahmeprotokoll nachträglich das Behebungsfoto zeigen (Nachtrag, neue Fassung, getrennter Bericht „Behobene Mängel“)? Berührt den Beweiswert des Protokolls; kein Text dazu in diesem Paket (vgl. MA-16c).
- **FE-O2:** Großansicht für Fotos (Behebungsfoto in Screen 44 und Dialog). Die Apps haben keine Foto-Großansicht; das Vorschaubild ist bis dahin ohne Aktion.
- Fälligkeit „in den nächsten 7 Tagen“ (früherer MA-21a-Wortlaut) ist nicht übernommen; FE-5 zeigt nur heute Fälliges und Überfälliges. Soll eine Vorwarnung kommen, wäre das eine neue Entscheidung.
- Nicht Teil von P4: `expenses.documentId` (Schema freigegeben; Bildschirm mit P6, docs/ux-review-2-scannen.md).
