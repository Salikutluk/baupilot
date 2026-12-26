# UX-Review, Paket 1: kleine Korrekturen ohne neues Design

Wunsch des Nutzers (24.12.2026, Projekt-Thread zum UI/UX-Review): „Implement your findings.“ Umgesetzt wird Paket 1 der Änderungsliste des Reviews (Punkte 1–8, 10–12, 30–34). Nicht in diesem Paket: Punkt 9 (dunklere Feldränder / Aus-Schalter, Token-Änderung an allen Goldens) und die Punkte 13–29, 35–41.

Geänderte Screens bekommen neue Prototypen und Referenzbilder; für die Screens der Zeilen 1–34 (Android direkt gegen die Referenz, iOS über App-Goldens) und die M10-Screens gelten die bestehenden Regeln (CLAUDE.md, docs/m10-design.md M10-D5, docs/snapshot-goldens.md) unverändert. Die Liste der geänderten Referenzen steht in den PR-Beschreibungen.

## Entscheidungen

| # | Punkt | Entscheidung |
|---|---|---|
| UX-1 | 1 | „Mit Apple anmelden“ (iOS) und „Mit Google anmelden“ (Android) auf Login und „Konto erstellen“ erscheinen nur, wenn der Anbieter per Build-Konfiguration eingeschaltet ist (iOS `BAUPILOT_APPLE_SIGNIN`, Android `baupilot.googleSignIn`, Standard aus). Die bestehende Serverprüfung (412 = Anbieter aus) bleibt als zweite Sicherung. Profil → Konto: die feste Zeile „Mit Apple anmelden · Verbunden“ entfällt (die App kennt den Zustand nicht). Android: die Prüfung `providerDisabled` läuft nicht auf dem Main-Thread. |
| UX-2 | 2 | „fachlich geprüft am …“ entfällt (Hilfe, Anleitung). Kontaktadresse „hilfe@mybaupilot.app“ als eine Konstante je Plattform (Wahl des Nutzers auf der Entscheidungskarte, 25.12.2026 08:59 Berlin: bleibt auf der Domain von App und Einladungslinks). |
| UX-3 | 3 | Login: Link „Bauvorhaben anlegen“ (iOS) / „Neues Bauvorhaben anlegen“ (Android) → „Konto erstellen“. Mängel: „Behoben?“ → „Als behoben markieren“. Kamera-Hinweis in der Sie-Form: „Kein Zugriff auf die Kamera. Sie können ihn in den Einstellungen erlauben.“ |
| UX-4 | 4 | iOS: Erfolgsmeldungen (gespeichert, gesendet, „Als optional markiert.“, „Fest eingeplant.“ …) sind ein Hinweis am unteren Rand, der nach rund 3 s verschwindet und VoiceOver angesagt wird; Fehler und Meldungen, die man lesen muss, bleiben Alerts mit „OK“. |
| UX-5 | 5 | Datumsfelder behalten ihr Aussehen (Wert TT.MM.JJJJ), ein Tipp öffnet die Datumsauswahl des Systems; Tippen von Hand entfällt. Baubeginn in „Bauvorhaben anlegen“: Monat und Jahr, gespeichert wie bisher als „Mai 2027“. Ein bestehender, nicht lesbarer Baubeginn bleibt, wie er ist, und gibt wie bisher keine Achsenbeschriftung. |
| UX-6 | 6 | Android: Übersicht „Alle“ öffnet dieselbe Liste wie auf iOS; „+ Dokument“ öffnet den Dokumentimport wie auf iOS; Gewerk-Tabs Termine/Notizen: verdrahtet, wenn es Inhalt gibt, sonst entfernt (Ergebnis siehe Umsetzung). |
| UX-7 | 7 | Übersicht: die vier Dokument-Kacheln öffnen die Dokumentliste mit der Kategorie der Kachel als Filter. |
| UX-8 | 8 | iOS Gewerk-Menü: „Gewerk löschen“ in Warnfarbe wie auf Android. Ausgabe und Abschlag löschen fragt nach: „Ausgabe löschen?“ / „Abschlag löschen?“ mit „Löschen“ und „Abbrechen“. |
| UX-10 | 10 | iOS Kosten: die Leiste unten hat einen deckenden Hintergrund. |
| UX-11 | 11 | Gewerk: die Schaltfläche für Angebote heißt sichtbar „Angebot hinzufügen“, gleiches Accessibility-Label. |
| UX-12 | 12 | Stepper der Messscreens: ein Tipp auf die Zahl öffnet die Eingabe (Zifferntastatur), der Wert wird auf den Bereich des Steppers begrenzt. |
| UX-30 | 30 | Haus-Fragen: Frage 2 „Vergeben Sie die Erdarbeiten an eine eigene Firma?“ mit „Ja, eigene Firma“ / „Nein, macht die Rohbaufirma mit“ / „Weiß ich noch nicht“ (Wirkung wie Ja / Nein / Weiß ich noch nicht). Frage 1: Hinweis unter „Nein, auf Bodenplatte“ „Keine Kellerabdichtung zu prüfen“, unter „Noch offen“ „Kellerabdichtung bleibt vorerst in den Abnahmen“ (entspricht `projects.basement` „no“ / „open“). Frage 5: Segment „Optional“ → „Vielleicht“. |
| UX-31 | 31 | Zähler: „Frage n von N“ zählt nur gestellte Fragen; N = 4 nach „Ja, mit Keller“, sonst 5. |
| UX-32 | 32 | Kein Leistentitel auf beiden Plattformen (Android „Ihr Bauvorhaben“ entfällt; „Fragen zum Bauvorhaben“ passt neben „Später“ und „Überspringen“ nicht in die Leiste, die Frage ist die Überschrift). iOS: Antworten als einzelne Karten, die gewählte getönt mit 2-pt-Rand wie Android. „Weiter“ ohne Antwort auf beiden Plattformen mit 40 % Deckkraft und ohne Aktion. |
| UX-33 | 33 | „Zeitplan ansehen“ und „Zeitplan übernehmen“ zeigen während der Arbeit einen Fortschritt und sind gesperrt; scheitert es, steht eine Meldung mit „Erneut versuchen“ da. |
| UX-34 | 34 | Frage 1: die linke Schaltfläche, die den Ablauf verlässt, heißt „Später“; ab Frage 2 bleibt „Zurück“. |

## Umsetzung

### Entscheidung Android Gewerk (Wahl des Nutzers, 25.12.2026 00:26 Berlin)
Neue Referenzen für Login und Gewerk angenommen. Android Gewerk verliert die toten Tabs Termine/Notizen, zeigt eine sichtbare Schaltfläche „Angebot hinzufügen“ und wird wie Zeitplan gegen ein Golden aus der App verglichen (android/app/src/test/goldens/Gewerk_{light,dark}.png, 0,95 % / 0,90 % gegen die Vorlage, Grenze 1,5 %). Gewerk-Menü und Plan anpassen zeigen Android Gewerk als Hintergrund; ihre Referenzen und vorhandenen Goldens sind deshalb mit erneuert (1,02 % / 0,95 % und 0,73 % / 0,70 %). iOS behält die zusammengesetzten Referenzen für Login und Gewerk. Toleranzen unverändert. Details: [UX-A7](ux-review-fixes/android.md).

Weitere kleine Entscheidungen, Golden-Abweichungen und Tests je Plattform: [Android (UX-A1 …)](ux-review-fixes/android.md), [iOS (UX-I1 …)](ux-review-fixes/ios.md).
