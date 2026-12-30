# UX-Review 2 · P9 Texte in String-Katalogen

Die sichtbaren deutschen Texte der Apps liegen in den Text-Katalogen der Plattformen. Deutsch ist die Basissprache; kein Text ändert sich, das sichtbare Ergebnis bleibt byte-gleich.

## P9 Strings Android

Die deutschen Texte der Oberfläche stehen jetzt in `android/app/src/main/res/values/strings.xml` (Deutsch ist die
Standardsprache, kein `values-de`). Kein Text hat sich geändert: Jede verschobene Ressource wurde einmal zeichengenau gegen
den Kotlin-Text von vorher geprüft (siehe Prüfung), alle Snapshots und Goldens sind unverändert.

**Umfang:** 750 Texte als `<string>` (davon drei Paare `_one`/`_other`), dazu das bestehende `app_name`.

### Zugriff

- Composables: `stringResource(R.string.…)`. Die Text-Objekte
  (`ScreenCopy`, `DialogCopy`, `ResolveCopy`, `ReviewCopy`, `MailPreviewCopy`, `PdfTexts`, `OwnPointCopy`,
  `DocumentSourceCopy`) behalten ihre Namen; aus `const val X = "…"` wurde `val X @Composable get() = stringResource(…)`,
  aus `fun f(a) = "…$a…"` ein `@Composable fun f(a) = stringResource(…, a)`. Die Aufrufer bleiben gleich.
- Ohne Composition (Toasts, System-Dialoge, `RootActions`): `AppText.get(R.string.…)`
  (`de.baupilot.AppText`, bekommt in `BaupilotApplication.onCreate` die Ressourcen der App). `RootToasts` nutzt das;
  Composables lesen dieselben Texte mit `stringResource(R.string.root_…)`, weil Paparazzi keine Application startet.
  Die System-Dialoge in `BaupilotRoot` und `showNumberPrompt` setzen die Knöpfe direkt mit `R.string.dialog_ok` /
  `R.string.dialog_cancel`.
- Die Tab-Leiste (`Tab`) und `DOCUMENT_KIND_NAMES` tragen statt des Texts die `@StringRes`-Id.
- Einzahl/Mehrzahl: keine `<plurals>`. Wo der Code schon Einzahl/Mehrzahl gebaut hat (`costs_sub_forecast`,
  `costs_already_paid`, `root_unsent`), gibt es zwei Texte `_one`/`_other`, und der Code wählt wie vorher mit
  `count == 1`. So bleibt die Ausgabe auf jeder Gerätesprache gleich (`<plurals>` folgt der Plural-Regel der
  Gerätesprache, auf Französisch zählt dort auch 0 als „one“).
- Format-Argumente: `%1$s` für eingesetzte Texte, `%1$d` für Int-Parameter; ein Prozentzeichen in einem formatierten Text
  ist `%%`. Texte mit `%` ohne Argumente tragen `formatted="false"`. Führende/folgende Leerzeichen sind als `\u0020`
  geschrieben, Apostrophe und Anführungszeichen für aapt maskiert.

### Schlüssel

- `ScreenCopy.<Objekt>.<NAME>` → `<objekt>_<name>` in snake_case, z. B. `ScreenCopy.Home.TITLE` → `home_title`,
  `ScreenCopy.HouseQuestions.progress` → `house_questions_progress`; eine Funktion mit zwei Fällen bekommt zwei
  Schlüssel, z. B. `ScreenCopy.Costs.subPaid` → `costs_sub_paid` / `costs_sub_paid_offer`.
- Listen: `<objekt>_<name>_<n>` (1-basiert, in Listenreihenfolge, bei Paaren abwechselnd Titel/Untertitel), z. B.
  `projekte_months_3` = „März“. Die Haus-Fragen heißen `house_questions_q<n>_title`, `…_sub`, `…_option<m>`,
  `…_option<m>_sub`.
- Andere Text-Objekte: Präfix des Objekts, z. B. `dialog_ok`, `resolve_title`, `review_present`, `mail_preview_note`,
  `pdf_page`, `own_point_photos_count`, `document_source_scan`, `root_*` für `RootToasts`.
- Texte direkt in Composables: Präfix der Datei, dann die ersten Wörter, z. B. `doc_details_preis_brutto`,
  `inspection_pruefungen`, `ds_top_bar_profil` (`ds_` = Design-System), `nav_tab_overview`, `shell_*` für `AppShell`.
- Stehen zwei Schlüssel für denselben Namen (Konstante und Funktion), bekommt die Funktion `_fmt`, z. B.
  `m10_lists_resolved_sub` und `m10_lists_resolved_sub_fmt`.

### Was im Code bleibt und warum

