# M8 iOS · Offene Punkte

Dieses Dokument ist das einzige Dokument des M8-iOS-Umfangs (Plan `implement-the-plan-v2` vom 27.11.2026). Aufbau wie `docs/m8-android-offene-punkte.md`. Jede Zahl steht mit Quelle da: ein in diesem Lauf (Step 15, Aufgabe p17-t1) ausgeführter Befehl oder ein Xcode-Log, beides benannt. Der Stand ist der Arbeitsbaum von Branch `feat/implement-the-plan-2d4009ff` (Basis `b09a571`, nicht committet). Der Abschnitt „Verifikation“ trägt den Lauf von Step 15. Gemessen auf dem Simulator `iPhone 15` (iOS-Simulator der lokalen Xcode-Installation); die UI-Klassen liefen auf drei Klonen dieses Geräts parallel. Stand 30.11.2026 (Nachprüfung): Committet als `8b90c5f` (Elternteil `b09a571`), über PR #11 (`573c834`) in main; danach änderte nur `16b765a` den iOS-Code; siehe `docs/m8-ios-nachpruefung.md`.

## Baseline

Quelle: `build/m8/ios/baseline/NOTES.md` (Aufgabe p1-t1, unveränderter Checkpoint `b09a571`; die Dateien `summary.json` und `unstable.json` im selben Ordner sind git-ignoriert und dienen als Gate-Eingabe). `ios/Baupilot.xcodeproj` ist git-ignoriert und wird mit `cd ios && xcodegen generate` erzeugt.

| Block | Ergebnis auf `b09a571` |
|---|---|
| `xcodebuild test … -only-testing:BaupilotTests` | 516 Tests, 448 grün, 68 rot (ausschließlich `ScreenSnapshotTests`, 34 Screens × hell/dunkel), Exit 65 |
| `… -only-testing:BaupilotTests/GallerySnapshotTests -only-testing:BaupilotTests/ScreenSnapshotTests` | 70 Tests, 68 rot (Gallery 2 grün), Exit 65 |
| `scripts/diff-report --all --platform ios` | `ios: 0 grün, 68 rot, 0 fehlt`, Exit 0 |
| `scripts/diff-report … --baseline … --unstable …` | Exit 0, keine `geändert`-Zeilen |
| UI-Klassen (je Klasse) | 93 Tests, 0 Fehler (`AppNavigationUITests` 8, `InspectionFlowUITests` 9, `EarlyTradesUITests` 5, `LaterTradesUITests` 7, `TradeFlowUITests` 11, `AccessibilityAuditUITests` 2, `LargeTextUITests` 1, `TouchTargetUITests` 1, `LinkCoverageUITests` 18, `PlaceholderUITests` 31) |
| `(cd scripts && node --test test/)` / `(cd backend/appwrite && node --test test/)` | 144 / 27 Tests, alle grün |

Die 68 roten Screen-Snapshots sind die bekannte M7-Lücke (Pixeltreffer 0,963 bis 0,986 gegen 0,995). Die Klarstellung `snapshot-gate` dieses Laufs legt fest: „bleiben grün“ heißt hier „kein Snapshot ändert Zustand oder gemessenen Pixeltreffer“; Toleranzen bleiben unverändert.

## Entscheidungen

Die Entscheidungen D1 bis D28 und D-B1 stammen aus dem Plan `implement-the-plan-v2` (§3). Die Zeilen D-I* sind Abweichungen aus der Umsetzung. D6 steht zuerst, weil sie von `CLAUDE.md` abweicht.

