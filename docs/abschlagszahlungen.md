# Abschlagszahlungen je Gewerk

Wunsch des Nutzers (18.12.2026): Abschlagszahlungen erfassen können, z. B. 30 % der Auftragssumme, wenn das Material auf die Baustelle geliefert wird, oder beim Rohbau ein Abschlag je fertigem Geschoss. Gehört zu Kosten und Ausgaben. Baut auf docs/kosten-endpreis.md (dort unter „Bewusst nicht“ zurückgestellt) und docs/eigenleistung.md auf.

## Screens (freigegeben 18.12.2026)

| Nr. | Screen | Route | Inhalt |
|---|---|---|---|
| 61 | Abschläge | `trade/{id}/payments` | Titel Gewerk, Unterzeile „{Firma} · Auftrag {Summe}“; Karte „Bisher bezahlt“ (Summe, „70 % des Auftrags · 2 von 3 Abschlägen“, Balken, Zeile „Noch offen“); Abschnitt „Abschläge“ mit „N % verplant“ und je Zeile Haken (bezahlt) oder Kreis (offen), Bezeichnung, „30 % · bezahlt am 02.10.2026“ bzw. „· noch offen“, Betrag; Zeile „Endpreis“ (öffnet Screen 55); Hinweis „Nach der Abnahme bleibt nur die Schlusszahlung: Endpreis minus Abschläge.“; Knopf „Abschlag hinzufügen“. |
| 62 | Abschlag | `trade/{id}/payments/new` | „Wofür?“ (Freitext, Pflicht) mit Vorschlägen „Anzahlung“, „Material geliefert“, „Geschoss fertig“, „Nach Abnahme“; Umschalter „% vom Auftrag“ / „Fester Betrag“, Feld mit Umrechnung „= 14.720 € von 36.800 € (Auftrag …)“; Schalter „Bezahlt“ (Zählt dann zu „Bezahlt“ in den Kosten) mit „Bezahlt am“ (heute vorbefüllt); Hinweis „Steht so im Vertrag? Beim Rohbau z. B. je Geschoss einen Abschlag anlegen.“ Antippen einer Zeile in Screen 61 öffnet denselben Screen zum Bearbeiten/Löschen. |
| 53 | Kosten (geändert) | `costs` | Gewerk mit Abschlägen: Unterzeile „2 von 3 Abschlägen bezahlt“, Badge „70 % bezahlt“. Zeilen beauftragter Gewerke (mit oder ohne Endpreis) öffnen Screen 61; Gewerke ohne Auftrag weiter „Endpreis eintragen“, Eigenleistung weiter Screen 58. |
| 55 | Endpreis eintragen (geändert) | `trade/{id}/final-price` | Bei Abschlägen zusätzlich Kasten „Schon bezahlt (N Abschläge) … / Schlusszahlung …“. |

## Rechenregeln

- Betrag eines Abschlags = Anteil × Auftragssumme (beauftragtes Angebot), gerundet auf Cent; oder fester Betrag.
- Gewerk mit Auftrag, ohne Endpreis: Bezahlt += Σ bezahlte Abschläge; Noch offen = max(0, Auftrag − Σ bezahlte Abschläge).
- Gewerk mit Endpreis: Bezahlt = Endpreis (wie bisher); Schlusszahlung = Endpreis − Σ bezahlte Abschläge.
- Prognose und Puffer ändern sich durch Abschläge nicht (Geld wandert von „Noch offen“ nach „Bezahlt“).
- „N % verplant“ = Σ Anteile (feste Beträge umgerechnet); über 100 % ist erlaubt, Hinweis im Formular.
- Abschläge nur für Gewerke mit Auftrag und nicht für Eigenleistung.
- Demo-Projekt: Fenster & Türen (Auftrag 36.800 €) mit Anzahlung 30 % (bezahlt 02.10.2026), Material geliefert 40 % (bezahlt 28.11.2026), Nach Abnahme 30 % (offen). Rohbau mit Abschlägen je Geschoss, alle bezahlt (Endpreis vorhanden, ändert keine Summen). Dadurch: Bezahlt 202.520 €, Beauftragt, noch offen 32.640 €; Prognose 286.948 € und Puffer 405.052 € bleiben.

## Daten (Backend)

