# UX-Review Rollen und E-Mails – iOS

Umsetzung von RO-24a … f und MA-23a … e aus [../ux-review-rollen.md](../ux-review-rollen.md) in der iOS-App, wie Android ([android.md](android.md), RO-A1 … RO-A15). Hier stehen nur die kleinen Entscheidungen der Umsetzung (RO-I…), die Golden-Abweichungen, was ausgelassen ist, und die Tests.

## Kleine Entscheidungen

| # | Entscheidung |
|---|---|
| RO-I1 | Rolle (RO-24a): `AppActions.knownRole()` = `auth.cachedUser()?.role`. `AppShell` liest sie nur, wenn die App läuft (`actions.live`) und das Projekt echt ist (`data.realProject`); gesperrt wird nur für `.handwerker`. Bauherr, Bauleitung, eine unbekannte Rolle und die Demo bleiben wie heute. Die Prüfungen in `RootActions` bleiben als letzte Sicherung. |
| RO-I2 | Design-System: `.locked(_:)` (deaktiviert, 40 % Deckkraft, VoiceOver „gedimmt“) und `QuietLine` (13 regular `muted`, Zeilenhöhe 18 wie Android 13 / 18). Galerie: neue Seite `GalleryRoles` (gesperrte Schaltfläche mit Zeile, Rollen-Zeile). |
| RO-I3 | Zeitplan „+“ (RO-24b): gesperrt; die Zeile „Gewerke hinzufügen können Bauherr und Bauleitung.“ (`AppAlert.tradeAddForbidden`) steht unter dem Titel-Kopf, 6 pt darunter (das „+“ sitzt im Kopf). |
| RO-I4 | Gewerk-Menü ⋯ (RO-24c): beim Handwerker fehlen „Als erledigt markieren“/„Wieder öffnen“, „Als Eigenleistung markieren“/„Eigenleistung bearbeiten“, „Als optional markieren“/„Fest einplanen“, „Termine bearbeiten“ und „Gewerk löschen“. „Firma hinzufügen“ bleibt, also bleibt ⋯ (offene Entscheidung wie Android RO-A4). |
| RO-I5 | Kosten ändern, Abschlag, Budget: Kosten sind für Handwerker schon heute nicht erreichbar (`showsCosts`), kein Umbau. Der Optional-Schalter steht nur im Menü (RO-I4) und in den Haus-Fragen (schon heute nur für Lead-Rollen). |
| RO-I6 | Angebot mit Preis („Zuordnen“, Typ Angebot): das Feld „Preis brutto“ ist gesperrt, statt „Zum Beispiel 9.800 €“ steht darunter „Angebote mit Preis eintragen können Bauherr und Bauleitung.“ (`ScreenCopy.Roles.offerPrice`, der zweite Satz von `AppAlert.offerForbidden`; ein Test hält beide gleich). Die Meldung nach dem Sichern bleibt als Sicherung. |
| RO-I7 | Beteiligte einladen (RO-24d): `ProjectMember` hat `owner` (Team-Rolle `owner`) und `userId` aus der Mitgliedschaft (keine Schemaänderung). `AppActions.mayInvite(_:)` ist nur dann `false`, wenn die eigene Mitgliedschaft geladen und nicht `owner` ist; dann ersetzt die Zeile „Einladen kann nur, wer das Bauvorhaben angelegt hat.“ E-Mail, Rolle, Hinweis und „Senden“ (der Kopf behält „Abbrechen“). Die Liste der Beteiligten bleibt. Ohne Server oder ohne Mitglieder bleibt das Formular. |
| RO-I8 | Rollen-Zeile (RO-24f): `QuietLine` unter der Rollen-Auswahl, wechselt mit der Wahl (`ScreenCopy.Roles.lines`), Kennung `invite.roleLine`. **Nur im laufenden Formular**, nicht im Standardzustand: mit der Zeile im Prototyp lag der Golden bei 1,82 % hell (angenommene Grenze 1,8 %, `acceptedAbove` unverändert) – siehe „Referenzen“. Prototyp, Referenzen und Golden von MitgliedEinladen bleiben deshalb wie bisher. |
| RO-I9 | E-Mail-Vorschau (MA-23a, Zeile 70): `MailPreviewSheet` als eigene Ebene über dem Screen, der fragt (wie „Foto hinzufügen“), 40 % Scrim, oben r14, `bg`; Kopf „Abbrechen“ / „E-Mail-Vorschau“ / „Senden“ wie die M10-Formulare; „An“ (Firma, Adresse), „Betreff“, „Text“ (r12 `surface`, 15 / 1,4, nur lesbar) und die stille Zeile. „Abbrechen“ und der Scrim schließen ohne Schreiben; nur „Senden“ schreibt (`AppActions.sendMail`). Die Vorschau lebt in `AppShell` (`@State`), sie übersteht keinen Neustart der App (anders als Android RO-A10, wo die Route gespeichert wird). |
| RO-I10 | Text (MA-23b/c): `App/FirmMail.swift` ist `composeMail` Zeichen für Zeichen; Daten wie die Funktion: Titel und `deadlineLabel` des Mangels, Preis des Angebots, Adresse des Projekts. `remindDefect`/`remindOffer`/`awardOffer` geben jetzt `MailPreview?` zurück und schreiben nichts. |
| RO-I11 | Beauftragen (MA-23a): zuerst wie heute die Bestätigung im Screen (Gewerk bzw. Vergleich), dann die Vorschau; erst „Senden“ beauftragt (dabei schreibt `awardOffer` der Ablage wie bisher die Zeile) und zeigt „Die Auftragsmitteilung an die Firma wird gesendet.“. „Abbrechen“ ändert nichts. |
| RO-I12 | Ohne E-Mail-Adresse (MA-23d): Erinnern zeigt wie heute „Für diese Firma ist keine E-Mail-Adresse hinterlegt.“, ohne Vorschau; Beauftragen beauftragt nach der Bestätigung wie heute und zeigt dieselbe Meldung. MA-23e: jede Schaltfläche öffnet ihre eigene Vorschau, eine Sammel-Erinnerung gibt es nicht. |
| RO-I13 | Die Vorschau erscheint auch in der Demo der laufenden App (Probe: `RootActions` ist aktiv; `NoAppActions` gibt `nil`, Snapshots ändern sich nicht). |
| RO-I14 | Probe für die UI-Tests: `-BaupilotRole <bauherr\|architekt\|handwerker>` meldet die Probe mit dieser Rolle an (`DemoAuth(cached:)`), `-BaupilotMembers owner\|member` liefert ein Team, in dem die Probe das Bauvorhaben angelegt hat bzw. nur Mitglied ist (`ProbeMembers`, nur DEBUG). Die Probe-Zeilen heißen jetzt `preview <Art> <Ref> <Firma>` (Vorschau gezeigt), danach `mail …` bzw. `award …` (erst nach „Senden“). |

