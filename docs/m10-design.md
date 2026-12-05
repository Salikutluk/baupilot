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
| M10-D4 | Einstellungen als vier Unterseiten (Konto, Benachrichtigungen, Daten exportieren, Hilfe); das Gewerk-Menü als Aktionsblatt (iOS) bzw. Überlaufmenü (Android) über dem Gewerk-Screen. | Aufgabe N4 bzw. N9. |

## Offene Punkte

- **D-P1:** Visuelle Freigabe durch den Nutzer steht aus.
- **D-P2:** Neue Icons (Haken, Schließen, Archiv u. a.) kommen beim Bau der Screens in `scripts/icons.json`.
