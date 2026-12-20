# Baupilot – Regeln für Claude Code

Plan: docs/implementierungsplan.md (Übersicht) und docs/milestones/M0.md … M8.md (Aufgaben, Screens, Pflicht-Texte, Abnahmekriterien).

## Spezifikation
- Quelle der Wahrheit = design/prototype/*.dc.html. Maße aus den Inline-Styles, Inhalte aus renderVals().
- Theme-Werte stehen im Objekt `t` jeder Datei (hell = zweiter Zweig, dunkel = erster Zweig von `d ? {…} : {…}`).
- Dunkel-Varianten (*Dark.dc.html) sind nur Hüllen um denselben Screen mit dark = true.
- Werte 1:1 übernehmen: px → pt (iOS) bzw. dp (Android). Nicht runden, nicht „verbessern“.
- Farben nur über generierte Tokens aus design/tokens.json (core + perScreen). Keine Hex-Werte in Screens.
- Texte wörtlich aus dem Prototyp, inkl. Sonderzeichen (·, –, ≥, €, Δ).
- Daten nur aus fixtures/baupilot.json über MockRepository (bis M7).

## Fertig heißt
- Snapshot-Tests hell + dunkel gegen design/reference/<ios|android>/<Name>_<light|dark>.png sind grün
  (iOS: precision 0.995, perceptualPrecision 0.98 · Android/Paparazzi: maxPercentDifference 0.5).
- Toleranzen nie lockern. Bei Abweichung: scripts/diff-report, Ursache beheben, erneut testen.
- Ausnahme M10 (nur die 16 neuen Screens, design/screens.md Zeilen 35–50; Entscheidung des Nutzers vom 06.12.2026): Die PNGs unter design/reference/ sind die freigegebene Vorlage. Der Snapshot-Test vergleicht gegen ein Golden aus der fertigen App (android/app/src/test/goldens bzw. das iOS-Gegenstück), mit denselben Toleranzen. Ein Golden kommt nur ins Repo nach dokumentierter Prüfung gegen die Vorlage (höchstens 1,5 % Abweichung) und einem Seite-an-Seite-Bild für den Nutzer. Quelle: docs/m10-design.md (M10-D5). Die 68 bestehenden Screens bleiben unverändert.
- Ausnahme iOS-Screens der Zeilen 1–34 (Entscheidung des Nutzers vom 20.12.2026): wie M10 gegen App-Goldens
  (ios/BaupilotTests/Snapshots/Goldens), gleiche Toleranzen, jedes Golden ≤ 1,5 % gegen seine Vorlage. Quelle: docs/snapshot-goldens.md.
- Touch-Ziele ≥ 44 pt (iOS) / ≥ 48 dp (Android); Accessibility-Labels aus aria-label.
- Platzhalter-Links (href="#") bleiben sichtbar, ohne Aktion.
- Ausnahme M8 (Android D24, iOS D6) und M9: die dort gelisteten bzw. in M9 verdrahteten Platzhalter handeln nur über `RootActions`; mit `AppActions.None` / `NoAppActions` (Snapshots, Galerie, Demo, Platzhalter-Tests) bleiben sie ohne Aktion. Quelle: `docs/m8-abschluss-offene-punkte.md`, `docs/milestones/M9-android.md`, `docs/milestones/M9-ios.md`.

## Arbeitsweise
- Ein Screen = ein Branch + PR. Reihenfolge laut design/screens.md und Milestone.
- Fehlt eine Komponente: zuerst im Design-System anlegen, mit Galerie-Snapshot.
- Plattformen: iOS 17+ (SwiftUI), Android 8+ / API 26 (Jetpack Compose, Material 3).
- Schriften: Inter (iOS) und Roboto (Android) als TTF einbetten, auch im Testpfad.