- Neue Tabelle `payments`: `id`, `tradeId`, `title`, `percentBp` (Integer, optional, 4000 = 40 %), `amountCents` (Integer, optional, bei festem Betrag), `paidAt` (ISO-Datum, optional), `createdBy`, plus Standardspalten (`projectId`, `sortKey`, `stamps`, `deleted`). Rechte wie `expenses`: nur Bauherr und Bauleitung lesen und schreiben.

## Entscheidungen

| # | Entscheidung | Quelle |
|---|---|---|
| AZ-D1 | Abschläge als Zahlungsplan je Gewerk (geplant + bezahlt), nicht als einzelne Ausgaben, damit Anteile aus dem Vertrag und offene Raten sichtbar sind. | Claudes Vorschlag |
| AZ-D2 | Mit Endpreis gilt das Gewerk weiter als ganz bezahlt; die Abschläge zeigen nur, wie viel davon schon geflossen ist (Schlusszahlung). | Claudes Vorschlag |
| AZ-D3 | Einstieg nur über Kosten (Gewerk-Zeile), keine neue Zeile im Gewerk-Menü. | Claudes Vorschlag |
| AZ-D4 | Screens 61/62 und die geänderten 53/55 nach M10-D5 (Golden aus der App, ≤ 1,5 %). Nummern 59/60 sind für eigene Prüfpunkte reserviert. | wie M10 |

## Umsetzung Android (Branch `claude/abschlagszahlungen-android`, Entwurf freigegeben 18.12.2026 18:37 UTC)

| # | Entscheidung | Quelle |
|---|---|---|
| AZ-A1 | Demo-Rohbau: „Bodenplatte“ 20 % (15.05.2026), „Keller“ 20 % (19.06.), „Erdgeschoss“ 25 % (07.08.), „Obergeschoss“ 25 % (25.09.), „Schlusszahlung“ 10 % (30.10.), alle bezahlt. „Keller“/„Obergeschoss“ statt „Kellergeschoss“/„Obergeschoss und Dach“, weil der Fixture-Test jeden Text aus den Prototypen verlangt. Fixture unter `costs.payments` (wie KO-A1), `paidAt` ist ISO wie `date`. | Claudes Entscheidung |
| AZ-A2 | Screen 61 „Noch offen“ = (Endpreis, sonst Auftrag) − bezahlte Abschläge, nie unter 0. Mit Endpreis zeigt die Zeile „Endpreis“ „Schlusszahlung X“ und den Endpreis statt „Offen“; sie öffnet Screen 55 über Screen 61. | Claudes Entscheidung |
| AZ-A3 | Neuer Abschlag: „Bezahlt“ aus, „Bezahlt am“ mit heute vorbefüllt und nur bei „Bezahlt“ sichtbar. Fester Betrag: Unterzeile „Fester Betrag · …“, Umrechnung „= 40 % von 36.800 € (Auftrag …)“. | Claudes Entscheidung |
| AZ-A4 | Meldungen: „Abschlag gesichert.“, „Abschlag gelöscht.“, „Bitte eintragen, wofür der Abschlag ist.“, „Bitte einen Anteil eingeben, z. B. 30 %.“; ungültiger Betrag/Datum wie bei Ausgaben. Handwerker: „Kosten ändern können Bauherr und Bauleitung.“ | Claudes Entscheidung |
| AZ-A5 | Über 100 %: Hinweis (gelb) „Damit sind N % des Auftrags verplant.“ unter dem Feld; Sichern bleibt möglich. | Claudes Entscheidung |
| AZ-A6 | Summen in ganzen Prozent („70 % bezahlt“, „100 % verplant“), der Anteil eines Abschlags wie eingegeben („12,5 %“). | Claudes Entscheidung |
| AZ-A7 | Kasten im Endpreis-Blatt nur mit mindestens einem bezahlten Abschlag; Einzahl „(1 Abschlag)“; die Schlusszahlung rechnet mit dem eingetippten Preis. | Claudes Entscheidung |
| AZ-A8 | „202.520 € bezahlt“ auf der Übersicht: Fixture-Text und die Prototypen AndHome/IosHome angepasst (wie bei der Eigenleistung); die Referenzen der Übersicht bleiben (KO-D2). | Claudes Entscheidung |
| AZ-A9 | `SegmentedButtons` hat ein optionales Häkchen-Icon (18, Abstand 8) für „% vom Auftrag“; bisherige Verwendungen unverändert. Neues Icon `ic_check_w24`. | Claudes Entscheidung |
| AZ-A10 | Kosten-Zeilen mit beauftragtem Angebot öffnen Screen 61 (auch mit Endpreis); Abschläge von Gewerken ohne Auftrag oder in Eigenleistung bleiben gespeichert, zählen aber nicht. | Claudes Entscheidung |

