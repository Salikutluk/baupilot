# Baupilot – Inhalts- und Struktur-Spezifikation (iOS und Android)

Stand 30.12.2026, nach UX-Review 2 (P0–P9, P8 „Prüfungen“, Punkt 26 der Review) und UX-Review 3 (`docs/ux-review-3.md`: Screens 44, 47, 50, 75, neu 76).

Eine gemeinsame Liste aller Screens mit ihren Elementen und den Unterschieden zwischen iOS und Android, die bewusst so bleiben. Quelle der Wahrheit bleiben die Prototypen unter `design/prototype/` und `design/screens.md` (CLAUDE.md); diese Datei fasst sie zusammen und ersetzt sie nicht. Maße, Farben und Zustände stehen in den Paket-Spezifikationen `docs/ux-review-2-*.md` und den Milestones.

## Bewusste Unterschiede (Plattform-Konventionen)

| Bereich | iOS | Android |
|---|---|---|
| Schrift | Inter (eingebettet) | Roboto (eingebettet) |
| Trefferfläche | ≥ 44 pt | ≥ 48 dp |
| Tab-Wurzeln | großer Titel im Inhalt, Projekt-Umschalter „Bauvorhaben wechseln, aktuell …“ darüber | Top-App-Bar mit Titel; der Umschalter liest den Screen-Namen mit („Übersicht, Bauvorhaben wechseln, aktuell …“) |
| Zurück | Text-Zurück mit dem Titel des vorigen Screens (z. B. „Prüfungen“, „Übersicht“) | Pfeil, Bedienhilfe „Zurück“ |
| Untere Navigation | Tab-Leiste, deckend (Entscheidung E) | Navigation Bar mit aktivem Pill |
| Ansicht umschalten (Liste/Balken, Gewerke/Mängel) | Segment-Steuerung (`role="tab"`) | Schaltflächen-Reihe |
| Weitere Aktionen | „Weitere Aktionen“ | „Weitere Optionen“ (Material) |
| Profil | Sheet über der Übersicht, „Fertig“ | eigener Screen, „Zurück“ |
| Status-Chip | Radius 7, Gewicht 600 | Radius 8, Gewicht 500 (FA-5) |
| Datum in der Angebotsliste (Gewerk) | „eingegangen 10.12.“ | „10.12.2026“ |
| Anmelde-Titel | „Ihr Bauvorhaben. Ein Plan.“ | „Willkommen bei Baupilot“ |
| Wortwahl | „Prüfung/Prüfungen“ für das, was der Bauherr prüft; „Abnahme“ nur für die rechtliche Abnahme (P8) | gleich |

Alles, was in der Liste unten unter „Nur iOS“ oder „Nur Android“ steht und nicht unter eine Zeile dieser Tabelle fällt, ist entweder Inhalt des Prototyps (gleich gewollt, nur anders formuliert) oder ein offener Punkt unten.

## Bekannte Abweichungen, offen

- Baubeginn in den Onboarding-Beispielen (65, 66): entschieden am 30.12.2026, beide „März 2027“ (UX3-14). Das Beispielprojekt selbst (Anlegen 35, Wechsler 36, Profil) bleibt auf beiden Plattformen „März 2026“.
- „Heute wichtig“: iOS mit Chevron, Android ohne – entschieden am 30.12.2026: bleibt so (Empfehlung, Punkt 15).

## Screens

Die Elemente sind aus den Prototypen gezogen (gerenderter Hellmodus): Titel (`h1`/`h2`), Aktionen (Links und Schaltflächen mit Text oder `aria-label`), Felder (Platzhalter oder Label), Schalter und Tabs. „Beide“ heißt: derselbe Text auf beiden Plattformen. Bei Sheets sind die Elemente des Screens darunter mitgezählt. Dekoration und reine Anzeigewerte ohne Aktion sind nicht aufgeführt.

### 1 · Login

Route `login` · iOS `Main.dc.html` · Android `AndLogin.dc.html` · M2

- Beide: Feld „name@beispiel.de“
- Nur iOS: Titel „Ihr Bauvorhaben. Ein Plan.“
- Nur Android: Titel „Willkommen bei Baupilot“

### 2 · Home

Route `home` · iOS `IosHome.dc.html` · Android `AndHome.dc.html` · M2

- Beide: Aktion „Mitteilungen, 2 neu“ · Aktion „Profil, Max Mustermann“ · Titel „Heute wichtig“ · Aktion „Mangel überfällig: Riss in Kellerwand Nord“ · Aktion „Prüfung fällig: Fenster & Türen“ · Aktion „Abschlag fällig: Fenster & Türen · 11.040 €“ · Aktion „Kosten 202.520 € bezahlt“ · Titel „Als Nächstes benötigt“ · Aktion „Zeitplan“ · Titel „Dokumente“ · Aktion „Angebote 7“ · Aktion „Verträge 3“ · Aktion „Rechnungen 4“ · Aktion „Pläne 12“ · Aktion „Übersicht“ · Aktion „Kosten“ · Aktion „Prüfungen, 2 fällig“ · Aktion „Dokumente“
- Nur iOS: Aktion „Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“ · Titel „Übersicht“ · Aktion „KW 3 Elektriker Rohinstallation Beauftragt“ · Aktion „KW 5 Installateur 2 Angebote da Vergleichen“ · Aktion „KW 8 Estrich Angebote bis 15.01. Anfragen“
- Nur Android: Aktion „Übersicht, Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“ · Aktion „Alle“ · Aktion „El Elektriker ab KW 3 · Rohinstallation Beauftragt“ · Aktion „In Installateur ab KW 5 · 2 Angebote da Vergleichen“ · Aktion „Es Estrich ab KW 8 · Frist 15.01. Anfragen“ · Aktion „Dokument hinzufügen“

### 3 · Zeitplan

Route `schedule` · iOS `IosZeitplan.dc.html` · Android `AndZeitplan.dc.html` · M2

- Beide: Aktion „Gewerk hinzufügen“ · Aktion „Profil, Max Mustermann“ · Aktion „Estrich Start KW 8 · Angebote bis 15.01.“ · Aktion „Fliesen & Maler Start März · jetzt je 3 Angebote einholen“ · Aktion „Erdarbeiten, Erledigt, Mär – Apr 2026, Tiefbau Schäfer“ · Aktion „Rohbau, Erledigt, Apr – Okt 2026, Bauunternehmung Keller“ · Aktion „Zimmerer, Erledigt, Nov 2026, Holzbau Becker“ · Aktion „Dachdecker, Erledigt, Nov – Dez 2026, Dachdeckerei Ost“ · Aktion „Fenster & Türen, Läuft, Dez 2026, Fensterbau Weber“ · Aktion „Elektro, Geplant, Jan – Feb 2027, Elektro Schmitt“ · Aktion „Sanitär & Heizung, Geplant, Jan – Mär 2027, Noch keine Firma“ · Aktion „Estrich, Geplant, Feb – Mär 2027, Noch keine Firma“ · Aktion „Fliesen, Geplant, Mär – Apr 2027, Noch keine Firma“ · Aktion „Maler, Eigenleistung, Apr – Mai 2027, Eigenleistung“ · Aktion „Außenanlagen, Geplant, Jun – Aug 2027, Noch keine Firma“ · Aktion „Übersicht“ · Aktion „Zeitplan“ · Aktion „Kosten“ · Aktion „Prüfungen, 2 fällig“ · Aktion „Dokumente“
- Nur iOS: Aktion „Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“ · Titel „Zeitplan“ · Tab „Liste“ · Tab „Balken“
- Nur Android: Aktion „Zeitplan, Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“ · Aktion „Liste“ · Aktion „Balken“

