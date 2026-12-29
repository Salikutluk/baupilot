# UX-Review 2 · P9 Texte in String-Katalogen

Die sichtbaren deutschen Texte der Apps liegen in den Text-Katalogen der Plattformen. Deutsch ist die Basissprache; kein Text ändert sich, das sichtbare Ergebnis bleibt byte-gleich.

## P9 Strings iOS

### Katalog und Schlüssel

- Katalog: `ios/Baupilot/Resources/Localizable.xcstrings`, `sourceLanguage` = `de`. Er liegt im Quellpfad `Baupilot` und kommt damit in die Ressourcen des App-Targets.
- `ios/project.yml`: `options.developmentLanguage: de` (CFBundleDevelopmentRegion `de`), `SWIFT_EMIT_LOC_STRINGS: YES` und `LOCALIZATION_PREFERS_STRING_CATALOGS: YES` für das App-Target.
- **Schlüssel = deutscher Text.** Ein Eintrag hat keinen eigenen Wert; der Wert der Basissprache ist der Schlüssel. So bleibt jedes `Text("…")` unverändert: sein Schlüssel löst sich zu sich selbst auf.
- SwiftUI-Literale (`Text("…")`, `Button("…")`, `.accessibilityLabel("…")`, `TextField("…")`, `.alert("…")` …) sind schon `LocalizedStringKey` und blieben im Code wie sie sind.
- Texte, die als `String` entstehen (ScreenCopy, Modelle, View-Modelle, Komponenten-Parameter, Mails, Protokoll-PDF), sind `String(localized: "…")` mit dem deutschen Text als Schlüssel.
- Interpolationen werden Format-Platzhalter des Katalogs (`%@` für Texte, `%lld` für ganze Zahlen); es gibt keine Interpolation einer Kommazahl (`%lf`), die die Ausgabe ändern würde. Singular/Plural bleiben, wie der Code sie schon wählt (`n == 1 ? "1 Tag" : "\(n) Tage"`), zwei Schlüssel; es gibt keine Plural-Varianten im Katalog, damit die Ausgabe genau gleich bleibt.
- Verschachtelte Wahltexte in einer Interpolation (`\(more ? "mehr" : "weniger")`) sind selbst `String(localized:)`.
- Zwei Enums tragen den Text als Rohwert (`AppAlert`, `ListStatus`). Der Rohwert bleibt (Tests vergleichen ihn); angezeigt wird `AppAlert.text` bzw. `ListStatus.label` = `String(localized: String.LocalizationValue(rawValue))`. Weil der Compiler diese dynamischen Schlüssel nicht sieht, stehen sie als `"extractionState" : "manual"` im Katalog.
- Jeder Eintrag trägt einen ausdrücklichen deutschen Wert (`de`, `state: translated`, Wert = Schlüssel bzw. bei Formaten die Positionsform `%1$lld … %2$@`). Ohne ihn lässt `xcstringstool compile` die vom Compiler gefundenen Einträge aus dem gebauten `de.lproj/Localizable.strings` weg.
- Den Katalog füllt `xcrun xcstringstool sync` aus den `.stringsdata`, die der Compiler beim Bauen schreibt (Xcode tut das beim Bauen in der IDE selbst). Nach einer Textänderung: bauen, `xcrun xcstringstool sync ios/Baupilot/Resources/Localizable.xcstrings --stringsdata <DerivedData>/Build/Intermediates.noindex/Baupilot.build/Debug-iphonesimulator/Baupilot.build/Objects-normal/*/*.stringsdata`, dem neuen Eintrag den deutschen Wert geben. Ein neuer `AppAlert`-Fall braucht einen manuellen Eintrag.
- Umfang: 1 129 Literale in 53 Dateien wurden `String(localized:)` (rund 850 verschiedene Texte), dazu 84 `AppAlert`- und 5 `ListStatus`-Rohwerte. Der Katalog hat 964 Schlüssel: alle SwiftUI-Schlüssel (auch die der Debug-Galerie, die der Compiler mit findet) und die 79 manuellen Rohwerte, die nicht schon als Schlüssel vorkamen.

### Was im Code bleibt und warum