| # | Entscheidung | Begründung |
|---|---|---|
| D6 | **Platzhalter-Abweichung von `CLAUDE.md` · vom Nutzer in diesem Lauf bestätigt (Klarstellung `placeholder-wiring`, Antwort „Option 1: wie Android D24“).** `CLAUDE.md` sagt „Platzhalter-Links bleiben sichtbar, ohne Aktion“. `ph.Login.apple`, `ph.AbnPruefung.ok`, `ph.Gewerk.add`, `ph.Dokumente.add` und `ph.Profil.row.2.2` handeln im Live- und im Probe-Modus. In der Demo-Umgebung (DEBUG `-BaupilotScreen`, XCTest-Host) bekommen sie `NoAppActions` und bleiben ohne Aktion. `PlaceholderUITests.swift` und `scripts/link-coverage.json` sind unverändert. | M8 braucht Einstiegspunkte für Apple-Anmeldung, Import, Prüfschritt-Ergebnis und Abmelden, und bei eingefrorener UI sind diese Steuerelemente die einzigen. Der unveränderte `PlaceholderUITests` belegt I2. Rücknahme: nur `RootActions` und die optionalen Closures. Android D24 ist übernommen; Stand 29.11.2026: übernommen, siehe `docs/m8-abschluss-offene-punkte.md` (D-P2). Stand 30.11.2026: vom Nutzer bestätigt (Klarstellung „d24-confirmation“: D24 bleibt übernommen, die Ausnahme in CLAUDE.md bleibt), siehe `docs/m8-abschluss-nachpruefung.md`. |
| D1 | `BackendRepository` behält seine Lese-Signaturen. Schreiben läuft über das neue Protokoll `CaptureRepository`; `LocalStore` implementiert es, `LocalRepository` implementiert `BackendRepository`. `MockRepository` bleibt unverändert und bleibt die Snapshot-Quelle. | `AppData.load` und die Snapshot-Tests bleiben unberührt (Android D1). Stand 30.11.2026 (Nachprüfung): `LocalStore` ist ein Actor und implementiert `CaptureRepository` nicht; das tut `LocalCaptureRepository` (`LocalStore+Capture.swift:498`); siehe `docs/m8-ios-nachpruefung.md`. |
| D2 | SwiftData speichert jede synchronisierte Entität als `RecordEntity` (`key = "<table>/<id>"`, `table`, `id`, `projectId`, `sortKey`, `fields`, `stamps`, Tombstone). `fields` ist das Fixture-JSON-Objekt plus Zusatzspalten. `LocalRepository` baut daraus ein Fixture-förmiges Dokument und übergibt es `MockRepository(data:)`; die vorhandenen `Decodable`-Fixture-Modelle dekodieren. Aktives Projekt = erster nicht gelöschter `projects`-Record nach `(sortKey, id)`, sonst das Fixture-Projekt; Vergleiche mit fehlendem Angebot entfallen; Dokumentzähler = Basis plus importierte Records. | „Dieselben Modelle wie das Fixture“ gilt wörtlich; ein gesäter Store reproduziert das Fixture-Dokument (A1). |
| D3 | Statische Inhalte kommen aus dem gebündelten Fixture und werden nie Records (`meta`, `screens`, `schedule`, `comparisons`, `measurements`, `inspections` außer den Übersichtszeilen, `statusLabels`, `documents.categories`, Basis-`counts`, `resolvedDefects`). Records: `project`, `trades[]`, `offers[]`, `documents.items[]`, `defects[]`, `inspections.overview.rows[]` (Id = `tradeId`), `notifications[].items[]` (mit Zusatzschlüssel `group`). Ein Record ohne Id lässt das Säen scheitern. | Drahtparität mit Android: dieselben Zeilen in denselben Tabellen. |
| D4 | `LocalRepository.now()` liefert wie `MockRepository` den 18.12.2026 (Berlin). Zeitstempel von Erfassungen kommen aus einer injizierten `WallClock` (`@Sendable () -> Date`, nicht `Clock`, das `Swift.Clock` verdeckte). Tageszähler für Fristen nutzen `now()`, nie die Systemuhr. | Sonst verschieben sich alle Datumslabels und der Chip „+4 Wochen“, und `AppData.load` wirft (Android D4, R21). |
| D5 | `RootView` lädt `AppData` einmal beim Start und bei `scenePhase == .active` nur neu, wenn sich `LocalStore.dataVersion` geändert hat. Beim Neuladen bleibt das alte `AppData` sichtbar; ein fehlgeschlagenes Neuladen behält es. Wirft schon das erste Laden (Remote-Zeilen, die zusammen die Querprüfungen von `AppData.load` verletzen), protokolliert `AppServices.loadAppData()` das (`os.Logger`, Kategorie `sync`) und lädt `MockRepository(data: fixture)`. | Keine Änderung der UI innerhalb einer Sitzung; die App zeigt nie einen leeren Root (ersetzt Androids leeren Ladehintergrund, R26). |
| D7 | UI-Anbindung über das `@MainActor`-Protokoll `AppActions` in `EnvironmentValues.appActions` (Vorgabe `NoAppActions`). `AppContent` und `AppShell` lesen es, ihre `init`-Signaturen ändern sich nicht. Screens senden neue Action-Fälle; nur `AppShell` und `AppContent` rufen `AppActions`. `NoAppActions` behält das M7-Verhalten (`logIn` und `finishSignOff` gelingen sofort, sonst keine Aktion). | `ScreenSnapshotTests` und `LargeTextRenderTests` bauen `AppContent(navigation:data:)` ohne Environment. Stand 30.11.2026 (Nachprüfung): `NoAppActions.saveDefect` liefert ebenfalls `true` (`AppActions.swift:31`); siehe `docs/m8-ios-nachpruefung.md`. |
| D8 | Kein Appwrite-SDK. Ein kleiner URLSession-REST-Client (`AppwriteHTTP`) deckt etwa 15 Endpunkte ab; Queries sind dieselben JSON-Strings wie bei den SDKs (Vektoren aus Android `PullQueriesTest`). | Das Swift-SDK (NIO/AsyncHTTPClient) lässt sich nicht mit `URLProtocol` stubben, zieht vier Pakete und braucht swift-tools 6.1. |
| D9 | Verlustfreies `WireJSON` (`null`, `bool`, `int(Int64)`, `double`, `string`, `array`, `object`). `CanonicalJSON.encode` ist ein Port von `protocol/CanonicalJson.kt`: Schlüssel nach UTF-16-Einheiten sortiert, kein Leerraum, definierte Escapes, `double` wie JVM `Double.toString` (`240.0`, `1.0E7`, `1.0E-4`), nicht endliche Werte sind ein Fehler. | `JSONValue` verliert Int/Double, Swift-`<` ist keine UTF-16-Ordnung, `JSONEncoder` escaped `/` und druckt `1e+07`. Hashes und Gleichstandsregeln müssen mit Android übereinstimmen. Stand 30.11.2026 (Nachprüfung): nicht endliche Werte lösen eine `precondition` aus (Abbruch), keinen geworfenen Fehler (`CanonicalJSON.swift:76`); siehe `docs/m8-ios-nachpruefung.md`. |
| D10 | Ids: `"st_" + sha256("<projectId>/<stepKey>")[0..<32]` (35 Zeichen, Kleinbuchstaben-Hex); `m_` ebenso über `"<projectId>/<userId>"`; Zufalls-Ids `ph_`, `df_`, `dc_`, `sg_` + `UUID` klein ohne Bindestriche; `pr_` deterministisch aus `"<inspectionId>/<createdAt>"` (UTC, ganze Sekunden, `Z`). | Derselbe Schritt trifft auf beiden Plattformen dieselbe Zeile (eindeutiger Index `uq_project_step`), sonst landet ein 409 in der Dead-Letter-Ablage. |
| D11 | Zusammenführung je Feld mit `FieldStamp(at: Int64 ms, by: String)`; der größere Stamp gewinnt, bei Gleichstand das größere kanonische JSON (`>=` behält das erste Argument, Abwesendes = `""`). `deleted` ist ein gestempeltes Feld mit immer vorhandenem Wert. `projectId` = der UTF-16-kleinste nicht leere Wert, `sortKey` = der kleinste Wert `!= 0`. `StampClock.next()` = `max(now, maxSeenAt + 1, last + 1)`. | „Letzte Änderung gewinnt pro Feld“, identisch zu Android (`FieldMerge.kt`, `SyncRecord.kt`, `StampClock.kt`). |
| D12 | Sync-Engine 1:1 aus `SyncEngine.kt`, `RemoteErrors.kt`, `PullQuery.kt`: Outbox-Arten `upsert`, `uploadFile`, `deleteProject`; Zustände `pending`, `failed`, `parked`; höchstens 3 Push-und-Pull-Runden; Bootstrap und Fern-Löschung mit dem Flag `known:<projectId>`; Pull-Cursor mit 5 s Überlappung, Seiten zu 100; 404 `row_not_found` bei `deleteProject` gilt als Erfolg; eine Upload-Operation mit fehlender oder aus dem Wurzelordner ausbrechender Datei wird mit Logzeile verworfen. | Derselbe Server, dieselben Rennen; die Android-Analyse (D19, R8, R30) gilt unverändert. |
| D13 | `SyncScheduler` (Actor): Auslöser nach jedem Outbox-Schreiben (1 s entprellt), `NWPathMonitor` wird erfüllt, `scenePhase .active`, nach dem Login, `BGAppRefreshTask` `de.baupilot.sync` (frühestens 6 h). Wiederholung mit exponentiellem Backoff von 30 s bis 15 min im Prozess; Läufe sind serialisiert. | iOS garantiert keine Hintergrundausführung. Vordergrund und Wiedererreichbarkeit liefern „nach Wiederverbindung“ (A2). |
| D14 | `AppEnvironment.resolve(arguments:environment:isDebug:)`, erster Treffer gewinnt: (1) XCTest-Host → Demo; (2) DEBUG `-BaupilotProbe` → Probe (In-Memory-Store, `DemoAuth`, falsche Kamera und Dokumentquelle, Offline-Gateway, `ProbeActions` schreibt jedes Ergebnis nach `probe.log`; `-BaupilotScreen` setzt dann nur die Start-Navigation); (3) DEBUG `-BaupilotScreen` → Demo (`MockRepository`, `NoAppActions`); (4) DEBUG `-BaupilotStore memory` → Live im Speicher; (5) sonst Live. Release ist immer Live: Argument-Literale und Probe-Code stehen in `#if DEBUG` (I7). Jeder UI-Test-Start ohne `-BaupilotScreen` fügt `-BaupilotStore memory` hinzu. | Unit-Tests laufen in der App; Flow-UI-Tests schreiben Daten und verlangen auf jedem Start `screen.login`. Stand 30.11.2026 (Nachprüfung): die XCTest-Prüfung steht vor `#if DEBUG` (`AppEnvironment.swift:16`), „Release ist immer Live“ gilt also außerhalb von XCTest; siehe `docs/m8-ios-nachpruefung.md`. |
| D15 | `AuthSelector.select(config:isDebug:)`: konfiguriert → `AppwriteAuth`; unkonfiguriert und Debug → `DemoAuth` (akzeptiert jede Eingabe, auch Apple); unkonfiguriert und Release → `UnconfiguredAuth` (lehnt mit `.notConfigured` ab). | Die UI-Test-Klassen melden sich mit leeren Feldern an; ein Release-Build darf nie stillschweigend jeden zulassen (Android D11). |
| D16 | Apple-Anmeldung über Appwrites OAuth2-Token-Flow: `ASWebAuthenticationSession` (Schema `appwrite-callback-<projectId>`) auf `GET /account/tokens/oauth2/apple?project=…&success=…&failure=…`, dann `POST /account/sessions/token {userId, secret}`. Kein nativer `ASAuthorizationController`, keine Sign-in-with-Apple-Entitlement. Nur iOS; Android hat keine Apple-Anmeldung. | Appwrite nimmt kein natives Apple-Identitäts-Token ohne eigene Funktion an, und `config.test.mjs` legt genau zwei Funktionen fest. |
| D17 | Sitzung: das Appwrite-Sitzungs-Cookie (`a_session_<projectId>`) liegt im Schlüsselbund (`kSecClassGenericPassword`, Dienst `de.baupilot.session`, `…AfterFirstUnlockThisDeviceOnly`) und wird bei jeder Anfrage als `X-Fallback-Cookies` gesendet. Der gemeinsame Cookie-Speicher von URLSession wird nicht benutzt. Live mit gecachtem Nutzer startet angemeldet; Demo startet abgemeldet wie in M7. | Offline testbar, überlebt den Neustart, nie in iCloud. |
| D18 | Ablehnungen und Fehler zeigen einen System-`.alert` mit festem deutschem Text und einem Knopf „OK“ (Abschnitt „Alert-Texte“). Erfolgreiche Erfassungen geben nur `UINotificationFeedbackGenerator(.success)`. | iOS kennt keinen Toast; ein System-Alert ist Betriebssystem-Chrome, keine Prototyp-UI (Android D12). |
| D19 | Kamera: `UIImagePickerController(sourceType: .camera)` in einem `fullScreenCover` von `RootView`. Ohne Kamera (Simulator) zeigt ein Alert „Keine Kamera verfügbar.“. Das Bild wird mit `jpegData(compressionQuality: 0.8)` neu kodiert (kein EXIF, kein GPS; der Test prüft `kCGImagePropertyGPSDictionary`). Keine Größengrenze für Fotos. `NSCameraUsageDescription` = „Fotos zu Prüfschritten und Mängeln aufnehmen.“ | GPS zu entfernen ist die Datenschutz-Vorgabe; es braucht keinen Fotobibliothek-Zugriff. Stand 30.11.2026 (Nachprüfung): kein Code löst den Alert „Keine Kamera verfügbar.“ aus: ohne Kamera liefert `CameraPresenter.capture()` still `nil` (`MediaPresenters.swift:73-75`), `AppAlert.noCamera` ist nur definiert und getestet (`AppAlerts.swift:13`); siehe `docs/m8-ios-nachpruefung.md`. |
| D20 | Dokumentimport: `UIDocumentPickerViewController(forOpeningContentTypes: [.pdf], asCopy: true)`. Von `ph.Gewerk.add`: `tradeId` = dieses Gewerk, Art `offer`. Von `ph.Dokumente.add`: `tradeId = nil`, Art = Art des aktiven Filters, sonst `plan`. Die Datei muss mit `%PDF-` beginnen und höchstens 52 428 800 Bytes groß sein (genau 50 MiB ist erlaubt). `title` = Anzeigename ohne `.pdf` (höchstens 255, sonst „Dokument“), `meta` „PDF · dd.MM.yyyy“, `origin: "import"`; Kopie nach `<id>.part`, dann Umbenennen. | „Mit Gewerk-Zuordnung“ ohne neue UI (Android D15). Stand 30.11.2026 (Nachprüfung): ein Titel über 255 Zeichen wird auf 255 Unicode-Skalare gekürzt, „Dokument“ gilt nur bei leerem Namen (`LocalStore+Capture.swift:782-787`); siehe `docs/m8-ios-nachpruefung.md`. |
| D21 | Protokoll-PDF: reiner Swift-PDF-1.4-Writer (Helvetica und Helvetica-Bold, WinAnsi mit der Kotlin-Ersatztabelle, unkomprimierte Streams, Vektorpfade für die Unterschrift des Bauherrn, deterministische `/ID` aus `contentSha256`). Layout, Texte und `ProtocolDocument` 1:1 aus `ProtocolPdf.kt` und `ProtocolDocument.kt`. `contentSha256` = SHA-256 des kanonischen JSON (UTF-8), `fileSha256` = SHA-256 der PDF-Bytes. Ohne Unterschrift des Bauherrn wird abgelehnt. Der Handwerker-Block zeigt Name und Label plus „(keine Unterschrift auf diesem Gerät erfasst)“. Eingaben: `AppData.signOffs[inspectionId]`, Projekt, Gewerkname, nie lebende Mängel. | Deterministische Bytes ohne Abhängigkeit; `UIGraphicsPDFRenderer` bettet zufällige Ids und Daten ein (Android D16 bis D18). |
| D22 | PlatformText auf dem Draht: iOS schreibt immer beide Schlüssel, nie `null`. Mangel-`trade` wie Androids `tradeText`: Objekt eines vorhandenen Mangels desselben Gewerks kopieren, sonst `{ios: <Name>, android: <Name in Großbuchstaben, deutsch>}`. Dokument-`meta` schreibt „PDF · dd.MM.yyyy“ in beide Schlüssel. Beim Lesen bekommt ein Record-PlatformText mit `ios == null` den `android`-Wert; gebündelter statischer Inhalt wird nie angepasst. | Androids eigener Import schreibt `ios: null`; ohne den Rückgriff zeigte iOS eine leere Meta-Zeile. |
| D23 | Ein Remote-Record, der das strikte Dekodieren beim Zusammenbauen nicht besteht, wird übersprungen, protokolliert (`os.Logger`, `sync`) und gezählt; nur das gebündelte Fixture wirft `RepositoryError.decoding`. „Strikt“ = Spalten des Schemas mit dem Fixture-Typ dekodiert plus die Android-Ablehnungsgründe (unbekannte Dokumentart, Viewer mit weniger als 3 Fakten, unbekannte Dringlichkeit, Benachrichtigung ohne Gruppe, unbekannte Art oder fehlerhaftes Ziel, Prüfung mit unbekanntem Status oder fehlerhafter Route, Gewerk-Detail ohne `statusLabel`). Ein späteres erfolgreiches Dekodieren nimmt den Record aus der Menge. | Eine fehlerhafte Zeile eines anderen Clients darf die App nicht auf allen Geräten leeren (Android D26). |
| D24 | Abmelden löscht die Appwrite-Sitzung (`DELETE /account/sessions/current`, nach bestem Bemühen), das Cookie im Schlüsselbund, den gecachten Nutzer und die Rolle und das Push-Target und bricht den Sync ab. Lokale Records und Outbox bleiben. | Offline-first: nicht synchronisierte Erfassungen überleben. Wipe auf geteilten Geräten ist eine Lücke (Android D22). |
| D25 | Rolle: nach dem Login `GET /teams`; `cachedRole` = die höchste von `bauherr` > `architekt` > `handwerker` unter den zurückgegebenen Team-**Ids** (Groß-/Kleinschreibung zählt); schlägt die Abfrage fehl, wird die Rolle gelöscht und das Login gelingt trotzdem; `nil` heißt kein `ensureMember`. Push-Target (Port von `AppwritePushRegistrar.kt`): kein Target → `POST /account/targets/push {targetId, identifier: <APNs-Token, Kleinbuchstaben-Hex>, providerId: <BAUPILOT_APNS_PROVIDER_ID, Vorgabe „apns“>}`; Token geändert → `PUT …/push`; Abmelden → `DELETE …/push` (Fehler ignoriert). Benachrichtigungen werden erst nach erfolgreichem konfiguriertem Login erfragt. | Spiegelt Android D25; die Erinnerungsfunktion erreicht diese Targets bereits. |
| D26 | Konfiguration: `ios/Config/Backend.xcconfig` (versioniert, leere Werte) bindet mit `#include? "Local.xcconfig"` (git-ignoriert) `BAUPILOT_APPWRITE_PROJECT_ID`, `BAUPILOT_APNS_PROVIDER_ID` und `DEVELOPMENT_TEAM` ein. Info.plist-Schlüssel `BaupilotAppwriteProjectId`, `BaupilotApnsProviderId`. Der Endpunkt `https://fra.cloud.appwrite.io/v1` ist eine Code-Konstante. `CODE_SIGN_ENTITLEMENTS` = `Baupilot/Baupilot.entitlements` mit `aps-environment = $(BAUPILOT_APS_ENVIRONMENT)` (Debug `development`, Release `production`). | Frankfurt per Konstruktion; keine Kennungen im Git (Android D10). |
| D27 | Daten auf dem Gerät: Store (`Application Support/Baupilot/store.sqlite`) und Dateien (`…/projects/<pid>/{photos,documents,protocols}/<id>.<ext>`) sind vom Backup ausgenommen (`isExcludedFromBackup`) und mit `.completeUntilFirstUserAuthentication` geschützt. | „Datenstandort Frankfurt“: keine Kopie im iCloud-Backup. |
| D28 | Die Foto-Kacheln `PhotoTile(.add)` und die SanBad-Zellen bekommen ein optionales `action: (() -> Void)? = nil`, das nur bei Wert `.onTapGesture` setzt; `SettingsRow` bekommt dasselbe. Keine neuen Traits; Identifier nur dort neu, wo keiner existierte (`step.photo.add`, `defect.photo.add`); kein vorhandener Identifier ändert sich. Jede Screen- und Komponentenänderung ist **additiv mit Vorgabewert** (`onAction: … = { _ in }`, `action: … = nil`). | Kein Layout- und kein Pixelunterschied; die Accessibility-Prüfung (samt Eintrag `step.ok` in der Allowlist) bleibt unverändert. Stand 30.11.2026 (Nachprüfung): die SanBad-Zellen (`ObjectCheckRow`) haben `okAction` und `defectAction` statt `action` (`ObjectCheckRow.swift:32`); siehe `docs/m8-ios-nachpruefung.md`. |
| D-B1 | Backend: `deadline-reminders` bleibt im Code unverändert. Der APNs-Weg ist der APNs-Provider des Operators (Id `apns`) plus die Registrierung des iOS-Push-Targets (D25). Ein neuer Test hält fest, dass `createPush` mit `users` und ohne `providerId`, `targets` oder `topics` aufgerufen wird. README: iOS-Plattform, APNs-Provider, Apple-OAuth-Callback für iOS. | „Ist die Function schon da, nur den APNs-Weg ergänzen.“ Der Test bewacht die vorhandene Adressierung. |
| D-I1 | Der Eintrag `RecordEntity.deleted` heißt als gespeicherte Eigenschaft `tombstone`. `SyncRecord.deleted` bleibt unverändert und bildet darauf ab (`RecordEntity.init(record:)`, `replace(with:)`, `syncRecord()`). Ein `#Predicate` auf die Entität muss `tombstone` benutzen. | Eine `@Model`-Eigenschaft namens `deleted` las nach `save()` und Abruf immer `false` (gemessen: mit `true` eingefügt, `false` zurück); die Umbenennung behob es. Gefunden in p5-t1, Quelle: `DEVIATIONS.md` der Pipeline. |
| D-I2 | `LoginActionTests` ist `@MainActor`. | `LoginScreen.init` ist `@MainActor`; ein nicht isolierter `XCTestCase` konnte die nicht-`Sendable`-Closures (`() -> ()`, `(LoginAction) -> Void`) nicht übergeben, und das Unit-Test-Ziel baute nicht (zwei Fehler „sending value of non-Sendable type“, `LoginActionTests.swift:11` und `:20`). Gefunden in Step 15; eine Zeile im Test, kein Produktcode. |