### 4 · Profil

Route `profile` · iOS `IosProfil.dc.html` · Android `AndProfil.dc.html` · M2

- Beide: Titel „Bauvorhaben“ · Schalter „Fristen & Termine“ · Schalter „Neue Dokumente“ · Schalter „Wochenrückblick“ · Titel „App“
- Nur iOS: Aktion „Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“ · Titel „Übersicht“ · Aktion „Mitteilungen, 2 neu“ · Aktion „Profil, Max Mustermann“ · Titel „Heute wichtig“ · Aktion „Mangel überfällig: Riss in Kellerwand Nord“ · Aktion „Prüfung fällig: Fenster & Türen“ · Aktion „Abschlag fällig: Fenster & Türen · 11.040 €“ · Aktion „Kosten 202.520 € bezahlt“ · Titel „Als Nächstes benötigt“ · Aktion „Zeitplan“ · Aktion „KW 3 Elektriker Rohinstallation Beauftragt“ · Aktion „KW 5 Installateur 2 Angebote da Vergleichen“ · Aktion „KW 8 Estrich Angebote bis 15.01. Anfragen“ · Titel „Dokumente“ · Aktion „Angebote 7“ · Aktion „Verträge 3“ · Aktion „Rechnungen 4“ · Aktion „Pläne 12“ · Aktion „Übersicht“ · Aktion „Kosten“ · Aktion „Prüfungen, 2 fällig“ · Aktion „Dokumente“ · Aktion „Fertig“ · Titel „Profil“ · Aktion „Hilfe“ · Aktion „MM Max Mustermann max@beispiel.de · Bauherr“ · Titel „Benachrichtigungen“ · Aktion „Alle“
- Nur Android: Aktion „Zurück“ · Aktion „Bearbeiten“ · Titel „Benachrichtigungen Alle“

### 5 · Gewerk

Route `trade/{id}` · iOS `IosGewerk.dc.html` · Android `AndGewerk.dc.html` · M3

- Beide: Aktion „Bodenbau Lorenz Angefragt am 05.12. Ausstehend“ · Aktion „Angebot hinzufügen“ · Aktion „Angebote vergleichen“
- Nur iOS: Aktion „Übersicht“ · Aktion „Weitere Aktionen“ · Titel „Estrich“ · Titel „Angebote“ · Aktion „Estrichbau Wagner PDF · eingegangen 10.12. 9.800 € Günstigstes“ · Aktion „Fließestrich Hahn PDF · eingegangen 14.12. 10.450 €“ · Titel „Nächste Schritte“
- Nur Android: Aktion „Zurück“ · Aktion „Weitere Optionen“ · Titel „Angebote (3)“ · Aktion „Estrichbau Wagner PDF · 10.12.2026 9.800 € Günstigstes“ · Aktion „Fließestrich Hahn PDF · 14.12.2026 10.450 €“

### 6 · Dokumente

Route `documents` · iOS `IosDokumente.dc.html` · Android `AndDokumente.dc.html` · M3

- Beide: Aktion „Profil, Max Mustermann“ · Feld „Dokumente durchsuchen“
- Nur iOS: Aktion „Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“ · Titel „Dokumente“ · Aktion „Dokument hinzufügen“
- Nur Android: Aktion „Dokumente, Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“

### 7 · DokViewer

Route `document/{id}` · iOS `IosDokViewer.dc.html` · Android `AndDokViewer.dc.html` · M3

- Beide: Aktion „Teilen“ · Aktion „Im Vergleich ansehen“
- Nur iOS: Aktion „Dokumente“ · Titel „Angebot Estrichbau Wagner“ · Aktion „Gewerk Estrich“ · Aktion „Typ Angebot“ · Aktion „Betrag 9.800 €“
- Nur Android: Aktion „Zurück“ · Aktion „Gewerk oder Typ ändern“

### 8 · Vergleich

Route `trade/{id}/compare` · iOS `IosVergleich.dc.html` · Android `AndVergleich.dc.html` · M3

- Beide: Aktion „Günstigstes Estrichbau Wagner“ · Aktion „Fließestrich Hahn“ · Aktion „Rückfrage“ · Aktion „Wagner beauftragen“
- Nur iOS: Aktion „Estrich“ · Titel „Angebote vergleichen“ · Aktion „Bodenbau Lorenz Angefragt am 05.12. · noch kein Angebot Erinnern“
- Nur Android: Aktion „Zurück“ · Aktion „Bodenbau Lorenz Angefragt am 05.12. · noch offen Erinnern“

### 9 · Mitteilungen

Route `notifications` · iOS `IosMitteilungen.dc.html` · Android `AndMitteilungen.dc.html` · M3

- Beide: Aktion „Alle gelesen“ · Titel „Heute“ · Aktion „Frist überschritten 08:10 Rohbau · Riss in Kellerwand Nord, seit 3 Tagen offen“ · Aktion „Rechnung bald fällig 07:30 Fenster & Türen · 2. Abschlag 18.400 € bis 22.12.“ · Titel „Diese Woche“ · Aktion „Neues Angebot Mo Fließestrich Hahn · 10.450 € – jetzt vergleichen“ · Aktion „Angebot fehlt noch Mo Bodenbau Lorenz · angefragt am 05.12.“ · Aktion „Termin bestätigt Di Elektro Schmitt · Rohinstallation ab KW 3“
- Nur iOS: Aktion „Übersicht“ · Titel „Mitteilungen“
- Nur Android: Aktion „Zurück“

### 10 · AbnGewerke

Route `inspections` · iOS `IosAbnGewerke.dc.html` · Android `AndAbnGewerke.dc.html` · M4

- Beide: Aktion „Vorlagen“ · Aktion „Profil, Max Mustermann“ · Tab „Gewerke“ · Tab „Offene Mängel (3)“ · Aktion „Elektro 10 Prüfschritte · KW 3 Geplant“ · Aktion „Sanitär & Heizung 11 Prüfschritte · KW 5 Geplant“ · Aktion „Estrich 6 Prüfschritte · KW 8 Geplant“ · Aktion „Übersicht“ · Aktion „Zeitplan“ · Aktion „Kosten“ · Aktion „Prüfungen, 2 fällig“ · Aktion „Dokumente“
- Nur iOS: Aktion „Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“ · Titel „Prüfungen“ · Aktion „Erdarbeiten 9 Prüfschritte · abgenommen 14.04. Abgenommen“ · Aktion „Rohbau 9 Prüfschritte · 1 Mangel offen Mit Vorbehalt“ · Aktion „Zimmerer 8 Prüfschritte · abgenommen 27.11. Abgenommen“ · Aktion „Dachdecker 8 Prüfschritte · 1 Mangel offen Mit Vorbehalt“ · Aktion „Fenster & Türen 6 Prüfschritte je Element · 7 von 12 Heute“ · Aktion „Fliesen 6 Prüfschritte je Raum · KW 12 Geplant“ · Aktion „Maler 5 Prüfschritte je Raum · KW 15 Geplant“
- Nur Android: Aktion „Prüfungen, Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“ · Aktion „Erdarbeiten 9 Prüfschritte · 14.04. Abgenommen“ · Aktion „Rohbau 9 Prüfschritte · 1 Mangel offen Vorbehalt“ · Aktion „Zimmerer 8 Prüfschritte · 27.11. Abgenommen“ · Aktion „Dachdecker 8 Prüfschritte · 1 Mangel offen Vorbehalt“ · Aktion „Fenster & Türen 6 Schritte je Element · 7 / 12 Heute“ · Aktion „Fliesen 6 Schritte je Raum · KW 12 Geplant“ · Aktion „Maler 5 Schritte je Raum · KW 15 Geplant“

