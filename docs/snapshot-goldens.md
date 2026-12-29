# iOS: App-Goldens für die 33 Screens der Zeilen 1–34

Entscheidung des Nutzers vom 20.12.2026 (Projekt-Thread zu PR 96): Die iOS-Snapshot-Tests der 33 Screens aus
`ScreenSnapshotTests` vergleichen nicht mehr direkt gegen `design/reference/ios/*.png`, sondern wie M10 (M10-D5,
docs/m10-design.md) gegen ein Golden aus der App unter `ios/BaupilotTests/Snapshots/Goldens`.

## Warum
Seit Anfang Dezember 2026 war der iOS-Job auf `main` in jedem Lauf rot: 64 der 66 Tests lagen bei 96,6–98,5 %
Pixelübereinstimmung statt der geforderten 99,5 %. Ursache ist das Text-Rendering: Die Referenz-PNGs sind Browser-Renders
des Prototyps, CoreText zeichnet dieselben Glyphen mit anderen Kanten. Layout, Farben und Inhalte stimmen.

## Regeln (unverändert streng)
- Toleranz gegen das Golden: precision 0.995, perceptualPrecision 0.98 (nicht gelockert).
- `M10SnapshotTests.testEveryGoldenIsWithinOnePointFivePercentOfItsDesign` prüft jedes Golden gegen seine Vorlage
  (mittlere Kanalabweichung ≤ 1,5 %); die Liste kommt aus `ScreenSnapshotTests.names`.
- Neue Goldens: `TEST_RUNNER_BAUPILOT_RECORD_GOLDENS=1` auf dem CI-Gerät (iPhone 15, iOS 26.2), danach diese Prüfung
  und ein Seite-an-Seite-Bild für den Nutzer.
- Android (Paparazzi): Screens mit ersetzter Vorlage (Entscheidung des Nutzers vom 27.12.2026) laufen gegen App-Goldens
  in `android/app/src/test/goldens`, Prüfung in `M10DesignCheckTest`/`StateDesignCheckTest`; eigene Grenzen für sieben
  Bilder (28.12.2026) in docs/ux-review-2-farbe.md „App-Goldens Android“. Alle anderen Android-Screens bleiben gegen
  `design/reference/android`.

## Gemessene Abweichung Golden ↔ Vorlage (%, hell / dunkel)

| Screen | hell | dunkel |
|---|---|---|
| AbnElemente | 1.47 | 1.29 |
| AbnGewerke | 1.24 | 1.17 |
| AbnMaengel | 2.51 | 2.22 |
| AbnMangel | 2.67 | 2.42 |
| AbnPruefung | 1.30 | 1.22 |
| DokViewer | 0.45 | 1.20 |
| Dokumente | 1.02 | 1.00 |
| ElRauchmelder | 2.16 | 1.80 |
| ElRaum | 1.12 | 1.03 |
| ElUebersicht | 2.27 | 2.03 |
| ElVerteiler | 1.21 | 1.11 |
| Erd | 0.70 | 0.64 |
| EsBelegreife | 1.97 | 1.79 |
| EsEbenheit | 1.16 | 1.03 |
| EsUebersicht | 1.89 | 1.67 |
| FlBad | 1.71 | 1.61 |
| FlUebersicht | 2.23 | 1.97 |
| Gewerk | 2.23 | 2.05 |
| Home | 1.53 | 1.42 |
| Login | 1.98 | 1.86 |
| MaRaum | 1.02 | 0.97 |
| MaUebersicht | 1.05 | 0.98 |
| Mitteilungen | 0.71 | 0.63 |
| Profil | 1.25 | 1.08 |
| Rohbau | 2.50 | 2.23 |
| RohbauMasse | 1.04 | 0.92 |
| SanBad | 2.72 | 2.37 |
| SanDruck | 1.34 | 1.22 |
| SanGefaelle | 1.12 | 0.99 |
| SanUebersicht | 3.14 | 2.84 |
| Vergleich | 1.37 | 1.28 |
| Zimmerer | 0.60 | 0.55 |
| Zeitplan | 1.04 | 0.97 |