### Golden-Abweichungen Android (M10-D5, Grenze 1,5 %)

| Screen | hell | dunkel | Bild |
|---|---|---|---|
| Abschläge (61) | 0,88 % | 0,90 % | [Abschlaege_android.png](abschlagszahlungen/Abschlaege_android.png) |
| Abschlag (62) | 0,96 % | 0,93 % | [Abschlag_android.png](abschlagszahlungen/Abschlag_android.png) |
| Kosten (53) | 0,88 % | 0,83 % | [Kosten_android.png](abschlagszahlungen/Kosten_android.png) |
| Endpreis eintragen (55) | 1,26 % | 1,22 % | [Endpreis_android.png](abschlagszahlungen/Endpreis_android.png) |

Bilder: App hell, Vorlage hell, App dunkel, Vorlage dunkel.

## Umsetzung iOS (Branch `claude/abschlagszahlungen-ios`, auf dem Android-Branch)

Rechenregeln, Tabelle `payments`, Demo-Daten und Texte wie Android (AZ-A1 bis AZ-A8, AZ-A10). Abweichend bzw. nur iOS:

| # | Entscheidung | Quelle |
|---|---|---|
| AZ-I1 | Screens 61/62 als `M10Screen.abschlaege`/`.abschlag` (Golden-Namen `Abschlaege`, `Abschlag`); das Gewerk merkt sich die Shell wie beim Endpreis (`costTrade`). Snapshot von 61 mit dem Muster aus `IosAbschlaege` (= Demo-Daten Fenster & Türen), 62 mit dem Muster aus `IosAbschlag`. | Claudes Entscheidung |
| AZ-I2 | Knopf „Abschlag hinzufügen“ (iOS-Prototyp) statt „Abschlag“ (Android-FAB). Der bisher bezahlte Anteil als Balken in `accent`, Haken 13 pt auf `ok`, offene Abschläge als Ring in `off`. | IosAbschlaege.dc.html |
| AZ-I3 | „Bezahlt am“ ist eine Zeile mit Textfeld rechts (TT.MM.JJJJ, heute vorbefüllt); das Muster zeigt „Sa, 28.11.2026“ wie die Vorlage. Beim Bearbeiten steht „Löschen“ (rot) unter dem Hinweis. Die Vorschläge („Anzahlung“ …) brechen um wie im Prototyp (`FlowLayout`). | Claudes Entscheidung |
| AZ-I4 | Kasten „Schon bezahlt … / Schlusszahlung“ im Endpreis-Blatt: zwei 15-pt-Zeilen auf je 55/3 pt (Chromes Zeilenbox bei 3x), damit das Blatt nicht höher wird als die Vorlage. Das Snapshot-Muster hat 2 bezahlte Abschläge (25.760 €). | M10-D5 |
| AZ-I5 | Unter dem Endpreis-Blatt liegt Screen 61, wenn es von dort geöffnet wurde, sonst wie bisher die Abnahme oder Kosten. | Claudes Entscheidung |

### Golden-Abweichungen iOS (iPhone 15, Grenze 1,5 %)

| Screen | hell | dunkel | Bild |
|---|---|---|---|
| Abschläge (61) | 1,49 % | 1,38 % | [Abschlaege_ios.png](abschlagszahlungen/Abschlaege_ios.png) |
| Abschlag (62) | 1,45 % | 1,40 % | [Abschlag_ios.png](abschlagszahlungen/Abschlag_ios.png) |
| Kosten (53) | 1,38 % | 1,25 % | [Kosten_ios.png](abschlagszahlungen/Kosten_ios.png) |
| Endpreis eintragen (55) | 1,43 % | 1,42 % | [Endpreis_ios.png](abschlagszahlungen/Endpreis_ios.png) |

Bilder: App hell, Vorlage hell, App dunkel, Vorlage dunkel.