## Referenzen und Goldens (iPhone 15, iOS 26.2; mittlere Kanalabweichung)

| Screen | hell | dunkel | Grenze | Seite an Seite |
|---|---|---|---|---|
| MailVorschau (70, neu) | 1,25 % | 1,33 % | 1,5 % | [MailVorschau_ios.png](MailVorschau_ios.png) |
| MitgliedEinladen (37) | unverändert (1,77 %) | unverändert (1,65 %) | 1,8 % (angenommen) | – |

Prototypen `IosMailVorschau.dc.html` und `…Dark.dc.html` neu (über `IosAbnMaengel`, Mangel-Erinnerung zu „F2 · Flügel fällt zu“ an Fensterbau Weber GmbH aus den Fixtures). Die Textzeilen im Prototyp haben feste Zeilenhöhen in px (13 → 16, 14 → 17, 16 → 20, stille Zeile 18) und die stille Zeile `text-wrap: pretty`, weil iOS kein einzelnes Wort allein in die letzte Zeile setzt; ohne beides lag der Golden bei 1,55 / 1,57 %. Referenzen gerendert, Golden aufgenommen, `scripts/design-v1.sha256` neu geschrieben. Galerie: `GalleryRoles_light/dark` neu. Beim Aufnehmen umgeschrieben und zurückgesetzt: `GalleryStatusInput`, `GalleryTiles`.

