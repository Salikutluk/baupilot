# UX-Review Rollen und E-Mails – Android

Umsetzung von RO-24a … f und MA-23a … e aus [../ux-review-rollen.md](../ux-review-rollen.md) in der Android-App. Hier stehen nur die kleinen Entscheidungen der Umsetzung (RO-A…), die Golden-Abweichungen, was ausgelassen ist, und die Tests.

## Kleine Entscheidungen

| # | Entscheidung |
|---|---|
| RO-A1 | Rolle (RO-24a): `AppActions.knownRole` = `ProjectRole.of(auth.cachedRole)`. Gesperrt wird nur, wenn die App läuft (`actions.live`), das Projekt echt ist (`data.realProject`) und die Rolle Handwerker ist. Bauherr und Bauleitung sind die Rollen mit `lead`; eine unbekannte Rolle und die Demo bleiben wie heute. Die Prüfungen in `RootActions` bleiben als letzte Sicherung. |
| RO-A2 | Gesperrt (RO-24b) heißt im Design-System `Modifier.locked()`: M3-Deckkraft für deaktiviert (38 %), Semantik `disabled`, kein Klick. Die stille Zeile ist `QuietLine` (13 / 18, `muted`). Galerie: neue Seite `GalleryRoles` zeigt eine gesperrte Schaltfläche mit Zeile (Goldens neu; auf `GalleryFeedback` war kein Platz mehr, Höhenprüfung). |
| RO-A3 | Gewerk hinzufügen: das „+“ im Zeitplan ist gesperrt, die Zeile „Gewerke hinzufügen können Bauherr und Bauleitung.“ steht direkt unter der Titelleiste (das „+“ sitzt in der Leiste, darunter gibt es keinen eigenen Platz). |
| RO-A4 | Gewerk-Menü ⋯ (RO-24c): beim Handwerker fehlen „Als erledigt markieren“/„Wieder öffnen“, „Als Eigenleistung markieren“, „Als optional markieren“, „Termine bearbeiten“ und „Gewerk löschen“ (alle schreiben `trades` bzw. Kosten). „Firma hinzufügen“ bleibt, also bleibt auch der Auslöser ⋯. Ist das falsch, gehört „Firma“ mit weg und ⋯ entfällt. |
| RO-A5 | Kosten ändern, Abschlag, Budget: kein Umbau nötig. Die Kosten-Screens sind für Handwerker schon heute nicht erreichbar (`showsCosts`, KO-D2), also gibt es dort keine Schaltfläche zum Sperren. |
| RO-A6 | Angebot mit Preis („Zuordnen“, Typ Angebot): das Feld „Preis brutto“ ist gesperrt (nur lesbar), die Hinweiszeile darunter wird „Angebote mit Preis eintragen können Bauherr und Bauleitung.“ – der zweite Satz der vorhandenen Meldung `OFFER_FORBIDDEN` (die Konstante ist jetzt aus diesem Satz zusammengesetzt, der Wortlaut bleibt). Die Meldung nach dem Sichern bleibt als Sicherung in `RootActions`. |
| RO-A7 | Optional-Schalter: steht auf Android nur im ⋯-Menü (RO-A4) und in den Haus-Fragen (schon heute nur für `mayPlan`). |
| RO-A8 | Beteiligte einladen (RO-24d): der Ersteller ist das Team-Mitglied mit der Rolle `owner` (so legt `projects` das Team an). `ProjectMember` hat dafür `owner` und `userId` (aus der Mitgliedschaft, keine Schemaänderung). Ist die eigene Mitgliedschaft geladen und nicht `owner`, ersetzt die stille Zeile „Einladen kann nur, wer das Bauvorhaben angelegt hat.“ E-Mail, Rolle, Hinweis und „Senden“; die Liste der Beteiligten bleibt. Solange die Mitglieder unbekannt sind (offline, kein Backend), bleibt das Formular wie heute. Der Eintrag „Beteiligte“ im Profil bleibt, weil er auch die Liste öffnet. |
| RO-A9 | Rollen-Zeile (RO-24f): `QuietLine` unter den Rollen-Chips, wechselt mit der Wahl (`ScreenCopy.Projekte.ROLE_LINES`). Der Prototyp zeigt die Zeile zur Standardwahl Bauleitung; die Zeile steht in derselben Prototyp-Zeile 34, damit die Icon-Quellen in `icons.json` stimmen. |
| RO-A10 | E-Mail-Vorschau (MA-23a, Zeile 70, `mail/preview`, `AppRoute.Mail`): Blatt wie „Foto hinzufügen“ über dem Screen, der fragt. Die Route trägt Firma, Adresse, Betreff und Text (als JSON im gespeicherten Zustand), damit sie eine Neuerstellung übersteht. „Abbrechen“ und die Fläche daneben schließen ohne Schreiben; nur „Senden“ schreibt die `outgoing`-Zeile (`AppActions.sendMail`). |
| RO-A11 | Text (MA-23b/c): `app/FirmMail.kt` ist `composeMail` aus `firm-mail/src/mail.js`, Zeichen für Zeichen; Daten wie die Funktion: Titel und Frist des Mangels (`deadlineLabel`), Preis des Angebots, Adresse des Projekts. Nur lesbar. |
| RO-A12 | Beauftragen: zuerst wie heute die Systemfrage („<Firma> beauftragen?“), dann die Vorschau. Erst „Senden“ beauftragt und schreibt die Zeile (beides in einem Schritt wie bisher); „Abbrechen“ ändert nichts, auch nicht den Angebotsstatus. |
| RO-A13 | Ohne E-Mail-Adresse (MA-23d): Erinnern zeigt wie heute „Für diese Firma ist keine E-Mail-Adresse hinterlegt.“, ohne Vorschau. Beauftragen beauftragt nach der Systemfrage wie heute und zeigt dieselbe Meldung. |
| RO-A14 | Mehrere Erinnerungen (MA-23e): jede Schaltfläche öffnet ihre eigene Vorschau; es gibt auf Android keine Sammel-Erinnerung. |
| RO-A15 | Die Vorschau erscheint auch in der Demo der laufenden App (dort ist `RootActions` aktiv); die Standardzustände aller Screens ändern sich nicht. |