Die Zeilen D-I3 und D-I4 gehören zu den Entscheidungen oben; sie stehen hier, weil sie erst im UI-Lauf von Step 15 auffielen.

| # | Entscheidung | Begründung |
|---|---|---|
| D-I3 | `NoAppActions.logInWithApple()` liefert `false` statt `true`; `NoAppActionsTests.testTheOtherActionsReturnWithoutEffectsAndAppleStaysInert` prüft es (vorher lag dort die Erwartung `true`). | Plan D6 und D7: im Demo-Modus bleibt `ph.Login.apple` ohne Aktion, „everything else does nothing“. Mit `true` öffnete der Tipp auf „Mit Apple fortfahren“ unter `-BaupilotScreen` den Home-Screen, und `PlaceholderUITests.testPlaceholdersLoginNoAction` schlug fehl (`screen.home` statt `screen.login`). Gefunden in Step 15. |
| D-I4 | `AppActions.logOut()` liefert `Bool`: `NoAppActions` und ein verworfener zweiter Tipp (Abmelden läuft schon) liefern `false`, und `AppShellRouting.signOut` navigiert nur bei `true`; `AppShellActionTests.testSignOutStaysInertInTheDemoEnvironment` und `testSignOutDoesNotNavigateWhenTheLogOutWasDropped` prüfen es. Mit echten Actions bleibt die Reihenfolge `logOut`, dann `AppNavigation.logOut()`. | Plan D6: `ph.Profil.row.2.2` („Abmelden“) ist im Demo-Modus inert. Ohne die Wache setzte die Zeile die Navigation zurück, und `PlaceholderUITests.testPlaceholdersProfilNoAction` schlug fehl (`screen.login` statt `screen.profile`). Gefunden in Step 15. |

