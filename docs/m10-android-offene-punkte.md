# M10 · Android · Offene Punkte

Laufprotokoll zu `docs/milestones/M10-android.md`. Design, Vorlagen-PNGs und die Snapshot-Regel für die neuen Screens: `docs/m10-design.md` (M10-D1 bis D6). Kleine, umkehrbare Entscheidungen trifft Claude selbst und hält sie hier fest (Nutzer, 06.12.2026); kritische warten auf den Nutzer.

## PR · N4 Profil-Bereich

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M10A-D1 | Neue Routen `AppRoute.ProfileEdit` und `AppRoute.Settings(page)` (`SettingsPage`: Konto, Benachrichtigungen, Daten exportieren, Hilfe), gespeichert als `profile/edit` bzw. `settings:<Page>`. | Wie die übrigen Routen; wiederherstellbar. |
| M10A-D2 | Einstiege nach dem Vorschlag, den der Nutzer bestätigt hat („keep the proposal“, 06.12.2026): „Bearbeiten“ (`ph.Profil.card`) → Profil bearbeiten; dessen Hinweis „Die E-Mail-Adresse ändern Sie unter Konto.“ → Konto (48 dp Tippfläche, Text an der Stelle des Prototyps). | Keine Änderung an bestehenden Screens. |
| M10A-D3 | Profil bearbeiten: Vor- und Nachname aus dem Profilnamen geteilt, Telefon aus `ScreenCopy` (Prototyp-Text), E-Mail schreibgeschützt in `muted` (`BaupilotOutlinedTextField.textColor`, neu, Vorgabe `text`). „Sichern“ und „Foto ändern“ sind noch ohne Wirkung. `AvatarSize.S96` neu. | Das Fixture hat keine Profildaten außer Name und E-Mail. |
| M10A-D4 | Die vier Einstellungsseiten als ein Composable `SettingsScreen(page)`; Texte wörtlich aus den Prototypen in `ScreenCopy.Einstellungen`. Schalter auf Benachrichtigungen sind lokaler Zustand. | Gleicher Aufbau; ein Ort für Abstände. |
| M10A-D5 | Goldens (M10-D5) gegen die Vorlage: Profil bearbeiten 0,62/0,60 %, Konto 0,59/0,58 %, Benachrichtigungen 1,25/1,24 %, Daten exportieren 1,31/1,30 %, Hilfe 0,54/0,53 % (hell/dunkel; Grenze 1,5 %; `M10DesignCheckTest`). Rest bei Benachrichtigungen: der Zeilenumbruch „Android-|Einstellungen“ fällt in Compose eine Silbe früher. | Dokumentierte Prüfung nach M10-D5. |
| M10A-D6 | Die Galerie-Goldens `GalleryIcons_*` neu aufgenommen: die Icon-Seite zeigt die 9 neuen Icons (M10-D6). | Design-System zuerst, mit Galerie-Snapshot. |

### Offene Punkte