### 11 · AbnElemente

Route `inspection/windows` · iOS `IosAbnElemente.dc.html` · Android `AndAbnElemente.dc.html` · M4

- Beide: Titel „Erdgeschoss“ · Aktion „Alle 6“ · Aktion „F1 Wohnen Hebe-Schiebe-Tür In Ordnung“ · Aktion „F2 Wohnen Dreh-Kipp, 1-flügelig 1 Mangel“ · Aktion „F3 Küche Dreh-Kipp, 1-flügelig In Ordnung“ · Titel „Obergeschoss“ · Aktion „F7 Kind 1 Dreh-Kipp, 1-flügelig In Ordnung“ · Aktion „F8 Schlafen Dreh-Kipp, 1-flügelig Schritt 3/6“ · Aktion „F9 Bad Kipp, Ornamentglas Offen“
- Nur iOS: Aktion „Prüfungen“ · Titel „Fenster & Türen“ · Aktion „Anleitung“ · Aktion „Weiter prüfen: F8 · Schlafen“
- Nur Android: Aktion „Zurück“ · Aktion „Prüfanleitung“ · Aktion „Weiter: F8 · Schlafen“

### 12 · AbnPruefung

Route `inspection/windows/{el}/step/{n}` · iOS `IosAbnPruefung.dc.html` · Android `AndAbnPruefung.dc.html` · M4

- Beide: Titel „Sitzt das Fenster im Wasser?“ · Aktion „Foto seitlich“ · Aktion „Mangel“ · Aktion „In Ordnung“
- Nur iOS: Aktion „Fenster & Türen“ · Titel „F8 · Schlafen“
- Nur Android: Aktion „Schließen“

### 13 · AbnMangel

Route `defect/new` · iOS `IosAbnMangel.dc.html` · Android `AndAbnMangel.dc.html` · M4

- Beide: Aktion „Abbrechen“ · Aktion „Sichern“ · Feld „Flügel fällt ab ca. 45° Öffnung selbstständig wieder zu.“ · Aktion „Foto aufnehmen“ · Aktion „Gering“ · Aktion „Erheblich“
- Nur iOS: Aktion „Mittel“
- Nur Android: Aktion „✓ Mittel“

### 14 · AbnSignatur

Route `inspection/{id}/sign` · iOS `IosAbnSignatur.dc.html` · Android `AndAbnSignatur.dc.html` · M4

- Beide: Aktion „Rollladen Wohnen läuft leise In Ordnung · 2 Fotos“ · Aktion „Prüfpunkt hinzufügen“ · Aktion „Protokoll abschließen“
- Nur iOS: Aktion „Fenster & Türen“ · Titel „Abnahme abschließen“ · Aktion „Bauherr Hier unterschreiben Max Mustermann Ausstehend“
- Nur Android: Aktion „Zurück“ · Titel „Vorbehaltene Mängel“ · Titel „Eigene Prüfpunkte“ · Aktion „Bauherr · Max Mustermann Zum Unterschreiben tippen“

### 15 · AbnMaengel

Route `defects` · iOS `IosAbnMaengel.dc.html` · Android `AndAbnMaengel.dc.html` · M4

- Beide: Aktion „Vorlagen“ · Aktion „Profil, Max Mustermann“ · Tab „Gewerke“ · Tab „Offene Mängel (3)“ · Aktion „Erinnern“ · Aktion „Als behoben markieren“ · Aktion „Behobene Mängel 3“ · Aktion „Übersicht“ · Aktion „Zeitplan“ · Aktion „Kosten“ · Aktion „Prüfungen, 2 fällig“ · Aktion „Dokumente“
- Nur iOS: Aktion „Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“ · Titel „Prüfungen“
- Nur Android: Aktion „Prüfungen, Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“

### 16 · Erd

Route `inspection/earthworks` · iOS `IosErd.dc.html` · Android `AndErd.dc.html` · M5

- Beide: Aktion „PDF“ · Titel „Absteckung“ · Titel „Baugrube“ · Titel „Leitungen & Verfüllung“
- Nur iOS: Aktion „Prüfungen“ · Titel „Erdarbeiten“
- Nur Android: Aktion „Zurück“

### 17 · Rohbau

Route `inspection/shell` · iOS `IosRohbau.dc.html` · Android `AndRohbau.dc.html` · M5

- Beide: Aktion „Abgenommen mit Vorbehalt 1 Mangel offen · Frist 15.12.2026“ · Titel „Bodenplatte & Keller“ · Aktion „Fundamenterder vor Betonieren 3 Fotos“ · Aktion „Kellerabdichtung vor Verfüllen 5 Fotos“ · Aktion „Kellerwand Nord ohne Risse Mangel“ · Titel „Wände & Decken“ · Aktion „Mauerwerk vollfugig, ohne Risse 4 Fotos“ · Aktion „Stürze & Ringanker fotografiert 3 Fotos“ · Titel „Nachweise“ · Aktion „Lieferscheine Beton & Steine 8 PDFs“
- Nur iOS: Aktion „Prüfungen“ · Titel „Rohbau“ · Aktion „Maße & Lot von Wänden und Öffnungen 12 Öffnungen“ · Aktion „Aussparungen für Leitungen & Treppe 2 Fotos“ · Aktion „Bewehrungsabnahme durch Statiker Protokoll“
- Nur Android: Aktion „Zurück“ · Aktion „Maße & Lot, Öffnungen 12 Öffnungen“ · Aktion „Aussparungen Leitungen & Treppe 2 Fotos“ · Aktion „Bewehrungsabnahme Statiker Protokoll“

### 18 · RohbauMasse

Route `inspection/shell/measure` · iOS `IosRohbauMasse.dc.html` · Android `AndRohbauMasse.dc.html` · M5

- Beide: Aktion „Breite verringern“ · Aktion „Breite erhöhen“ · Aktion „Höhe verringern“ · Aktion „Höhe erhöhen“ · Aktion „Foto aufnehmen“ · Aktion „Mangel“ · Aktion „Speichern“ · Titel „Bereits gemessen“
- Nur iOS: Aktion „Rohbau“ · Titel „Fensteröffnung F8“
- Nur Android: Aktion „Zurück“

### 19 · Zimmerer

Route `inspection/carpentry` · iOS `IosZimmerer.dc.html` · Android `AndZimmerer.dc.html` · M5

- Beide: Aktion „PDF“ · Titel „Holz & Lieferung“ · Titel „Konstruktion“ · Titel „Vorbereitung Dachdecker“
- Nur iOS: Aktion „Prüfungen“ · Titel „Zimmerer“
- Nur Android: Aktion „Zurück“

### 20 · ElUebersicht

Route `inspection/electrical` · iOS `IosElUebersicht.dc.html` · Android `AndElUebersicht.dc.html` · M5

- Beide: Titel „Haustechnik“ · Aktion „Zählerschrank & FI-Test 5 Prüfschritte Offen“ · Aktion „Rauchwarnmelder 3 von 5 getestet Läuft“ · Aktion „Küche EG · Schritt 2 von 5 Läuft“ · Aktion „Wohnen / Essen EG · 14 Steckdosen, 4 Licht In Ordnung“ · Aktion „Bad OG · 4 Steckdosen, 3 Auslässe Offen“ · Titel „Dokumente vom Elektriker“ · Aktion „Prüfprotokoll VDE 0100-600 Pflicht vor Abnahme · anfordern Fehlt“ · Aktion „Verteilerplan & Stromkreisliste PDF · 20.04.2027 Vorhanden“
- Nur iOS: Aktion „Prüfungen“ · Titel „Elektro“ · Titel „Räume“ · Aktion „Alle 9“
- Nur Android: Aktion „Zurück“ · Titel „Räume (9)“

