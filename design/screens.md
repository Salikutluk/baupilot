# Screen-Inventar Baupilot

51 Screens je Plattform (34 aus dem Design-Canvas, 16 neu in M10, „Konto erstellen“ nach M10 am 06.12.2026), je hell + dunkel = 204 Referenzbilder (1170 × 2532 px, 390 × 844 @3x).

| Nr. | Screen | iOS-Quelle | Android-Quelle | Referenz | Route | Milestone |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Login | prototype/Main.dc.html | prototype/AndLogin.dc.html | reference/{ios,android}/Login_{light,dark}.png | `login` | M2 |
| 2 | Übersicht | prototype/IosHome.dc.html | prototype/AndHome.dc.html | reference/{ios,android}/Home_{light,dark}.png | `home (Tab 1)` | M2 |
| 3 | Zeitplan | prototype/IosZeitplan.dc.html | prototype/AndZeitplan.dc.html | reference/{ios,android}/Zeitplan_{light,dark}.png | `schedule (Tab 2)` | M2 |
| 4 | Profil & Einstellungen | prototype/IosProfil.dc.html | prototype/AndProfil.dc.html | reference/{ios,android}/Profil_{light,dark}.png | `profile` | M2 |
| 5 | Gewerk-Detail Estrich | prototype/IosGewerk.dc.html | prototype/AndGewerk.dc.html | reference/{ios,android}/Gewerk_{light,dark}.png | `trade/{id}` | M3 |
| 6 | Dokumente | prototype/IosDokumente.dc.html | prototype/AndDokumente.dc.html | reference/{ios,android}/Dokumente_{light,dark}.png | `documents (Tab 5)` | M3 |
| 7 | Dokument ansehen | prototype/IosDokViewer.dc.html | prototype/AndDokViewer.dc.html | reference/{ios,android}/DokViewer_{light,dark}.png | `document/{id}` | M3 |
| 8 | Angebote vergleichen | prototype/IosVergleich.dc.html | prototype/AndVergleich.dc.html | reference/{ios,android}/Vergleich_{light,dark}.png | `trade/{id}/compare` | M3 |
| 9 | Mitteilungen | prototype/IosMitteilungen.dc.html | prototype/AndMitteilungen.dc.html | reference/{ios,android}/Mitteilungen_{light,dark}.png | `notifications` | M3 |
| 10 | Abnahmen je Gewerk | prototype/IosAbnGewerke.dc.html | prototype/AndAbnGewerke.dc.html | reference/{ios,android}/AbnGewerke_{light,dark}.png | `inspections (Tab 4)` | M4 |
| 11 | Fenster – Elemente | prototype/IosAbnElemente.dc.html | prototype/AndAbnElemente.dc.html | reference/{ios,android}/AbnElemente_{light,dark}.png | `inspection/windows` | M4 |
| 12 | Prüfschritt F8 | prototype/IosAbnPruefung.dc.html | prototype/AndAbnPruefung.dc.html | reference/{ios,android}/AbnPruefung_{light,dark}.png | `inspection/windows/{el}/step/{n}` | M4 |
| 13 | Mangel erfassen | prototype/IosAbnMangel.dc.html | prototype/AndAbnMangel.dc.html | reference/{ios,android}/AbnMangel_{light,dark}.png | `defect/new` | M4 |
| 14 | Abnahme & Unterschrift | prototype/IosAbnSignatur.dc.html | prototype/AndAbnSignatur.dc.html | reference/{ios,android}/AbnSignatur_{light,dark}.png | `inspection/{id}/sign` | M4 |
| 15 | Offene Mängel & Fristen | prototype/IosAbnMaengel.dc.html | prototype/AndAbnMaengel.dc.html | reference/{ios,android}/AbnMaengel_{light,dark}.png | `defects` | M4 |
| 16 | Erdarbeiten – Protokoll | prototype/IosErd.dc.html | prototype/AndErd.dc.html | reference/{ios,android}/Erd_{light,dark}.png | `inspection/earthworks` | M5 |
| 17 | Rohbau – Übersicht | prototype/IosRohbau.dc.html | prototype/AndRohbau.dc.html | reference/{ios,android}/Rohbau_{light,dark}.png | `inspection/shell` | M5 |
| 18 | Rohbau – Maße & Lot | prototype/IosRohbauMasse.dc.html | prototype/AndRohbauMasse.dc.html | reference/{ios,android}/RohbauMasse_{light,dark}.png | `inspection/shell/measure` | M5 |
| 19 | Zimmerer – Dachstuhl | prototype/IosZimmerer.dc.html | prototype/AndZimmerer.dc.html | reference/{ios,android}/Zimmerer_{light,dark}.png | `inspection/carpentry` | M5 |
| 20 | Elektro – Übersicht | prototype/IosElUebersicht.dc.html | prototype/AndElUebersicht.dc.html | reference/{ios,android}/ElUebersicht_{light,dark}.png | `inspection/electrical` | M5 |
| 21 | Raumprüfung Küche | prototype/IosElRaum.dc.html | prototype/AndElRaum.dc.html | reference/{ios,android}/ElRaum_{light,dark}.png | `inspection/electrical/room/{id}` | M5 |
| 22 | Zählerschrank & FI-Test | prototype/IosElVerteiler.dc.html | prototype/AndElVerteiler.dc.html | reference/{ios,android}/ElVerteiler_{light,dark}.png | `inspection/electrical/panel` | M5 |
| 23 | Rauchwarnmelder | prototype/IosElRauchmelder.dc.html | prototype/AndElRauchmelder.dc.html | reference/{ios,android}/ElRauchmelder_{light,dark}.png | `inspection/electrical/smoke` | M5 |
| 24 | Sanitär & Heizung – Übersicht | prototype/IosSanUebersicht.dc.html | prototype/AndSanUebersicht.dc.html | reference/{ios,android}/SanUebersicht_{light,dark}.png | `inspection/plumbing` | M6 |
| 25 | Gefälle Abwasser | prototype/IosSanGefaelle.dc.html | prototype/AndSanGefaelle.dc.html | reference/{ios,android}/SanGefaelle_{light,dark}.png | `inspection/plumbing/slope/{sec}` | M6 |
| 26 | Druckprobe Trinkwasser | prototype/IosSanDruck.dc.html | prototype/AndSanDruck.dc.html | reference/{ios,android}/SanDruck_{light,dark}.png | `inspection/plumbing/pressure` | M6 |
| 27 | Bad OG – Objekte | prototype/IosSanBad.dc.html | prototype/AndSanBad.dc.html | reference/{ios,android}/SanBad_{light,dark}.png | `inspection/plumbing/room/{id}` | M6 |
| 28 | Estrich – Übersicht | prototype/IosEsUebersicht.dc.html | prototype/AndEsUebersicht.dc.html | reference/{ios,android}/EsUebersicht_{light,dark}.png | `inspection/screed` | M6 |
| 29 | Ebenheit messen | prototype/IosEsEbenheit.dc.html | prototype/AndEsEbenheit.dc.html | reference/{ios,android}/EsEbenheit_{light,dark}.png | `inspection/screed/flatness` | M6 |
| 30 | Aufheizen & Belegreife | prototype/IosEsBelegreife.dc.html | prototype/AndEsBelegreife.dc.html | reference/{ios,android}/EsBelegreife_{light,dark}.png | `inspection/screed/readiness` | M6 |
| 31 | Fliesen – Übersicht | prototype/IosFlUebersicht.dc.html | prototype/AndFlUebersicht.dc.html | reference/{ios,android}/FlUebersicht_{light,dark}.png | `inspection/tiles` | M6 |
| 32 | Raumprüfung Bad | prototype/IosFlBad.dc.html | prototype/AndFlBad.dc.html | reference/{ios,android}/FlBad_{light,dark}.png | `inspection/tiles/room/{id}` | M6 |
| 33 | Maler – Übersicht | prototype/IosMaUebersicht.dc.html | prototype/AndMaUebersicht.dc.html | reference/{ios,android}/MaUebersicht_{light,dark}.png | `inspection/painting` | M6 |
| 34 | Raumprüfung Wohnen | prototype/IosMaRaum.dc.html | prototype/AndMaRaum.dc.html | reference/{ios,android}/MaRaum_{light,dark}.png | `inspection/painting/room/{id}` | M6 |
| 35 | Bauvorhaben anlegen | prototype/IosProjektAnlegen.dc.html | prototype/AndProjektAnlegen.dc.html | reference/{ios,android}/ProjektAnlegen_{light,dark}.png | `project/new` | M10 |
| 36 | Bauvorhaben wechseln | prototype/IosProjektWechseln.dc.html | prototype/AndProjektWechseln.dc.html | reference/{ios,android}/ProjektWechseln_{light,dark}.png | `projects` (Blatt) | M10 |
| 37 | Beteiligte einladen | prototype/IosMitgliedEinladen.dc.html | prototype/AndMitgliedEinladen.dc.html | reference/{ios,android}/MitgliedEinladen_{light,dark}.png | `project/invite` | M10 |
| 38 | Profil bearbeiten | prototype/IosProfilBearbeiten.dc.html | prototype/AndProfilBearbeiten.dc.html | reference/{ios,android}/ProfilBearbeiten_{light,dark}.png | `profile/edit` | M10 |
| 39 | Konto | prototype/IosKonto.dc.html | prototype/AndKonto.dc.html | reference/{ios,android}/Konto_{light,dark}.png | `settings/account` | M10 |
| 40 | Benachrichtigungen | prototype/IosBenachrichtigungen.dc.html | prototype/AndBenachrichtigungen.dc.html | reference/{ios,android}/Benachrichtigungen_{light,dark}.png | `settings/notifications` | M10 |
| 41 | Daten exportieren | prototype/IosDatenexport.dc.html | prototype/AndDatenexport.dc.html | reference/{ios,android}/Datenexport_{light,dark}.png | `settings/export` | M10 |
| 42 | Hilfe | prototype/IosHilfe.dc.html | prototype/AndHilfe.dc.html | reference/{ios,android}/Hilfe_{light,dark}.png | `settings/help` | M10 |
| 43 | Vorlagen | prototype/IosVorlagen.dc.html | prototype/AndVorlagen.dc.html | reference/{ios,android}/Vorlagen_{light,dark}.png | `templates` | M10 |
| 44 | Behobene Mängel | prototype/IosBehobeneMaengel.dc.html | prototype/AndBehobeneMaengel.dc.html | reference/{ios,android}/BehobeneMaengel_{light,dark}.png | `defects/resolved` | M10 |
| 45 | Anleitung | prototype/IosAnleitung.dc.html | prototype/AndAnleitung.dc.html | reference/{ios,android}/Anleitung_{light,dark}.png | `inspection/{id}/guide` | M10 |
| 46 | Dokumente nach Gewerk | prototype/IosDokumenteNachGewerk.dc.html | prototype/AndDokumenteNachGewerk.dc.html | reference/{ios,android}/DokumenteNachGewerk_{light,dark}.png | `documents/by-trade` | M10 |
| 47 | Gewerk-Menü | prototype/IosGewerkMenue.dc.html | prototype/AndGewerkMenue.dc.html | reference/{ios,android}/GewerkMenue_{light,dark}.png | `trade/{id}/menu` | M10 |
| 48 | Termine bearbeiten | prototype/IosTermineBearbeiten.dc.html | prototype/AndTermineBearbeiten.dc.html | reference/{ios,android}/TermineBearbeiten_{light,dark}.png | `trade/{id}/dates` | M10 |
| 49 | Firma hinzufügen | prototype/IosFirmaHinzufuegen.dc.html | prototype/AndFirmaHinzufuegen.dc.html | reference/{ios,android}/FirmaHinzufuegen_{light,dark}.png | `trade/{id}/firm` | M10 |
| 50 | Leerzustand ohne Bauvorhaben | prototype/IosLeerzustand.dc.html | prototype/AndLeerzustand.dc.html | reference/{ios,android}/Leerzustand_{light,dark}.png | `empty` | M10 |
| 51 | Konto erstellen | prototype/IosRegistrieren.dc.html | prototype/AndRegistrieren.dc.html | reference/{ios,android}/Registrieren_{light,dark}.png | `register` | M10 |
| 52 | Plan anpassen | prototype/IosPlanAnpassen.dc.html | prototype/AndPlanAnpassen.dc.html | reference/{ios,android}/PlanAnpassen_{light,dark}.png | `trade/{id}/replan` | M10 |
| 53 | Kosten | prototype/IosKosten.dc.html | prototype/AndKosten.dc.html | reference/{ios,android}/Kosten_{light,dark}.png | `costs (Tab 3)` | M10 |
| 54 | Ausgabe hinzufügen | prototype/IosAusgabe.dc.html | prototype/AndAusgabe.dc.html | reference/{ios,android}/Ausgabe_{light,dark}.png | `costs/expense/new` | M10 |
| 55 | Endpreis eintragen | prototype/IosEndpreis.dc.html | prototype/AndEndpreis.dc.html | reference/{ios,android}/Endpreis_{light,dark}.png | `trade/{id}/final-price` | M10 |
| 56 | Finanzierung | prototype/IosBudget.dc.html | prototype/AndBudget.dc.html | reference/{ios,android}/Budget_{light,dark}.png | `costs/budget` | M10 |
| 57 | Eigenleistung | prototype/IosEigenleistung.dc.html | prototype/AndEigenleistung.dc.html | reference/{ios,android}/Eigenleistung_{light,dark}.png | `trade/{id}/self` | M10 |
| 58 | Gewerk in Eigenleistung | prototype/IosGewerkEigen.dc.html | prototype/AndGewerkEigen.dc.html | reference/{ios,android}/GewerkEigen_{light,dark}.png | `trade/{id}` (Eigenleistung) | M10 |
| 59 | Eigener Prüfpunkt | prototype/IosEigenerPruefpunkt.dc.html | prototype/AndEigenerPruefpunkt.dc.html | reference/{ios,android}/EigenerPruefpunkt_{light,dark}.png | `inspection/{id}/own/{pointId}` | M10 |
| 60 | Foto hinzufügen | prototype/IosFotoQuelle.dc.html | prototype/AndFotoQuelle.dc.html | reference/{ios,android}/FotoQuelle_{light,dark}.png | `photo/source` (Blatt) | M10 |
| 61 | Abschläge | prototype/IosAbschlaege.dc.html | prototype/AndAbschlaege.dc.html | reference/{ios,android}/Abschlaege_{light,dark}.png | `trade/{id}/payments` | M10 |
| 62 | Abschlag | prototype/IosAbschlag.dc.html | prototype/AndAbschlag.dc.html | reference/{ios,android}/Abschlag_{light,dark}.png | `trade/{id}/payments/new` | M10 |
| 63 | Gewerk hinzufügen | prototype/IosGewerkHinzufuegen.dc.html | prototype/AndGewerkHinzufuegen.dc.html | reference/{ios,android}/GewerkHinzufuegen_{light,dark}.png | `trade/new` | M10 |
| 64 | Geldquelle | prototype/IosGeldquelle.dc.html | prototype/AndGeldquelle.dc.html | reference/{ios,android}/Geldquelle_{light,dark}.png | `costs/budget/new` | M10 |
| 65 | Fragen zum Bauvorhaben | prototype/IosHausFragen.dc.html | prototype/AndHausFragen.dc.html | reference/{ios,android}/HausFragen_{light,dark}.png | `project/new/questions` | M10 |
| 66 | Ihr Zeitplan | prototype/IosZeitplanVorschau.dc.html | prototype/AndZeitplanVorschau.dc.html | reference/{ios,android}/ZeitplanVorschau_{light,dark}.png | `project/new/plan` | M10 |
| 67 | Ihr Plan steht | prototype/IosPlanSteht.dc.html | prototype/AndPlanSteht.dc.html | reference/{ios,android}/PlanSteht_{light,dark}.png | `project/new/done` | UX-C |
| 68 | Zeitplan · Balken | prototype/IosZeitplanBalken.dc.html | prototype/AndZeitplanBalken.dc.html | reference/{ios,android}/ZeitplanBalken_{light,dark}.png | `schedule?view=bars` | UX-D |
| 69 | Protokoll prüfen | prototype/IosProtokollPruefen.dc.html | prototype/AndProtokollPruefen.dc.html | reference/{ios,android}/ProtokollPruefen_{light,dark}.png | `inspection/{trade}/review` | UX-F |
| 70 | E-Mail-Vorschau | prototype/IosMailVorschau.dc.html | prototype/AndMailVorschau.dc.html | reference/{ios,android}/MailVorschau_{light,dark}.png | `mail/preview` (Blatt) | UX-G |
| 71 | Rechnung prüfen | prototype/IosRechnungPruefen.dc.html | prototype/AndRechnungPruefen.dc.html | reference/{ios,android}/RechnungPruefen_{light,dark}.png | `document/{id}/invoice` | M10 |
| 72 | Bezahlt aus | prototype/IosBezahltAus.dc.html | prototype/AndBezahltAus.dc.html | reference/{ios,android}/BezahltAus_{light,dark}.png | `document/{id}/invoice/pay` | M10 |
| 73 | Als behoben markieren | prototype/IosBehobenMarkieren.dc.html | prototype/AndBehobenMarkieren.dc.html | reference/{ios,android}/BehobenMarkieren_{light,dark}.png | `defects/{id}/resolve` (Blatt/Dialog) | UX-2 |
| 74 | Dokument hinzufügen | prototype/IosDokQuelle.dc.html | prototype/AndDokQuelle.dc.html | reference/{ios,android}/DokQuelle_{light,dark}.png | `document/source` (Blatt) | UX-2 |
| 75 | Messschritt | prototype/IosMessschritt.dc.html | prototype/AndMessschritt.dc.html | reference/{ios,android}/Messschritt_{light,dark}.png | `inspection/{trade}/{check}/step/{n}` (Messschritt eines eigenen Bauvorhabens) | UX-2 |
| 76 | Foto ansehen | prototype/IosFotoAnsicht.dc.html | prototype/AndFotoAnsicht.dc.html | reference/{ios,android}/FotoAnsicht_{light,dark}.png | `photo/{owner}/{id}` (Vollbild, alle Fotos) | UX-3 |
| 77 | Firmen | prototype/IosFirmen.dc.html | prototype/AndFirmen.dc.html | reference/{ios,android}/Firmen_{light,dark}.png | `firms` | M10 |
| 78 | Firma | prototype/IosFirma.dc.html | prototype/AndFirma.dc.html | reference/{ios,android}/Firma_{light,dark}.png | `firm/{id}` | M10 |
| 79 | Zuordnen · Angebot | prototype/IosZuordnen.dc.html | prototype/AndZuordnen.dc.html | reference/{ios,android}/Zuordnen_{light,dark}.png | `document/{id}/details` (Blatt) | M10 |