Der Haltepunkt aus Plan §5.0 (Entitlement bricht den Simulator-Build ohne `DEVELOPMENT_TEAM`) trat nicht ein: Debug- und Release-Build für den Simulator laufen ohne Team, `CODE_SIGN_ENTITLEMENTS` blieb in `project.yml`.

## Bekannte Lücken

Je Eintrag: Ursache, Wirkung und was sie schließen würde. Messwerte stehen unter „Testzahlen“. Die Kennungen R* stammen aus der Android-Analyse und gelten für iOS gleich.

- **R8 (offen, bekannte Lücke):** Appwrite kennt kein bedingtes Update. Zwischen `getRow` und `upsertRow` kann ein fremder Schreibzugriff ein Feld auf dem Server überschreiben; der nächste Pull und die Zusammenführung des anderen Geräts schicken dessen neuere Stamps erneut. Schließen würde es ein serverseitiger Merge in einer Funktion.
- **R9 (offen):** Die hybride Uhr (`maxSeenAt + 1`) begrenzt Uhrenabweichungen zwischen Geräten; ein Rest von wenigen Sekunden bleibt.
- **R21 / D4 (offen):** Die Anzeige-„Heute“ bleibt der 18.12.2026 (`meta.now`). Echtes „heute“ in der Darstellung ist eine eigene Aufgabe.
- **R22 (offen):** Erfasste Ergebnisse ändern Status, Fortschritt und Zähler in der UI nicht (UI eingefroren, Lesemodelle Fixture-förmig). Neue Daten erscheinen bei Mängeln und Dokumenten beim nächsten Neuladen (D5), nicht in Statusanzeigen.
- **R23 (offen):** Keine Isolation je Projekt in Appwrite (`rowSecurity: false`, Teams nach Rolle). Schließen: Teams je Projekt plus `rowSecurity`.
- **R24 (offen):** Importierte oder von anderen Geräten stammende Dateien lassen sich in der App nicht herunterladen oder ansehen (kein Viewer-Screen im Prototyp).
- **R25 / D24 (offen):** Abmelden behält lokale Daten und Outbox. Ein Wipe auf geteilten Geräten fehlt.
- **R26 (offen):** Wird das einzige Projekt gelöscht, fällt iOS beim ersten Laden auf das gebündelte Fixture zurück (D5); die Lücke ist ohne UI-Auslöser nur per API erreichbar.
- **R30 (offen):** Ein Push, der beim Löschen schon läuft, kann bis zum nächsten Drain verwaiste Zeilen anlegen.
- **Hintergrund-Sync (bekannte Einschränkung):** iOS garantiert keine Hintergrundausführung. Vordergrund- und Wiedererreichbarkeits-Auslöser erfüllen A2; `BGAppRefreshTask` ist ein Bemühen (frühestens 6 h).
- **Gegen einen echten Server ungetestet:** Cookie-Fallback, OAuth-Callback und das chunked Hochladen sind nur gegen `URLProtocol`-Stubs getestet (`AppwriteAuthTests`, `AppwriteGatewayTests`). Operator-Checkliste.
- **M7-Lücke (bekannt):** Die 68 `ScreenSnapshotTests` bleiben rot (Pixeltreffer unverändert, siehe „Baseline“ und Gate-Ergebnis unter „Verifikation“). Nicht von M8 verursacht.
- **M7 (offen):** Der manuelle Accessibility-Lauf auf einem Gerät bleibt ein Operator-Schritt (`docs/m7-ios-offene-punkte.md`).
- **Operator-Läufe nicht ausgeführt (A2, A3b, T1, T5):** Der Flugmodus-Test auf einem Gerät (A2), die Ende-zu-Ende-Löschung (A3b), die Apple-OAuth-Einrichtung (T1), die APNs-Zustellung der Erinnerung (T5) und das Anlegen des Appwrite-Projekts in Frankfurt brauchen Konten des Nutzers. Bis dahin sind A2 und A3b nur durch Unit-Tests belegt (`OfflineSyncTests`, `SyncSchedulerTests`, `SyncEngineTests`, `CaptureRepositoryTests`, `cleanup.test.mjs`).