- **A-P1:** Android-Profil hat keinen Einstieg zu Benachrichtigungen und Daten exportieren; der Vorschlag nannte die Kopfleiste von Mitteilungen, die würde aber den freigegebenen Mitteilungen-Screen ändern. Bis zur Entscheidung des Nutzers sind beide Seiten nur über ihre Route erreichbar (Snapshot, Tests). Hilfe folgt mit der Anleitung (N7).
- **A-P2:** „Sichern“, „Foto ändern“, Passwort ändern, Konto löschen und der ZIP-Export (N4) sind noch ohne Wirkung; sie folgen mit dem Backend-Schritt (Profil-Prefs, Datenexport).
- **A-P3:** „Design“ im Profil soll eine Systemauswahl Hell/Dunkel/System öffnen (Vorschlag); folgt in diesem Bereich.

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` (auf main nach #39) | `BUILD SUCCESSFUL in 25m 54s`: 1065 Tests, 0 Fehler; Release-Kompilierung erfolgreich |
| Neue Tests | `M10LightSnapshotTest`/`M10DarkSnapshotTest` (je 5 Screens gegen Goldens), `M10DesignCheckTest` (≤ 1,5 % gegen die Vorlage), `M10ProfileUiTest` (2), `ScreenCatalogTest.m10NamesAreScreensMdRows`; `TouchTargetTest` und `AccessibilityAuditTest` laufen auch über die M10-Screens |
| `cd scripts && node --test test/` | 151/151 |
| iOS `GallerySnapshotTests` (Icon-Seite neu aufgenommen, Icons-Schritt) | `TEST SUCCEEDED` |
| Seite-an-Seite-Bilder für den Nutzer | https://claude.ai/artifact/YN8rdeX2xuPGAYuvWjv8iA |

## PR · N3/S4 Projekte und Leerzustand (Oberfläche)

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M10A-D7 | Neue Routen `Projects`, `ProjectNew`, `Invite`, `NoProject` (`projects`, `project/new`, `project/invite`, `empty`). Profil-Zeile 0 (Bauvorhaben) → Bauvorhaben wechseln, Zeile 1 (Beteiligte) → Beteiligte einladen; „Neues Bauvorhaben anlegen“ und „Bauvorhaben anlegen“ (Leerzustand) → Bauvorhaben anlegen; „Abmelden“ im Leerzustand meldet ab wie Profil. | Vorschlag des Nutzers (06.12.2026). |
| M10A-D8 | Inhalte der Projekt-Screens (Projektliste, Einladung, Beteiligte) vorerst wörtlich aus den Prototypen (`ScreenCopy.Projekte`). „Anlegen“, „Senden“ und „Annehmen“ sind noch ohne Wirkung. | Projekte anlegen und einladen brauchen S1 (Team je Projekt, `rowSecurity`) – eine Sicherheits- und Schemaänderung, die auf den Nutzer wartet. |
| M10A-D9 | Der Leerzustand ist eine eigene Route; die App zeigt ihn noch nicht von selbst, wenn kein Projekt da ist. | Braucht die Projektliste aus S1; bis dahin hat jede Installation das Fixture-Projekt. |
| M10A-D10 | Design-System: `ListItemHeight.H40` und `BaupilotListItem.subtitleLineHeight` (Vorgabe ungesetzt) für die M10-Zeilen (Inhalt 40 plus Innenabstand 8, Untertitel mit `line-height: 1.35`); `FilterChip` mit `checkIcon`, `checkSize`, `checkPadding` (Vorgaben wie bisher). Bestehende Screens und Galerie bleiben unverändert (Galerie-Snapshots grün). | Abstände 1:1 aus den M10-Prototypen. |
| M10A-D11 | Goldens gegen die Vorlage (hell/dunkel): Bauvorhaben anlegen 1,00/0,94 %, wechseln 1,09/1,06 %, Beteiligte einladen 1,04/1,02 %, Leerzustand 0,43/0,41 %. Mit D10 neu aufgenommen: Konto 0,53/0,53 %, Benachrichtigungen 1,18/1,18 %, Daten exportieren 1,25/1,26 %, Hilfe 0,55/0,54 %, Profil bearbeiten unverändert. | Dokumentierte Prüfung nach M10-D5. |

### Offene Punkte

- **A-P4 (S1):** Projekt-Isolation, Projekt anlegen und Einladung per E-Mail brauchen das Backend-Paket S1 (Teams je Projekt, Zeilenrechte, Migration). Vom Nutzer am 06.12.2026 freigegeben („S1 yes wire it up“); kommt als eigener PR.

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | `BUILD SUCCESSFUL in 18m 59s`: 1087 Tests, 0 Fehler; Release-Kompilierung erfolgreich |
| `cd scripts && node --test test/` | 151/151 |
| Neue Tests | `M10ProjectsUiTest` (2), M10-Snapshots und Designprüfung für die 4 Screens |

## PR · N5–N9 Vorlagen, Behobene Mängel, Anleitung, Nach Gewerk, Gewerk-Menü

### Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M10A-D12 | Neue Routen `Templates`, `ResolvedDefects`, `Guide(trade)`, `DocumentsByTrade`, `TradeMenu(trade)`, `TradeDates(trade)`, `TradeFirm(trade)`. Einstiege an bestehenden Steuerelementen ohne sichtbare Änderung: „Vorlagen“ (Gewerke- und Mängel-Ansicht), „Behobene Mängel“, das Hilfe-Icon in Fenster – Elemente, „Nach Gewerk“ in Dokumente, „…“ im Gewerk. | N5–N9 des Plans. |
| M10A-D13 | Das Gewerk-Menü ist eine eigene Route über dem Gewerk-Screen (Scrim, Menü rechts oben); eine Wahl ersetzt das Menü durch die Form, „Zurück“ führt aufs Gewerk. „Gewerk löschen“ ist noch ohne Wirkung (Systembestätigung folgt mit dem Schreiben, A-P6). | Einfach zu testen und wiederherzustellen. |
| M10A-D14 | Inhalte vorerst aus den Prototypen (`ScreenCopy.M10Lists`). Die Vorlagen-Suche filtert lokal. Die Anleitung zeigt den Hinweis „fachlich geprüft am …“; die Prüfinhalte N1 folgen und brauchen die fachliche Prüfung des Nutzers. | Q1/Q7 des Plans. |
| M10A-D15 | Neues Token `scrim` (Android `#00000052`, iOS `#00000066`) in `scripts/tokens-supplement.json`, Quelle die Gewerk-Menü-Prototypen. | Keine Farbwerte in Screens (`lint-hex`). |
| M10A-D16 | `BaupilotListItem` mit `subtitleLineHeight` zeichnet den Untertitel 1 dp tiefer (ohne Layoutänderung): so sitzt er wie in den Chrome-Vorlagen (gemessen an Konto, Anleitung, Vorlagen). Danach alle 16 Goldens neu: 0,41–1,38 % gegen die Vorlage (Vorlagen 1,38 %, Daten exportieren 1,12 %, Benachrichtigungen 1,02 %, übrige ≤ 1,0 %). | M10-D5, Grenze 1,5 %. |

### Offene Punkte

- **A-P5:** Dokumente-Hinweiskarte → Rechnungen (N8, zweiter Teil) und „Alle n“ in Nach Gewerk sind noch ohne Ziel.
- **A-P6:** Schreiben fehlt noch: Vorlagen anlegen/einsetzen (Tabelle `templates`, Backend), Termine und Firma sichern, Gewerk löschen mit Systembestätigung, Behobene Mängel aus den echten Datensätzen (W4).

### Verifikation

| Befehl | Ergebnis |
|---|---|
| `(cd android && ./gradlew --offline --continue :app:testDebugUnitTest :app:compileReleaseKotlin)` | `BUILD SUCCESSFUL in 21m` (nach #41 neu auf main): 1127 Tests, 0 Fehler; Release-Kompilierung erfolgreich |
| `cd scripts && node --test test/` | 151/151 |
| iOS `TokensTests`, `GallerySnapshotTests`, `DebugScreensTests` (gemeinsames Token `scrim`) | `TEST SUCCEEDED` |
| Neue Tests | `M10ListsUiTest` (5); M10-Snapshots, Designprüfung, Touch- und Barrierefreiheits-Audit jetzt über alle 16 Screens |
