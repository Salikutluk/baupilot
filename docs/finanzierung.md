# Finanzierung mit Geldquellen

Wunsch des Nutzers (23.12.2026): Das Budget aus drei festen Feldern (Eigenkapital, Finanzierung (Bank), Weitere Mittel) reicht für echte Bauvorhaben nicht. Es gibt mehrere Geldquellen, während des Baus kommt ein zweites Darlehen (Nachfinanzierung) oder Geld von der Familie dazu, manches Geld ist sicher, anderes nur geplant. Bankdarlehen werden nach Baufortschritt ausgezahlt (erst das Eigenkapital), und nach einer freien Zeit kosten nicht abgerufene Beträge Bereitstellungszinsen. Baut auf docs/kosten-endpreis.md auf.

Stand: Entwurf von Claude, über Nacht gebaut. Das Design ist vom Nutzer noch nicht freigegeben; er testet den Build.

## Screens (Entwurf, Freigabe ausstehend)

| Nr. | Screen | Route | Inhalt |
|---|---|---|---|
| 53 | Kosten (geändert) | `costs` | Karte „Finanzierung“ statt „Budget“: Summe = zugesagte Geldquellen, Unterzeile gruppiert „Eigenkapital 250.000 € · Darlehen 442.000 €“ (Bankdarlehen und Förderkredit als „Darlehen“, Zuschuss, Familie und Sonstiges als „Weitere“; Gruppen mit 0 € fehlen). Balken und Zeilen wie bisher, dann „Puffer“ (grün) bzw. „Finanzierungslücke“ (rot, Betrag ohne Vorzeichen); bei geplanten Mitteln Zeile „Mit geplanten Mitteln“ (Puffer + geplant, mit Vorzeichen). Danach die Hinweise: der bisherige gelbe Hinweis, je Darlehen „Ab {Datum} Bereitstellungszinsen für {Bezeichnung}“ (vergangen: „Seit {Datum} …“), Reserve „Puffer unter 10 % der Prognose. Banken empfehlen 10–15 % Reserve.“ „Bearbeiten“ öffnet Screen 56, ohne Geldquellen „Finanzierung eintragen“. |
| 56 | Finanzierung (ersetzt Budget) | `costs/budget` | Kopf „Finanzierung“ mit Projektzeile. Karte „Zugesagt“ (Summe, gruppierte Unterzeile) mit den Zeilen Geplant / Noch nicht abgerufen / Eigenkapital übrig (geschätzt). Ist das Eigenkapital aufgebraucht und ein Darlehen noch nicht abgerufen: gelber Hinweis „Nächste Zahlungen kommen aus dem Darlehen. Auszahlung rechtzeitig bei der Bank anfordern.“ Abschnitt „Geldquellen“: je Zeile Icon der Art, Bezeichnung, Unterzeile („Zugesagt · 3,45 %“, mit Auszahlung „Zugesagt · 3,45 % · 120.000 € ausgezahlt“, „Zugesagt“, „Geplant“), Betrag rechts (geplant grau); Antippen öffnet Screen 64. Hinweis „Zweites Darlehen oder Geld von der Familie? Einfach als weitere Geldquelle eintragen.“ und Zeile „Budget und Kosten sehen nur Bauherr und Bauleitung.“ Knopf „Geldquelle hinzufügen“ (Android: FAB „Geldquelle“). |
| 64 | Geldquelle | `costs/budget/new`, `costs/budget/{id}` | Chips für die Art (Eigenkapital, Bankdarlehen, Förderkredit (KfW), Zuschuss / Förderung, Familie / Privat, Sonstiges); „Bezeichnung“ (Pflicht) mit Vorschlägen je Art; „Betrag“ (Pflicht, > 0); Umschalter „Zugesagt“ / „Geplant“; nur bei Bankdarlehen und Förderkredit: „Bereits ausgezahlt“, „Zinssatz“ (optional), „Bereitstellungszinsfrei bis“ (optional, TT.MM.JJJJ). Hinweis „Geplantes Geld zählt nicht zum Puffer. Banken zahlen Darlehen meist erst aus, wenn das Eigenkapital verbaut ist.“ „Sichern“ / „Abbrechen“, beim Bearbeiten „Löschen“. |

Vorschläge je Art: Eigenkapital „Ersparnisse“, „Bausparguthaben“, „Tagesgeld“; Bankdarlehen „Sparkasse Baudarlehen“, „Nachfinanzierung“, „Bauspardarlehen“; Förderkredit „KfW 297“, „KfW 300“, „KfW 124“; Zuschuss „BAFA-Zuschuss“, „Landesförderung“; Familie „Eltern“, „Familiendarlehen“; Sonstiges „Arbeitgeberdarlehen“, „Grundstücksverkauf“.