## Alert-Texte

Nicht aus dem Prototyp (D18). Quelle: `enum AppAlert` in `ios/Baupilot/App/AppAlerts.swift` (geprüft durch `AppAlertTests`). Die Texte entsprechen Androids `RootToasts` Wort für Wort, außer der Kamera-Zeile.

| Auslöser | Text |
|---|---|
| Login: falsche Zugangsdaten | „Anmeldung fehlgeschlagen. E-Mail und Passwort prüfen.“ |
| Login: offline | „Keine Verbindung. Die Anmeldung braucht Internet.“ |
| Login: zu viele Versuche | „Zu viele Versuche. Bitte später erneut versuchen.“ |
| Login: Backend nicht konfiguriert (Release ohne Konfiguration) | „Backend nicht eingerichtet.“ |
| Login: unbekannter Fehler | „Anmeldung fehlgeschlagen.“ |
| Abnahme ohne Unterschrift | „Bitte zuerst unterschreiben.“ |
| Import: keine PDF-Datei | „Nur PDF-Dateien können importiert werden.“ |
| Import: größer als 50 MiB | „Die Datei ist größer als 50 MB.“ |
| Keine Kamera (nur iOS) | „Keine Kamera verfügbar.“ Stand 30.11.2026 (Nachprüfung): nie ausgelöst, siehe D19; siehe `docs/m8-ios-nachpruefung.md`. |
| Speicherfehler, unbekanntes Projekt, verworfener Entwurf, gelöschtes Projekt, Fehler des Pickers | „Speichern fehlgeschlagen.“ Stand 30.11.2026 (Nachprüfung): „Fehler des Pickers“ löst keinen Alert aus, ein fehlgeschlagenes Lesen endet still (`MediaPresenters.swift:165-167`, `RootActions.swift:263`); die übrigen Auslöser erreichen `.saveFailed`; siehe `docs/m8-ios-nachpruefung.md`. |

Der Abbruch der Apple-Anmeldung zeigt keinen Alert.

## Testzahlen

Beobachtet in Step 15 am Arbeitsbaum (Basis `b09a571`); die Quelle steht je Zeile. „Unit-Log“ ist das Log von `xcodebuild test … -only-testing:BaupilotTests` (`<scratch>/p17-t1/unit.log`, Zählung der Zeilen `Test Case … passed|failed`).

