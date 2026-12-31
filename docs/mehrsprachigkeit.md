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

## Tests

- Alle Tests laufen auf Deutsch, egal welche Sprache Rechner oder Simulator haben:
  Android `robolectric.properties` `qualifiers=de` (Klassen-Qualifier hängen sich mit führendem `+` an), Paparazzi
  `DeviceConfig(locale = "de")`; iOS Schema `Baupilot`, Test-Aktion `language: de`, `region: DE` (`ios/project.yml`).
- `scripts/test/i18n.test.mjs` prüft Platzhalter, Maskierung, das byte-gleiche Zurückschreiben der Kataloge und dass
  das Repository auf dem Stand ist.

## Umfang und Schritte

1. **Schritt 1 (dieser Stand):** Übersetzungsdatei, Skript, CI-Prüfung, Englisch für alle 1 036 Texte der Kataloge,
   Tests auf Deutsch festgelegt, Systemeinstellung der App-Sprache.
2. **Schritt 2:** Texte, die heute aus `fixtures/baupilot.json` (`screens`) kommen, und Inhalte (Gewerk-Namen,
   Prüfpunkte aus `n1-content.json`/`project-checklists.json`, Haus-Fragen). Gespeicherte Daten bleiben deutsch, damit
   Sync und Backend unverändert bleiben; übersetzt wird nur die Anzeige.
3. **Schritt 3:** Texte, die noch im Code gebaut werden (Status, Fälligkeiten, Sync, Fehlertexte, Mails, PDF; Liste in
   `docs/ux-review-2-strings.md`, „Was im Code bleibt“), und Datums-/Zahlenformate je Sprache.
4. **Schritt 4:** Zeile „Sprache“ in Profil (ändert den freigegebenen Profil-Screen; Entwurf zuerst).
