# UX-Review Rückmeldungen und Zustände – Android

Umsetzung von FB-17a … FB-19f aus [../ux-review-feedback.md](../ux-review-feedback.md) in der Android-App. Hier stehen nur die kleinen Entscheidungen der Umsetzung (FB-A…), die Golden-Abweichungen und die Tests.

## Kleine Entscheidungen

| # | Entscheidung |
|---|---|
| FB-A1 | Design-System: `EmptyState` (Satz 14 / 20 `muted` zentriert, darunter `TonalButton`, Abstand 16; Innenabstand 32 oben, 24 seitlich), `SyncBanner` (volle Breite, 13 / 18, Innenabstand 7 16, min. 32 hoch; offline `warnBg`/`warnFg`, nur wartend `infoBg`/`infoFg`; keine Icons, weil die Icon-Liste nur Formen aus Prototypen kennt), `FieldChecks` (wann ein Feldfehler erscheint, Fokus). `BaupilotOutlinedTextField` und `PickerField`/`BaupilotDateField` bekommen `required` und `error`. Galerie-Seite `GalleryFeedback` (hell/dunkel). |
| FB-A2 | Feldfehler: Rahmen und Label in `error` (die M3-Fehlerfarbe; „Warnfarbe“ der Spezifikation), Rahmenstärke wie bisher (1, fokussiert 2); der Text 12 `error` 4 unter dem Feld, Einzug 16 (wie der Passwort-Hinweis, den er ersetzt). Der Fehler ist die Semantik-Eigenschaft `error` des Eingabe-Knotens; der gemalte Text ist für TalkBack ausgeblendet, damit er nicht doppelt gelesen wird. Das gesprochene Label hat keinen Stern. |
| FB-A3 | Ein Feld zeigt seinen Fehler, sobald es den Fokus verliert, alle Felder nach „Sichern“/„Senden“/„Anlegen“; danach folgt der Fehler der Eingabe (weg, sobald gültig). Beim Speichern geht der Fokus ins erste fehlerhafte Feld; bei einem Datumsfeld auf die Tipp-Fläche (eigenes `focusable`). Gespeichert wird nur ohne Fehler; die Prüfungen in `RootActions` bleiben als letzte Sicherung (ihre Toasts erscheinen über die Formulare nicht mehr). |
| FB-A4 | Pflichtfelder = Felder, die die bestehenden Prüfungen leer ablehnen: Konto erstellen E-Mail, Passwort; Bauvorhaben anlegen Name; Ausgabe Was wurde gekauft?, Betrag, Datum; Abschlag Wofür?, Anteil/Betrag, Bezahlt am (nur sichtbar, wenn bezahlt); Firma Firma; Einladung E-Mail. Vor- und Nachname tragen keinen Stern: die Regel verlangt nur einen der beiden; ihr Fehler „Bitte geben Sie Ihren Namen ein.“ steht unter „Vorname“, solange beide leer sind. |
| FB-A5 | „Geldquelle“ ist auf Android der Screen Budget (Eigenkapital, Finanzierung, Weitere Mittel); kein Feld ist Pflicht (leer = 0 €), also kein Stern, aber jedes ausgefüllte Feld muss ein Betrag sein. „Mangel erfassen“ (Zeile 13) hat keine Pflichtfelder (Titel kommt vom Prüfpunkt, Beschreibung optional): keine Änderung, Referenz und Golden unverändert. |
| FB-A6 | Texte (`screens/FieldRules.kt`): leer „Bitte geben Sie einen Namen ein.“ / „… den Namen der Firma ein.“ / „… einen Betrag ein.“ / „… einen Anteil ein.“, „Bitte geben Sie ein, was gekauft wurde.“, „Bitte geben Sie ein, wofür der Abschlag ist.“; falscher Betrag „Bitte geben Sie einen Betrag wie 1.250,00 ein.“, falscher Anteil „Bitte geben Sie einen Anteil wie 30 % ein.“ (nach dem Muster des Betrags), E-Mail (leer oder falsch) „Bitte geben Sie eine gültige E-Mail-Adresse ein.“, Passwort „Mindestens 8 Zeichen.“, Datum „Bitte wählen Sie ein Datum.“. |
| FB-A7 | Netz- und Serverfehler (`app/FailureTexts.kt`) aus `IOException`, `RemoteException.kind`/`code` und `AppwriteException.code`/`type` (über `RemoteErrors.classify`): kein Code bzw. `IOException` = kein Netz; 408 und 5xx = Server; `Forbidden` = Berechtigung; `Auth` = Anmeldung abgelaufen. 429 und ein 404 einer Fehlkonfiguration behalten die bisherige Meldung. Angewandt bei Bauvorhaben anlegen, Einladen, Einladung annehmen, Passwort vergessen, Konto löschen, PDF laden; Passwort ändern nur Netz/Server (dort ist 401 das falsche aktuelle Passwort). Anmeldung: `LoginRefusal.Offline` hat den neuen Text, neu `LoginRefusal.ServerDown` für 408/5xx. „Bauvorhaben anlegen“ und „Einladen“ behalten bei 403 ihren genaueren Rollen-Text (siehe offene Entscheidungen). |
| FB-A8 | Sync-Stand (`app/SyncStatus.kt`): Netz aus `ConnectivityManager` (Standardnetz mit Internet; Berechtigung war schon da), wartende Änderungen = Outbox-Einträge `PENDING` (neue Room-Abfrage, keine Schemaänderung), letzter Abgleich = neuer Schlüssel `lastSyncAt` in `sync_state`, den `SyncEngine` nach jedem vollständigen Durchlauf (`Done`) schreibt. Das Protokoll bleibt gleich. Die Wurzel stellt den Stand nur bereit, wenn angemeldet, in einem echten Projekt und mit Backend (`remote != null`); Demo, Snapshots und Galerie sehen nichts. |
| FB-A9 | Banner nur an der Wurzel eines Tabs, über dem Screen (er schiebt den Inhalt nach unten); polite Live-Region. Profil-Zeile 12 `muted` unter der letzten Gruppe (Innenabstand 12 oben, 96 unten über der Navigationsleiste), „vor N Min.“ unter einer Stunde, „vor N Std.“ unter 24 Stunden, sonst „am TT.MM. um HH:MM“ in der Zeitzone des Geräts; der Text ist so frisch wie die letzte Darstellung des Profils (kein Minutentakt). |
| FB-A10 | Leerzustände: Dokumente ohne Dokument bzw. Filter-Chip ohne Treffer (bei einer Suche ohne Treffer nichts); „Erstes Dokument hinzufügen“ öffnet den Import wie der FAB. Mitteilungen ohne Eintrag → Zeitplan-Tab. Offene Mängel ohne Karte → Ansicht „Gewerke“; die Zeile „Behobene Mängel“ bleibt darunter. Kosten ohne Budget, ohne Preis/Angebot, ohne Abschlag und ohne Ausgabe (`CostSummary.isEmpty`) zeigen nur den Leerzustand (der FAB bleibt); „Geldquelle hinzufügen“ öffnet Budget. Nur, wo wirklich nichts ist: die Demo bleibt gleich. |