### 21 · ElRaum

Route `inspection/electrical/room/{id}` · iOS `IosElRaum.dc.html` · Android `AndElRaum.dc.html` · M5

- Beide: Titel „Jede Steckdose testen“ · Aktion „Steckdose S1: korrekt“ · Aktion „Steckdose S2: korrekt“ · Aktion „Steckdose S3: korrekt“ · Aktion „Steckdose S4: Fehler“ · Aktion „Steckdose S5: korrekt“ · Aktion „Steckdose S6: jetzt“ · Aktion „Steckdose S7: offen“ · Aktion „Steckdose S8: offen“ · Aktion „Mangel“ · Aktion „S6 in Ordnung“
- Nur iOS: Aktion „Elektro“ · Titel „Küche“
- Nur Android: Aktion „Schließen“

### 22 · ElVerteiler

Route `inspection/electrical/panel` · iOS `IosElVerteiler.dc.html` · Android `AndElVerteiler.dc.html` · M5

- Beide: Titel „FI-Schutzschalter testen“ · Aktion „Löst nicht aus“ · Aktion „FI 2 ausgelöst“
- Nur iOS: Aktion „Elektro“ · Titel „Zählerschrank“
- Nur Android: Aktion „Schließen“

### 23 · ElRauchmelder

Route `inspection/electrical/smoke` · iOS `IosElRauchmelder.dc.html` · Android `AndElRauchmelder.dc.html` · M5

- Beide: Titel „Flur OG“ · Aktion „Kein Piepton“ · Aktion „Piept – OK“ · Schalter „Jährlich an Test erinnern“
- Nur iOS: Aktion „Elektro“ · Titel „Rauchwarnmelder“
- Nur Android: Aktion „Zurück“

### 24 · SanUebersicht

Route `inspection/plumbing` · iOS `IosSanUebersicht.dc.html` · Android `AndSanUebersicht.dc.html` · M6

- Beide: Titel „Leitungen – vor dem Verschließen“ · Aktion „Druckprobe Trinkwasser Mit Installateur · 10:00 Uhr Heute“ · Aktion „Dämmung Warmwasser Sichtprüfung · 2 Fotos In Ordnung“ · Titel „Heizung“ · Aktion „Fußbodenheizung Druckprobe 6 Heizkreise In Ordnung“ · Aktion „Wärmepumpe & Verteiler Hydraulischer Abgleich Geplant“ · Titel „Bäder & Küche“ · Aktion „Bad OG Fertigmontage · 5 Objekte Geplant“ · Aktion „Gäste-WC & Küche Fertigmontage · 4 Objekte Geplant“
- Nur iOS: Aktion „Prüfungen“ · Titel „Sanitär & Heizung“ · Aktion „Gefälle Abwasser 4 Abschnitte · 2 geprüft, 1 Mangel 1 Mangel“
- Nur Android: Aktion „Zurück“ · Aktion „Gefälle Abwasser 4 Abschnitte · 2 geprüft 1 Mangel“

### 25 · SanGefaelle

Route `inspection/plumbing/slope/{sec}` · iOS `IosSanGefaelle.dc.html` · Android `AndSanGefaelle.dc.html` · M6

- Beide: Aktion „Länge verringern“ · Aktion „Länge erhöhen“ · Aktion „Höhenunterschied verringern“ · Aktion „Höhenunterschied erhöhen“ · Aktion „Foto aufnehmen“ · Aktion „Mangel“ · Aktion „Speichern“
- Nur iOS: Aktion „Sanitär“ · Titel „Gefälle Abwasser“
- Nur Android: Aktion „Zurück“

### 26 · SanDruck

Route `inspection/plumbing/pressure` · iOS `IosSanDruck.dc.html` · Android `AndSanDruck.dc.html` · M6

- Beide: Titel „Manometer am Ende ablesen“ · Feld „– bar“
- Nur iOS: Aktion „Sanitär“ · Titel „Druckprobe Trinkwasser“
- Nur Android: Aktion „Schließen“

### 27 · SanBad

Route `inspection/plumbing/room/{id}` · iOS `IosSanBad.dc.html` · Android `AndSanBad.dc.html` · M6

- Beide: Tab „WC“ · Tab „Waschtisch“ · Tab „Dusche“ · Tab „Heizkörper“ · Tab „Lüfter“ · Titel „Waschtisch“ · Aktion „Warm links, kalt rechts: Mangel“ · Aktion „Warm links, kalt rechts: in Ordnung“ · Aktion „Wasser läuft zügig ab: Mangel“ · Aktion „Wasser läuft zügig ab: in Ordnung“ · Aktion „Siphon & Anschlüsse trocken: Mangel“ · Aktion „Siphon & Anschlüsse trocken: in Ordnung“ · Aktion „Armatur fest, kein Tropfen: Mangel“ · Aktion „Armatur fest, kein Tropfen: in Ordnung“ · Aktion „Silikonfuge geschlossen: Mangel“ · Aktion „Silikonfuge geschlossen: in Ordnung“
- Nur iOS: Aktion „Sanitär“ · Titel „Bad OG“
- Nur Android: Aktion „Zurück“

### 28 · EsUebersicht

Route `inspection/screed` · iOS `IosEsUebersicht.dc.html` · Android `AndEsUebersicht.dc.html` · M6

- Beide: Titel „Direkt nach dem Einbau“ · Aktion „Höhe zum Meterriss 7 Räume · alle auf Sollhöhe In Ordnung“ · Aktion „Randdämmstreifen An allen Wänden & Pfosten In Ordnung“ · Aktion „Ebenheit 2-m-Richtlatte · 4 von 7 Räumen 1 Mangel“ · Aktion „Risse & Hohlstellen Abklopfen, Ränder ansehen Offen“ · Titel „Trocknung & Belegreife“ · Aktion „Aufheizprotokoll Fußbodenheizung · ab 01.03. Offen“
- Nur iOS: Aktion „Prüfungen“ · Titel „Estrich“ · Aktion „CM-Messung Durch den Bodenleger · vor Verlegung Pflicht“
- Nur Android: Aktion „Zurück“ · Aktion „CM-Messung Durch den Bodenleger Pflicht“

### 29 · EsEbenheit

Route `inspection/screed/flatness` · iOS `IosEsEbenheit.dc.html` · Android `AndEsEbenheit.dc.html` · M6

- Beide: Aktion „Spalt verringern“ · Aktion „Spalt erhöhen“ · Aktion „Foto aufnehmen“ · Titel „Gemessen (3)“ · Aktion „1 Messpunkt über Grenzwert → Mangel erfassen“
- Nur iOS: Aktion „Estrich“ · Titel „Ebenheit · Wohnen“ · Aktion „this.setState({ points: points.concat([gap]) })" style="height: 50px; border-radius: 14…“
- Nur Android: Aktion „Zurück“ · Aktion „this.setState({ points: points.concat([gap]) })" style="flex: 1; height: 48px; border-r…“

### 30 · EsBelegreife

Route `inspection/screed/readiness` · iOS `IosEsBelegreife.dc.html` · Android `AndEsBelegreife.dc.html` · M6

