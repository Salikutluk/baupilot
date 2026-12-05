# M10 · Design (gemeinsam iOS und Android)

Laufprotokoll zur Aufgabe „Design“ aus `docs/milestones/M10-android.md` und `M10-ios.md`. Stand: Entwürfe zur visuellen Freigabe durch den Nutzer; gebaut wird erst nach der Freigabe.

## Ergebnis

- 16 neue Screens je Plattform, `design/screens.md` Zeilen 35–50 (Milestone `M10`): Bauvorhaben anlegen, Bauvorhaben wechseln, Beteiligte einladen, Profil bearbeiten, Konto, Benachrichtigungen, Daten exportieren, Hilfe, Vorlagen, Behobene Mängel, Anleitung, Dokumente nach Gewerk, Gewerk-Menü, Termine bearbeiten, Firma hinzufügen, Leerzustand ohne Bauvorhaben.
- Je Screen `Ios<Name>.dc.html` und `And<Name>.dc.html` mit Dunkel-Hülle (`…Dark.dc.html`, `dark = true`), im Stil der bestehenden Prototypen; Farben nur aus `design/tokens.json` (core), im Objekt `t` jeder Datei.
- 64 Referenzbilder `design/reference/<ios|android>/<Name>_<light|dark>.png`, 1170 × 2532.

## Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| M10-D1 | Die Referenzbilder der Design-Canvas-Pipeline lassen sich im Repo nicht erzeugen (kein `support.js`). Neu: `scripts/render-prototype` expandiert die Vorlage selbst (`{{…}}`, `<sc-for>`, `<sc-if>`, `<dc-import>`), rendert mit Chromium (`chrome-headless-shell` aus dem Playwright-Cache) bei 390 × 844 @3x und lädt Inter bzw. Roboto aus den App-Projekten. | Gegenprobe an bestehenden Screens: `IosProfil`, `IosProfilDark`, `AndProfil`, `IosAbnMaengel` weichen um 2,6–4,5 % der Pixel ab (Kantenglättung und ≤ 1 px Zeilenhöhe), Layout und Texte gleich. |
| M10-D2 | `parseScreens` und `listPrototypes` liefern ohne Option weiter genau die 34 Canvas-Screens; die M10-Zeilen nur mit `includeNew`. `diff-report`, Snapshot- und Icon-Prüfungen bleiben bis zum Bau der Screens unverändert. | Die neuen Screens haben noch keine App-Seite. |
| M10-D3 | `scripts/design-v1.sha256` neu geschrieben: alle bisherigen Einträge unverändert außer `screens.md` (nur angehängte Zeilen und die Zahl im Kopf); neu sind die 64 Prototypen und 64 Referenzbilder. | „Bestehende Prototypen und Referenzen bleiben unverändert.“ |
| M10-D5 | Die Vorlagen-PNGs lassen sich mit keinem Browser so rendern, dass eine 1:1 gebaute Android-Seite unter 0,5 % bleibt: Browser setzen Glyphen etwa 2 Gerätepixel (≈ 0,7 pt) tiefer als das Design-Canvas und Android. Gemessen gegen die echten Paparazzi-Snapshots von Profil/Home/Gewerk: Canvas 0,13/0,22/0,13 %; Mac-Chrome 0,99/1,35/0,97 %; Linux-Chromium (Docker, Playwright 1.50.1) 1,22/1,50/1,20 %; Linux-WebKit 2,90/3,17 %; Mac-Chrome mit Layout in 1× und Skalierung 3× 0,89/1,08/0,74 %. Entscheidung des Nutzers (Option c): für die 16 M10-Screens vergleicht der Snapshot-Test gegen ein Golden aus der App (`GoldenSnapshotHandler`, `android/app/src/test/goldens`), Toleranz unverändert 0,5 %; ein Golden wird erst nach dokumentierter Prüfung gegen die Vorlage (≤ 1,5 %) und einem Seite-an-Seite-Bild für den Nutzer übernommen. Festgehalten in `CLAUDE.md`. | Keine Toleranz wird gelockert; die 68 bestehenden Screens bleiben unverändert. |
| M10-D4 | Einstellungen als vier Unterseiten (Konto, Benachrichtigungen, Daten exportieren, Hilfe); das Gewerk-Menü als Aktionsblatt (iOS) bzw. Überlaufmenü (Android) über dem Gewerk-Screen. | Aufgabe N4 bzw. N9. |

## Offene Punkte

- ~~**D-P1:** Visuelle Freigabe durch den Nutzer~~ – erteilt am 05.12.2026 („approved“).
- **D-P2:** Neue Icons (Haken, Schließen, Archiv u. a.) kommen beim Bau der Screens in `scripts/icons.json`.

## Nachtrag · Icons und Angleichung der Prototypen (06.12.2026)

| # | Entscheidung | Begründung |
|---|---|---|
| M10-D6 | Die M10-Prototypen nutzen, wo es ein Icon schon gibt, dessen Geometrie (Haken `M5 12l5 5l9-10`, Info, Plus, Lupe-Klein, Schließen `ic_x`, Uhr, Haus, iOS-Zurück wie in `IosGewerk`); neu in `scripts/icons.json`: `ic_archive`, `ic_book`, `ic_building`, `ic_mail`, `ic_padlock`, `ic_search_large`, `ic_shield`, `ic_tick`, `ic_trash` (Quellen: M10-Prototypen). Der Icon-Test liest jetzt auch die M10-Prototypen. Die 64 Vorlagen-PNGs neu gerendert; Abweichung zur freigegebenen Fassung höchstens 0,11 % (nur Icon-Kanten). `gen-icons` schreibt Android und iOS gemeinsam; die iOS-Dateien dieses Schritts sind reine Generatorausgabe. | Weniger doppelte Icons; kleine, umkehrbare Angleichung (vom Nutzer für solche Fälle freigegeben, 06.12.2026). |
