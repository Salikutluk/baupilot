# M8 iOS · Nachprüfung

Lauf vom 30.11.2026 auf Branch `feat/implmenet-m8-ios-offene-punkte-md`, `HEAD` = `78d27296f3ad59484ead5f353f839c3ceafedaf0`, Arbeitsbaum sauber. Geprüft wurde `docs/m8-ios-offene-punkte.md` (224 Zeilen, Run-Log von Step 15 auf Basis `b09a571`) gegen den Baum. Auftrag laut Klarstellung `task-meaning`: nur Dokumentation, kein iOS-Code. Synchronisation mit der beigefügten Datei: Der Bericht entspricht der Fassung `37e43f0` (die beigefügte Datei war in der Planung byte-gleich dazu, Plan §1.1; sie liegt in diesem Lauf nicht vor) plus den zwei Bestätigungs-Anhängen aus `09bc936`; nichts wurde zurückgesetzt. Geändert wurden ausschließlich `docs/`: diese Datei (neu) und angehängte Status-Zeilen `Stand 30.11.2026 (Nachprüfung): …` im Bericht. Kein Text des Berichts wurde umgeschrieben, keine Zeile verschoben.

## Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| N1 | „Sync mit der beigefügten Datei“ heißt: die committete Datei bleibt die Basis. Sie ist die beigefügte Fassung plus zwei Anhänge „Stand 30.11.2026: vom Nutzer bestätigt“ (Zeilen 26 und 171, `09bc936`). Es wird nichts zurückgesetzt; Schritt 1 belegt das mit einem Zeilenvergleich. | Ein Zurücksetzen würde die Bestätigung D24 vom 30.11.2026 entfernen, die `docs/m8-abschluss-nachpruefung.md:45` zählt. |
| N2 | Veraltete oder ungenaue Aussagen bekommen nur eine angehängte Status-Zeile `Stand 30.11.2026 (Nachprüfung): … siehe docs/m8-ios-nachpruefung.md`; in Tabellenzeilen steht sie in der letzten Zelle, im Codeblock als Klartext ohne Backticks hinter dem `#`-Kommentar. | D-P6 (`docs/m8-abschluss-offene-punkte.md`): Berichte sind Run-Logs, ältere Berichte bekommen nur Status-Zeilen. |
| N3 | `docs/m8-ios-offene-punkte.md` hat danach weiterhin 224 Zeilen; keine Zeile wird eingefügt, entfernt oder verschoben. | `docs/operator-checkliste.md` und `docs/m8-abschluss-nachpruefung.md:34` zitieren Zeilennummern dieses Berichts; die Einfügung von `37e43f0` hat sieben Zitate schon gebrochen. |
| N4 | Jeder Xcode-Lauf nutzt einen Simulator (`iPhone 15`), `-parallel-testing-enabled NO`, einen eigenen `-derivedDataPath` und je einen `-resultBundlePath`. Die Zahlen stammen aus `xcrun xcresulttool get test-results tests`; die Zeile `Executed … tests` des Logs ist die Gegenprobe. | Die Zeitüberschreitungen im Bericht (Zeile 128) kamen von parallelen Klonen. Das xcresult-Format ist über Xcode-Versionen stabil. |
| N5 | Die UI-Klassen liefen in zwei aufeinanderfolgenden Aufrufen: (a) `AccessibilityAuditUITests` und `LargeTextUITests`, (b) die übrigen neun Klassen. Kein Zeitüberschreitungs-Fehler trat auf; ein Wiederholungslauf war nicht nötig. | Jede Audit-Klasse braucht rund 17 Minuten (Bericht, Zeile 128). |
| N6 | Der im Bericht genannte `diff-report`-Befehl mit `--baseline` und `--unstable` wurde einmal wie zitiert ausgeführt (Exit 2, Dateien fehlen), danach `scripts/diff-report --all --platform ios` ohne Baseline. Die Aussage „unverändert seit Step 15“ ist „nicht reproduzierbar“. | Ausführen, was der Bericht nennt; keinen Vergleich erfinden. |
| N7 | `func test`-Zählungen stehen nie als Testzahl da, nur als „func-test-Zählung 8b90c5f“ neben der Messung. Die Invarianten I1, I2, I9 und I12 laufen mit zwei Ankern: `b09a571 → 8b90c5f` (Commit von M8) und `b09a571 → HEAD`. | An `HEAD` sind die Befehle des Berichts aus legitimen späteren Gründen nicht mehr leer; „leer“ zu schreiben wäre falsch. |

## Verifikation

Aus dem Repo-Root. Xcode 26.3 (17C529), Simulator `iPhone 15` (`3F868424-BD9B-4833-AF3D-28DDCC9C9028`), Laufzeit iOS 26.2 (23C54). `ios/Baupilot.xcodeproj` wurde mit `xcodegen generate` erzeugt (git-ignoriert).

