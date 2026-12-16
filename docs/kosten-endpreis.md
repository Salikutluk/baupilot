# Endpreis bei der Abnahme · Kostenübersicht · Ausgaben

Wunsch des Nutzers (16.12.2026, Entwurf freigegeben 19:27 UTC mit zwei Ergänzungen: Prognose aus günstigsten und vergebenen Angeboten, verfügbares Budget aus Eigenkapital und Finanzierung): Bei der finalen Abnahme eines Gewerks den tatsächlich bezahlten Endpreis eintragen, vorbefüllt aus dem Angebot (der Preis ändert sich oft während des Baus). Dazu eine Übersicht, wie viel schon bezahlt ist, und eigene Ausgaben mit Freitext (z. B. Einkäufe bei Bauhaus oder OBI).

## Neue Screens (Entwurf, Freigabe ausstehend)

| Nr. | Screen | Route | Inhalt |
|---|---|---|---|
| 53 | Kosten | `costs` | Karte „Budget“ (Summe, Quellen, „Bearbeiten“), gestapelter Balken und Zeilen Bezahlt / Beauftragt, noch offen / Günstigste Angebote, „Prognose gesamt“, „Puffer“ (grün, rot wenn negativ); Hinweis Gewerke ohne Angebot und Mehr-/Minderkosten; Liste „Gewerke“ (Endpreis mit Δ-Badge, „Offen“, „Prognose“, „Fehlt“), Liste „Weitere Ausgaben“; Knopf „Ausgabe hinzufügen“. |
| 54 | Ausgabe hinzufügen | `costs/expense/new` | Was wurde gekauft? (Freitext, Pflicht), Wo? (Freitext, optional), Betrag (Pflicht), Datum (heute vorbefüllt), Gewerk (optional). Antippen einer Ausgabe in „Kosten“ öffnet denselben Screen zum Bearbeiten/Löschen. |
| 55 | Endpreis eintragen | `trade/{id}/final-price` | Sheet über „Abnahme & Unterschrift“ nach „Protokoll abschließen“. Feld „Endpreis (brutto)“, vorbefüllt mit dem beauftragten Angebot (sonst dem günstigsten mit Preis, sonst leer); Zeile „Vorbefüllt aus dem Auftrag: …“; Hinweis „N € mehr/weniger als im Angebot“, sobald abweichend. „Speichern und abschließen“ / „Später eintragen“. Aus „Kosten“ über die Gewerk-Zeile jederzeit wieder erreichbar. |
| 56 | Budget | `costs/budget` | Eigenkapital, Finanzierung (Bank), Weitere Mittel (optional), Zeile „Gesamt verfügbar“; Hinweis „Budget und Kosten sehen nur Bauherr und Bauleitung.“ Ohne Budget zeigt die Karte „Budget eintragen“ statt Summe und Puffer. |

Einstieg: Übersicht bekommt eine Kachel „Kosten · N € bezahlt“ (iOS unter den Dokument-Kacheln, Android als Zeile in der Phasen-Karte). Das ändert die freigegebene Referenz „Übersicht“ (Nr. 2) und braucht deshalb die Freigabe des Nutzers.

## Rechenregeln

- Bezahlt = Summe der Endpreise + Summe der Ausgaben.
- Noch offen = Summe der beauftragten Angebote von Gewerken ohne Endpreis.
- Günstigste Angebote = je Gewerk ohne Endpreis und ohne Auftrag das günstigste Angebot mit Preis.
- Prognose gesamt = Bezahlt + Noch offen + Günstigste Angebote. Gewerke ohne Angebot zählen nicht und werden im Hinweis genannt.
- Budget = Eigenkapital + Finanzierung + weitere Mittel; Puffer = Budget − Prognose.
- Mehr-/Minderkosten = Summe (Endpreis − Angebotspreis) über Gewerke mit beiden Werten.
- Beträge in Cent als Ganzzahl; Anzeige deutsch („176.348 €“ in Summen, „86,40 €“ bei Ausgaben und im Eingabefeld).

## Daten (Backend, Freigabe ausstehend)