| Block | Ergebnis | Quelle |
|---|---|---|
| `(cd backend/appwrite && node --test test/)` | 28 Tests, 28 grün, 0 rot (Baseline 27, ein neuer Test in `reminders.test.mjs`) | Befehl |
| `(cd scripts && node --test test/)` | 144 Tests, 144 grün, 0 rot | Befehl Stand 30.11.2026 (Nachprüfung): gemessen 147 Tests, 147 grün; +3 aus `scripts/test/repo-hygiene.test.mjs` (`37e43f0`); siehe `docs/m8-ios-nachpruefung.md`. |
| iOS-Unit-Suite `-only-testing:BaupilotTests` (Endstand, nach D-I3 und D-I4) | 855 Tests, 787 grün, 68 rot, 0 unerwartet; Exit 65; 253 s Testzeit | Unit-Log, Zeile `Executed 855 tests, with 68 failures (0 unexpected)` (der erste Lauf vor D-I3/D-I4 hatte 854 Tests und dieselben 68 roten) Stand 30.11.2026 (Nachprüfung): gemessen 870 Tests, 802 grün, 68 rot (alle `ScreenSnapshotTests`), 0 unerwartet, Exit 65, 264 s; func-test-Zählung an `8b90c5f` 865 (die 855 passten nicht zum committeten Code, Ursache nicht aus git belegbar), +5 `ComponentMetrics*`-Tests seit `16b765a`; siehe `docs/m8-ios-nachpruefung.md`. |
| Rot | ausschließlich `ScreenSnapshotTests` (68 von 68 Fehlschlägen) | Unit-Log (Fehlschläge je Klasse gezählt) |
| Neu gegenüber der Baseline (516 Tests) | 339 Tests, alle grün (855 − 516; 787 grün − 448 grün der Baseline) | Unit-Log, Baseline aus `NOTES.md` Stand 30.11.2026 (Nachprüfung): gemessen 354 Tests gegenüber der Baseline (870 − 516; 802 − 448), alle grün; siehe `docs/m8-ios-nachpruefung.md`. |
| Gallery und Golden | `GallerySnapshotTests` 2, `GoldenSnapshotTests` 4, `ReferenceCanarySnapshotTests` 3, `ReferenceSnapshotSidecarTests` 4: alle grün | Unit-Log |
| `-only-testing:BaupilotTests/GallerySnapshotTests -only-testing:BaupilotTests/ScreenSnapshotTests` | 70 Tests, 68 rot (Gallery 2 grün), Exit 65; Testzeit 138 s (Endstand) | Log dieses Befehls |
| Sync | `SyncEngineTests` 32, `SyncSchedulerTests` 10, `SyncSchemaTests` 4, `FieldMergeTests` 15, `StampClockTests` 4, `WireJSONTests` 7, `CanonicalJSONTests` 7, `RowCodecTests` 8, `RemoteErrorTests` 4, `OfflineSyncTests` 1: 92 Tests, 0 rot | Unit-Log |
| Persistenz | `LocalRepositoryTests` 24, `LocalStoreTests` 9: 33 Tests, 0 rot | Unit-Log Stand 30.11.2026 (Nachprüfung): gemessen `LocalStoreTests` 10, Summe 34; siehe `docs/m8-ios-nachpruefung.md`. |
| Erfassung | `CaptureRepositoryTests` 31, `FileStoreTests` 7, `ImageSanitizerTests` 3, `StepKeysTests` 3, `DueLabelsTests` 3, `DefectDraftTrackerTests` 5: 52 Tests, 0 rot | Unit-Log Stand 30.11.2026 (Nachprüfung): gemessen `CaptureRepositoryTests` 32, Summe 53; siehe `docs/m8-ios-nachpruefung.md`. |
| Protokoll | `ProtocolPDFTests` 11, `ProtocolExporterTests` 8: 19 Tests, 0 rot | Unit-Log |
| Backend-Client | `AppwriteAuthTests` 15, `AppwriteGatewayTests` 23, `AuthSelectorTests` 4, `BackendConfigTests` 6, `PullQueryTests` 5, `PushRegistrarTests` 8, `RoleResolutionTests` 3: 64 Tests, 0 rot | Unit-Log |
| Push | `ReminderPayloadTests` 7, `PendingReminderTests` 3: 10 Tests, 0 rot | Unit-Log Stand 30.11.2026 (Nachprüfung): gemessen `PendingReminderTests` 5, Summe 12; siehe `docs/m8-ios-nachpruefung.md`. |
| App-Anbindung | `AppEnvironmentTests` 7, `AppServicesTests` 10, `AppShellActionTests` 10, `RootActionsTests` 30, `NoAppActionsTests` 3, `LoginActionTests` 2, `MediaPresentersTests` 4, `AppAlertTests` 2, `AppNavigationTests` 31: 99 Tests, 0 rot | Unit-Log Stand 30.11.2026 (Nachprüfung): gemessen `AppServicesTests` 13, `AppShellActionTests` 11, `RootActionsTests` 32, Summe 105; siehe `docs/m8-ios-nachpruefung.md`. |
| Release-Binär `strings … \| grep -cE 'BaupilotScreen\|BaupilotProbe\|BaupilotStore'` | 0 | Befehl, Release-Build für den Simulator |
| iOS-UI-Klassen (je Klasse, `-only-testing:BaupilotUITests/<Klasse>`) | 99 Tests, 0 Fehler im Endstand: `AppNavigationUITests` 8, `InspectionFlowUITests` 9, `EarlyTradesUITests` 5, `LaterTradesUITests` 7, `TradeFlowUITests` 11, `AccessibilityAuditUITests` 2, `LargeTextUITests` 1, `TouchTargetUITests` 1, `LinkCoverageUITests` 18, `PlaceholderUITests` 31, `M8ActionsUITests` 6 (neu); Baseline 93 Tests, dazu die 6 neuen | Xcode-Logs je Klasse (`Test Case … passed`) Stand 30.11.2026 (Nachprüfung): gemessen 100 Tests, 0 Fehler, `InspectionFlowUITests` 10 (`testTradeRowLabelKeepsSubtitleVerbatim`, `16b765a`); siehe `docs/m8-ios-nachpruefung.md`. |

Die UI-Klassen liefen auf drei parallel gestarteten Klonen von `iPhone 15`. Zwei Dinge stehen deshalb dabei: (1) `AccessibilityAuditUITests` (2466 s) und `LargeTextUITests` (2757 s) scheiterten im ersten Lauf nur an `Audit failed to complete in time` (Code −56; sieben Screens bzw. drei Ansichten) durch die Last der parallelen Läufe; kein Audit-Befund. Beide Klassen liefen danach einzeln auf einem unbelasteten Simulator grün (1022 s und 1037 s). (2) `PlaceholderUITests` scheiterte im ersten Lauf mit zwei echten Fehlern (`ph.Login.apple` und `ph.Profil.row.2.2` handelten im Demo-Modus); sie sind unter D-I3 und D-I4 behoben, die Klasse lief danach grün (31 Tests, 635 s). Die anderen acht Klassen liefen vor D-I3 und D-I4 grün; `M8ActionsUITests` lief nach den Korrekturen noch einmal grün (6 Tests, 69 s).

Nicht ausgeführt (kein Agentenlauf möglich, siehe „Operator-Checkliste“): Flugmodus-Test A2 auf einem Gerät, Lösch-Ende-zu-Ende A3b, Apple-OAuth, APNs-Zustellung an ein Gerät, Accessibility-Lauf auf einem Gerät.