| Befehl | Ergebnis |
|---|---|
| `git rev-parse HEAD`, `git status --porcelain` | `78d27296f3ad59484ead5f353f839c3ceafedaf0`, Ausgabe leer |
| `diff <(git show 37e43f0:docs/m8-ios-offene-punkte.md) <(git show 09bc936:docs/m8-ios-offene-punkte.md)` | genau die Zeilen 26 (D6) und 171 (Schritt 8) weichen ab, jeweils nur durch den angehängten Teil „Stand 30.11.2026: vom Nutzer bestätigt …“. Gleichheit der beigefügten Datei mit `37e43f0`: Messung des Planungslaufs (`diff` ohne Ausgabe), in diesem Lauf nicht wiederholt, weil die Datei nicht vorliegt |
| `wc -l`, `grep -c "30.11.2026: vom Nutzer bestätigt"` | 224 Zeilen (vorher und nachher), 2 Treffer (vorher und nachher) |
| `(cd backend/appwrite && node --test test/)` | Exit 0: 28 Tests, 28 grün |
| `(cd scripts && node --test test/)` | Exit 0: 147 Tests, 147 grün (auch nach den Dokument-Änderungen) |
| `scripts/lint-hex` | Exit 0 („sauber“) |
| `scripts/gen-icons --check` | Exit 0 |
| `scripts/design-freeze --check` | Exit 0 (276 Dateien) |
| `(cd ios && xcodegen generate)` | Projekt erzeugt |
| `xcodebuild test … -only-testing:BaupilotTests` | Exit 65, `Executed 870 tests, with 68 failures (0 unexpected) in 263.606 seconds`; xcresult: 870 Tests, 802 grün, 68 rot, 0 übersprungen; alle 68 roten in `ScreenSnapshotTests` (68 von 68) |
| `xcodebuild test … -only-testing:BaupilotTests/GallerySnapshotTests -only-testing:BaupilotTests/ScreenSnapshotTests` | Exit 65, `Executed 70 tests, with 68 failures (0 unexpected) in 169.417 seconds`; `GallerySnapshotTests` 2 grün, `ScreenSnapshotTests` 68 rot |
| Stand von `build/snapshots/ios/` vor `diff-report` | 136 Dateien (68 PNG, 68 JSON), ältester Eintrag 09:15:18, neuester 09:17:48; Fenster des Gate-Laufs 09:14:07 bis 09:18:15, also frisch |
| `scripts/diff-report --all --platform ios --baseline build/m8/ios/baseline/summary.json --unstable build/m8/ios/baseline/unstable.json` | Exit 2: `diff-report: unreadable baseline file: build/m8/ios/baseline/summary.json` |
| `ls build/m8/ios/baseline` (Worktree und ursprüngliches Verzeichnis), `git check-ignore -v build`, `git ls-files build` | Ordner fehlt in beiden; `/build/` ist git-ignoriert (`.gitignore:2`); nichts unter `build` ist versioniert (0 Dateien) |
| `scripts/diff-report --all --platform ios` | Exit 0: `ios: 0 grün, 68 rot, 0 fehlt`; `reports/summary-ios.json` `totals`: `{'ios': {'green': 0, 'red': 68, 'missing': 0}}`; `test.value` der 68 Zeilen von 0,96292 (`SanBad`) bis 0,98550 (`MaUebersicht`), alle `passed` = false |
| `xcodebuild test … -only-testing:BaupilotUITests/AccessibilityAuditUITests -only-testing:BaupilotUITests/LargeTextUITests` | Exit 0: 3 Tests, 0 Fehler (`AccessibilityAuditUITests` 2, 1225 s; `LargeTextUITests` 1, 991 s) |
| `xcodebuild test …` mit den neun anderen UI-Klassen | Exit 0: 97 Tests, 0 Fehler (Zeit pro Klasse siehe Testzahlen) |
| `xcodebuild build … -configuration Release -destination 'generic/platform=iOS Simulator'` | Exit 0, `** BUILD SUCCEEDED **` (ohne `DEVELOPMENT_TEAM`) |
| `strings …/Release-iphonesimulator/Baupilot.app/Baupilot \| grep -cE 'BaupilotScreen\|BaupilotProbe\|BaupilotStore'` | 0 (I7) |
| `git diff --stat b09a571 8b90c5f -- android design fixtures scripts` / `… b09a571 HEAD -- …` (I9) | leer / 72 Dateien, 387 Einfügungen, 99 Löschungen: 69 unter `android/app/src` (davon 60 Goldens), 2 unter `android/third_party/roboto`, `scripts/test/repo-hygiene.test.mjs`; Commits `37e43f0`, `16b765a` |
| `git diff --quiet b09a571 <Anker> -- ios/BaupilotUITests/PlaceholderUITests.swift scripts/link-coverage.json` (I2), Anker `8b90c5f` und `HEAD` | Exit 0 und Exit 0 |
| `git diff --stat b09a571 8b90c5f -- ios/BaupilotUITests` (I12) | 7 Dateien, 126 Einfügungen, 1 Löschung: fünf Dateien je +1 (`AppNavigationUITests`, `EarlyTradesUITests`, `InspectionFlowUITests`, `LaterTradesUITests`, `TradeFlowUITests`), `AccessibilityAuditUITests` (+1/−1, `app.launchArguments = []` → `["-BaupilotStore", "memory"]`), `M8ActionsUITests` (+120) |
| `git diff --stat b09a571 HEAD -- ios/BaupilotUITests` (I12 an HEAD) | 7 Dateien, 144 Einfügungen, 1 Löschung; Unterschied: `InspectionFlowUITests` +19 statt +1 (`16b765a`) |
| `git diff --stat b09a571 <Anker> -- ios/Baupilot/Data/MockRepository.swift ios/Baupilot/App/AppData.swift` (I1) | leer, leer; `AppShell.init(navigation: Binding<AppNavigation>, data: AppData)` (`AppShell.swift:11`) |
| `git log --follow --oneline docs/m8-ios-offene-punkte.md` | `09bc936`, `37e43f0`, `8b90c5f` |
| `git rev-list --parents -n1 8b90c5f`; `git log --oneline --merges --ancestry-path 8b90c5f..HEAD` | nur Elternteil `b09a571`; Merge `573c834` (PR #11), danach `fc2e853` (PR #12), `f725c98` (PR #17) |
| `git log --oneline 8b90c5f..HEAD -- ios backend scripts/test`; `git diff --stat 8b90c5f HEAD -- scripts/test backend/appwrite/test` | `16b765a` (iOS), `37e43f0` (`scripts/test`); nur `scripts/test/repo-hygiene.test.mjs` +25 Zeilen |
| `sed -n '30,31p' ios/BaupilotTests/Snapshots/ReferenceSnapshot.swift` | `precision: Float = 0.995`, `perceptualPrecision: Float = 0.98`; Datei seit `78d2729` unverändert |
| `grep -on "m8-ios-offene-punkte.md:[0-9]*" docs/…` | acht Zitate, alle in `docs/operator-checkliste.md`; siehe Befunde (Querverweis) |
| func-test-Zählung (`git show <rev>:<Datei> \| grep -cE 'func test'`, alle Dateien unter `ios/BaupilotTests`) | 865 an `8b90c5f`, 870 an `HEAD` |

## Befunde

Art: `veraltet` = bei Step 15 oder an `8b90c5f` wahr, später geändert; `ungenau` = stimmte nie mit dem committeten Code (`8b90c5f`) überein; `nicht reproduzierbar` = hängt von Dateien ab, die nicht mehr existieren; `nicht geprüft` = nur mit laufendem Code oder Gerät prüfbar; `Querverweis` = Drift in einem anderen Dokument. Die Zeilen mit Art `veraltet`, `ungenau` und `nicht reproduzierbar` tragen im Bericht eine Status-Zeile.

| Zeile | Aussage im Bericht | Stand HEAD | Beleg | Art |
|---|---|---|---|---|
| 3, 175 | Arbeitsbaum von `feat/implement-the-plan-2d4009ff`, Basis `b09a571`, „nicht committet“ | Committet als `8b90c5f` (ein Elternteil `b09a571`), über PR #11 (`573c834`) in main; danach änderte nur `16b765a` den iOS-Code | `git rev-list --parents -n1 8b90c5f`, `git log --graph` | veraltet (Zeile 175 ist die Messumgebung von Step 15, ohne Status-Zeile) |
| 27 (D1) | `LocalStore` implementiert `CaptureRepository` | `LocalStore` ist ein Actor (`LocalStore.swift:19`); `LocalCaptureRepository` implementiert `CaptureRepository` (`LocalStore+Capture.swift:498`, Protokoll `Capture/CaptureRepository.swift:36`). `LocalRepository: BackendRepository` stimmt (`LocalRepository.swift:5`) | Lesen | ungenau |
| 32 (D7) | `NoAppActions`: nur `logIn` und `finishSignOff` gelingen sofort | Auch `saveDefect` liefert `true` (`AppActions.swift:31`); `logInWithApple` und `logOut` liefern `false` (D-I3, D-I4) | Lesen | ungenau |
| 34 (D9) | Nicht endliche Werte sind ein Fehler | `CanonicalJSON.format` ruft `precondition(d.isFinite, …)` auf, das Programm bricht ab; kein geworfener Fehler (`CanonicalJSON.swift:7-9,76`). Kein Test deckt den Pfad | Lesen | ungenau |
| 39 (D14) | „Release ist immer Live“ | Gilt außerhalb von XCTest: die XCTest-Prüfung steht vor `#if DEBUG` (`AppEnvironment.swift:14,16`). Die Aussage zu `probe.log` hält: `ProbeActions` hängt eine Zeile je Ergebnis an `probeLog`, das Overlay zeigt es unter der Kennung `probe.log` (`RootView.swift:44-51`, `ProbeActions.swift:104-106`) | Lesen | ungenau |
| 44 (D19) | Ohne Kamera zeigt ein Alert „Keine Kamera verfügbar.“ | `AppAlert.noCamera` ist definiert (`AppAlerts.swift:13`) und getestet (`AppAlertTests.swift:15`), aber nichts löst ihn aus: `CameraPresenter.capture()` liefert ohne Kamera still `nil` (`MediaPresenters.swift:73-75`), `RootActions.capturePhoto` kehrt zurück (`RootActions.swift:161`) | Lesen, `grep -rn noCamera ios/Baupilot` | ungenau |
| 45 (D20) | `title` höchstens 255, sonst „Dokument“ | Längere Namen werden auf 255 Unicode-Skalare gekürzt; „Dokument“ gilt nur, wenn der Name nach dem Entfernen von `.pdf` und Leerraum leer ist (`LocalStore+Capture.swift:501,782-787`) | Lesen | ungenau |
| 53 (D28) | SanBad-Zellen bekommen ein optionales `action` | `ObjectCheckRow` hat `okAction` und `defectAction`, beide `(() -> Void)? = nil` (`ObjectCheckRow.swift:32`); `PhotoTile` und `SettingsRow` haben `action` (`PhotoTile.swift:48`, `SettingsRow.swift:40`) | Lesen | ungenau |
| 100 | Alert „Keine Kamera verfügbar.“ bei „Keine Kamera (nur iOS)“ | Der Text stimmt zeichengleich, wird aber nie ausgelöst (siehe D19) | Lesen | ungenau |
| 101 | „Speichern fehlgeschlagen.“ auch bei „Fehler des Pickers“ | Ein fehlgeschlagenes Lesen im Dokument-Picker endet still (`MediaPresenters.swift:165-167`, `RootActions.swift:263`: `guard let picked else { return }`); Speicherfehler, unbekanntes Projekt, verworfener Entwurf und gelöschtes Projekt erreichen `.saveFailed` (`RootActions.swift:288-291`) | Lesen | ungenau |
| 112, 186 | Skripte 144 Tests | 147 Tests, alle grün; +3 aus `scripts/test/repo-hygiene.test.mjs` (`37e43f0`, +25 Zeilen) | `node --test`, `git diff --stat 8b90c5f HEAD -- scripts/test` | veraltet |
| 113, 179 | Unit-Suite 855 Tests, 787 grün, 68 rot, 253 s | 870 Tests, 802 grün, 68 rot, 264 s. func-test-Zählung an `8b90c5f` 865 (10 über 855, siehe Testzahlen), +5 `ComponentMetrics*` seit `16b765a`. Ursache der 10 nicht aus git belegbar (alles liegt in einem Commit) | xcresult, `git show` | ungenau (855 gegen 865), veraltet (870) |
| 115 | 339 neue Tests gegenüber der Baseline, alle grün | 354 (870 − 516; 802 − 448), alle grün | xcresult, Baseline aus Zeile 11 | ungenau, veraltet |
| 119 | `LocalStoreTests` 9, Summe 33 | 10, Summe 34 | xcresult; func-test-Zählung an `8b90c5f` 10 | ungenau |
| 120 | `CaptureRepositoryTests` 31, Summe 52 | 32, Summe 53 | xcresult; Zählung an `8b90c5f` 32 | ungenau |
| 123 | `PendingReminderTests` 3, Summe 10 | 5, Summe 12 | xcresult; Zählung an `8b90c5f` 5 | ungenau |
| 124 | `AppServicesTests` 10, `AppShellActionTests` 10, `RootActionsTests` 30, Summe 99 | 13, 11, 32, Summe 105 | xcresult; Zählung an `8b90c5f` 13, 11, 32 | ungenau |
| 126, 182 | UI-Klassen 99 Tests, `InspectionFlowUITests` 9 | 100 Tests, 0 Fehler; `InspectionFlowUITests` 10 (`testTradeRowLabelKeepsSubtitleVerbatim`, `16b765a`); die func-test-Zählung an `8b90c5f` ist 9 | xcresult | veraltet |
| 142, 181 | `diff-report … --baseline … --unstable …`: Exit 0, „Pixelwerte unverändert gegen die Baseline“ | Die Dateien `build/m8/ios/baseline/{NOTES.md,summary.json,unstable.json}` fehlen im Worktree und im ursprünglichen Verzeichnis (git-ignoriert, `.gitignore:2`); der Befehl endet mit Exit 2. Ohne Baseline `ios: 0 grün, 68 rot, 0 fehlt`; „unverändert“ nicht prüfbar | Verifikation | nicht reproduzierbar |
| 149, 190 (I9) | `git diff --stat b09a571 -- android design fixtures scripts` leer | Leer bis `8b90c5f`; an `HEAD` 72 Dateien (`37e43f0`, `16b765a`) | `git diff --stat` | veraltet |
| 151, 192 (I12) | „6 Dateien, 125 Einfügungen, 0 Löschungen“; fünf Startargument-Zeilen plus `M8ActionsUITests.swift` | An `8b90c5f` 7 Dateien, 126 Einfügungen, 1 Löschung: die siebte Datei ist `AccessibilityAuditUITests.swift` (`[]` → `["-BaupilotStore", "memory"]`). An `HEAD` 144 Einfügungen (`InspectionFlowUITests` +18, `16b765a`) | `git diff --stat`, `git diff b09a571 8b90c5f -- ios/BaupilotUITests/AccessibilityAuditUITests.swift` | ungenau (Zeile 192), veraltet (Zeile 151, an HEAD) |
| 206 (A1) | Gate Exit 0, 68 rot unverändert, Gallery und Golden grün | Baseline-Gate nicht reproduzierbar; gemessen `ios: 0 grün, 68 rot, 0 fehlt`, Gallery 2 und Golden grün; sechs Gallery-Goldens wurden nach M8 neu aufgenommen (`GalleryDefectForm`, `GalleryInspectionElements`, `GalleryPlumbing`, je hell und dunkel; `16b765a`) | Verifikation, `git diff --name-only 8b90c5f HEAD` | nicht reproduzierbar |
| 207 (A2) | `SyncSchedulerTests` (`drainsWhenPathBecomesSatisfied`) | Der Test heißt `testDrainsWhenPathBecomesSatisfied` (`SyncSchedulerTests.swift:90`) | Lesen | ungenau |
| Hinweis | Kommentar `AppAlerts.swift:3` | `AppAlerts.swift:3` nennt „(D15, §5.10)“: §5.10 des Plans v2 enthält die Alert-Tabelle; kein Fehler des Berichts, nicht angefasst | Lesen | – (Hinweis) |
| 52 (D27) | Store und Dateien sind „mit `.completeUntilFirstUserAuthentication` geschützt“ | Das Verzeichnis `Application Support/Baupilot` trägt Ausschluss vom Backup und Schutzklasse (`FileStore.swift:40-47`), Dateischreiben setzt dieselbe Klasse (`FileStore.swift:72`); `store.sqlite` samt `-wal` und `-shm` erbt sie auf dem Gerät nur, wenn das Dateisystem sie vom Verzeichnis übernimmt; `LocalStore.make` setzt keine eigene Klasse (`LocalStore.swift:32-43`) | Lesen | nicht geprüft (braucht ein Gerät) |
| 41, 42 (D16, D17) | OAuth-Callback, Cookie-Fallback gegen den echten Server | Nur gegen `URLProtocol`-Stubs getestet; der Bericht sagt es selbst (Zeile 81) | Lesen | nicht geprüft (braucht Server und Konten) |
| Querverweis | `docs/operator-checkliste.md:21,23,25,40-44` zitieren `m8-ios-offene-punkte.md:162,164,167,163,165,166,167,168` | Diese Nummern entsprechen der Fassung von `8b90c5f`. Seit `37e43f0` (zwei eingefügte Zeilen 160 und 161) stehen die Schritte so: Plattform 164, APNs 165, OAuth 166, `Local.xcconfig` 167, A2 168, A3b 169, `deadline-reminders` 170. Zitate und Soll: 21 → 162 (Soll 164), 23 → 164 (166), 40 → 163 (165), 41 → 165 (167), 42 → 166 (168), 43 → 167 (169), 44 → 168 (170); Zeile 25 zitiert 167 (A3b), Soll 170 (`deadline-reminders`; auch an `8b90c5f` zeigte 167 auf A3b). Alle acht Zitate sind veraltet; `m8-abschluss-nachpruefung.md:34` (`m8-ios:160`) stimmt. Bestehende Drift, nicht durch diesen Lauf verursacht; hier nicht korrigiert (anderes Dokument) | `sed -n '158,172p'`, `git show 8b90c5f:docs/m8-ios-offene-punkte.md` | Querverweis |

**Historisch (kein Eintrag, keine Status-Zeile):** der Abschnitt „Baseline“ (Zeilen 5 bis 18), die Messung der Baseline ist ein benannter früherer Zustand und bleibt als Aufzeichnung wahr (Zeile 18 nennt „0,963 bis 0,986“; dieser Lauf misst 0,96292 bis 0,98550, auf drei Stellen 0,963 bis 0,985; die Rundung des Berichts ist nicht nachvollziehbar. Die M4-Angabe „0,969 bis 0,984“ in `docs/m4-abschluss-offene-punkte.md:14` weicht ebenfalls ab); Zeilen 128 und 132 (Zeitüberschreitung unter Last, Abbruch von Step 15); die Überschriften „Step 15“ in den Zeilen 107 und 175 samt Messzeiten (Zeile 113 „253 s“, Zeile 117 „138 s“, die gemessenen 264 s und 169 s stehen oben); die „Gefunden in …“-Sätze von D-I1 bis D-I4.

**Hält** (an der Quelle gelesen): D2 (`Entities.swift:7-20`, `LocalStore.swift:269-270`, `SnapshotAssembler.swift:55-61`); D3 (`FixtureSeeder.swift:21-54`; die Zähler der `documents.categories` werden im `SnapshotAssembler` aus Basis plus importierten Records neu gerechnet, `SnapshotAssembler.swift:137-146`, passend zu „Basis-counts plus importierte Records“ in D2); D4 (`MockRepository.swift:27-38`, `LocalRepository.swift:25`, `StampClock.swift:3-4`; die Tageszähler nutzen die Konstante `DueLabels.now = "2026-12-18"`, `DueLabels.swift:8,24`, nie die Systemuhr); D5 (`AppServices.swift:55,330-362`, `RootView.swift:64-70`; ein nicht ladbares gebündeltes Fixture lässt `loadAppData` `nil` liefern, `AppServices.swift:343-345`); D6 (`AppServices.swift:154`, `AppEnvironment.swift:16-17`, `RootView.swift:30`, `AppActions.swift:23-34`, Kennungen `LoginScreen.swift:122`, `InspectionStepScreen.swift:92`, `GewerkScreen.swift:34`, `DocumentsScreen.swift:91`, `ProfileScreen.swift:72`; `PlaceholderUITests.swift` und `scripts/link-coverage.json` unverändert seit `b09a571`; Ausnahme in `CLAUDE.md:20`); D8 (`AppwriteHTTP.swift:3-28`, `project.yml` führt nur das SnapshotTesting-Paket; die Begründung zu NIO, vier Paketen und swift-tools 6.1 ist aus dem Baum nicht prüfbar); D10 (`StepKeys.swift:20-22`, `LocalStore+Capture.swift:531-533,665-666`, `ProtocolExporter.swift:65-67`, `appwrite.config.json:869`); D11 (`SyncRecord.swift:5-22`, `FieldMerge.swift:15-36`, `StampClock.swift:18-22`; `projectId` = kleinster nicht leerer Wert, „leer“ schließt reinen Leerraum ein); D12 (`Entities.swift:46-54`, `SyncEngine.swift:48-50,70,89-93,205-209,239-247`, `RemoteErrors.swift:29-31`); D13 (`SyncScheduler.swift:44-49,120-121,178-181,198-210`, `AppDelegate.swift:24`; der Auslöser „nach dem Login“ läuft in der App über `startSession()` und `requestSync()`, `RootActions.swift:129-131`, `loginCompleted()` rufen nur Tests); D15 (`AuthSelector.swift:5-17`, `DemoAuth.swift`); D16 (`AppleOAuth.swift:7-19,34-58`, `AppwriteAuth.swift:50-53`, `Baupilot.entitlements` nur `aps-environment`, `config.test.mjs:134`); D17 (`SessionCookieStore.swift:15-16,36-52`, `AppwriteHTTP.swift:24-26,48`, `AppwriteAuth.swift:139,154,165-169`); D18 (`RootView.swift:35-42`; die Haptik gibt es nur bei Fotos, `RootActions.swift:165,179`); D19 außer dem Kamera-Alert (`MediaPresenters.swift:89-92`, `RootView.swift:88`, `ImageSanitizer.swift:9,12`, `ImageSanitizerTests.swift:23,34,41`, `project.yml:28`); D20 außer dem Titel (`MediaPresenters.swift:146`, `LocalStore+Capture.swift:253,499,597-614`, `AppShell.swift:289,296`, `DocumentsScreen.swift:22-25`); D21 (`ProtocolPDFWriter.swift:126,167,245-246,270-274`, `ProtocolExporter.swift:21-24,36`); D22 (`LocalStore+Capture.swift:233,460-470`, `SnapshotAssembler.swift:295-305`; ohne String-Wert in `android` wird der Record übersprungen, `SnapshotAssembler.swift:249-251,314-315`); D23 (`SnapshotAssembler.swift:99,131-133,168,174-177,202-205,242-262`, `LocalStore.swift:20,254,271-274`); D24 (Reihenfolge `push.unregister`, `auth.logOut`, `sync.stop`, `RootActions.swift:135-142`, `AppwriteAuth.swift:66-71`; `sync.stop()` bricht Netzwerkbeobachtung, Entprellung und Wiederholung ab, nicht einen schon laufenden Drain, `SyncScheduler.swift:108-116`); D25 (`AppwriteAuth.swift:104-109,124-128`, `RoleResolution.swift:5-12`, `AppwriteHTTP.swift:173-185`, `PushRegistrar.swift:46-48`, `BackendConfig.swift:6-8`); D26 (`Backend.xcconfig:4-8`, `project.yml:29-30,44-50`, `BackendConfig.swift:7`, `ios/Config/.gitignore:1`); D27 soweit prüfbar (`FileStore.swift:40-55,72`, `AppServices.swift:263`); D-B1 (`reminders.test.mjs:128-135`, `backend/appwrite/README.md:40,45`; `deadline-reminders` seit dem ersten Meilenstein-Commit unverändert); D-I1 (`Entities.swift:14-16,124-153`, `LocalStore.swift:88`, `LocalStore+Capture.swift:448`); D-I2 (`LoginActionTests.swift:5`; die Zeilen 11 und 20 stehen heute als 12 und 21); D-I3 (`AppActions.swift:25`, `NoAppActionsTests.swift:15-19`); D-I4 (`AppActions.swift:11,26`, `AppShellRouting.swift:133-137`, `RootActions.swift:136`, `AppShellActionTests.swift:160,172`); Alert-Texte: alle zehn Texte zeichengleich zu `AppAlerts.swift:5-15`, `.cancelled` liefert `nil` (`AppAlerts.swift:27`), die Texte entsprechen Androids `RootToasts` (`RootActions.kt:115-123`) bis auf die Kamera-Zeile; Zeilen 5 bis 18 (Baseline); Zeilen 111, 114, 116 bis 118, 121, 122, 125, 150, 180, 183 bis 185, 187 bis 189, 191, 196 bis 200 (I1, I7: Release-Zählung 0, I8: `BackendConfigTests.testNoOtherAppwriteHost`, I13: `RowCodecTests` 8 und `AppwriteGatewayTests` 23), 208 bis 216 (A3a: `BackendConfigTests.testEndpointIsFrankfurt`, `testNoOtherAppwriteHost`; T1: `LocalRepositoryTests` 24, `testSeededSnapshotEqualsFixture`; A2 im Test: `OfflineSyncTests.testOfflineCaptureSyncsAfterReconnect`; T6: `ProtocolPDFTests` 11, `ProtocolExporterTests` 8); die Betriebslücken R8 bis R30 und die Operator-Schritte (Zeilen 71 bis 84, 160 bis 171). Die zwei Bestätigungs-Anhänge (Zeilen 26 und 171) blieben unverändert.

## Testzahlen

Quelle „Dieser Lauf“: xcresult-Bündel der Läufe oben (`xcrun xcresulttool get test-results tests`, Summe der Testfälle je Klasse); Knoten-Suiten aus den `node --test`-Läufen. Die Zahlen von Step 15 je Klasse sind nicht reproduzierbar, weil kein Log von Step 15 im Baum liegt.

| Block | Bericht (Step 15) | Dieser Lauf (xcresult bzw. node) | func-test-Zählung 8b90c5f (nur bei Abweichung) |
|---|---|---|---|
| Backend `node --test` | 28 | 28 | – |
| Skripte `node --test` | 144 | 147 | – |
| Unit-Suite gesamt | 855 Tests, 787 grün, 68 rot | 870 Tests, 802 grün, 68 rot, 0 unerwartet, 264 s | 865 gesamt |
| Rot | `ScreenSnapshotTests` 68 von 68 | `ScreenSnapshotTests` 68 von 68 | – |
| Neu gegenüber Baseline (516, 448 grün) | 339 | 354 (870 − 516) | – |
| Gallery und Golden | `GallerySnapshotTests` 2, `GoldenSnapshotTests` 4, `ReferenceCanarySnapshotTests` 3, `ReferenceSnapshotSidecarTests` 4, alle grün | 2, 4, 3, 4, alle grün | – |
| Gate (`GallerySnapshotTests`, `ScreenSnapshotTests`) | 70 Tests, 68 rot, Exit 65, 138 s | 70 Tests, 68 rot, Exit 65, 169 s | – |
| Sync | 92 (`SyncEngineTests` 32, `SyncSchedulerTests` 10, `SyncSchemaTests` 4, `FieldMergeTests` 15, `StampClockTests` 4, `WireJSONTests` 7, `CanonicalJSONTests` 7, `RowCodecTests` 8, `RemoteErrorTests` 4, `OfflineSyncTests` 1) | 92, alle Klassen gleich | – |
| Persistenz | 33 (`LocalRepositoryTests` 24, `LocalStoreTests` 9) | 34 (24, 10) | `LocalStoreTests` 10 |
| Erfassung | 52 (`CaptureRepositoryTests` 31, `FileStoreTests` 7, `ImageSanitizerTests` 3, `StepKeysTests` 3, `DueLabelsTests` 3, `DefectDraftTrackerTests` 5) | 53 (`CaptureRepositoryTests` 32, sonst gleich) | `CaptureRepositoryTests` 32 |
| Protokoll | 19 (`ProtocolPDFTests` 11, `ProtocolExporterTests` 8) | 19 | – |
| Backend-Client | 64 (`AppwriteAuthTests` 15, `AppwriteGatewayTests` 23, `AuthSelectorTests` 4, `BackendConfigTests` 6, `PullQueryTests` 5, `PushRegistrarTests` 8, `RoleResolutionTests` 3) | 64, alle Klassen gleich | – |
| Push | 10 (`ReminderPayloadTests` 7, `PendingReminderTests` 3) | 12 (7, 5) | `PendingReminderTests` 5 |
| App-Anbindung | 99 (`AppEnvironmentTests` 7, `AppServicesTests` 10, `AppShellActionTests` 10, `RootActionsTests` 30, `NoAppActionsTests` 3, `LoginActionTests` 2, `MediaPresentersTests` 4, `AppAlertTests` 2, `AppNavigationTests` 31) | 105 (7, 13, 11, 32, 3, 2, 4, 2, 31) | `AppServicesTests` 13, `AppShellActionTests` 11, `RootActionsTests` 32 |
| Release-Binär `strings … grep -cE …` | 0 | 0 | – |
| UI gesamt | 99 Tests, 0 Fehler | 100 Tests, 0 Fehler | 99 |
| `AppNavigationUITests` | 8 | 8 (127 s) | – |
| `InspectionFlowUITests` | 9 | 10 (254 s) | 9 |
| `EarlyTradesUITests` | 5 | 5 (203 s) | – |
| `LaterTradesUITests` | 7 | 7 (258 s) | – |
| `TradeFlowUITests` | 11 | 11 (220 s) | – |
| `AccessibilityAuditUITests` | 2 | 2 (1225 s) | – |
| `LargeTextUITests` | 1 | 1 (991 s) | – |
| `TouchTargetUITests` | 1 | 1 (368 s) | – |
| `LinkCoverageUITests` | 18 | 18 (407 s) | – |
| `PlaceholderUITests` | 31 | 31 (605 s) | – |
| `M8ActionsUITests` | 6 | 6 (62 s) | – |

Die Summe der Abweichungen erklärt 870 − 855 = 15 Tests: 10 Tests stehen schon an `8b90c5f` im Code (`LocalStoreTests` +1, `CaptureRepositoryTests` +1, `PendingReminderTests` +2, `AppServicesTests` +3, `AppShellActionTests` +1, `RootActionsTests` +2), fünf `ComponentMetrics*`-Tests kamen mit `16b765a` dazu. Warum der Bericht von Step 15 die ersten zehn nicht zählte, ist aus git nicht belegbar (ein Commit), die Zählung des Berichts passt nicht zum committeten Code.

## Abnahme

| # | Kriterium | Stand | Beleg |
|---|---|---|---|
| AC1 | `docs/m8-ios-offene-punkte.md` ist mit der beigefügten Datei abgeglichen | erfüllt: die committete Datei ist die beigefügte Fassung plus die zwei Anhänge von `09bc936`; nichts fehlt | Tabelle Verifikation, Zeilen 2 bis 4 (Gleichheit der beigefügten Datei mit `37e43f0` aus der Planung übernommen) |
| AC2 | Jeder Befehl aus „Befehle“ und „Verifikation“ des Berichts wurde auf `78d2729` erneut ausgeführt und das Ergebnis festgehalten | erfüllt; der Befehl mit `--baseline` endet mit Exit 2, weil die Baseline-Dateien fehlen | Tabelle Verifikation |
| AC3 | Jede Aussage des Berichts ist als hält, veraltet, ungenau, nicht reproduzierbar, historisch oder nicht geprüft eingestuft, mit Beleg | erfüllt | Tabelle Befunde und die zwei Absätze danach |
| AC4 | Veraltete Zahlen sind durch gemessene Werte mit Quelle ergänzt | erfüllt (als Status-Zeilen, nicht als Umschreiben) | Tabelle Testzahlen |
| AC5 | Veraltete und ungenaue Zeilen enden mit `Stand 30.11.2026 (Nachprüfung)` und verweisen hierher | erfüllt: 29 Zeilen | Zeilenvergleich gegen `HEAD` |
| AC6 | Kein iOS-Code, Test, Golden, Referenz oder Toleranz geändert | erfüllt | `git status --porcelain` zeigt nur zwei Dateien unter `docs/`; `ReferenceSnapshot.swift:30-31` unverändert |
| AC7 | Keine Zeilenzitate anderer Dokumente gebrochen; bestehende Drift gemeldet | erfüllt | 224 Zeilen, zwei Bestätigungs-Anhänge unverändert, Drift in `operator-checkliste.md` als Querverweis |

## Bekannte Lücken

- R8, R9, R21 bis R26 und R30 sind unverändert offen. Die 68 roten `ScreenSnapshotTests` bleiben die bekannte M7-Lücke (Pixeltreffer 0,963 bis 0,986 gegen 0,995; Toleranzen unverändert); die offene Inter-Hypothese für iOS steht in `docs/m8-abschluss-offene-punkte.md:26`.
- Das Baseline-Gate ist nicht reproduzierbar: `build/m8/ios/baseline/` existiert nirgends; „unverändert seit Step 15“ ist nicht belegt. Eine neue Baseline wurde bewusst nicht angelegt, weil sie „unverändert seit Step 15“ nicht beweisen würde.
- Zwei Aussagen des Berichts beschreiben Verhalten, das der Code nicht hat: der Alert „Keine Kamera verfügbar.“ (D19) wird nie ausgelöst, und ein Fehler des Dokument-Pickers zeigt keinen Alert (Zeile 101). Es wurde kein Code geändert; ob der Code oder der Bericht angepasst wird, entscheidet ein späterer Lauf.
- Operator-Läufe (A2, A3b, T1, T5, Accessibility-Lauf auf einem Gerät) wurden nicht ausgeführt.
- Nicht geprüft: Schutzklasse von `store.sqlite` auf einem Gerät (D27); OAuth-Callback und Cookie-Fallback gegen einen echten Server (D16, D17); die Begründungen zu Paketen und swift-tools in D8.
- Der Kommentar `AppAlerts.swift:3` („D15, §5.10“) blieb unberührt (kein Code geändert).
- Die Zitate in `docs/operator-checkliste.md` (Zeilen 21, 23, 25, 40 bis 44) sind um 2 Zeilen verschoben (Zeile 25: richtig 170); sie bleiben für einen Lauf, der diese Datei besitzt.
- Die Step-15-Zahlen je Klasse sind nicht reproduzierbar (siehe Testzahlen).

## Befehle

```sh
(cd backend/appwrite && node --test test/)
(cd scripts && node --test test/)
scripts/lint-hex ; scripts/gen-icons --check ; scripts/design-freeze --check
(cd ios && xcodegen generate)
xcodebuild test -project ios/Baupilot.xcodeproj -scheme Baupilot -destination 'platform=iOS Simulator,name=iPhone 15' -derivedDataPath <scratch>/dd -resultBundlePath <scratch>/unit.xcresult -parallel-testing-enabled NO -only-testing:BaupilotTests
xcodebuild test … -resultBundlePath <scratch>/gate.xcresult -only-testing:BaupilotTests/GallerySnapshotTests -only-testing:BaupilotTests/ScreenSnapshotTests
scripts/diff-report --all --platform ios --baseline build/m8/ios/baseline/summary.json --unstable build/m8/ios/baseline/unstable.json   # Exit 2
scripts/diff-report --all --platform ios
xcodebuild test … -only-testing:BaupilotUITests/AccessibilityAuditUITests -only-testing:BaupilotUITests/LargeTextUITests
xcodebuild test … -only-testing:BaupilotUITests/<die neun anderen Klassen>
xcodebuild build -project ios/Baupilot.xcodeproj -scheme Baupilot -configuration Release -destination 'generic/platform=iOS Simulator' -derivedDataPath <scratch>/dd
strings <Release-iphonesimulator>/Baupilot.app/Baupilot | grep -cE 'BaupilotScreen|BaupilotProbe|BaupilotStore'
git diff --stat b09a571 <8b90c5f|HEAD> -- android design fixtures scripts
git diff --quiet b09a571 <8b90c5f|HEAD> -- ios/BaupilotUITests/PlaceholderUITests.swift scripts/link-coverage.json
git diff --stat b09a571 <8b90c5f|HEAD> -- ios/BaupilotUITests
git diff --stat b09a571 <8b90c5f|HEAD> -- ios/Baupilot/Data/MockRepository.swift ios/Baupilot/App/AppData.swift
```

Ein `xcodebuild` zugleich, ein Simulator; `diff-report` direkt nach dem Gate-Lauf. Die Summen je Klasse stammen aus einem nicht committeten Skript, das die Testfälle der Dateien `<scratch>/*.xcresult` (`xcresulttool get test-results tests --format json`) je Klasse zählt.
