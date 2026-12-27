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
- Android (Paparazzi) bleibt unverändert gegen `design/reference/android`.

## Gemessene Abweichung Golden ↔ Vorlage (%, hell / dunkel)

| Screen | hell | dunkel |
|---|---|---|
| AbnElemente | 0.55 | 0.46 |
| AbnGewerke | 1.26 | 1.16 |
| AbnMaengel | 1.25 | 1.12 |
| AbnMangel | 0.57 | 0.53 |
| AbnPruefung | 0.67 | 0.61 |
| DokViewer | 0.48 | 0.44 |
| Dokumente | 1.06 | 1.01 |
| ElRauchmelder | 0.86 | 0.76 |
| ElRaum | 0.73 | 0.67 |
| ElUebersicht | 0.46 | 0.41 |
| ElVerteiler | 0.99 | 0.88 |
| Erd | 0.70 | 0.64 |
| EsBelegreife | 0.96 | 0.86 |
| EsEbenheit | 0.35 | 0.32 |
| EsUebersicht | 0.54 | 0.49 |
| FlBad | 0.99 | 0.89 |
| FlUebersicht | 0.47 | 0.42 |
| Gewerk | 0.64 | 0.59 |
| Home | 1.03 | 0.94 |
| Login | 0.46 | 0.45 |
| MaRaum | 0.71 | 0.66 |
| MaUebersicht | 0.34 | 0.31 |
| Mitteilungen | 0.71 | 0.63 |
| Profil | 1.24 | 1.08 |
| Rohbau | 0.67 | 0.61 |
| RohbauMasse | 0.70 | 0.61 |
| SanBad | 1.05 | 0.93 |
| SanDruck | 0.74 | 0.67 |
| SanGefaelle | 0.79 | 0.68 |
| SanUebersicht | 0.56 | 0.51 |
| Vergleich | 0.60 | 0.55 |
| Zimmerer | 0.60 | 0.55 |
| Zeitplan | 1.10 | 1.05 |

Höchster Wert: AbnGewerke hell 1,26 %. Home, Zeitplan, Profil, Dokumente, AbnGewerke und AbnMaengel seit docs/ux-review-2-navigation.md mit dem neuen Kopf der Tab-Wurzeln bzw. als Profil-Sheet (Seite-an-Seite: docs/ux-review-2/navigation/golden-ios/). Die M10/UX-Goldens desselben Reviews (Prüfung in `M10SnapshotTests`, hell / dunkel): ProjektWechseln 1,52 / 1,44 % (angenommen bis 2,0 %, nicht erhöht; Zeilen des Sheets mit Chromes Zeilenbox 19,36, vorher 2,11 / 1,95 %), Kosten 1,25 / 1,18, ZeitplanBalken 1,17 / 1,17, MailVorschau 1,26 / 1,34 %. Zeitplan seit docs/ux-review-zeitplan.md als Liste (vorher 1,49 / 1,48 % als Balken; die Balken sind jetzt Screen 68, siehe docs/ux-review-zeitplan/ios.md).