- Daten aus `fixtures/baupilot.json` und dem Backend und alles, was diese Daten abgleicht oder umschreibt: Bildschirm- und Feldnamen der Fixture (`AppData`), `case "Offen":`-Abgleiche in `ScreenCopy`, `App/LiveStatus.swift` und `App/LiveValues.swift` (sie ersetzen nur Zahlen in Fixture-Texten und erkennen Fixture-Labels wieder).
- Texte, die die App in gespeicherte, synchronisierte Datensätze schreibt (sie sind danach Backend-Daten): `Persistence/LocalStore*` (z. B. „PDF · …“, „abgenommen …“, „Dokument“), die Gewerknamen eines neuen Plans in `Schedule/HausPlan.swift`, `ProjectRole.label` (steht auch im Projekt-Datensatz) und `Protocol/ProtocolExporter.swift` (der gehashte Inhalt des unterschriebenen Protokolls). Die sichtbaren Hinweise von `HausPlan` („1 Monat“, „bleibt, weil …“, „Letztes Gewerk endet …“) sind verschoben.
- Die PDF-Syntax und die Zeichen-Ersetzung (Δ → „Delta“) in `Protocol/ProtocolPDFWriter.swift`; dessen Beschriftungen („Projekt:“, „Mängel“, „Seite …“) sind verschoben.
- Accessibility-Identifier, Routen, Log- und Fehlertexte (`log.*`, `RepositoryError`, `RemoteError`, `assert`), Zeitzonen, Datumsformate, HTTP-Header, Startargumente, Schriftnamen, Suchwörter des Angebotslesers (`Data/OfferTextReader.swift`).
- Die Probe- und Seed-Texte für UI-Tests (`App/ProbeActions.swift`, `App/ProbeMembers.swift`, Demo-Projekt in `App/AppServices.swift`).
- Die Debug-Galerie und Debug-Screens (`ios/Baupilot/Debug/`): nur für Entwicklung, bleiben im Code.
- Reine Formate ohne Wort („\(a) · \(b)“, „\(gap) mm“) und Abkürzungen wie „PDF“, „ZIP“.
- Testcode.

### Was nicht ohne Änderung der Ausgabe ging

Nichts. Kein Text wurde geändert, kein Golden neu aufgenommen, keine Toleranz verändert. Plural-Varianten im Katalog wurden bewusst nicht eingeführt (die Ausgabe von `n == 1` wäre sonst vom Katalog statt vom Code abhängig).

### Tests

- Neuer Test `ios/BaupilotTests/App/StringCatalogTests.swift`: Basissprache `de`; elf verschobene Texte ergeben genau den deutschen Text (Unicode-Skalare verglichen), darunter mit Argument (`PlanShift.duration(3)` → „3 Tage“, `DueLabels.dueLabel(days: -2)` → „2 Tage überfällig“), mit Sonderzeichen („z. B. 86,40 €“, „30 %“, „Nächstes“, „überfällig“) und ein Format für `String(format:)` („Offene Mängel (%d)“, bleibt ungefüllt); und der gebaute Katalog enthält die Schlüssel (kein Rückfall auf den Schlüssel).
- Vollständiger Lauf wie CI (`xcodebuild test`, Schema Baupilot, iPhone 15 / iOS 26.2, ohne `Local.xcconfig`):
  - Vorher (c904629): 1322 Tests, 4 Fehler: `FieldsSnapshotTests`, `FirstStartSnapshotTests`, `M10SnapshotTests` (je `testEveryGoldenIsWithinOnePointFivePercentOfItsDesign`, die zurückgehaltenen Bilder) und `AccessibilityAuditUITests/testAuditAllScreens` (Audit-Zeitüberschreitung).
  - Nachher: 1325 Tests (+3 neue), dieselben 4 Fehler; die Abweichungen der drei 1,5-%-Prüfungen sind auf die letzte Stelle gleich wie vorher (gleiche Pixel). `LargeTextUITests/testNoClippedOrOverlappingTextAtXL` lief einmal in die bekannte Audit-Zeitüberschreitung („Profil XL“); der Einzelwiederholung lief grün.
- Skript-Prüfungen: `node --test` (151/151), `gen-tokens --check`, `lint-hex`, `gen-icons --check`, `design-freeze --check` grün; keine musste angepasst werden.
