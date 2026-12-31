# Mehrsprachigkeit (Deutsch + Englisch, weitere Sprachen per Übersetzungsdatei)

Wunsch von Fatih (31.12.2026): Die App soll Deutsch und Englisch können, und eine neue Sprache soll nur eine
Übersetzungsdatei brauchen.

## Grundsatz

- **Deutsch bleibt die Basissprache.** Die deutschen Texte stehen weiter in
  `android/app/src/main/res/values/strings.xml` und `ios/Baupilot/Resources/Localizable.xcstrings` (siehe
  `docs/ux-review-2-strings.md`). Kein deutscher Text, kein Golden und keine Toleranz ändert sich.
- **Jede weitere Sprache ist eine Datei** `i18n/<sprache>.json`, gemeinsam für beide Apps:

  ```json
  {
    "texts": { "Übersicht": "Overview", "Frage {1} von {2}": "Question {1} of {2}" },
    "byKey": { "android:home_all": "Everything" }
  }
  ```

  `texts` ordnet dem deutschen Text die Übersetzung zu; derselbe deutsche Text auf Android und iOS wird einmal übersetzt.
  `byKey` ist nur für den seltenen Fall, dass ein deutscher Text an zwei Stellen verschieden übersetzt werden muss
  (`android:<name>` bzw. `ios:<Katalog-Schlüssel>`).
- **Platzhalter** heißen in der Übersetzungsdatei `{1}`, `{2}` … in der Reihenfolge der Argumente (Android `%1$s`,
  iOS Reihenfolge der Interpolation). Die Übersetzung darf sie umstellen, muss aber genau dieselben enthalten. Ein
  Prozentzeichen ist einfach `%`.
- **`scripts/i18n`** erzeugt daraus die Plattform-Dateien. Nie von Hand ändern:
  - `android/app/src/main/res/values-<sprache>/strings.xml`
  - `android/app/src/main/res/xml/locales_config.xml` (Sprachen für die App-Spracheinstellung ab Android 13)
  - die `<sprache>`-Einträge in `Localizable.xcstrings` und `InfoPlist.xcstrings` (die deutschen Einträge bleiben, wie sie sind)
- `i18n/languages.json` listet die Sprachen: `{ "base": "de", "languages": ["en"] }`.

## Eine neue Sprache hinzufügen

1. In `i18n/languages.json` die Sprache ergänzen, z. B. `"languages": ["en", "tr"]`.
2. `scripts/i18n` laufen lassen. Es legt `i18n/tr.json` mit allen deutschen Texten und leeren Übersetzungen an.
3. Die leeren Werte füllen (ein Übersetzer braucht nur diese Datei).
4. `scripts/i18n` erneut laufen lassen und alles einchecken. `scripts/i18n --check` ist danach grün.

Einzahl/Mehrzahl: Die App wählt wie bisher selbst zwischen zwei Texten (`count == 1`). Für Englisch passt das. Eine
Sprache mit anderen Mehrzahl-Regeln (z. B. Polnisch, Arabisch) bräuchte echte Plural-Varianten; das ist dann ein
eigener Umbau.

## Neuer oder geänderter deutscher Text

Wie bisher in `strings.xml` bzw. im Katalog anlegen, dann `scripts/i18n`. Der neue Text erscheint leer in jeder
Sprachdatei. CI (`scripts`-Job, Schritt „Translations check“) schlägt fehl, solange eine Übersetzung fehlt, ein
Platzhalter nicht passt oder eine Plattform-Datei nicht dem Stand der Sprachdateien entspricht. Übersetzungen, deren
deutscher Text weggefallen ist, meldet das Skript als „not used any more“; sie können gelöscht werden.

## Welche Sprache die App zeigt

- Die App folgt der Sprache des Telefons. Ist die Telefonsprache keine der App-Sprachen, zeigt sie Deutsch.
- Pro App umstellbar: iOS unter Einstellungen → Baupilot → Sprache, Android 13+ unter Einstellungen → Apps → Baupilot →
  Sprache. Zusätzlich bekommt Profil eine Zeile „Sprache“ (Entscheidung von Fatih, 31.12.2026; eigener Schritt, siehe
  unten).

## Anzeige-Übersetzung (Schritt 2)

Viele sichtbare Texte stehen nicht in den Katalogen: die Texte aus `fixtures/baupilot.json` (Bildschirm-Texte, Demo-Daten),
die Prüfinhalte aus `n1-content.json` und `project-checklists.json`, die Namen, die die App im Backend speichert
(Gewerke, Bauweise, Rollen), und Texte, die der Code noch auf Deutsch zusammensetzt („3 Tage überfällig“).