MitgliedEinladen mit Rollen-Zeile (Bauleitung) im Prototyp: 1,89 / 1,77 % mit 13 / 1,35, nach Zeilenhöhe 18 und `text-wrap: pretty` 1,82 / 1,70 % – hell über der angenommenen Grenze 1,8 %. Die Zeilen darunter liegen wie vorher 6–9 px tiefer als im Browser (Liste der Beteiligten); die neue Zeile selbst sitzt auf 1 px. Deshalb ist die Zeile nicht im Standardzustand (RO-I8, offene Entscheidung).

## Ausgelassen

- Eigener E-Mail-Text: braucht `outgoing.content` (Schemaänderung), nicht gebaut.
- „Beauftragen“ auf dem Gewerk-Screen, „Angebot hinzufügen“ und Dokument-Import für Handwerker: nicht in RO-24b, unverändert (wie Android).
- Die Rollen-Zeile im Standardzustand von MitgliedEinladen (RO-I8).
- Kein UI-Test für den gesperrten Preis: „Zuordnen“ erreicht man nur nach einem Import (System-Dateiauswahl). Geprüft durch den Text-Test (RO-I6) und die Galerie (`.locked`, `QuietLine`).

## Offene Entscheidungen

1. Wortlaut der drei Rollen-Zeilen (RO-24f).
2. Ob „Firma hinzufügen“ im ⋯-Menü für Handwerker bleibt (RO-I4).
3. Ob die Bestätigung vor der Vorschau beim Beauftragen bleibt (RO-I11).
4. Rollen-Zeile im Standardzustand von MitgliedEinladen: entweder `acceptedAbove` für MitgliedEinladen auf 1,9 % (Entscheidung des Nutzers) oder so lassen (RO-I8).

## Tests

- `App/FirmMailTests` (neu): die drei Arten genau mit den Daten aus `firm-mail.test.mjs` (Erwartungen aus `composeMail` mit node erzeugt), fehlende Teile, unbekannte Art; Zeile unter dem gesperrten Preis = zweiter Satz von `offerForbidden`.
- `App/RootActionsTests`: `testKnownRoleAndMayInvite` (Rolle aus dem angemeldeten Nutzer; nur `owner` lädt ein; unbekannt = Formular), `testMailWithoutAStoreShowsNoPreview`.
- `Snapshots/MailPreviewSnapshotTests` (neu): Golden hell/dunkel und ≤ 1,5 % gegen die Vorlage. `GallerySnapshotTests`: neue Seite `GalleryRoles`.
- UI `RoleGatingUITests` (neu, Probe mit eigenem Projekt): Handwerker – „+“ gesperrt mit Zeile, Tipp öffnet nichts; Bauleitung, unbekannte Rolle und Demo behalten das „+“; ⋯-Menü nur „Firma hinzufügen“; Mitglied ohne `owner` sieht die Zeile statt Formular und „Senden“, die Liste bleibt; Ersteller und unbekannte Mitglieder behalten das Formular, die Rollen-Zeile wechselt mit der Wahl.
- UI `M9ActionsUITests`: Angebots-Erinnerung zeigt die Vorschau mit Betreff und Text aus `FirmMail` und schreibt erst bei „Senden“; Beauftragen zeigt nach der Bestätigung die Vorschau und beauftragt erst bei „Senden“; `testCancelledPreviewWritesNothing` (Abbrechen bei Erinnern und Beauftragen); ohne Adresse weiter nur der Hinweis.