- Beide: Titel „Aufheizprotokoll“ · Aktion „Tag 6 eintragen“ · Titel „CM-Messung“
- Nur iOS: Aktion „Estrich“ · Titel „Aufheizen & Belegreife“
- Nur Android: Aktion „Zurück“

### 31 · FlUebersicht

Route `inspection/tiles` · iOS `IosFlUebersicht.dc.html` · Android `AndFlUebersicht.dc.html` · M6

- Beide: Titel „Abdichtung – vor dem Fliesen“ · Titel „Räume“ · Aktion „Bad OG Boden & Wand · Schritt 3 von 6 Läuft“ · Aktion „Gäste-WC Boden & Wand In Ordnung“ · Aktion „Küche Fliesenspiegel In Ordnung“ · Aktion „Flur & Diele Boden 32 m² Offen“ · Titel „Übergabe“ · Aktion „Ersatzfliesen 1 Karton je Sorte, Charge notiert Offen“
- Nur iOS: Aktion „Prüfungen“ · Titel „Fliesen“ · Aktion „Dusche bodengleich Dichtband in Ecken & am Ablauf · 4 Fotos In Ordnung“ · Aktion „Wandflächen Bad Spritzwasserbereich Wanne · 2 Fotos In Ordnung“
- Nur Android: Aktion „Zurück“ · Aktion „Dusche bodengleich Dichtband in Ecken & am Ablauf In Ordnung“ · Aktion „Wandflächen Bad Spritzwasserbereich Wanne In Ordnung“

### 32 · FlBad

Route `inspection/tiles/room/{id}` · iOS `IosFlBad.dc.html` · Android `AndFlBad.dc.html` · M6

- Beide: Titel „Hohlstellen abklopfen“ · Aktion „Fliese 1“ · Aktion „Fliese 2“ · Aktion „Fliese 3: hohl“ · Aktion „Fliese 4: hohl“ · Aktion „Fliese 5“ · Aktion „Fliese 6“ · Aktion „Fliese 7“ · Aktion „Fliese 8“ · Aktion „Fliese 9“ · Aktion „Fliese 10“ · Aktion „Fliese 11“ · Aktion „Fliese 12“ · Aktion „Fliese 13“ · Aktion „Fliese 14“ · Aktion „Fliese 15“ · Aktion „Fliese 16“ · Aktion „Fliese 17“ · Aktion „Fliese 18“ · Aktion „Fliese 19“ · Aktion „Fliese 20“ · Aktion „Fliese 21“ · Aktion „Fliese 22“ · Aktion „Fliese 23“ · Aktion „Fliese 24“ · Aktion „Als Mangel“ · Aktion „Keine Hohlstellen“
- Nur iOS: Aktion „Fliesen“ · Titel „Bad OG“
- Nur Android: Aktion „Schließen“

### 33 · MaUebersicht

Route `inspection/painting` · iOS `IosMaUebersicht.dc.html` · Android `AndMaUebersicht.dc.html` · M6

- Beide: Titel „Erdgeschoss“ · Aktion „Küche Weiß, Latex abwaschbar In Ordnung“ · Aktion „Flur & Treppenhaus Weiß 1 Mangel“ · Titel „Obergeschoss“ · Aktion „Schlafen Salbei, Akzentwand In Ordnung“ · Aktion „Kind 1 & Kind 2 Weiß Offen“ · Aktion „Bad OG Weiß, feuchtraumgeeignet Offen“
- Nur iOS: Aktion „Prüfungen“ · Titel „Maler“ · Aktion „Wohnen / Essen Sand · Decke Weiß · Schritt 2 von 5 Läuft“
- Nur Android: Aktion „Zurück“ · Aktion „Wohnen / Essen Sand · Schritt 2 von 5 Läuft“

### 34 · MaRaum

Route `inspection/painting/room/{id}` · iOS `IosMaRaum.dc.html` · Android `AndMaRaum.dc.html` · M6

- Beide: Titel „Streiflicht-Test“ · Tab „Nord ✓“ · Tab „Ost ✓“ · Tab „Süd“ · Tab „West“ · Tab „Decke“ · Aktion „Foto aufnehmen“ · Aktion „Mangel“ · Aktion „In Ordnung“
- Nur iOS: Aktion „Maler“ · Titel „Wohnen / Essen“
- Nur Android: Aktion „Schließen“

### 35 · ProjektAnlegen

Route `project/new` · iOS `IosProjektAnlegen.dc.html` · Android `AndProjektAnlegen.dc.html` · M10

- Beide: Aktion „Massiv“ · Aktion „Holz“ · Aktion „Fertighaus“
- Nur iOS: Aktion „Abbrechen“ · Aktion „Anlegen“
- Nur Android: Aktion „Schließen“ · Aktion „Bauvorhaben anlegen“

### 36 · ProjektWechseln

Route `projects` · iOS `IosProjektWechseln.dc.html` · Android `AndProjektWechseln.dc.html` · M10

- Beide: Aktion „Mitteilungen, 2 neu“ · Aktion „Profil, Max Mustermann“ · Titel „Heute wichtig“ · Aktion „Mangel überfällig: Riss in Kellerwand Nord“ · Aktion „Prüfung fällig: Fenster & Türen“ · Aktion „Abschlag fällig: Fenster & Türen · 11.040 €“ · Aktion „Kosten 202.520 € bezahlt“ · Titel „Als Nächstes benötigt“ · Aktion „Zeitplan“ · Titel „Dokumente“ · Aktion „Angebote 7“ · Aktion „Verträge 3“ · Aktion „Rechnungen 4“ · Aktion „Pläne 12“ · Aktion „Übersicht“ · Aktion „Kosten“ · Aktion „Prüfungen, 2 fällig“ · Aktion „Dokumente“ · Titel „Meine Bauvorhaben“ · Aktion „Neues Bauvorhaben anlegen“ · Titel „Einladungen“
- Nur iOS: Aktion „Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“ · Titel „Übersicht“ · Aktion „KW 3 Elektriker Rohinstallation Beauftragt“ · Aktion „KW 5 Installateur 2 Angebote da Vergleichen“ · Aktion „KW 8 Estrich Angebote bis 15.01. Anfragen“ · Aktion „Fertig“
- Nur Android: Aktion „Übersicht, Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“ · Aktion „Alle“ · Aktion „El Elektriker ab KW 3 · Rohinstallation Beauftragt“ · Aktion „In Installateur ab KW 5 · 2 Angebote da Vergleichen“ · Aktion „Es Estrich ab KW 8 · Frist 15.01. Anfragen“ · Aktion „Dokument hinzufügen“

### 37 · MitgliedEinladen

Route `project/invite` · iOS `IosMitgliedEinladen.dc.html` · Android `AndMitgliedEinladen.dc.html` · M10

- Beide: Aktion „Senden“ · Aktion „Bauherr“ · Aktion „Bauleitung“ · Aktion „Handwerker“ · Titel „Beteiligte · Musterweg 12“
- Nur iOS: Aktion „Abbrechen“
- Nur Android: Aktion „Schließen“

### 38 · ProfilBearbeiten

Route `profile/edit` · iOS `IosProfilBearbeiten.dc.html` · Android `AndProfilBearbeiten.dc.html` · M10

- Beide: Aktion „Sichern“ · Aktion „Foto ändern“
- Nur iOS: Aktion „Abbrechen“
- Nur Android: Aktion „Schließen“

### 39 · Konto