- **Daten und Logik bleiben deutsch.** Nichts wird beim Laden oder Speichern übersetzt; Sync, Backend, Vergleiche im Code
  und der Haus-Plan arbeiten weiter mit den deutschen Texten.
- **Übersetzt wird beim Anzeigen**, an einer Stelle je Plattform: Android `BaupilotText` (Design-System, alle Texte der
  Oberfläche) ruft `ContentText.display`, iOS `Text(_ content: String)` (Erweiterung in `App/ContentText.swift`; Literale
  gehen weiter an den String-Katalog).
- `scripts/i18n` schreibt dafür `fixtures/content-<sprache>.json`: `exact` (ganze Texte) und `templates` (Texte mit `{n}`,
  das Spezifischste zuerst). Ein Text, der keinem Eintrag entspricht, wird an „ · “, „, “ und „: “ zerlegt und
  stückweise übersetzt („Bad OG · Dusche“ → „Bathroom upstairs · Shower“). Unbekanntes (Namen, Eingaben) bleibt, wie es ist.
  Reihenfolge je Text: `exact` → ohne Rand-Leerzeichen → ohne „ …“ am Ende → `numbered` → `templates` → `composed` →
  Zerlegen an „ · “, „, “, „: “, „ – “.
- `numbered`: die `exact`-Texte mit ihren Zahlen als Platzhalter („9 Prüfschritte · abgenommen 14.04.“ deckt auch
  „8 Prüfschritte · abgenommen 27.11.“). Die Zahlen bleiben, wie sie sind (Zahlenformat: Schritt 3).
- `composed`: die Übersetzungen der Katalog-Vorlagen. Die App setzt sie schon in der Sprache zusammen, aber mit
  deutschen Daten darin („Defect overdue: Riss in Kellerwand Nord“); die deutschen Teile werden dann übersetzt.
- **Bedienungshilfen:** Android übersetzt `contentDescription`/`stateDescription` über `a11y(…)` (`ContentText.kt`);
  iOS-Labels aus Strings gehen den gleichen Weg wie `Text`.
- **Gespeicherte Werte bleiben deutsch** (z. B. „Beauftragt“, „Schlusszahlung“, „bezahlt“): Konstanten, die gespeichert
  oder mit Daten verglichen werden, sind deutsche Literale, keine `String(localized:)`/`stringResource`.
- Quellen dieser Texte für `i18n/<sprache>.json`: die drei JSON-Dateien (ohne Schlüssel für Ids, Routen, Codes und
  Firmennamen, Liste `CONTENT_SKIPPED_KEYS` in `scripts/i18n.mjs`) und `i18n/extra-texts.json` (`stored`: gespeicherte
  Namen, `code`: im Code zusammengesetzte Texte als Vorlage mit `{n}`). Fehlt in der englischen App noch ein deutscher
  Text, kommt er als Vorlage in `code`.
- **Mails an Firmen bleiben deutsch** (der Text entspricht dem, den das Backend sendet, `backend/appwrite/functions/firm-mail`):
  ihre Katalog-Einträge sind in `byKey` auf den deutschen Text gesetzt, ebenso der Betreff der Rückfrage.
- Die Sprache gilt ab dem Start der App. Wechselt man sie in den Einstellungen, startet iOS die App neu; auf Android gilt
  sie für diese Texte ab dem nächsten Start.

## Tests

- Alle Tests laufen auf Deutsch, egal welche Sprache Rechner oder Simulator haben:
  Android `robolectric.properties` `qualifiers=de` (Klassen-Qualifier hängen sich mit führendem `+` an), Paparazzi
  `DeviceConfig(locale = "de")`; iOS Schema `Baupilot`, Test-Aktion `language: de`, `region: DE` (`ios/project.yml`).
- `scripts/test/i18n.test.mjs` prüft Platzhalter, Maskierung, das byte-gleiche Zurückschreiben der Kataloge und dass
  das Repository auf dem Stand ist.

## Umfang und Schritte

1. **Schritt 1 (dieser Stand):** Übersetzungsdatei, Skript, CI-Prüfung, Englisch für alle 1 036 Texte der Kataloge,
   Tests auf Deutsch festgelegt, Systemeinstellung der App-Sprache.
2. **Schritt 2:** Texte außerhalb der Kataloge, übersetzt beim Anzeigen (siehe unten „Anzeige-Übersetzung“).
3. **Schritt 3:** Texte, die noch im Code gebaut werden (Status, Fälligkeiten, Sync, Fehlertexte, Mails, PDF; Liste in
   `docs/ux-review-2-strings.md`, „Was im Code bleibt“), und Datums-/Zahlenformate je Sprache.
4. **Schritt 4:** Zeile „Sprache“ in Profil (ändert den freigegebenen Profil-Screen; Entwurf zuerst).
