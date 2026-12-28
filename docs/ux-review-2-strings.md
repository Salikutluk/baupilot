# UX-Review 2 · P9 Texte in String-Ressourcen

## P9 Strings Android

Die deutschen Texte der Oberfläche stehen jetzt in `android/app/src/main/res/values/strings.xml` (Deutsch ist die
Standardsprache, kein `values-de`). Kein Text hat sich geändert: Jede verschobene Ressource wurde einmal zeichengenau gegen
den Kotlin-Text von vorher geprüft (siehe Prüfung), alle Snapshots und Goldens sind unverändert.

**Umfang:** 745 `<string>` und 3 `<plurals>` (je `one`/`other`), dazu das bestehende `app_name`.

### Zugriff

- Composables: `stringResource(R.string.…)` bzw. `pluralStringResource(R.plurals.…)`. Die Text-Objekte
  (`ScreenCopy`, `DialogCopy`, `ResolveCopy`, `ReviewCopy`, `MailPreviewCopy`, `PdfTexts`, `OwnPointCopy`,
  `DocumentSourceCopy`) behalten ihre Namen; aus `const val X = "…"` wurde `val X @Composable get() = stringResource(…)`,
  aus `fun f(a) = "…$a…"` ein `@Composable fun f(a) = stringResource(…, a)`. Die Aufrufer bleiben gleich.
- Ohne Composition (Toasts, System-Dialoge, `RootActions`): `AppText.get(R.string.…)` / `AppText.plural(…)`
  (`de.baupilot.AppText`, bekommt in `BaupilotApplication.onCreate` die Ressourcen der App). `RootToasts` nutzt das;
  Composables lesen dieselben Texte mit `stringResource(R.string.root_…)`, weil Paparazzi keine Application startet.
  Die System-Dialoge in `BaupilotRoot` und `showNumberPrompt` setzen die Knöpfe direkt mit `R.string.dialog_ok` /
  `R.string.dialog_cancel`.
- Die Tab-Leiste (`Tab`) und `DOCUMENT_KIND_NAMES` tragen statt des Texts die `@StringRes`-Id.
- `<plurals>` nur dort, wo der Code schon Einzahl/Mehrzahl gebaut hat: `costs_sub_forecast`, `costs_already_paid`,
  `root_unsent`. Für die Sprachen der App (Deutsch, Englisch: „one“ heißt genau 1) ist die Ausgabe gleich. Hinweis: Steht
  das Gerät auf einer Sprache mit anderer Plural-Regel (z. B. Französisch, dort zählt auch 0 als „one“), würde bei 0 die
  Einzahl gewählt; im Code vorher war es die Mehrzahl.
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
  Format-Argument und „„…““, einen mit `%%`, einen mit `–` und `%`, einen mit folgendem Leerzeichen und eine Plural-Form.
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