- **Logik-Schicht ohne Context**, die Modelle aus der Fixture baut oder Texte mit Fixture-Werten vergleicht und auf der
  JVM ohne Robolectric getestet wird: `AppData`, `LocalRepository`, `ProjectInspections`, `HouseQuestions` (Engine),
  `LiveStatus`, `LiveValues`, `SyncText`, `FailureTexts`, `DueLabels`, `MeasureInput`, `TodayImportant`, `FirmMail`,
  `InvoiceTexts`, `Costs`, `PlanShift`, `ScheduleList`, `DeadlineMath`, `FieldRules`, die PDF-Erzeugung
  (`ProtocolPdf`, `PdfWriter`). Ein Umzug bräuchte einen Context in diesen Funktionen bzw. ein Text-Modell (`UiText`)
  statt `String` in den Screen-Modellen; das ist ein eigener Umbau.
- **`ScreenCopy`-Einträge, die diese Logik liest** (z. B. alle Beschriftungen, die `AppData` in Modelle kopiert:
  `Vergleich.*`, `DokViewer.*`, `AbnMangel.*`, `AbnSignatur.*`, `RohbauMasse.*`, `EsEbenheit.*`, `SanGefaelle.*`,
  `Gewerk.BEST/COMPARE/ADD/MORE/offers`, `NOTIFICATIONS_TITLE`, `OwnPointCopy.TITLE`, `Projekte.MONTHS`,
  `M10Lists.TEMPLATE_ROWS`), dazu die von reinen JVM-Tests festgenagelten Formatierer `Costs.perYear`, `sourceSub`,
  `groups`, `interest`, `optionalLine`, `COMMITTED`, `PLANNED` und `HouseQuestions.planSub`.
- **Daten:** Werte, die gespeichert oder mit gespeicherten Werten verglichen werden: `TradeNew.EXTRA` (Gewerk-Namen),
  `Projekte.BUILD_OPTIONS` (wird als Bauweise gespeichert), `Profil.DESIGN`/`APPEARANCES` (Vergleich mit dem
  Fixture-Label), `SanGefaelle.SECTION_NOW/OPEN`, `AbnSignatur.DUE_PREFIX`, `ImportLabels` (Titel neuer Dokumente),
  `tone()`/`roomStatus()`/`swatch()`-Tabellen und Regex auf Fixture-Texten.
- **Beispielwerte des Prototyps** für Snapshots (`*_VALUE`, `*_SAMPLE*`, z. B. „Max“, „max@beispiel.de“,
  `EXPENSE_SAMPLE`, `SOURCE_SAMPLE`); sie stehen für Fixture-Daten.
- **Zeichen ohne Wörter** (`"−"`, `"+"`, `"✓ "`, `"••••••••"`, Trenner wie `" · "`), Test-Tags, Routen-Ids,
  Log- und interne Fehlertexte, Texte in Tests.
- **Debug-Galerie** (`android/app/src/debug/…/gallery`): nur im Debug-Build, ihre eigenen Texte bleiben dort. Geändert
  ist nur `GalleryPagesFeedback.kt`: der Sperr-Hinweis aus `RootToasts` kommt per `stringResource`.

### Tests

- `StringResourcesTest` (neu) prüft zehn verschobene Texte gegen den deutschen Wortlaut, darunter einen mit
  Format-Argument und „„…““, einen mit `%%`, einen mit `–` und `%`, einen mit folgendem Leerzeichen und ein Einzahl/Mehrzahl-Paar.
- Einmalig (nicht eingecheckt) lief ein generierter Test über alle 748 Ressourcen gegen den Text, der vorher im Code stand:
  grün.
- Tests, die eine verschobene Konstante außerhalb einer Composition lasen, nutzen jetzt `de.baupilot.text(R.string.…)`
  (Test-Hilfe); `ScreenCopyTest` und `FailureTextsTest` laufen dafür mit Robolectric.

### Ergebnis

- Basis c904629: `:app:testDebugUnitTest :app:compileReleaseKotlin` → 1601 Tests, 15 Fehlschläge: die 14 bekannten
  zurückgehaltenen Bilder über der Grenze und einmal `AppNavigationUiTest#loginLeadsToOverview` (Zeitüberschreitung unter
  Last; im Lauf danach grün).
- Nach P9: 1602 Tests (+ `StringResourcesTest`), 14 Fehlschläge, genau die bekannten: `AbnMaengel` hell/dunkel, `Home`
  hell/dunkel, `Rohbau` hell/dunkel, `M10Light[MailVorschau]`, `M10Light[ZeitplanBalken]`,
  `State[Home_Beispiel]` und `State[Home_SyncFehler]` hell/dunkel, `M10DesignCheckTest`, `StateDesignCheckTest`. Kein
  Golden neu aufgenommen, keine Toleranz geändert.
- `scripts`: `node --test` (151 grün), `gen-tokens --check`, `lint-hex`, `gen-icons --check`, `design-freeze --check`
  grün. Kein Skript liest deutsche Texte aus Kotlin; `scripts/lib/links.mjs` sucht nur Test-Tags, die unverändert sind.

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