## Rechenregeln

- Zugesagt = Σ Betrag der zugesagten Geldquellen. Das ist das Budget. Geplant = Σ der geplanten; sie zählen nie zum Puffer.
- Prognose unverändert (docs/kosten-endpreis.md, eigenleistung.md, abschlagszahlungen.md). Puffer = Zugesagt − Prognose. Puffer < 0 heißt „Finanzierungslücke“. Mit geplanten Mitteln = Puffer + Geplant.
- Reserve-Hinweis, wenn 0 ≤ Puffer < 10 % der Prognose.
- Noch nicht abgerufen = Σ max(0, Betrag − ausgezahlt) über zugesagte Bankdarlehen und Förderkredite.
- Eigenkapital übrig (geschätzt) = max(0, Σ zugesagte Quellen außer Darlehen − Bezahlt). Ist es 0 und noch etwas nicht abgerufen: Hinweis „Nächste Zahlungen kommen aus dem Darlehen …“.
- Bereitstellungszinsen: je zugesagtem Darlehen mit nicht abgerufenem Rest und „frei bis“ in der Vergangenheit oder in den nächsten 60 Tagen (heute einschließlich). „Heute“ ist für Tests und Snapshots einstellbar.
- Alte Daten: Solange ein Projekt keine Geldquellen hat, erscheinen die Werte der `budget`-Zeile (nur die ≠ 0) als Quellen: „Eigenkapital“ (Eigenkapital), „Bankdarlehen“ (Bankdarlehen), „Weitere Mittel“ (Sonstiges), alle zugesagt. Das erste Sichern oder Löschen auf Screen 64 schreibt diese als echte Geldquellen (plus die neue; eine gelöschte als gelöschte Zeile). Die `budget`-Zeile bleibt unverändert: Sobald das Projekt eine `funding`-Zeile hat (auch eine gelöschte), zählt sie nicht mehr. So zählt nichts doppelt, und Server und ältere App-Versionen behalten ihr Budget, auch solange der Server die Tabelle `funding` noch nicht kennt.
- Ohne Budget und ohne Geldquellen zeigt die Kosten-Karte „Finanzierung eintragen“ (wie bisher „Budget eintragen“).

## Daten (Backend, erst nach dem Merge auf dem Server)

- Neue Tabelle `funding`: `id`, `kind` (`own` | `loan` | `kfw` | `grant` | `private` | `other`), `title`, `amountCents` (Integer), `committed` (Boolean), `interestBp` (Integer, optional, 345 = 3,45 %), `drawnCents` (Integer, optional), `freeUntil` (ISO-Datum, optional), `createdBy`, plus Standardspalten (`projectId`, `sortKey`, `stamps`, `deleted`). Rechte wie `budget`/`payments`: nur Bauherr und Bauleitung lesen und schreiben.
- `budget` bleibt (alte Daten, siehe oben).
- Demo-Projekt (Musterweg 12): Eigenkapital 250.000 € zugesagt; „Sparkasse Baudarlehen“ 380.000 € zugesagt, 3,45 %, 0 € ausgezahlt, frei bis 15.02.2027; „KfW 297“ 62.000 € zugesagt, 1,1 %, 0 € ausgezahlt; „Eltern“ 20.000 € geplant. Zugesagt bleibt 692.000 €, der Puffer 405.052 €.
- Handwerker sehen Kosten und Finanzierung nicht (wie bisher).

## Entscheidungen

| # | Entscheidung | Quelle |
|---|---|---|
| FI-D1 | Beliebig viele Geldquellen statt drei Feldern; zugesagt/geplant je Quelle; Darlehensangaben (ausgezahlt, Zins, frei bis) nur bei Bankdarlehen und Förderkredit. | Wunsch des Nutzers, Modell von Claude |
| FI-D2 | Screen 56 behält Route und Dateinamen (`costs/budget`, `IosBudget`/`AndBudget`, `Budget_*.png`), heißt aber „Finanzierung“. Neu ist Screen 64 `Geldquelle`. | Claudes Entscheidung |
| FI-D3 | Alte `budget`-Zeilen werden erst beim ersten Sichern/Löschen in Geldquellen umgeschrieben, nicht beim Start: ohne Schreiben bleibt alles wie es war. Die `budget`-Zeile wird nie geändert (ein Nullsetzen würde vor dem Merge zum Server gehen, während die Geldquellen auf dem Gerät bleiben). | Claudes Entscheidung |
| FI-D4 | Kein Zins- oder Ratenrechner: der Zinssatz steht nur in der Zeile; gerechnet werden Puffer, Lücke, Abruf und Bereitstellungszinsen-Termin. | Claudes Entscheidung |
| FI-D5 | Screens 53, 56 und 64 nach M10-D5: Golden aus der App, ≤ 1,5 % gegen die Vorlage, Seite-an-Seite-Bild unter docs/finanzierung/. Die Snapshots rechnen mit „heute“ = 23.12.2026, daher zeigt Kosten den Bereitstellungszinsen-Hinweis für die Sparkasse. | wie M10 |
| FI-D6 | Bis die Tabelle `funding` auf dem Server ist, lehnt `merge-row` das Schreiben ab (400). Die Geldquellen bleiben dann auf dem Gerät, die übrigen Tabellen synchronisieren weiter. Jedes Sichern stellt alle Geldquellen des Projekts erneut in die Warteschlange, sodass nach dem Merge das nächste Sichern alles hochlädt. | Claudes Entscheidung |