- `trades`: neue Spalten `finalPriceCents` (Integer, optional) und `finalPriceAt` (ISO-Datum, optional). Am Gewerk statt an `inspections`, weil die Abnahmezeile erst mit der Unterschrift entsteht und der Preis auch später nachgetragen werden kann.
- Neue Tabelle `budget` (eine Zeile je Projekt, id `budget`): `ownCents`, `loanCents`, `otherCents`; nur Bauherr und Bauleitung lesen und schreiben.
- Neue Tabelle `expenses`: `id`, `title`, `vendor`, `amountCents`, `date`, `tradeId` (optional), `createdBy`, plus die Standardspalten (`projectId`, `sortKey`, `stamps`, `deleted`), Zeilenrechte wie `defects`.
- Rechte: Endpreis und Ausgaben dürfen Bauherr und Bauleitung schreiben (wie Angebotspreise, I-D58); Handwerker sehen die Kosten nicht.
- Demo-Projekt: Fixture bekommt Endpreise für Erdarbeiten, Rohbau, Zimmerer, Dachdecker und drei Ausgaben (Werte wie im Prototyp).

## Bewusst nicht (später möglich)

- Abschlagszahlungen je Gewerk (Teilzahlungen vor der Abnahme). Bis dahin zählt ein Gewerk erst mit Endpreis als bezahlt.
- Foto des Kassenbons an der Ausgabe.

## Entscheidungen

| # | Entscheidung | Quelle |
|---|---|---|
| KO-D1 | Entwurf (Screens 53–56, Einstieg auf der Übersicht) freigegeben, ergänzt um Prognose und Budget. | Nutzer, 16.12.2026 19:27 UTC („looks great“) |
| KO-D2 | Die Referenzen der Übersicht (`Home_{light,dark}.png`, beide Plattformen) bleiben unverändert, wie bei A-P1 (Profil). Der Einstieg „Kosten“ erscheint nur mit `RootActions` (laufende App, auch im Demo-Projekt), nicht im Snapshot mit `AppActions.None`/`NoAppActions`. Der Prototyp zeigt ihn. | Claudes Entscheidung (klein, umkehrbar) |
| KO-D3 | Screens 53–56 folgen M10-D5: Golden aus der App, ≤ 1,5 % gegen die Vorlage, Seite-an-Seite-Bild. | wie M10 |
| KO-D4 | Endpreis am Gewerk (`trades.finalPriceCents`), nicht an `inspections`; Budget und Ausgaben in eigenen Tabellen, die nur Bauherr und Bauleitung lesen. | Claudes Entscheidung |

### Android (Branch `claude/kosten-android`)