Route `settings/account` · iOS `IosKonto.dc.html` · Android `AndKonto.dc.html` · M10

- Beide: Titel „Anmeldung“
- Nur iOS: Aktion „Profil“ · Titel „Konto“
- Nur Android: Aktion „Zurück“

### 40 · Benachrichtigungen

Route `settings/notifications` · iOS `IosBenachrichtigungen.dc.html` · Android `AndBenachrichtigungen.dc.html` · M10

- Beide: Titel „Fristen“ · Schalter „Fristen & Termine“ · Schalter „Mängelfristen“ · Titel „Bauvorhaben“ · Schalter „Neue Dokumente“ · Schalter „Neue Angebote“ · Schalter „Wochenrückblick“
- Nur iOS: Aktion „Profil“ · Titel „Benachrichtigungen“
- Nur Android: Aktion „Zurück“

### 41 · Datenexport

Route `settings/export` · iOS `IosDatenexport.dc.html` · Android `AndDatenexport.dc.html` · M10

- Beide: Titel „Im Export“ · Aktion „ZIP erstellen und teilen“
- Nur iOS: Aktion „Profil“ · Titel „Daten exportieren“
- Nur Android: Aktion „Zurück“

### 42 · Hilfe

Route `settings/help` · iOS `IosHilfe.dc.html` · Android `AndHilfe.dc.html` · M10

- Beide: Titel „Rechtliches“
- Nur iOS: Aktion „Profil“ · Titel „Hilfe“
- Nur Android: Aktion „Zurück“

### 43 · Vorlagen

Route `templates` · iOS `IosVorlagen.dc.html` · Android `AndVorlagen.dc.html` · M10

- Beide: Aktion „Vorlage anlegen“
- Nur iOS: Aktion „Mängel“ · Titel „Vorlagen“
- Nur Android: Aktion „Zurück“ · Titel „Mängeltexte“

### 44 · BehobeneMaengel

Route `defects/resolved` · iOS `IosBehobeneMaengel.dc.html` · Android `AndBehobeneMaengel.dc.html` · M10

- Beide: Aktion „Bericht“ (UX3-2: PDF „Behobene Mängel“ je Gewerk)
- Nur iOS: Aktion „Mängel“ · Titel „Behobene Mängel“
- Nur Android: Aktion „Zurück“

### 45 · Anleitung

Route `inspection/{id}/guide` · iOS `IosAnleitung.dc.html` · Android `AndAnleitung.dc.html` · M10

- Nur iOS: Aktion „Fenster“ · Titel „Anleitung“
- Nur Android: Aktion „Zurück“

### 46 · DokumenteNachGewerk

Route `documents/by-trade` · iOS `IosDokumenteNachGewerk.dc.html` · Android `AndDokumenteNachGewerk.dc.html` · M10

- Beide: Titel „Estrich“ · Aktion „Alle 3“ · Titel „Fenster & Türen“ · Aktion „Alle 4“ · Titel „Elektro“ · Aktion „Alle 2“
- Nur iOS: Aktion „Dokumente“ · Titel „Nach Gewerk“
- Nur Android: Aktion „Zurück“

### 47 · GewerkMenue

Route `trade/{id}/menu` · iOS `IosGewerkMenue.dc.html` · Android `AndGewerkMenue.dc.html` · M10

- Beide: Aktion „Bodenbau Lorenz Angefragt am 05.12. Ausstehend“ · Aktion „Angebot hinzufügen“ · Aktion „Angebote vergleichen“ · Aktion „Als erledigt markieren“ · Aktion „Als Eigenleistung markieren“ · Aktion „Als optional markieren“ · Aktion „Termine bearbeiten“ · Aktion „Firma hinzufügen“ · Aktion „Gewerk löschen“
- Beide, nur mit mindestens einem behobenen Mangel im Gewerk (Galerie-Zustand `report`, UX3-2): Aktion „Behobene Mängel als PDF“ vor „Gewerk löschen“
- Nur iOS: Aktion „Übersicht“ · Aktion „Weitere Aktionen“ · Titel „Estrich“ · Titel „Angebote“ · Aktion „Estrichbau Wagner PDF · eingegangen 10.12. 9.800 € Günstigstes“ · Aktion „Fließestrich Hahn PDF · eingegangen 14.12. 10.450 €“ · Titel „Nächste Schritte“ · Aktion „Abbrechen“
- Nur Android: Aktion „Zurück“ · Aktion „Weitere Optionen“ · Titel „Angebote (3)“ · Aktion „Estrichbau Wagner PDF · 10.12.2026 9.800 € Günstigstes“ · Aktion „Fließestrich Hahn PDF · 14.12.2026 10.450 €“

### 48 · TermineBearbeiten

Route `trade/{id}/dates` · iOS `IosTermineBearbeiten.dc.html` · Android `AndTermineBearbeiten.dc.html` · M10

- Beide: Aktion „Sichern“ · Schalter „Im Zeitplan anzeigen“ · Schalter „Erinnerung vor der Abnahme“
- Nur iOS: Aktion „Abbrechen“
- Nur Android: Aktion „Schließen“

### 49 · FirmaHinzufuegen

Route `trade/{id}/firm` · iOS `IosFirmaHinzufuegen.dc.html` · Android `AndFirmaHinzufuegen.dc.html` · M10

- Beide: Aktion „Sichern“ · Aktion „Estrich“ · Aktion „Fliesen“ · Aktion „Maler“
- Nur iOS: Aktion „Abbrechen“
- Nur Android: Aktion „Schließen“

### 50 · Leerzustand

Route `empty` · iOS `IosLeerzustand.dc.html` · Android `AndLeerzustand.dc.html` · M10

- Beide: Titel „Noch kein Bauvorhaben“ · Aktion „Beispiel ansehen“ (UX3-12) · Aktion „Bauvorhaben anlegen“ · Aktion „Abmelden“

### 51 · Registrieren

Route `register` · iOS `IosRegistrieren.dc.html` · Android `AndRegistrieren.dc.html` · M10

- Beide: Aktion „Datenschutzerklärung“ · Aktion „Beispiel ansehen“ · Aktion „Konto erstellen“
- Nur iOS: Aktion „Abbrechen“ · Aktion „Anmelden“
- Nur Android: Aktion „Schließen“ · Aktion „Schon ein Konto? Anmelden“

### 52 · PlanAnpassen

Route `trade/{id}/replan` · iOS `IosPlanAnpassen.dc.html` · Android `AndPlanAnpassen.dc.html` · M10

- Beide: Aktion „Bodenbau Lorenz Angefragt am 05.12. Ausstehend“ · Aktion „Angebot hinzufügen“ · Aktion „Angebote vergleichen“ · Aktion „Plan lassen“ · Aktion „Vorziehen“
- Nur iOS: Aktion „Übersicht“ · Aktion „Weitere Aktionen“ · Titel „Estrich“ · Titel „Angebote“ · Aktion „Estrichbau Wagner PDF · eingegangen 10.12. 9.800 € Günstigstes“ · Aktion „Fließestrich Hahn PDF · eingegangen 14.12. 10.450 €“ · Titel „Nächste Schritte“
- Nur Android: Aktion „Zurück“ · Aktion „Weitere Optionen“ · Titel „Angebote (3)“ · Aktion „Estrichbau Wagner PDF · 10.12.2026 9.800 € Günstigstes“ · Aktion „Fließestrich Hahn PDF · 14.12.2026 10.450 €“

### 53 · Kosten

Route `costs` · iOS `IosKosten.dc.html` · Android `AndKosten.dc.html` · M10

