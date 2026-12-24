## Umsetzung iOS (Paket 1, Phase A)

Umgesetzt: UX-1, UX-2, UX-3, UX-7, UX-11, UX-30 … UX-34 ([Entscheidungen](../ux-review-fixes.md)). Die übrigen Punkte des Pakets (UX-4, UX-5, UX-8, UX-10, UX-12) folgen in Phase B.

| # | Entscheidung |
|---|---|
| UX-I1 | `BAUPILOT_APPLE_SIGNIN` steht in `Config/Backend.xcconfig` auf `NO` und kann in `Local.xcconfig` auf `YES` gesetzt werden; `project.yml` gibt es als `BaupilotAppleSignIn` ins Info.plist, `BackendConfig.appleSignIn` liest es (YES/TRUE/1), `LoginScreen.appleSignIn` blendet den Knopf danach ein. Die Prüfung 412 (`providerDisabled`) bleibt. „Konto erstellen“ (51) hatte auf iOS nie einen Apple-Knopf, dort ändert sich nichts. Im Prototyp `Main.dc.html` steht der Knopf in `<sc-if value="{{appleSignIn}}">` mit `appleSignIn = false` (Fixture-Text und `ic_apple` bleiben belegt). |
| UX-I2 | Hilfe: Fußzeile „Baupilot 1.0 (M10) · Prüfinhalte nach DIN und VOB/C“, Anleitung: Hinweis „Prüfinhalte nach gängiger Praxis entworfen“ (der Hinweis selbst bleibt). Die Adresse ist `M10Copy.supportEmail` = „hilfe@mybaupilot.app“ (Bestätigung durch den Nutzer offen, siehe UX-2). `BackendConfigTests.testNoOtherAppwriteHost` zählt E-Mail-Adressen nicht als Host. |
| UX-I3 | „Als behoben markieren“ passt nicht neben „Frist …“: Die beiden Knöpfe stehen in einer eigenen Zeile rechtsbündig unter der Frist (Prototyp: `flex-wrap`, `row-gap: 8px`, `margin-left: auto`). Die Galerie-Seite behält „Behoben?“ als Beispieltext der Komponente. |
| UX-I4 | Übersicht: `HomeAction.openDocuments(category:)` setzt den Filter der Dokumente auf die Kategorie der Kachel (`DocumentsModel.filterIndex(category:)`, gleiche Zuordnung wie die Filterchips „Angebote 7“ …) und wechselt in den Tab; unbekannte Kategorie → „Alle“. |
| UX-I5 | Gewerk: „Angebot hinzufügen“ ist die letzte Zeile der Angebotskarte (38er `aSoft`-Kachel mit Plus, Text 15/600 `accent`), der „+“ in der Leiste entfällt, „Angebote vergleichen“ ist allein und volle Breite. Kennung `ph.Gewerk.add` und Aktion (Import als Angebot) bleiben. Die Zeile beginnt 3 pt höher als die CSS-Rechnung (10 statt 13 oben), weil die Zeilen darüber auf die Canvas-Vorlage abgestimmt sind und Chrome sie 3 pt höher zeichnet; so liegt sie in Gewerk und Plan anpassen (52) dort, wo der Render sie zeigt. |
| UX-I6 | Vorlagen Login (1) und Gewerk (5): `scripts/render-prototype` erzeugt die Canvas-Vorlagen der Zeilen 1–34 nicht pixelgleich (unveränderter Prototyp gegen alte Vorlage: Login 1,66 %, Gewerk 2,91 %, Mängel 1,16 %). Die neuen Vorlagen von Login und Gewerk sind deshalb oben die freigegebene Canvas-Vorlage und darunter der neue Render (Naht Login bei y = 660 pt im leeren Hintergrund, Gewerk bei y = 501 pt in der dritten Angebotszeile; deren runde Ecken unten werden zur geraden Kante, weil die Zeile nicht mehr die letzte ist). Mängel (15), Konto, Hilfe, Anleitung, Haus-Fragen, Gewerk-Menü und Plan anpassen sind reine Renders. Bitte prüfen (offene Frage). |
| UX-I7 | Haus-Fragen: Frage 2 „Vergeben Sie die Erdarbeiten an eine eigene Firma?“ mit „Ja, eigene Firma“ / „Nein, macht die Rohbaufirma mit“ / „Weiß ich noch nicht“; der Untertext ist wie auf Android nur noch „Zum Beispiel Mutterboden abtragen oder Aushub für Bodenplatte und Leitungen.“ (die Antwort „Nein, macht die Rohbaufirma mit“ sagt den Rest). Frage 1: „Keine Kellerabdichtung zu prüfen“ / „Kellerabdichtung bleibt vorerst in den Abnahmen“ – geprüft: `basement` „no“ blendet `shell/basementSealing` aus (HF-I7), „open“ nicht. Frage 5: „Ja / Vielleicht / Nein“; „Optional“ auf Screen 66 und im Zeitplan bleibt. |
| UX-I8 | Zähler: `HausAnswers.position(of:)` und `questions.count` („Frage 2 von 4“ für die Dachfrage nach „Ja, mit Keller“). Wechselt die Antwort auf Frage 1, ändert sich N sofort. |
| UX-I9 | Antwortkarten: je Karte `surface`, Radius 12, 8 pt Abstand; die gewählte `aSoft` mit 2-pt-Rand `accent` (vorhandene Tokens, kein neues). Der Rand ist im Prototyp immer da (transparent), damit nichts springt; die App rückt den Inhalt entsprechend 14/18 ein. „Weiter“ ohne Antwort bleibt 40 % Deckkraft (HF-I3). |
| UX-I10 | „Zeitplan ansehen“ und „Zeitplan übernehmen“ zeigen während der Arbeit einen `ProgressView` statt des Texts (gleiche Größe), sind gesperrt, „Zurück“ auf Screen 66 wartet. Scheitert es, erscheint ein Alert „Der Zeitplan konnte nicht erstellt werden.“ bzw. „Der Zeitplan konnte nicht übernommen werden.“ mit „Erneut versuchen“ und „Abbrechen“; `RootActions.applyHausPlan` setzt dafür kein `saveFailed` mehr. |
| UX-I11 | Frage 1: links „Später“ ohne Pfeil (`BackBar(chevron: false)`, Text bündig am Rand), gleiche Wirkung wie bisher „Zurück“ (Übersicht ohne Schreiben); ab Frage 2 „Zurück“ mit Pfeil. |
| UX-I12 | Sie-Form: außer dem Kamera-Hinweis gibt es keine Du-Texte in der iOS-App (Suche nach du/dein/kannst/hast … in `ios/Baupilot`). |