Seit docs/ux-review-2-farbe.md (P2, Farbe) sind die Goldens aller Screens mit ersetzter Vorlage neu aufgenommen (Seite-an-Seite: docs/ux-review-2/farbe/golden-ios/). Dreizehn Screens der Zeilen 1–34 liegen über 1,5 %: AbnMaengel, AbnMangel, ElRauchmelder, ElUebersicht, EsBelegreife, EsUebersicht, FlBad, FlUebersicht, Gewerk, Login, Rohbau, SanBad, SanUebersicht (höchster Wert SanUebersicht hell 3,14 %). Die neuen Vorlagen sind mit einem anderen Renderer gezeichnet als die alten: Zeilen und Texte sitzen dort systematisch etwa 1 pt anders, die App liegt auf den alten Vorlagen. Details und Messwerte: „Präzisierungen iOS“ in docs/ux-review-2-farbe.md. Seit P3 (docs/ux-review-2-demo.md: Demo mit „Heute wichtig“, Abnahmen-Badge, Aktionen an allen Mangelkarten) sind Home, Zeitplan, ZeitplanBalken, Dokumente, AbnGewerke, AbnMaengel, Kosten und ProjektWechseln erneut aufgenommen (Seite-an-Seite: docs/ux-review-2/demo/golden-ios/). Seit P5 (docs/ux-review-2-erster-start.md) liegt Login bei 1,98 / 1,86 %. Seit P4 (docs/ux-review-2-felder.md) liegt Home bei 1,53 / 1,42 % (dritte Zeile „Abschlag fällig“) und damit ebenfalls über 1,5 %; der P4-Zustand BehobeneMaengel_Foto liegt bei 2,54 / 2,23 % (gegen docs/ux-review-2/felder/zustaende/, mit 1,5 % geprüft). Seit P6 (docs/ux-review-2-scannen.md) ist Ausgabe neu aufgenommen (1,19 / 1,11 %), neu sind DokQuelle (74) sowie die Zustände DokQuelle_Beleg und Ausgabe_Beleg; seit P7 (docs/ux-review-2-messschritte.md) Messschritt (75) und die Zustände Messschritt_Fehler und Messschritt_Tage, alle unter 1,5 %. Entscheidung des Nutzers vom 28.12.2026 („Per screen, these 24 only“): Diese 17 Bilder (die 13 aus P2, Home, Abschlag, BehobeneMaengel_Foto, Home_Beispiel) haben je eine eigene Grenze knapp über ihrem Messwert, der höhere Wert aus hell / dunkel auf die nächsten 0,05 % aufgerundet, höchstens 3,2 % (`M10SnapshotTests.ownLimits`; Liste mit Werten in docs/ux-review-2-farbe.md, „Eigene Grenzen“). Alle anderen Bilder behalten 1,5 %. Home, Zeitplan, Profil, Dokumente, AbnGewerke und AbnMaengel seit docs/ux-review-2-navigation.md mit dem neuen Kopf der Tab-Wurzeln bzw. als Profil-Sheet (Seite-an-Seite: docs/ux-review-2/navigation/golden-ios/). Die M10/UX-Goldens desselben Reviews (Prüfung in `M10SnapshotTests`, hell / dunkel): ProjektWechseln 1,51 / 1,45 % seit P3 (docs/ux-review-2-demo.md; angenommen bis 2,0 %, nicht erhöht; Zeilen des Sheets mit Chromes Zeilenbox 19,36, vorher 2,11 / 1,95 %), Kosten 1,24 / 1,16, ZeitplanBalken 1,13 / 1,15, MailVorschau 1,29 / 1,37 %. Zeitplan seit docs/ux-review-zeitplan.md als Liste (vorher 1,49 / 1,48 % als Balken; die Balken sind jetzt Screen 68, siehe docs/ux-review-zeitplan/ios.md).

MitgliedEinladen: Grenze seit 27.12.2026 1,9 % statt 1,8 % (Entscheidung des Nutzers F, docs/ux-review-2-demo.md DM-7), nur für diesen Screen, neben den Werten aus I-D1 (docs/m10-ios-offene-punkte.md). Die Toleranzen gegen die App-Goldens bleiben unverändert.