Der erste Unit-Lauf in Step 15 brach beim Bauen ab (Exit 65, 59 s, keine Tests ausgeführt) wegen D-I2; nach der Ein-Zeilen-Korrektur lief die Suite wie oben.

## Befehle

Aus dem Repo-Root. Das Xcode-Projekt entsteht mit `cd ios && xcodegen generate`. Simulator: `iPhone 15`. Für Läufe in diesem Lauf wurde `-derivedDataPath` auf den Scratch-Ordner gesetzt.

```sh
(cd ios && xcodegen generate)
xcodebuild test -project ios/Baupilot.xcodeproj -scheme Baupilot -destination 'platform=iOS Simulator,name=iPhone 15' -only-testing:BaupilotTests
xcodebuild test … -only-testing:BaupilotTests/GallerySnapshotTests -only-testing:BaupilotTests/ScreenSnapshotTests
scripts/diff-report --all --platform ios --baseline build/m8/ios/baseline/summary.json --unstable build/m8/ios/baseline/unstable.json   # Exit 0   – Stand 30.11.2026 (Nachprüfung): Baseline-Dateien fehlen (git-ignoriert), Befehl endet mit Exit 2; ohne Baseline ios: 0 grün, 68 rot, 0 fehlt, siehe docs/m8-ios-nachpruefung.md
xcodebuild test … -only-testing:BaupilotUITests/<Klasse>        # je Klasse
xcodebuild build -project ios/Baupilot.xcodeproj -scheme Baupilot -configuration Release -destination 'generic/platform=iOS Simulator'
strings <Release-iphonesimulator>/Baupilot.app/Baupilot | grep -cE 'BaupilotScreen|BaupilotProbe|BaupilotStore'                       # 0
(cd backend/appwrite && node --test test/)
(cd scripts && node --test test/)
scripts/lint-hex ; scripts/gen-icons --check ; scripts/design-freeze --check
git diff --stat b09a571 -- android design fixtures scripts                                                                           # leer (I9)   – Stand 30.11.2026 (Nachprüfung): leer bis 8b90c5f, an HEAD 72 Dateien (37e43f0, 16b765a), siehe docs/m8-ios-nachpruefung.md
git diff --quiet b09a571 -- ios/BaupilotUITests/PlaceholderUITests.swift scripts/link-coverage.json                                   # Exit 0 (I2)
git diff b09a571 -- ios/BaupilotUITests                                                                                              # nur Startargument und M8ActionsUITests.swift (I12)   – Stand 30.11.2026 (Nachprüfung): gilt bis 8b90c5f (siebte Datei AccessibilityAuditUITests.swift, ebenfalls ein Startargument), an HEAD zusätzlich InspectionFlowUITests +18 Zeilen (16b765a), siehe docs/m8-ios-nachpruefung.md
```

Konfiguration für ein echtes Backend, in `ios/Config/Local.xcconfig` (git-ignoriert, nicht committen): `BAUPILOT_APPWRITE_PROJECT_ID`, `BAUPILOT_APNS_PROVIDER_ID` (Vorgabe `apns`), `DEVELOPMENT_TEAM`.

Debug-Startargumente (nicht im Release-Binär, I7): `-BaupilotScreen <Name>`, `-BaupilotProbe`, `-BaupilotStore memory`.

## Operator-Checkliste

Konsolidiert in `docs/operator-checkliste.md`.

Braucht die Konten des Nutzers; ein Agent führt sie nicht aus. Nicht ausgeführt (Stand dieses Dokuments).

1. Im Appwrite-Projekt (Frankfurt) die iOS-Plattform `de.baupilot.app` hinzufügen.
2. Den APNs-Provider mit der Id `apns` anlegen (`.p8`-Schlüssel, Schlüssel-Id, Team-Id, Bundle-Id; Sandbox für Debug-Builds).
3. Im Apple-OAuth-Provider das iOS-Callback-Schema `appwrite-callback-<projectId>` zulassen.
4. In `ios/Config/Local.xcconfig` `BAUPILOT_APPWRITE_PROJECT_ID`, `BAUPILOT_APNS_PROVIDER_ID` und `DEVELOPMENT_TEAM` setzen und die Push-Capability für die App-ID aktivieren.
5. Gerätetest A2: einen Schritt und ein Foto im Flugmodus erfassen, den Flugmodus ausschalten und die Zeilen und die Datei in der Konsole prüfen.
6. Ende-zu-Ende A3b: das Projekt als `bauherr` löschen und prüfen, dass die Zeilen und die Bucket-Dateien weg sind und dass das zweite Gerät bereinigt.
7. `deadline-reminders` einmal manuell auslösen und die APNs-Zustellung auf dem Gerät prüfen.
8. Die Platzhalter-Abweichung D6 für beide Plattformen bestätigen (Android D24: übernommen). Stand 29.11.2026: übernommen, siehe `docs/m8-abschluss-offene-punkte.md` (D-P2). Stand 30.11.2026: vom Nutzer bestätigt (Klarstellung „d24-confirmation“: D24 bleibt übernommen, die Ausnahme in CLAUDE.md bleibt), siehe `docs/m8-abschluss-nachpruefung.md`.

## Verifikation

Step 15, Arbeitsbaum von Branch `feat/implement-the-plan-2d4009ff` (Basis `b09a571`), alle Befehle aus dem Repo-Root nach `cd ios && xcodegen generate`.