## Android (FI-A)

| # | Entscheidung |
|---|---|
| FI-A1 | `FundingRecord` in `data/Costs.kt`; `CostModel.funding(...)` rechnet zugesagt/geplant, Puffer, Lücke, Abruf und Zins-Hinweise (Frist ≤ 60 Tage). Ohne Geldquellen kommen drei Quellen aus der alten `budget`-Zeile (`CostModel.legacyFunding`, Ids `<projekt>.funding-own|loan|other`). |
| FI-A2 | `LocalRepository.saveFunding` schreibt beim ersten Sichern die alten Quellen als Zeilen (die `budget`-Zeile bleibt) und stellt alle Geldquellen in die Warteschlange (FI-D3, FI-D6). |
| FI-A3 | Formular 64 hält seinen Zustand mit `remember(initial)`, nicht `rememberSaveable`: sonst zeigt „Geldquelle“ (neu) nach dem Sichern die Werte der vorigen Quelle. |
| FI-A4 | Route `costs/budget/new` (neu) und `funding:<id>` (bearbeiten). |

Goldens gegen die Vorlage (mittlere Kanalabweichung):

| Screen | hell | dunkel |
|---|---|---|
| Kosten (53) | 0,966 % | 0,895 % |
| Budget/Finanzierung (56) | 0,751 % | 0,737 % |
| Geldquelle (64) | 1,35 % | 1,30 % |

Seite-an-Seite: docs/finanzierung/Kosten_android.png, Budget_android.png, Geldquelle_android.png.

## iOS (FI-I)