## Referenzen und Goldens

| Screen | hell | dunkel | Seite an Seite |
|---|---|---|---|
| MailVorschau (70, neu) | 1,41 % | 1,33 % | [MailVorschau_android.png](MailVorschau_android.png) |
| MitgliedEinladen (37, Rollen-Zeile) | 1,00 % | 0,98 % | [MitgliedEinladen_android.png](MitgliedEinladen_android.png) |

Prototypen `AndMailVorschau.dc.html` und `…Dark.dc.html` neu (über `AndAbnMaengel`, Mangel-Erinnerung zu „F2 · Flügel fällt zu“ an Fensterbau Weber GmbH aus den Fixtures), `AndMitgliedEinladen.dc.html` mit der Rollen-Zeile. Referenzen gerendert, App-Goldens aufgenommen (≤ 1,5 %), `scripts/design-v1.sha256` neu geschrieben. MailVorschau liegt nahe an der Grenze: es ist viel Text, und jede Zeile sitzt 1 px tiefer als im Browser (dasselbe Muster wie bei den anderen Blättern). Galerie: `GalleryRoles_light/dark` neu. Beim Aufnehmen umgeschrieben und zurückgesetzt: ProfilBearbeiten und GallerySettings.

## Ausgelassen

- Eigener E-Mail-Text: braucht `outgoing.content` (Schemaänderung), nicht gebaut (offene Entscheidung im Konzept).
- „Beauftragen“ auf dem Gewerk-Screen, „Angebot hinzufügen“ und Dokument-Import für Handwerker: nicht in der Liste von RO-24b, unverändert.

## Offene Entscheidungen

1. Wortlaut der drei Rollen-Zeilen (RO-24f).
2. Ob „Firma hinzufügen“ im ⋯-Menü für Handwerker bleibt (RO-A4).
3. Ob die Systemfrage vor der Vorschau beim Beauftragen bleibt oder die Vorschau sie ersetzt (RO-A12).

## Tests

- `app/FirmMailTest`: die drei Arten genau mit den Daten aus `firm-mail.test.mjs`; fehlende Teile, unbekannte Art; die Route übersteht den Saver.
- `app/M9ActionsUiTest`: Angebots-Erinnerung zeigt die Vorschau mit Betreff und Text aus `FirmMail`, schreibt erst bei „Senden“; Beauftragen wartet auf „Senden“; `ma23CancelledPreviewWritesNothing` (Abbrechen bei Beauftragen und Erinnern); ohne Adresse weiter nur der Hinweis.
- `app/RoleGatingUiTest` (Handwerker, echtes Projekt): Zeitplan „+“ gesperrt mit Zeile; ⋯-Menü nur „Firma“; mit unbekannten Mitgliedern bleibt das Einladen-Formular. `InviteCreatorUiTest`: Mitglied ohne `owner` sieht die Zeile statt des Formulars, die Liste bleibt. `RoleLinesTest`: gesperrter Preis mit Zeile; Rollen-Zeile wechselt mit der Wahl.
- Angepasst: `TradeOptionalRoleUiTest` (das Menü hat für Handwerker keinen Optional-Eintrag mehr, statt des Hinweises); `ScreenCatalogTest` 35 neue Zeilen.