- Beide: Aktion „Ausgabe hinzufügen“ · Aktion „Profil, Max Mustermann“ · Aktion „Bearbeiten“ · Titel „Gewerke“ · Aktion „Erdarbeiten Angebot 14.200 € · abgenommen 15.380 € +1.180 €“ · Aktion „Rohbau Angebot 112.500 € · abgenommen 114.900 € +2.400 €“ · Aktion „Zimmerer Angebot 24.800 € · abgenommen 24.800 € ±0 €“ · Aktion „Dachdecker Angebot 21.300 € · abgenommen 20.950 € −350 €“ · Aktion „Fenster & Türen 2 von 3 Abschlägen bezahlt 36.800 € 70 % bezahlt“ · Aktion „Elektro Beauftragt · Abnahme offen 21.600 € Offen“ · Aktion „Sanitär & Heizung Günstigstes von 2 Angeboten 38.900 € Prognose“ · Aktion „Estrich Günstigstes von 2 Angeboten 9.800 € Prognose“ · Aktion „Fliesen Noch kein Angebot – Fehlt“ · Aktion „Maler Material 412,80 € von geschätzt 3.500 € 3.500 € Eigenleistung“ · Titel „Weitere Ausgaben“ · Aktion „Übersicht“ · Aktion „Zeitplan“ · Aktion „Kosten“ · Aktion „Prüfungen, 2 fällig“ · Aktion „Dokumente“
- Nur iOS: Aktion „Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“ · Titel „Kosten“
- Nur Android: Aktion „Kosten, Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“

### 54 · Ausgabe

Route `costs/expense/new` · iOS `IosAusgabe.dc.html` · Android `AndAusgabe.dc.html` · M10

- Beide: Aktion „Sichern“ · Aktion „Beleg hinzufügen“
- Nur iOS: Aktion „Abbrechen“
- Nur Android: Aktion „Schließen“

### 55 · Endpreis

Route `trade/{id}/final-price` · iOS `IosEndpreis.dc.html` · Android `AndEndpreis.dc.html` · M10

- Beide: Aktion „Rollladen Wohnen läuft leise In Ordnung · 2 Fotos“ · Aktion „Prüfpunkt hinzufügen“ · Aktion „Protokoll abschließen“ · Aktion „Speichern und abschließen“ · Aktion „Später eintragen“
- Nur iOS: Aktion „Fenster & Türen“ · Titel „Abnahme abschließen“ · Aktion „Bauherr Hier unterschreiben Max Mustermann Ausstehend“
- Nur Android: Aktion „Zurück“ · Titel „Vorbehaltene Mängel“ · Titel „Eigene Prüfpunkte“ · Aktion „Bauherr · Max Mustermann Zum Unterschreiben tippen“

### 56 · Budget

Route `costs/budget` · iOS `IosBudget.dc.html` · Android `AndBudget.dc.html` · M10

- Beide: Titel „Geldquellen“ · Aktion „Eigenkapital Zugesagt 250.000 €“ · Aktion „Sparkasse Baudarlehen Zugesagt · 3,45 % · 7.360 € ausgezahlt 380.000 €“ · Aktion „KfW 297 Zugesagt · 1,1 % 62.000 €“ · Aktion „Eltern Geplant 20.000 €“ · Aktion „Geldquelle hinzufügen“
- Nur iOS: Aktion „Kosten“ · Titel „Finanzierung“
- Nur Android: Aktion „Zurück“

### 57 · Eigenleistung

Route `trade/{id}/self` · iOS `IosEigenleistung.dc.html` · Android `AndEigenleistung.dc.html` · M10

- Beide: Aktion „Sichern“ · Schalter „Mache ich selbst“
- Nur iOS: Aktion „Abbrechen“
- Nur Android: Aktion „Schließen“

### 58 · GewerkEigen

Route `trade/{id}` · iOS `IosGewerkEigen.dc.html` · Android `AndGewerkEigen.dc.html` · M10

- Beide: Titel „Material“ · Aktion „Wandfarbe weiß, 30 l OBI · 14.12.2026 289,90 €“ · Aktion „Malerband, Abdeckfolie Bauhaus · 10.12.2026 122,90 €“ · Aktion „Material hinzufügen“ · Aktion „Dokument hinzufügen“
- Nur iOS: Aktion „Übersicht“ · Aktion „Weitere Aktionen“ · Titel „Maler“ · Titel „Nächste Schritte“
- Nur Android: Aktion „Zurück“ · Aktion „Weitere Optionen“

### 59 · EigenerPruefpunkt

Route `inspection/{id}/own/{pointId}` · iOS `IosEigenerPruefpunkt.dc.html` · Android `AndEigenerPruefpunkt.dc.html` · M10

- Beide: Aktion „Löschen“ · Aktion „Foto“ · Aktion „Mangel“ · Aktion „In Ordnung“
- Nur iOS: Aktion „Abnahme“ · Titel „Eigener Prüfpunkt“
- Nur Android: Aktion „Zurück“

### 60 · FotoQuelle

Route `photo/source` · iOS `IosFotoQuelle.dc.html` · Android `AndFotoQuelle.dc.html` · M10

- Beide: Aktion „Löschen“ · Aktion „Foto“ · Aktion „Mangel“ · Aktion „In Ordnung“ · Aktion „Foto aufnehmen“
- Nur iOS: Aktion „Abnahme“ · Titel „Eigener Prüfpunkt“ · Aktion „Aus Fotos wählen“ · Aktion „Abbrechen“
- Nur Android: Aktion „Zurück“ · Aktion „Aus Galerie wählen“

### 61 · Abschlaege

Route `trade/{id}/payments` · iOS `IosAbschlaege.dc.html` · Android `AndAbschlaege.dc.html` · M10

- Beide: Titel „Abschläge“ · Aktion „Anzahlung 30 % · bezahlt am 02.10.2026 11.040 €“ · Aktion „Material geliefert 40 % · bezahlt am 28.11.2026 · Eigenkapital + Darlehen 14.720 €“ · Aktion „Nach Abnahme 30 % · fällig am 18.12.2026 11.040 €“ · Aktion „Endpreis Nach der Abnahme eintragen Offen“ · Aktion „Abschlag hinzufügen“
- Nur iOS: Aktion „Kosten“ · Titel „Fenster & Türen“
- Nur Android: Aktion „Zurück“

### 62 · Abschlag

Route `trade/{id}/payments/new` · iOS `IosAbschlag.dc.html` · Android `AndAbschlag.dc.html` · M10

- Beide: Aktion „Sichern“ · Aktion „% vom Auftrag“ · Aktion „Fester Betrag“ · Schalter „Bezahlt“ · Aktion „Bezahlt aus Eigenkapital 7.360 € · Sparkasse 7.360 €“
- Nur iOS: Aktion „Abbrechen“ · Aktion „Fällig am, Fr, 27.11.2026“
- Nur Android: Aktion „Schließen“ · Aktion „Fällig am, 27.11.2026“

### 63 · GewerkHinzufuegen

Route `trade/new` · iOS `IosGewerkHinzufuegen.dc.html` · Android `AndGewerkHinzufuegen.dc.html` · M10

- Beide: Aktion „Hinzufügen“ · Aktion „Photovoltaik“ · Aktion „Trockenbau“ · Aktion „Bodenleger“ · Aktion „Gerüstbau“ · Aktion „Küche“ · Aktion „Treppe“ · Aktion „Dachdecker“
- Nur iOS: Aktion „Abbrechen“
- Nur Android: Aktion „Schließen“