## Referenzen und Goldens (≤ 1,5 % mittlere Kanalabweichung)

Nur die Pflicht-Markierung ändert die Standardansicht. Prototypen And… mit „ *“, Referenzen neu gerendert, Goldens neu aufgenommen:

| Screen | hell | dunkel | vorher (alter Golden gegen neue Vorlage) | Seite an Seite |
|---|---|---|---|---|
| Registrieren (51) | 0,91 % | 0,87 % | 0,92 % | [Registrieren_android.png](Registrieren_android.png) |
| ProjektAnlegen (35) | 1,00 % | 0,94 % | 1,00 % | [ProjektAnlegen_android.png](ProjektAnlegen_android.png) |
| MitgliedEinladen (37) | 0,82 % | 0,80 % | 0,82 % | [MitgliedEinladen_android.png](MitgliedEinladen_android.png) |
| FirmaHinzufuegen (49) | 0,98 % | 0,94 % | 0,98 % | [FirmaHinzufuegen_android.png](FirmaHinzufuegen_android.png) |
| Ausgabe (54) | 0,74 % | 0,71 % | 0,75 % | [Ausgabe_android.png](Ausgabe_android.png) |
| Abschlag (62) | 0,96 % | 0,93 % | 0,97 % | [Abschlag_android.png](Abschlag_android.png) |

Alle sechs sind M10-Zeilen (App-Goldens). Keine Zeile 1–34 ist betroffen (Mangel erfassen hat keine Pflichtfelder, FB-A5). Budget (56) hat keinen Stern und bleibt unverändert. Neu: `GalleryFeedback_light/dark` (Galerie, ohne Vorlage). Beim Aufnehmen umgeschrieben und zurückgesetzt: ProfilBearbeiten und GallerySettings (Avatar-Rendering, ohne Bezug).

## Tests

- `screens/FieldRulesTest`: Pflicht, E-Mail (auch optional), Passwort, Betrag (leer, falsch, optional), Anteil, Datum, Texte.
- `app/SyncTextTest`: Banner offline mit 3 / 1 / ohne, online 3 / 1 / keins; Profil-Zeile nie, gerade eben, Min., Std., Tag und Uhrzeit, Uhr rückwärts.
- `app/FailureTextsTest`: kein Netz (`IOException`, verschachtelt, Code fehlt), Server (408, 503, Appwrite 500), 429 und 404 ohne eigenen Text, Berechtigung (403, `user_unauthorized`), Anmeldung abgelaufen, sonst die Meldung des Aufrufers.
- `backend/AppwriteAuthMappingTest`: 500/503/408 → `ServerDown`.
- `app/FieldChecksScreenTest`: Konto erstellen – Fehler erst nach Verlassen, weg bei gültiger Eingabe, beim Speichern alle Fehler, Fokus ins erste fehlerhafte Feld, kein Aufruf; gesprochenes Label ohne Stern; leere Ausgabe nennt jedes Pflichtfeld inkl. Datum, Fokus; Budget darf leer bleiben, aber keinen falschen Betrag halten.
- `app/FeedbackUiTest` (MainActivity, echtes Projekt): Leerzustände Dokumente, Offene Mängel → Gewerke, Kosten → Budget, Mitteilungen → Zeitplan; Feldfehler ohne Toast und ohne Speichern; Banner mit der Zahl wartender Änderungen nur an der Tab-Wurzel; Profil-Zeile „Noch nicht synchronisiert“, dann „vor 5 Min.“; Demo ohne Banner und ohne Profil-Zeile.
- `app/FeedbackOfflineUiTest` (`TestOfflineApplication`): Banner „Offline. N Änderungen werden gesendet, …“.
- `app/RegisterUiTest`: das zu kurze Passwort steht am Feld, kein Toast.
- Snapshots: `M10Light/DarkSnapshotTest`, `M10DesignCheckTest`, `GalleryLight/DarkSnapshotTest` (neue Seite), `GalleryPageHeightTest`.