Dunkel-Varianten (`*Dark.dc.html`) sind Hüllen: derselbe Screen mit `dark = true`.

Interaktive Parameter im Prototyp: `RohbauMasse.toleranz` (12 mm, 1–30), `EsEbenheit.grenzwert` (4 mm, 1–15), `SanGefaelle.soll` (1,0 %, 0,5–3).

## N1-Routen (vorläufig)

Entwurf – fachliche Prüfung ausstehend. Inhalte aus `fixtures/n1-content.json` (Entscheidung des Nutzers vom 06.12.2026: eigene Datei, vorläufig). Keine neuen Screens, Referenzen oder Prototypen: die Routen öffnen bestehende Screen-Typen. Ohne die Datei bleiben die Zeilen Platzhalter.

- Prüfschritt (Typ wie Nr. 12, AbnPruefung), Fenster: `inspection/windows/{el}/step/{n}` für F1–F7 und F9 (F8 bleibt aus `fixtures/baupilot.json`)
- Prüfschritt (Typ wie Nr. 12, AbnPruefung), andere Gewerke: `inspection/{trade}/{check}/step/{n}` – `shell/earthElectrode`, `shell/basementSealing`, `shell/masonry`, `shell/openings`, `shell/lintels`, `shell/reinforcement`, `shell/deliveryNotes`, `electrical/protocol`, `electrical/circuitList`, `plumbing/insulation`, `plumbing/floorHeating`, `plumbing/heatPump`, `screed/height`, `screed/edgeStrip`, `screed/cracks`, `tiles/showerSealing`, `tiles/wallSealing`, `tiles/spareTiles`
- Raumprüfung (Typ wie Nr. 21, ElRaum): `inspection/electrical/room/living`, `inspection/electrical/room/bath`
- Objekte (Typ wie Nr. 27, SanBad): `inspection/plumbing/room/guestWcKitchen`
- Raumprüfung (Typ wie Nr. 32, FlBad): `inspection/tiles/room/guestWc`, `inspection/tiles/room/kitchen`, `inspection/tiles/room/hall`
- Raumprüfung (Typ wie Nr. 34, MaRaum): `inspection/painting/room/kitchen`, `inspection/painting/room/hall`, `inspection/painting/room/bedroom`, `inspection/painting/room/children`, `inspection/painting/room/bath`