| Befehl | Ergebnis |
|---|---|
| `xcodebuild test … -only-testing:BaupilotTests` | Exit 65: 855 Tests, 787 grün, 68 rot, alle 68 in `ScreenSnapshotTests`; alle neuen Tests grün (Endstand nach D-I2 bis D-I4) Stand 30.11.2026 (Nachprüfung): gemessen 870 Tests, 802 grün, 68 rot (alle in `ScreenSnapshotTests`), Exit 65; siehe `docs/m8-ios-nachpruefung.md`. |
| `xcodebuild test … -only-testing:BaupilotTests/GallerySnapshotTests -only-testing:BaupilotTests/ScreenSnapshotTests` | Exit 65: 70 Tests, 68 rot (nur `ScreenSnapshotTests`), Gallery grün |
| `scripts/diff-report --all --platform ios --baseline build/m8/ios/baseline/summary.json --unstable build/m8/ios/baseline/unstable.json` | **Exit 0**: `ios: 0 grün, 68 rot, 0 fehlt`; Pixelwerte unverändert gegen die Baseline Stand 30.11.2026 (Nachprüfung): Baseline-Dateien fehlen, der Befehl endet mit Exit 2; ohne Baseline `ios: 0 grün, 68 rot, 0 fehlt`, „unverändert gegen die Baseline“ nicht reproduzierbar; siehe `docs/m8-ios-nachpruefung.md`. |
| `xcodebuild test … -only-testing:BaupilotUITests/<Klasse>` je Klasse | alle 11 Klassen grün (99 Tests), siehe „Testzahlen“; `PlaceholderUITests` 31/31 nach D-I3 und D-I4; `AccessibilityAuditUITests` (inklusive Veraltet-Prüfung der Allowlist) und `LargeTextUITests` grün, wenn sie allein laufen Stand 30.11.2026 (Nachprüfung): gemessen 100 Tests, 0 Fehler in 11 Klassen (`InspectionFlowUITests` 10), `AccessibilityAuditUITests` und `LargeTextUITests` einzeln grün; siehe `docs/m8-ios-nachpruefung.md`. |
| `xcodebuild build … -configuration Release -destination 'generic/platform=iOS Simulator'` | `BUILD SUCCEEDED` |
| `strings …/Baupilot.app/Baupilot \| grep -cE 'BaupilotScreen\|BaupilotProbe\|BaupilotStore'` | 0 (I7) |
| `(cd backend/appwrite && node --test test/)` | 28 Tests, 28 grün |
| `(cd scripts && node --test test/)` | 144 Tests, 144 grün Stand 30.11.2026 (Nachprüfung): gemessen 147 Tests, 147 grün; siehe `docs/m8-ios-nachpruefung.md`. |
| `scripts/lint-hex` | Exit 0 („sauber“) |
| `scripts/gen-icons --check` | Exit 0 |
| `scripts/design-freeze --check` | Exit 0 (276 Dateien) |
| `git diff --stat b09a571 -- android design fixtures scripts` | leer (I9) Stand 30.11.2026 (Nachprüfung): leer bis `8b90c5f`, an HEAD 72 Dateien (`37e43f0`, `16b765a`); siehe `docs/m8-ios-nachpruefung.md`. |
| `git diff --quiet b09a571 -- ios/BaupilotUITests/PlaceholderUITests.swift scripts/link-coverage.json` | Exit 0 (I2) |
| `git diff b09a571 --stat -- ios/BaupilotUITests` | 6 Dateien, 125 Einfügungen, 0 Löschungen: je eine Zeile `app.launchArguments += ["-BaupilotStore", "memory"]` in `AppNavigationUITests`, `EarlyTradesUITests`, `InspectionFlowUITests`, `LaterTradesUITests`, `TradeFlowUITests`, dazu die neue Datei `M8ActionsUITests.swift` (120 Zeilen) (I12) Stand 30.11.2026 (Nachprüfung): an `8b90c5f` 7 Dateien, 126 Einfügungen, 1 Löschung (siebte Datei `AccessibilityAuditUITests.swift`: `[]` → `["-BaupilotStore", "memory"]`), an HEAD 7 Dateien, 144 Einfügungen, 1 Löschung; siehe `docs/m8-ios-nachpruefung.md`. |

Invarianten (Plan §9), am Endstand geprüft:

- **I1:** `MockRepository.swift` und `AppData.swift` stehen nicht im Diff gegen `b09a571`; `AppContent(navigation:data:)` und `AppShell(navigation:data:)` haben dieselben Initialisierer (`AppContent` ist ein Memberwise-`init` mit `navigation` und `data`, `AppShell.init(navigation:data:)`); die unveränderten `ScreenSnapshotTests` kompilieren.
- **I2, I9, I12:** siehe die Befehle oben.
- **I7:** Release-Zählung 0.
- **I8:** `BackendConfigTests.testNoOtherAppwriteHost` grün.
- **I13:** `RowCodecTests` (8) und `AppwriteGatewayTests` (23) grün.

### Abnahme (Plan §7)

| Kriterium | Stand | Beleg |
|---|---|---|
| A1 Snapshots bleiben auf dem Stand der Baseline | erfüllt: Gate Exit 0, 68 rot unverändert, Gallery und Golden grün; `ScreenSnapshotTests` laufen weiter gegen `MockRepository` | `diff-report`, Unit-Log, `LocalRepositoryTests.testSeededSnapshotEqualsFixture` grün Stand 30.11.2026 (Nachprüfung): Baseline-Gate nicht reproduzierbar (Dateien fehlen), ohne Baseline `ios: 0 grün, 68 rot, 0 fehlt`, Gallery 2 grün; sechs Gallery-Goldens wurden danach neu aufgenommen (`16b765a`); siehe `docs/m8-ios-nachpruefung.md`. |
| A2 Flugmodus-Test | **nicht auf einem Gerät ausgeführt** (Operator-Schritt 5); im Test belegt durch `OfflineSyncTests.testOfflineCaptureSyncsAfterReconnect` und `SyncSchedulerTests` (`drainsWhenPathBecomesSatisfied`), beide grün | Unit-Log Stand 30.11.2026 (Nachprüfung): der Test heißt `testDrainsWhenPathBecomesSatisfied` (`SyncSchedulerTests.swift:90`); siehe `docs/m8-ios-nachpruefung.md`. |
| A3a Frankfurt | erfüllt in Code und Konfiguration: `BackendConfigTests.testEndpointIsFrankfurt`, `.testNoOtherAppwriteHost`, `FileStoreTests` (Ausschluss vom Backup) und `config.test.mjs` grün; das Projekt in Frankfurt anzulegen ist Operator-Schritt 1 | Unit-Log, Node-Lauf |
| A3b Löschen entfernt alle Dateien | lokal und im Funktionstest erfüllt (`CaptureRepositoryTests`, `SyncEngineTests`, `cleanup.test.mjs` grün); **Ende-zu-Ende nicht ausgeführt** (Operator-Schritt 6) | Unit-Log, Node-Lauf |
| T1 SwiftData mit Fixture-Modellen | erfüllt | `LocalRepositoryTests` (24) |
| T2 Sync-Queue, Zusammenführung je Feld | erfüllt | `FieldMergeTests` (15), `SyncEngineTests` (32) |
| T3 Anmeldung über Appwrite (E-Mail, Apple) | im Test belegt; Apple-Provider und echter Server: Operator | `AppwriteAuthTests` (15), `RootActionsTests`, `M8ActionsUITests` |
| T4 Kamera und Fotos je Schritt; PDF-Import mit Gewerk | im Test belegt (die Kamera selbst nur über die Probe-Quelle, der Simulator hat keine) | `CaptureRepositoryTests`, `RootActionsTests`, `M8ActionsUITests` |
| T5 APNs-Empfang | im Test belegt; Zustellung an ein Gerät: Operator-Schritt 7 | `PushRegistrarTests` (8), `ReminderPayloadTests` (7), neuer Test in `reminders.test.mjs` |
| T6 Protokoll-PDF mit Unterschrift, Zeitstempel, Hash | erfüllt | `ProtocolPDFTests` (11), `ProtocolExporterTests` (8), `CaptureRepositoryTests` (`testSignOff…`), `M8ActionsUITests` |
| Platzhalter-Regel (`placeholder-wiring`) | erfüllt: unverändertes `PlaceholderUITests` grün, dazu `M8ActionsUITests` | UI-Läufe |

### Abweichungen vom Plan

- D-I1: gespeicherte Eigenschaft `tombstone` statt `deleted` in `RecordEntity` (p5-t1).
- D-I2: `LoginActionTests` mit `@MainActor` (Step 15).
- D-I3: `NoAppActions.logInWithApple()` liefert `false` (Step 15).
- D-I4: Abmelden ist unter `NoAppActions` inert (Step 15).
- D6: bewusste Abweichung von `CLAUDE.md`; vom Nutzer in diesem Lauf bestätigt.