| # | Entscheidung | Quelle |
|---|---|---|
| KO-A1 | Demo-Werte der Kosten stehen im Fixture unter `costs` (`awardedOfferIds`, `finalPrices`), nicht als Felder an `trades`/`offers` (I7: Zusatzfelder erreichen nie die Fixture-DTOs). Der Seeder überträgt sie in `finalPriceCents` bzw. Angebotsstatus `awarded`. `expenses` und `budget` sind eigene Fixture-Schlüssel wie die Tabellen. | Claudes Entscheidung |
| KO-A2 | Für die Prognose von Sanitär hat das Fixture ein zweites Angebot „Sanitär Becker“ 42.000 € (der Prototyp nennt nur „Günstigstes von 2 Angeboten“). Die Angebote der erledigten Gewerke sind beauftragt; Referenz für „Angebot X“ und Mehrkosten ist das beauftragte, sonst das günstigste Angebot. | Claudes Entscheidung |
| KO-A3 | Fixture-Schlüssel `date` ist ISO wie `deadline` (Test erweitert); der Erfindungs-Check liest die M10-Prototypen mit (`prototypeCorpus(…, { includeNew: true })`). | Claudes Entscheidung |
| KO-A4 | „176.348 € bezahlt“ auf der Übersicht wird immer berechnet; der Fixture-Text bleibt und ein Test prüft die Gleichheit. | Claudes Entscheidung |
| KO-A5 | Texte ohne Prototyp-Vorlage: „abgenommen“ (ohne Angebot), „Einziges Angebot“, „Kein Gewerk“, „Ausgabe bearbeiten“ mit „Löschen“, „Budget eintragen“ ohne Budget (Balken dann relativ zur Prognose, kein Puffer), „Im Angebot: X“ beim Ändern eines Endpreises, „X weniger als im Angebot“ in Grün mit gedrehtem Pfeil. | Claudes Entscheidung |
| KO-A6 | Nach „Protokoll abschließen“ öffnet sich „Endpreis eintragen“ nur in echten Projekten und nur für Bauherr/Bauleitung; „Speichern“ und „Später eintragen“ führen danach zum Ziel der Abnahme. Im Demo-Projekt bleibt die Abnahme wie bisher; Endpreise gibt es dort über die Zeilen der Kostenübersicht. | Claudes Entscheidung |
| KO-A7 | Budget-Zeile `<projectId>.budget`; Schreiben auch im Demo-Projekt (lokal). Handwerker sehen den Einstieg nicht und bekommen beim Schreiben „Kosten ändern können Bauherr und Bauleitung.“ | Claudes Entscheidung |
| KO-A8 | `surfaceContainerLow` (Sheet) kam über `scripts/tokens-supplement.json` dazu; die Balkenfarbe „Beauftragt“ ist `Tokens.track.home` (gleicher Wert). | Claudes Entscheidung |
| KO-A9 | 14-px-Text der Kostenübersicht nutzt die Zeilenbox, die der Browser der Vorlage bei 3x rendert (49 px, Grundlinie 38 px), statt der 1x-Rundung von `RobotoMetrics` (16/12 dp). Das ist der in M10-D5 beschriebene Browser-Versatz (Glyphen ≈ 2 Gerätepixel tiefer); auf dieser textreichen Seite summierte er sich auf 1,56 % (Grenze 1,5 %). Mit der Anpassung 0,82 %/0,75 %. Nur in `CostsScreens.kt` (`Text14`), das Design-System bleibt unverändert. Umkehrbar, falls der Nutzer lieber die reine 1x-Metrik will (dann bräuchte das Golden eine Ausnahme). | Claudes Entscheidung |

### iOS (Branch `claude/kosten-ios`, auf `claude/kosten-android`)

| # | Entscheidung | Quelle |
|---|---|---|
| KO-I1 | Fixture, Seeder-Regeln (KO-A1), Texte (KO-A5), Endpreis nach der Abnahme (KO-A6) und Rollen/Budget-Zeile (KO-A7) wie Android. Die Screens 53–56 sind `M10Screen`-Fälle (`kosten`, `ausgabe`, `endpreis`, `budget`) in der Reihenfolge von design/screens.md; welches Gewerk bzw. welche Ausgabe offen ist, hält `AppShell`. | Claudes Entscheidung |
| KO-I2 | Ob „Kosten“ erscheint, fragt `AppActions.showsCosts()` (asynchron, weil die Rolle aus `AuthGateway.cachedUser()` kommt); `NoAppActions` → nie (KO-D2). Der Probe (`ProbeActions`) reicht die fünf Kosten-Aktionen an `RootActions` durch und protokolliert sie. | Claudes Entscheidung |
| KO-I3 | „Endpreis eintragen“ ist ein eigenes Blatt über der Abnahme (bzw. über der Kostenübersicht, wenn aus einer Zeile geöffnet), kein System-Sheet: so stimmt es mit der Vorlage überein und bleibt im Golden. „Gewerk“ in „Ausgabe“ wählt über ein `Menu`. | Claudes Entscheidung |
| KO-I4 | Ohne geändertes Design-System: `M10Frame`, `M10Section` und `M10Note` sind nicht mehr `private`, `M10Field` hat einen optionalen grauen Platzhalter (`prompt`, „z. B. KfW, Förderung“). | Claudes Entscheidung |
| KO-I5 | Goldens gegen die Vorlage (mittlere Kanaldifferenz, `M10SnapshotTests`): Kosten 1,23 %/1,06 %, Ausgabe 1,29 %/1,21 %, Endpreis 1,42 %/1,39 %, Budget 0,85 %/0,80 % (hell/dunkel, Grenze 1,5 %). Seite-an-Seite: `docs/kosten-endpreis/*_ios.png`. | M10-D5 |