### 64 · Geldquelle

Route `costs/budget/new` · iOS `IosGeldquelle.dc.html` · Android `AndGeldquelle.dc.html` · M10

- Beide: Aktion „Sichern“ · Aktion „Zugesagt“ · Aktion „Geplant“
- Nur iOS: Aktion „Abbrechen“
- Nur Android: Aktion „Schließen“

### 65 · HausFragen

Route `project/new/questions` · iOS `IosHausFragen.dc.html` · Android `AndHausFragen.dc.html` · M10

- Beide: Aktion „Später“ · Aktion „Überspringen“ · Aktion „Ja, mit Keller Erdarbeiten für die Baugrube und Prüfung der Kellerabdichtung“ · Aktion „Nein, auf Bodenplatte Keine Kellerabdichtung zu prüfen“ · Aktion „Noch offen Kellerabdichtung bleibt vorerst in den Prüfungen“ · Aktion „Weiter“

### 66 · ZeitplanVorschau

Route `project/new/plan` · iOS `IosZeitplanVorschau.dc.html` · Android `AndZeitplanVorschau.dc.html` · M10

- Beide: Aktion „Zurück“ · Aktion „Gewerk hinzufügen“ · Aktion „Zeitplan übernehmen“
- Nur iOS: Aktion „Rohbau“ · Aktion „Zimmerer“ · Aktion „Dachdecker“ · Aktion „Photovoltaik“ · Aktion „Fenster & Türen“ · Aktion „Elektro“ · Aktion „Sanitär & Heizung“ · Aktion „Estrich“ · Aktion „Fliesen“ · Aktion „Maler“ · Aktion „Bodenleger“ · Aktion „Außenanlagen“ · Aktion „Erdarbeiten“

### 67 · PlanSteht

Route `project/new/done` · iOS `IosPlanSteht.dc.html` · Android `AndPlanSteht.dc.html` · UX-C

- Beide: Titel „Ihr Plan steht“ · Aktion „Angebote für Rohbau einholen“ · Aktion „Zur Übersicht“

### 68 · ZeitplanBalken

Route `schedule?view=bars` · iOS `IosZeitplanBalken.dc.html` · Android `AndZeitplanBalken.dc.html` · UX-D

- Beide: Aktion „Gewerk hinzufügen“ · Aktion „Profil, Max Mustermann“ · Aktion „Estrich Start KW 8 · Angebote bis 15.01.“ · Aktion „Fliesen & Maler Start März · jetzt je 3 Angebote einholen“ · Aktion „Übersicht“ · Aktion „Zeitplan“ · Aktion „Kosten“ · Aktion „Prüfungen, 2 fällig“ · Aktion „Dokumente“
- Nur iOS: Aktion „Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“ · Titel „Zeitplan“ · Tab „Liste“ · Tab „Balken“
- Nur Android: Aktion „Zeitplan, Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“ · Aktion „Liste“ · Aktion „Balken“

### 69 · ProtokollPruefen

Route `inspection/{trade}/review` · iOS `IosProtokollPruefen.dc.html` · Android `AndProtokollPruefen.dc.html` · UX-F

- Beide: Titel „Prüfpunkte“ · Titel „Offene Mängel (1)“ · Titel „Unterschriften“ · Aktion „Verbindlich abschließen“ · Aktion „Zurück“
- Nur iOS: Aktion „Abnahme abschließen“ · Titel „Protokoll prüfen“

### 70 · MailVorschau

Route `mail/preview` · iOS `IosMailVorschau.dc.html` · Android `AndMailVorschau.dc.html` · UX-G

- Beide: Aktion „Vorlagen“ · Aktion „Profil, Max Mustermann“ · Tab „Gewerke“ · Tab „Offene Mängel (3)“ · Aktion „Erinnern“ · Aktion „Als behoben markieren“ · Aktion „Behobene Mängel 3“ · Aktion „Übersicht“ · Aktion „Zeitplan“ · Aktion „Kosten“ · Aktion „Prüfungen, 2 fällig“ · Aktion „Dokumente“ · Aktion „Abbrechen“ · Aktion „Senden“
- Nur iOS: Aktion „Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“ · Titel „Prüfungen“
- Nur Android: Aktion „Prüfungen, Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“

### 71 · RechnungPruefen

Route `document/{id}/invoice` · iOS `IosRechnungPruefen.dc.html` · Android `AndRechnungPruefen.dc.html` · M10

- Beide: Aktion „Als bezahlt markieren“ · Aktion „Nur sichern“
- Nur iOS: Aktion „Abbrechen“ · Titel „2. Abschlagsrechnung“
- Nur Android: Aktion „Schließen“

### 72 · BezahltAus

Route `document/{id}/invoice/pay` · iOS `IosBezahltAus.dc.html` · Android `AndBezahltAus.dc.html` · M10

- Beide: Aktion „Abbrechen“ · Titel „Geldquellen“ · Aktion „Bezahlt sichern“
- Nur Android: Aktion „Schließen“

### 73 · BehobenMarkieren

Route `defects/{id}/resolve` · iOS `IosBehobenMarkieren.dc.html` · Android `AndBehobenMarkieren.dc.html` · UX-2

- Beide: Aktion „Vorlagen“ · Aktion „Profil, Max Mustermann“ · Tab „Gewerke“ · Tab „Offene Mängel (3)“ · Aktion „Erinnern“ · Aktion „Als behoben markieren“ · Aktion „Behobene Mängel 3“ · Aktion „Übersicht“ · Aktion „Zeitplan“ · Aktion „Kosten“ · Aktion „Prüfungen, 2 fällig“ · Aktion „Dokumente“ · Aktion „Behoben am, 18.12.2026“ · Aktion „Foto hinzufügen“ · Aktion „Abbrechen“
- Nur iOS: Aktion „Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“ · Titel „Prüfungen“
- Nur Android: Aktion „Prüfungen, Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“

### 74 · DokQuelle

Route `document/source` · iOS `IosDokQuelle.dc.html` · Android `AndDokQuelle.dc.html` · UX-2

- Beide: Aktion „Profil, Max Mustermann“ · Feld „Dokumente durchsuchen“
- Nur iOS: Aktion „Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“ · Titel „Dokumente“ · Aktion „Dokument hinzufügen“
- Nur Android: Aktion „Dokumente, Bauvorhaben wechseln, aktuell Einfamilienhaus · Musterweg 12“

### 75 · Messschritt

Route `inspection/{trade}/{check}/step/{n}` · iOS `IosMessschritt.dc.html` · Android `AndMessschritt.dc.html` · UX-2

- Beide: Titel „Gefälle jeder Leitung messen“ · Aktion „Foto“ · Aktion „Mangel“ · Aktion „In Ordnung“
- Beide, Galerie-Zustände (UX3-5): „Heizplan hinzufügen“ bzw. Aktion „Heizplan, Dokument öffnen“ (Schritt mit `document`); erledigter Druckwert mit Uhrzeit „10,0 bar · 10:02 Uhr“ (`measure.time`)
- Nur iOS: Aktion „Sanitär & Heizung“ · Titel „Gefälle Abwasser“
- Nur Android: Aktion „Schließen“

### 76 · FotoAnsicht

Route `photo/{owner}/{id}` · iOS `IosFotoAnsicht.dc.html` · Android `AndFotoAnsicht.dc.html` · UX-3

- Beide: Titel „Foto 1 von 2“ · Bild „Foto 1 von 2: Ortgang links nicht verklebt“
- Nur iOS: Aktion „Fertig“
- Nur Android: Aktion „Schließen“
