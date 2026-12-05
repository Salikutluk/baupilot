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
