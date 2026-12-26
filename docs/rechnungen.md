# Rechnungen prüfen · Bezahlt aus mehreren Geldquellen

Wunsch des Nutzers (26.12.2026): Rechnungen sollen wie Angebote ausgelesen und gegen das Angebot (den Auftrag) geprüft werden. Wird eine Rechnung als bezahlt markiert, ändern sich Kosten und Finanzierung. Eine Rechnung kann aus mehreren Geldquellen bezahlt werden, z. B. 10.000 € Rechnung: 5.000 € aus Eigenkapital und 5.000 € aus dem Bankdarlehen; für die 5.000 € Eigenkapital fallen keine Darlehenszinsen an. Das soll die App abbilden.

Baut auf docs/abschlagszahlungen.md (Tabelle `payments`), docs/finanzierung.md (Tabelle `funding`, PR #100) und docs/angebot-auslesen.md (PDF lesen auf dem Gerät) auf. Branch `claude/rechnungen-pruefen` liegt auf dem Finanzierungs-Branch: erst #100 mergen.

Stand: Entwurf von Claude. Der Nutzer hat am 26.12.2026 08:25 (Berlin) geschrieben „Go with your recommendations“ und den Bau ohne vorherige Design-Freigabe erlaubt; er testet den Build auf dem iPhone 16e.

## Ablauf

1. Rechnung importieren wie bisher (Dokumente → Dokument hinzufügen, Typ „Rechnung“, Gewerk). Wie beim Angebot liest die App das PDF auf dem Gerät: Firma, Betrag (brutto), Rechnungsnummer, Datum, und ob es eine Schlussrechnung ist („Schlussrechnung“ im Text). Danach öffnet sich direkt Screen 71 „Rechnung prüfen“ mit Spinner „PDF wird gelesen …“ (wie AA-6).
2. Screen 71 zeigt, wozu die Rechnung gehört, und das Prüfergebnis gegen Angebot/Auftrag und Zahlungsplan. „Als bezahlt markieren“ öffnet Screen 72.
3. Screen 72 „Bezahlt aus“: Datum, und je zugesagter Geldquelle ein Betrag. Vorbefüllt wie bei der Bank üblich: erst das übrige Eigenkapital, dann das Darlehen mit dem größten nicht abgerufenen Rest. Sichern markiert Abschlag und Dokument als bezahlt; Kosten und Finanzierung rechnen sofort neu.

Weitere Einstiege: Antippen einer Rechnung in „Dokumente“ → Dokumentansicht bekommt die Aktion „Rechnung prüfen“ (öffnet 71). Screen 61 „Abschläge“: Abschlag mit Rechnung zeigt in der Unterzeile „Rechnung 18.400 €“; Screen 62 „Abschlag“ bekommt bei „Bezahlt“ eine Zeile „Bezahlt aus“ (öffnet 72), sobald das Projekt Geldquellen hat.

## Screens (Entwurf)

| Nr. | Screen | Route | Inhalt |
|---|---|---|---|
| 71 | Rechnung prüfen | `document/{id}/invoice` | Kopf „Rechnung prüfen“, Unterzeile „{Gewerk} · {Firma}“. Feld „Rechnungsbetrag (brutto)“ mit Zeile „Aus dem PDF übernommen. Bitte kurz prüfen.“ (nur wenn gelesen). „Gehört zu“: Chips mit den offenen Abschlägen des Gewerks („Material geliefert · 14.720 €“), „Schlussrechnung“, „Neuer Abschlag“. Vorauswahl: Schlussrechnung, wenn das PDF es sagt, sonst der offene Abschlag mit dem nächsten Betrag, sonst „Neuer Abschlag“ (Bezeichnung = Rechnungstitel). Karte „Prüfung“ mit Zeilen (Haken grün = passt, Warnzeichen gelb = Abweichung): „Firma wie im Auftrag“ / „Firma weicht ab: {gelesen} statt {Auftrag}“; Abschlag: „Wie vereinbart: 40 % = 14.720 €“ bzw. „3.680 € mehr als vereinbart (40 % = 14.720 €)“; Summe: „Abgerechnet mit dieser Rechnung: 47.840 € von 36.800 € Auftrag (130 %)“ (gelb über 100 %); Schlussrechnung: „Endpreis 37.950 € · 1.150 € mehr als das Angebot (+3,1 %)“, darunter „Schon bezahlt (2 Abschläge) 25.760 € · Noch zu zahlen 12.190 €“. Ohne Auftrag: Zeile „Für dieses Gewerk ist noch kein Angebot beauftragt.“ Hinweis bei Abweichung: „Nachtrag vereinbart? Sonst beim Handwerker nachfragen, bevor Sie zahlen.“ Knöpfe „Als bezahlt markieren“ (öffnet 72) und „Nur sichern“ (ordnet zu, bleibt offen). |
| 72 | Bezahlt aus | `document/{id}/invoice/pay`, `trade/{id}/payments/{pid}/pay` | Kopf „Bezahlt aus“, Unterzeile „{Bezeichnung} · {Betrag}“. Zeile „Bezahlt am“ (heute vorbefüllt). Abschnitt „Geldquellen“: je zugesagter Geldquelle (Icon der Art, Bezeichnung, Unterzeile „noch 30.000 € übrig“ bzw. „noch 380.000 € abrufbar · 3,45 %“) ein Betragsfeld. Zeile „Verteilt 10.000 € von 10.000 €“ (rot „Noch 1.200 € verteilen“ bzw. „1.200 € zu viel verteilt“; Sichern erst bei 0). Karte (grün), wenn Eigenkapital neben einem Darlehen eingesetzt ist: „5.000 € aus Eigenkapital statt Darlehen: spart ca. 173 € Zinsen im Jahr (Sparkasse Baudarlehen, 3,45 %).“ Ohne Geldquellen: nur „Bezahlt am“ und Hinweis „Geldquellen tragen Sie unter Kosten → Finanzierung ein.“ „Bezahlt sichern“ / „Abbrechen“; bei schon bezahlt zusätzlich „Als offen markieren“. |
| 56 | Finanzierung (geändert) | `costs/budget` | Darlehenszeile: „Zugesagt · 3,45 % · 125.000 € ausgezahlt“ zählt die Rechnungen mit. Karte „Zugesagt“ bekommt die Zeile „Zinsen gespart (geschätzt)“ „ca. 173 € im Jahr“, sobald es eine aufgeteilte Zahlung gibt. |
| 61/62 | Abschläge / Abschlag (geändert) | wie bisher | 61: Unterzeile „40 % · bezahlt am 28.11.2026 · Eigenkapital + Darlehen“, mit Rechnung „· Rechnung 18.400 €“, Warnzeichen bei Abweichung. 62: bei „Bezahlt“ Zeile „Bezahlt aus“ mit Zusammenfassung („Eigenkapital 5.000 € · Sparkasse 5.000 €“, sonst „Nicht aufgeteilt“), öffnet 71. |
| 7 | Dokumentansicht (Rechnung) | wie bisher | Bei `kind = invoice` Knopf „Rechnung prüfen“; Status „offen“/„bezahlt“ aus der Zuordnung. |

## Rechenregeln

- Erwarteter Betrag eines Abschlags wie bisher (Anteil × Auftrag oder fester Betrag). Abweichung = Rechnung − erwartet; „passt“, wenn |Abweichung| ≤ 1 € (Rundung).
- Abgerechnet = Σ Rechnungsbeträge (sonst geplante Beträge) aller bezahlten Abschläge + diese Rechnung; Warnung über 100 % des Auftrags.
- Schlussrechnung: Rechnungsbetrag = Endpreis (Gesamtsumme brutto, wie auf Schlussrechnungen üblich). Noch zu zahlen = Endpreis − Σ bezahlte Abschläge (nie unter 0). Wer nur den Restbetrag auf der Rechnung hat, ändert das Feld; die Zeile „Noch zu zahlen“ zeigt dann den Rest. Bezahlt sichern setzt `trades.finalPriceCents/finalPriceAt` und legt einen bezahlten Abschlag „Schlusszahlung“ mit dem Restbetrag an.
- Bezahlt (Kosten) für einen Abschlag = Rechnungsbetrag, wenn eine Rechnung zugeordnet ist, sonst der geplante Betrag. Ohne Endpreis: Noch offen = max(0, Auftrag − Σ bezahlt). Mit Endpreis wie bisher.
- Aufteilung: Σ Anteile = gezahlter Betrag (Pflicht zum Sichern). Vorbefüllung: Eigenkapital übrig (zuerst Eigenkapital-Quellen, dann Familie/Zuschuss/Sonstiges), Rest auf das Darlehen mit dem größten abrufbaren Rest.
- Ausgezahlt je Darlehen = `drawnCents` (von Hand, „vor der App“) + Σ Anteile dieses Darlehens aus bezahlten Zahlungen. Noch nicht abgerufen und Bereitstellungszins-Hinweis rechnen damit.
- Eigenkapital übrig (geschätzt) = max(0, Σ zugesagte Nicht-Darlehen − Σ Anteile auf Nicht-Darlehen − Bezahlt ohne Aufteilung). So bleibt die bisherige Schätzung für nicht aufgeteilte Zahlungen erhalten.
- Zinsen gespart (geschätzt, pro Jahr) = Σ über aufgeteilte Zahlungen mit mindestens einem Darlehensanteil: Eigenkapital-Anteil × höchster Zinssatz der beteiligten Darlehen. Ohne Zinssatz kein Wert. Bewusst eine Faustzahl, kein Zinsrechner (FI-D4).
- Prognose und Puffer ändern sich nur über den Rechnungsbetrag (Bezahlt statt geplant), nicht durch die Aufteilung.

## Daten (Backend)

- `payments`: neue Spalten `documentId` (varchar, optional), `invoiceCents` (integer, optional), `splits` (longtext, optional, JSON `[{"fundingId":"…","cents":500000}]`).
- `documents`: neue Spalten `invoiceNumber`, `invoiceDate` (varchar, optional), `invoiceFinal` (boolean, optional) für das Ausgelesene; `statusLabel` „offen“/„bezahlt“ wird beim Sichern gesetzt.
- Rechte unverändert (payments lead-only). Merge deployt die Spalten. Bis dahin lehnt der Server unbekannte Spalten ab (400) wie bei FI-D6: die Daten bleiben auf dem Gerät, jedes Sichern reiht die Zeilen erneut ein.
- Demo-Projekt: „2. Abschlagsrechnung“ (Fenster & Türen, 18.400 €) gehört zum Abschlag „Material geliefert“ (40 % = 14.720 €), bezahlt am 28.11.2026, Rechnung 18.400 €, Aufteilung Eigenkapital 9.200 € + Sparkasse Baudarlehen 9.200 €. Zeigt damit die Warnung „3.680 € mehr als vereinbart“ und die Ersparnis.

## Bewusst nicht (später möglich)

- Aufteilung bei „Weitere Ausgaben“ (Screen 54).
- Positionen der Rechnung einzeln gegen Angebotspositionen prüfen (nur Summen).
- Skonto und Sicherheitseinbehalt.

## Entscheidungen

| # | Entscheidung | Quelle |
|---|---|---|
| RE-D1 | Rechnung hängt an einem Abschlag (`payments`), nicht an einer neuen Tabelle: der Zahlungsplan bleibt die eine Wahrheit für „bezahlt“. | Claudes Empfehlung |
| RE-D2 | Aufteilung je Zahlung als JSON-Spalte `splits` statt eigener Tabelle: wenige Einträge, immer zusammen geschrieben. | Claudes Empfehlung |
| RE-D3 | Auszahlungen der Darlehen folgen aus den Aufteilungen (plus der Hand-Angabe), damit „Noch nicht abgerufen“ ohne Doppeleingabe stimmt. | Claudes Empfehlung |
| RE-D4 | Vorbefüllung Eigenkapital zuerst, dann Darlehen (Banken zahlen meist erst nach verbautem Eigenkapital); frei änderbar, z. B. 50/50. | Claudes Empfehlung |
| RE-D5 | Zinsersparnis nur als Faustzahl pro Jahr. | Claudes Empfehlung, wie FI-D4 |
| RE-D6 | Screens 71/72 und Änderungen an 7/56/61/62 nach M10-D5 (Golden aus der App, ≤ 1,5 % gegen die Vorlage, Seite-an-Seite-Bild unter docs/rechnungen/). Nummern 71/72, weil 70 (E-Mail-Vorschau) die letzte auf main ist. | wie M10 |
| RE-D7 | Demo-Daten (Abweichung vom Entwurf oben): „Material geliefert“ (14.720 €, bezahlt 28.11.2026) ist ohne Rechnung aufgeteilt, Eigenkapital 7.360 € + Sparkasse Baudarlehen 7.360 €. Die „2. Abschlagsrechnung“ (18.400 €, offen, fällig 22.12.) bleibt unzugeordnet und kann in Screen 71 geprüft werden (Vorauswahl „Nach Abnahme · 11.040 €“, Warnung „7.360 € mehr als vereinbart“). Grund: Mit der Rechnung am bezahlten Abschlag hätten sich Kosten (53), Übersicht und Dokumente (6, Zeile 1–34, „offen“) geändert; so ändern sich nur die gelisteten Screens 56/61/62, und die Prüfung ist live ausprobierbar. Finanzierung zeigt damit 7.360 € ausgezahlt, Noch nicht abgerufen 434.640 €, Eigenkapital übrig 54.840 €, Zinsen gespart 254 € im Jahr. | Claudes Entscheidung (am wenigsten invasiv) |
| RE-D8 | Dokumentansicht ist Screen 7 (nicht 13). Ihr Prototyp zeigt ein Angebot; der Knopf „Rechnung prüfen“ erscheint nur bei Rechnungen, daher bleiben Prototyp und Referenz von Screen 7 unverändert. | Claudes Entscheidung |
| RE-D9 | Texte gekürzt, damit nichts umbricht: Screen 56 „Zinsen gespart (geschätzt)“ zeigt „254 € im Jahr“ (ohne „ca.“, das Label sagt „geschätzt“); Screen 72 Unterzeile ohne Zinssatz („noch 372.640 € abrufbar“; der Zins steht in der grünen Karte); Screen 62 „Bezahlt aus“ nennt Quellen mit dem ersten Wort der Bezeichnung („Eigenkapital 7.360 € · Sparkasse 7.360 €“). Screen 62 zeigt „Bezahlt aus“ nur beim Bearbeiten eines bezahlten Abschlags, wenn das Projekt zugesagte Geldquellen hat. | Claudes Entscheidung |
| RE-D10 | Die gelesene Firma wird nicht gespeichert (keine Spalte im Entwurf): die Zeile „Firma wie im Auftrag“/„Firma weicht ab …“ erscheint nur direkt nach dem Import in derselben App-Sitzung (wie AA „Vorschlag“). | Claudes Entscheidung |
| RE-D11 | Screen 72 zeigt nur zugesagte Geldquellen; Vorbefüllung bei einer neuen Zahlung: Eigenkapital übrig (Nicht-Darlehen in Reihenfolge der Liste), Rest auf das Darlehen mit dem größten abrufbaren Rest. Ist die Zahlung schon aufgeteilt, stehen die gespeicherten Anteile drin. Prototyp 72 zeigt den von Hand auf 50/50 geänderten Zustand. | Claudes Entscheidung |
| RE-D12 | Merge mit main (26.12.2026): main belegt Zeile 70 mit „E-Mail-Vorschau“ (UX-G). „Rechnung prüfen“ und „Bezahlt aus“ sind deshalb Zeilen 71 und 72; Dateinamen und Routen bleiben, nur die Nummern in Doku und Kommentaren ändern sich (die Smoke-Bilder behalten ihre alten Dateinamen). Abschlag (62) trägt jetzt die Pflichtmarken von FB-18a und die Zeile „Bezahlt aus“: Vorlage zusammengeführt, Referenzen neu gerendert, Goldens neu. | Claudes Entscheidung |

## iOS (RE-I)

| # | Entscheidung | Quelle |
|---|---|---|
| RE-I1 | Screen 71 ist die Route `.invoice(documentId:)` (`document/{id}/invoice`), Screen 72 `.m10(.bezahltAus)`; 72 merkt sich, ob es aus 71 (Rechnung) oder aus 62 („Bezahlt aus“) kam. | Claudes Entscheidung |
| RE-I2 | Einstiege: nach „Zuordnen“ mit Typ Rechnung und Gewerk direkt Screen 71; in der PDF-Ansicht einer Rechnung der Knopf „Rechnung prüfen“ unter der Zuordnung; in „Dokumente“ öffnet eine Rechnung ohne Datei (Demo) und der Hinweis „Rechnung prüfen & zahlen“ Screen 71. Alles nur, wenn die Kosten sichtbar sind (Bauherr, Architekt). | Claudes Entscheidung |
| RE-I3 | Das PDF wird schon im „Zuordnen“-Blatt gelesen (wie beim Angebot, AA-6); Screen 71 übernimmt das Ergebnis, ein zweiter Spinner entfällt. | Claudes Entscheidung |
| RE-I4 | „Bezahlt am“ in 72 ohne Wochentag („26.12.2026“), wie in 62; der Prototyp zeigt „Sa, 26.12.2026“ (nur im Golden). | Claudes Entscheidung |
| RE-I5 | Beim Antippen eines Betragsfelds in 72 wird der vorbefüllte Betrag markiert, damit Tippen ihn ersetzt. | Claudes Entscheidung (beim Smoke-Test aufgefallen) |
| RE-I6 | Probe-Modus: `readDocument` wird weitergereicht, und `-BaupilotProbePdf <Pfad>` wählt eine echte Datei statt der leeren Seite, damit der Rechnungs-Leser im Simulator ohne Konto geprüft werden kann. Nur DEBUG. | Claudes Entscheidung |
| RE-I7 | Rechnungsbetrag mit Cent („18.437,50 €“) bleibt im Feld genau, Summen bleiben ganze Euro (`CostModel.field`). | Claudes Entscheidung |
| RE-I8 | Ein Betragsfeld auf 72 wird beim Verlassen wie überall geschrieben („9.200 €“, Cent nur wenn nicht ganz); getippt wird ohne Format. | Claudes Entscheidung |
| RE-I9 | Überschrift von 71/72: „Rechnung <Nummer>“, wenn das PDF eine Rechnungsnummer nennt, sonst der Dokumenttitel mit großem Anfangsbuchstaben, sonst „Rechnung“. Nie der rohe Dateiname in Kleinbuchstaben. | Claudes Entscheidung |
| RE-I10 | Vorauswahl „Gehört zu“ bleibt: verknüpfter Abschlag, sonst offener Abschlag mit dem nächsten Betrag. Kein Abgleich über „2. Abschlag“ im Titel: im Demo-Projekt ist der 2. Abschlag (Material geliefert) schon bezahlt, offen ist nur „Nach Abnahme · 11.040 €“, darum ist die Vorauswahl dort richtig. Die Prüfung meldet die Abweichung (7.360 € mehr als vereinbart). | Claudes Entscheidung |
| RE-I11 | 72 hat „Abbrechen“ oben links und unten als zweiten Knopf, wie der Prototyp IosBezahltAus.dc.html (beide vorhanden). | Prototyp |
| RE-I12 | Die Probe-Zeile oben links (Debug) blendet `-BaupilotProbeQuiet` aus, für Handtests und Smoke-Bilder. Die Smoke-Bilder 56/71/72 sind damit neu aufgenommen. | Claudes Entscheidung |
| RE-I13 | Die Zuordnen-Daten (Gewerk) kommen einen Moment nach dem Öffnen von 71 an; 71 setzt seinen Entwurf dann neu (Vorauswahl und Prüfung erscheinen sonst erst beim zweiten Öffnen). | Fehlerbehebung |
| RE-I14 | Wird eine Rechnung einem anderen Abschlag zugeordnet, ist der bisherige wieder offen: Verknüpfung, Rechnungsbetrag, Aufteilung und Bezahlt-Datum werden geleert (er war über diese Rechnung bezahlt). Ein Endpreis aus einer Schlussrechnung bleibt, bis die Schlussrechnung als offen markiert wird. | Nutzer-Rückmeldung (bekannte Grenze) |
| RE-I15 | Dokumente: eine einem Abschlag zugeordnete Rechnung endet in der Zeile auf „bezahlt“ oder „offen“, aus dem Abschlag gelesen (Demo-Rechnung eingeschlossen; ein fester Status im Text wird ersetzt). Nur für Rollen, die Kosten sehen; nicht zugeordnete Rechnungen bleiben wie sie sind. | Nutzer-Rückmeldung (bekannte Grenze) |
| RE-I16 | Versatz 71/72/61/62: der Prototyp wird mit 3x gerendert, Chrome rundet Inters Zeilenbox dort in Gerätepixeln (13 px: 15,67 statt 16 pt). Die einzeiligen Texte dieser Screens nutzen deshalb `browserLineBox` wie die Finanzierung (FI-I3); das Design-System bleibt unverändert. Mehrzeilige Texte (Faktor-Zeilenhöhe) bleiben wie sie sind. | Claudes Entscheidung |

### Goldens iOS (M10-D5, mittlere Kanalabweichung gegen die Vorlage)

| Screen | hell | dunkel | Bild |
|---|---|---|---|
| Rechnung prüfen (71) | 0,96 % | 0,92 % | [RechnungPruefen_ios.png](rechnungen/RechnungPruefen_ios.png) |
| Bezahlt aus (72) | 1,04 % | 0,92 % | [BezahltAus_ios.png](rechnungen/BezahltAus_ios.png) |
| Finanzierung (56) | 1,25 % | 1,15 % | [Budget_ios.png](rechnungen/Budget_ios.png) |
| Abschläge (61) | 1,36 % | 1,26 % | [Abschlaege_ios.png](rechnungen/Abschlaege_ios.png) |
| Abschlag (62) | 1,42 % | 1,37 % | [Abschlag_ios.png](rechnungen/Abschlag_ios.png) |
| Kosten (53, unverändert) | 1,24 % | 1,13 % | – |

Alle Werte liegen unter 1,5 % (RE-I16); die Toleranz ist unverändert. Vorher 71: 2,03 / 1,90 %, 61: 1,51 / 1,40 %, 62: 1,57 / 1,50 %.

Smoke-Test iPhone 16e (Simulator, Probe-Modus ohne Konto): [smoke_ios_70.png](rechnungen/smoke_ios_70.png) (PDF importiert, 18.400 € und Firma gelesen), [smoke_ios_71.png](rechnungen/smoke_ios_71.png) (50/50), [smoke_ios_56.png](rechnungen/smoke_ios_56.png) (Finanzierung danach: 425.440 € nicht abgerufen, 45.640 € Eigenkapital übrig, 571 € Zinsen gespart).

## Android (RE-A)

| # | Entscheidung |
|---|---|
| RE-A1 | Daten: `PaymentRecord` bekommt `documentId`, `invoiceCents`, `splits` (`List<PaymentSplit>`, auf dem Server JSON-Text über `ColumnKind.LongText`), dadurch liest Mock und Seeder die Fixture-Aufteilung direkt. `documents.invoiceNumber/invoiceDate/invoiceFinal` sind Sync-Extras (nicht im DTO, I7); `BackendRepository.finalInvoices()` liefert die als Schlussrechnung gespeicherten Dokumente. Bis zum Backend-Deploy lehnt der Server die Spalten ab (wie FI-D6); jedes Sichern reiht die Zeilen neu ein. |
| RE-A2 | Rechenregeln in `CostModel.funding(…, paid: List<PaidPayment>)` (Ausgezahlt, Noch nicht abgerufen, Eigenkapital übrig, Zinsen gespart) und `data/Invoices.kt` (`InvoiceModel`: Chips, Vorauswahl, Prüfzeilen, Restbeträge je Geldquelle, Vorbefüllung, Ersparnis; Texte in `InvoiceTexts`). „Bezahlt“ eines Abschlags = `paidCents` (Rechnung, sonst geplant). Die Summe „Abgerechnet“ warnt erst über Auftrag + 1 € (gleiche Rundungsgrenze wie die Abschlagszeile). |
| RE-A3 | Screen 56 zeigt die Darlehen mit `FundingSummary.shown(sources)` (ausgezahlt inkl. Aufteilungen); Screen 64 bearbeitet weiter den reinen Hand-Wert `drawnCents`, damit beim Sichern nichts doppelt zählt. |
| RE-A4 | „Eigenkapital übrig“ je Nicht-Darlehen auf 72: die nicht aufgeteilten Zahlungen werden in Listenreihenfolge (Eigenkapital zuerst) von den Quellen abgezogen; die Summe ist der Wert von 56. Für eine schon bezahlte Zahlung rechnet 72 ohne diese Zahlung. |
| RE-A5 | Routen: `invoice:{doc}` (71), `invoice-pay:{doc}/{p_<id>|final|new}/{cents}` (72 aus 71, Auswahl und Betrag in der Route, übersteht Prozessneustart), `payment-pay:{trade}/{pid}` (72 aus 62). Sichern auf 72 schließt 72 und 71. |
| RE-A6 | PDF lesen: Android liest wie bisher schon im „Zuordnen“-Formular (AA-6-Spinner direkt nach dem Import). Wird dort als „Rechnung“ mit Gewerk gesichert, öffnet sich statt der Rückkehr Screen 71; der Betrag kommt aus dem gespeicherten Dokument (vom PDF nur gefüllt, nie überschrieben), Firma/Nummer/Datum/Schlussrechnung aus dem Lese-Cache dieser Sitzung (RE-D10). Nummer und Datum werden beim Sichern auf 71/72 ins Dokument geschrieben, nur wenn dort noch keine stehen. `OfferTextReader` liest zusätzlich Rechnungsnummer („Rechnungsnummer“, „Rechnungs-Nr.“, „Rechnung Nr.“, „Re-Nr.“, Wert auch in der Folgezeile), Datum („Rechnungsdatum“ vor „Datum“, nicht „Lieferdatum“) und „Schlussrechnung“ (auch gesperrt gesetzt). |
| RE-A7 | Dokumentansicht: Importierte Rechnungen öffnen die PDF-Ansicht (Screen 7 gibt es nur für Fixture-Dokumente mit `viewer`, keines davon ist eine Rechnung); dort steht unter „Zuordnen“ die Zeile „Rechnung prüfen“ (öffnet 71). Eine Rechnung ohne Datei und ohne Viewer (die Demo-„2. Abschlagsrechnung“) öffnet 71 direkt aus der Dokumente-Liste, nur in der laufenden App (Snapshots/Platzhalter-Tests mit `AppActions.None` ohne Aktion, wie M8 D24); der Fällig-Banner filtert weiter auf „Rechnungen“ (M10 A-P5). |
| RE-A8 | Speichern (`LocalRepository.saveInvoice`, eine Transaktion): Ziel Abschlag → `documentId`/`invoiceCents` dort, die Rechnung wird von jedem anderen Abschlag gelöst. „Neuer Abschlag“ legt einen festen Betrag mit dem Dokumenttitel an (erneutes Sichern nimmt denselben). Schlussrechnung legt „Schlusszahlung“ mit dem Rest an (`amountCents` = `invoiceCents` = Rest) – auch bei „Nur sichern“, dann offen; erst „Bezahlt sichern“ setzt `trades.finalPriceCents/finalPriceAt`, „Als offen markieren“ entfernt den Endpreis wieder. Dokument: `statusLabel` „offen“/„bezahlt“ nach dem Zustand des Abschlags, `invoiceFinal`, `amount`. Nur Bauherr/Bauleitung (gleiche Meldung wie Abschläge). |
| RE-A9 | Screen 62: „Als offen“ (Schalter aus) löscht beim Sichern auch die Aufteilung. Die Zeile „Bezahlt aus“ erscheint nur beim Bearbeiten eines bezahlten Abschlags mit zugesagten Geldquellen; der Hinweis darunter rückt dann wie im Prototyp auf 16 (sonst wie bisher 24). Screen 61: Warnzeichen (16, `warnFg`) hinter der Unterzeile, wenn die Rechnung mehr als 1 € vom geplanten Betrag abweicht. |
| RE-A10 | Screen 71 ohne Auftrag: Zeile mit Warnzeichen, aber ohne „Nachtrag“-Hinweis (es gibt nichts, wovon abgewichen wird). |
| RE-A11 | Betragsfeld 72: `BaupilotOutlinedTextField` bekommt optionale Parameter (`minHeight`, `horizontalPadding`, `textAlign`, `floatingLabel`), Standardwerte unverändert, daher keine neue Galerie-Komponente. Leer = 0 €; unlesbar sperrt „Bezahlt sichern“ wie eine Abweichung. |
| RE-A12 | Snapshots: 72 rechnet mit „heute“ = 26.12.2026 (`ScreenCopy.Costs.PAY_SAMPLE_TODAY`) und zeigt die von Hand geänderte 50/50-Aufteilung des Prototyps (Vorbefüllung mit Eigenkapital höchstens halber Betrag). 71 zeigt die Demo-Rechnung als aus dem PDF gelesen (Firma „Fensterbau Weber“, 18.400 €). |
| RE-A13 | Wie RE-I14: der Abschlag, den eine Rechnung verlässt, ist wieder offen (Verknüpfung, Rechnungsbetrag, Aufteilung, Bezahlt-Datum geleert). |
| RE-A14 | Wie RE-I15: `DocumentsModel.withInvoiceStatus` setzt „bezahlt“/„offen“ ans Ende der Zeile einer zugeordneten Rechnung, nur mit `showsCosts` (Snapshots und Galerie unverändert). |

Goldens gegen die Vorlage (mittlere Kanalabweichung, `M10DesignCheckTest`):

| Screen | hell | dunkel |
|---|---|---|
| Kosten (53, unverändert) | 0,966 % | 0,895 % |
| Finanzierung (56, Budget) | 0,827 % | 0,809 % |
| Abschläge (61) | 0,903 % | 0,927 % |
| Abschlag (62) | 1,03 % | 0,99 % |
| Rechnung prüfen (71) | 1,088 % | 1,001 % |
| Bezahlt aus (72) | 1,134 % | 1,036 % |

Seite-an-Seite (App hell | Vorlage hell | App dunkel | Vorlage dunkel): docs/rechnungen/Budget_android.png, Abschlaege_android.png, Abschlag_android.png, RechnungPruefen_android.png, BezahltAus_android.png.