| Nr. | Entscheidung | Quelle |
|---|---|---|
| FI-I1 | Screen 56 ist `FundingScreen` (ersetzt das alte Drei-Felder-`BudgetScreen`), Screen 64 `FundingSourceScreen` (`M10Screen.geldquelle`, nach `gewerkHinzufuegen`). Die Aktion `saveBudget` (AppActions/RootActions/ProbeActions, Alert „Budget gesichert.“) ist entfernt; `LocalStore.saveBudget` bleibt nur als Schreibweg für Altbestände in Tests. | Claudes Entscheidung |
| FI-I2 | Altbestand: Solange ein Projekt keine (nicht gelöschte) `funding`-Zeile hat, zeigt `CostModel.sources` die Werte der `budget`-Zeile als `<projectId>.funding-own/-loan/-other` (alle zugesagt). Das erste Sichern oder Löschen auf Screen 64 schreibt sie in **derselben Transaktion** als echte Zeilen (mit `createdBy`), lässt die Budget-Zeile unverändert (sie zählt nicht mehr, sobald es `funding`-Zeilen gibt, auch gelöschte) und reiht danach alle `funding`-Zeilen des Projekts neu ein (FI-D6). | docs/finanzierung.md |
| FI-I3 | Text-Zeilenbox wie Android KO-A9: Die Vorlage ist bei 3x gerendert, Chrome rundet Ascent/Descent von Inter in Gerätepixeln; eine einzeilige `line-height: normal`-Box ist dann bis zu ⅓ pt kleiner als die 1x-Box von `InterMetrics` (13 px: 47 statt 48 Gerätepixel). `browserLineBox(_:)` (FundingScreens.swift) gleicht das nur auf den Finanzierungs-Screens und im Kopf von „Kosten“ aus; das Design-System bleibt unverändert. Ohne den Ausgleich lagen Kosten/Budget/Geldquelle bei 1,62/1,53/2,32 % (Grenze 1,5 %). | Claudes Entscheidung |
| FI-I4 | Chips auf 64: unausgewählt 13 pt Innenabstand (CSS `padding: 0 12px` + 1 px Rand, wie `FilterChips`), Eingabefelder 15 pt (14 px + Rand). „Abschlag“ (62) hat dieselbe kleine Abweichung und bleibt unverändert. Die kleinen senkrechten Striche an den Chip-Enden im Golden kommen aus dem iOS-Snapshot-Renderer (auch in Abschlag_light.png, auf macOS nicht nachstellbar). | Claudes Entscheidung |
| FI-I5 | „Heute“ für die Bereitstellungszins-Warnung: `CostSummary.today` (ISO, Standard `DueLabels.isoDay(Date())`, Europe/Berlin); die Snapshots setzen 2026-12-23. Die Grenze „heute + 60 Tage“ rechnet `DueLabels.deadline`. | docs/finanzierung.md |
| FI-I6 | Darlehensfelder sind optional: leer → nicht gesetzt; „0 €“ bei „Bereits ausgezahlt“ → 0; ein eingegebener Zinssatz muss lesbar sein („Bitte einen Zinssatz eingeben, z. B. 3,45 %.“), ein Datum als TT.MM.JJJJ (bestehender Datums-Alert). Andere Arten verwerfen die Darlehensfelder (RootActions und Store schreiben `null`). Neue Ids: `funding_<uuid ohne Bindestriche>`. | Claudes Entscheidung |
| FI-I7 | Sync bis zum Merge (FI-D6), geprüft im Code: Ein 400 von `merge-row` ist `RemoteError.permanent` → das Op wird `failed`, die übrigen Ops (andere Tabellen) laufen weiter; der Pull der fehlenden Tabelle (404) wird pro Tabelle übersprungen. Fehlgeschlagene Ops bleiben als `failed` im Outbox und werden nicht wiederholt; jedes weitere Sichern/Löschen reiht alle `funding`-Zeilen frisch ein, so dass sie nach dem Deploy mit dem nächsten Sichern hochgehen. | SyncEngine.pushAll / pullTable |
| FI-I8 | „Löschen“ auf 64 ohne Rückfrage (wie „Abschlag“). Galerie/Demo ohne Live-Daten zeigen 56 leer (0 €); die Snapshots bauen 53 und 56 über `AppContent` mit den Demo-Daten. | Claudes Entscheidung |

Goldens gegen die Vorlage (mittlere Kanalabweichung, `M10SnapshotTests`):

| Screen | hell | dunkel | Seite an Seite |
|---|---|---|---|
| Kosten (53) | 1,23 % | 1,11 % | [Kosten_ios.png](finanzierung/Kosten_ios.png) |
| Finanzierung (56, Budget) | 1,29 % | 1,21 % | [Budget_ios.png](finanzierung/Budget_ios.png) |
| Geldquelle (64) | 1,41 % | 1,42 % | [Geldquelle_ios.png](finanzierung/Geldquelle_ios.png) |

Aufgenommen auf iPhone 15, iOS 26.2 (wie docs/snapshot-goldens.md). Seite-an-Seite-Bilder: App hell | Vorlage hell | App dunkel | Vorlage dunkel.

## Merge mit main (UX-Review C–G, 26.12.2026)

| # | Entscheidung |
|---|---|
| FI-M1 | Kosten (53) behält beides: Leerzustand FB-19e (`isEmpty` zählt jetzt die Geldquellen statt der Budget-Zeile), Zeile „Optional, nicht eingerechnet …“ (OB-40) unter der Prognose, deckende Leiste `barSolid`, dazu Finanzierungskarte, Zins- und Reserve-Hinweise. Vorlage IosKosten zusammengeführt, Referenzen neu gerendert (das Demo hat keine optionalen Gewerke, das Bild ändert sich nur durch `barSolid`). |
| FI-M2 | Das alte Drei-Felder-Budget mit seiner Feldprüfung (FB-18 auf main) entfällt wie in FI-I1. FB-18a nennt „Geldquelle“: Formular 64 bekommt daher „Bezeichnung *“ und „Betrag *“, Fehler am Feld („Bitte geben Sie eine Bezeichnung ein.“, Betragsregeln wie überall) und „Bereits ausgezahlt“ wird als Betrag geprüft; Zinssatz und „Frei bis“ behalten ihre bisherige Meldung. Vorlagen And/IosGeldquelle mit Stern, Referenzen und Goldens neu. |
| FI-M3 | iOS: „Geldquelle gesichert.“ / „Geldquelle gelöscht.“ sind Toasts (UX-4), wie auf Android schon. |
| FI-M4 | Screens 65–70 von main bleiben, 64 bleibt „Geldquelle“; Zähler in ScreenCatalogTest (36) und DebugScreensTests (31) angepasst. |