### Golden-Abweichungen iOS (iPhone 15, iOS 26.2, Grenze 1,5 %)

| Screen | hell | dunkel | Bild |
|---|---|---|---|
| Login (1) | 0,50 % | 0,48 % | [Login_ios.png](Login_ios.png) |
| Gewerk (5) | 0,74 % | 0,67 % | [Gewerk_ios.png](Gewerk_ios.png) |
| Offene Mängel (15) | 1,48 % | 1,32 % | [AbnMaengel_ios.png](AbnMaengel_ios.png) |
| Konto (39) | 0,40 % | 0,36 % | [Konto_ios.png](Konto_ios.png) |
| Hilfe (42) | 0,60 % | 0,56 % | [Hilfe_ios.png](Hilfe_ios.png) |
| Anleitung (45) | 2,91 % | 2,65 % | [Anleitung_ios.png](Anleitung_ios.png) (angenommene Grenze 3,0 %, I-D1) |
| Plan anpassen (52) | 1,12 % | 1,18 % | [PlanAnpassen_ios.png](PlanAnpassen_ios.png) |
| Fragen zum Bauvorhaben (65) | 1,25 % | 1,17 % | [HausFragen_ios.png](HausFragen_ios.png) |

Bilder: App hell, Vorlage hell, App dunkel, Vorlage dunkel. Gewerk-Menü (47): Vorlage neu gerendert (Gewerk darunter), Golden byte-gleich, 1,06 % / 0,97 %.

### Tests iOS

- `BackendConfigTests.testAppleSignInFlag`, `LoginActionTests.testAppleSignInIsOffByDefault`; UI: `M8ActionsUITests.testAppleLoginHiddenAndDemoEntersHome` (kein Apple-Knopf, E-Mail-Anmeldung führt in die Übersicht), `PlaceholderUITests` ohne `ph.Login.apple`.
- `AppDataTests.testHomeDocumentTilesPickTheirFilter`; UI: `LinkCoverageUITests.testHomeDocumentTilesOpenDocuments` prüft den gewählten Filterchip je Kachel.
- `HausFragenTests.testTheCounterCountsTheQuestionsAsked`, `testTheTexts`.
- Geänderte Erwartungen: `MockRepositoryTests` („Konto erstellen“), `AppDataTests` („Als behoben markieren“).
- Snapshots (Goldens) hell/dunkel neu für Login, Gewerk, AbnMaengel, Konto, Hilfe, Anleitung, PlanAnpassen, HausFragen; M10-Designprüfung grün.
