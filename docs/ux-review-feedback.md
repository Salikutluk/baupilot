# UX-Review Gruppe E: Rückmeldungen und Zustände (Review-Punkte 17, 18, 19)

Auftrag des Nutzers (24.12.2026): „Implement your findings.“ und (25.12.2026 09:01 Berlin): „Can you tackle the bigger changes today?“ Gestapelt auf Gruppe D (Zeitplan).

Plattform-Entscheidungen, Golden-Abweichungen und Tests: [Android (FB-A1 …)](ux-review-feedback/android.md), [iOS (FB-I1 …)](ux-review-feedback/ios.md).

## Entscheidungen

### Punkt 19 – Leerzustände

| # | Entscheidung |
|---|---|
| FB-19a | Neue Design-System-Komponente „Leerzustand“: ein Satz (Textfarbe sekundär, zentriert in der Liste) und darunter eine Schaltfläche (Stil wie bestehende sekundäre Schaltflächen). Keine Illustration. Mit Galerie-Snapshot. |
| FB-19b | Dokumente ohne Dokumente: „Hier erscheinen Angebote, Rechnungen, Pläne und Fotos zu Ihrem Bauvorhaben.“ · „Erstes Dokument hinzufügen“ (öffnet den Dokumentimport). Mit aktivem Filter ohne Treffer: „Keine Dokumente in dieser Kategorie.“ · „Alle Dokumente zeigen“. |
| FB-19c | Mitteilungen leer: „Hier erscheinen Hinweise zu Terminen, Abnahmen und Nachrichten Ihrer Handwerker.“ · „Zum Zeitplan“. |
| FB-19d | Offene Mängel leer: „Keine offenen Mängel. Mängel, die Sie bei einer Abnahme erfassen, erscheinen hier.“ · „Zu den Abnahmen“. |
| FB-19e | Kosten ohne Geldquelle, Angebote und Zahlungen: „Hier sehen Sie Budget, Angebote und Zahlungen. Legen Sie zuerst eine Geldquelle an.“ · „Geldquelle hinzufügen“. |
| FB-19f | Leerzustände erscheinen nur, wenn wirklich nichts da ist; das Demo-Projekt hat überall Inhalt, seine Goldens bleiben gleich. |

### Punkt 18 – Prüfung direkt am Feld, ehrliche Fehlertexte

| # | Entscheidung |
|---|---|
| FB-18a | Formulare: Konto erstellen, Bauvorhaben anlegen, Ausgabe, Abschlag, Geldquelle, Mangel, Firma, Einladung. Pflichtfelder tragen „ *“ hinter dem Feldnamen. Pflichtfeld = Feld, das die bestehende Prüfung leer ablehnt. Ohne Pflichtfelder (Mangel erfassen; Android-Budget = „Geldquelle“, leer heißt 0 €) gibt es keine Markierung, Beträge werden trotzdem am Feld geprüft. Gilt „Vorname oder Nachname“, trägt keines der beiden einen Stern; der Fehler steht unter Vorname. |
| FB-18b | Fehler stehen unter dem Feld (Warnfarbe, Feldrahmen in Warnfarbe), sobald das Feld verlassen wird oder beim Speichern. Beim Speichern springt der Fokus ins erste fehlerhafte Feld (Screenreader liest den Fehler). Kein Alert für Feldfehler. Der Fehler verschwindet, sobald die Eingabe gültig ist. |
| FB-18c | Feldtexte: leer → „Bitte geben Sie <Feldname> ein.“ (Feldname wie im Label, z. B. „Bitte geben Sie einen Betrag ein.“ ist erlaubt, wenn die Grammatik es verlangt); Betrag → „Bitte geben Sie einen Betrag wie 1.250,00 ein.“; E-Mail → „Bitte geben Sie eine gültige E-Mail-Adresse ein.“; Passwort → die bestehende Regel als Satz („Mindestens N Zeichen.“); Datum → „Bitte wählen Sie ein Datum.“. Bestehende fachliche Prüfungen bleiben, nur ihr Ort ändert sich. |
| FB-18d | Netz- und Serverfehler (Meldung bleibt, wo sie heute steht, Alert oder Hinweis): kein Netz → „Keine Internetverbindung. Prüfen Sie Ihr Netz und versuchen Sie es erneut.“ · Server antwortet nicht (5xx, Zeitüberschreitung) → „Der Server antwortet gerade nicht. Versuchen Sie es in ein paar Minuten erneut.“ · keine Berechtigung (403) → „Dafür fehlt Ihnen die Berechtigung. Fragen Sie den Bauherrn.“ · Anmeldung abgelaufen (401) → „Ihre Anmeldung ist abgelaufen. Bitte melden Sie sich erneut an.“ Sonst die bestehende Meldung. Wo die heutige 403-Meldung genauer ist (z. B. „Nur ein Bauherr kann …“ beim Anlegen, „Einladen kann nur, wer …“), bleibt sie. Passwort ändern: 401 heißt dort „falsches aktuelles Passwort“, daher nur die Netz- und Servertexte. Die Unterscheidung nutzt die vorhandenen Fehlerarten der Backend-Schicht; kein neues Protokoll. |

### Punkt 17 – Sichtbarer Synchronisationsstand

| # | Entscheidung |
|---|---|
| FB-17a | Profil, nur in echten Projekten: stille Zeile „Zuletzt synchronisiert gerade eben“ / „… vor 5 Min.“ / „… vor 2 Std.“ / „… am 24.12. um 18:30“; nie synchronisiert: „Noch nicht synchronisiert“. Quelle: was die Sync-Schicht schon weiß (letzter erfolgreicher Abgleich). Schwellen: unter 1 Std. in Minuten, unter 24 Std. in Stunden, danach „am TT.MM. um HH:MM“ in der Zeitzone des Geräts; die Zeile aktualisiert sich beim Neuzeichnen des Profils, sie tickt nicht. |
| FB-17b | Schmales Banner oben auf den Hauptscreens (Tabs), nur wenn offline oder Änderungen warten. Offline mit wartenden Änderungen: „Offline. 3 Änderungen werden gesendet, sobald Sie wieder Netz haben.“ (Einzahl „1 Änderung wird gesendet …“). Offline ohne wartende: „Offline. Änderungen werden gesendet, sobald Sie wieder Netz haben.“ Online, aber noch wartend: „3 Änderungen werden gesendet …“ (Einzahl „1 Änderung wird gesendet …“). Neue Design-System-Komponente mit Galerie-Snapshot; Screenreader liest es als Status. |
| FB-17c | Das Sync-Protokoll ändert sich nicht. Im Demo-Projekt nie ein Banner und keine Profilzeile (Goldens bleiben). |

## Screens und Referenzen

Sichtbare Änderung im Standardzustand nur durch die Pflicht-Markierung „ *“ (FB-18a) in den genannten Formularen: deren Prototypen, Referenzen und Goldens werden erneuert (Regel wie bisher: höchstens 1,5 % gegen die neue Vorlage; Android-Zeilen 1–34 mit direktem Vergleich 0,5 % – schafft ein Screen das nicht, bleibt dort die Markierung weg und steht unter „Offene Entscheidungen“). Leerzustand und Banner: Galerie-Snapshots, keine eigenen Screen-Referenzen.

## Präzisierungen nach der iOS-Umsetzung

- FB-18c: Datumsfelder (Ausgabe „Datum“, Abschlag „Bezahlt am“) sind immer vorbelegte Auswahlfelder und nehmen keinen Fokus; ihr Fehler wird nur angesagt.
- FB-18d: 429 und andere nicht genannte Codes behalten ihre heutige Meldung.
- FB-19b: Eine Suche ohne Treffer zeigt keinen Leerzustand; nur ein Kategorie-Filter ohne Treffer zeigt „Alle Dokumente zeigen“.
- FB-17: Der Zeitpunkt liegt im lokalen Sync-Zustand unter `lastSyncAt` und wird beim Abmelden gelöscht.
- iOS: „Beteiligte einladen“ (1,77 / 1,65 %) und „Firma hinzufügen“ (1,82 / 1,74 %) liegen über 1,5 %, aber unter den vom Nutzer am 06.12.2026 akzeptierten Werten (1,8 / 1,9 %, `acceptedAbove`); der Stern ändert daran nichts, die Werte bleiben unverändert.

## Offene Entscheidungen

- Feldfehler in der Fehlerfarbe des Systems (Android M3 `error`) statt der in FB-18b genannten Warnfarbe: die Warnfarbe wirkt als Rahmen bräunlich. Bitte bestätigen.
- „Offline“ kommt aus dem Netzstatus der Plattform, nicht aus der Sync-Schicht. Wartende Änderungen zählen nur Einträge im Zustand „wartet“; endgültig fehlgeschlagene oder geparkte Einträge erscheinen nicht im Banner. Sollen fehlgeschlagene sichtbar werden, braucht es einen eigenen Hinweis. → Entschieden am 27.12.2026: [ux-review-2-erster-start.md](ux-review-2-erster-start.md) ES-8/ES-9 (fehlgeschlagene mit „Erneut senden“, geparkte weiter nicht).
- Neuer Text, im Review nicht genannt: „Bitte geben Sie einen Anteil wie 30 % ein.“ (nach dem Muster des Betrag-Fehlers).
- Banner ohne Symbol: unter den vorhandenen Prototyp-Symbolen gibt es keine Wolke. Farbe und Text tragen die Bedeutung.
- iOS: Das Banner färbt die Statusleiste und schiebt die Tab-Wurzel nach unten; auf der Übersicht rutscht „Kosten“ dann unter den sichtbaren Bereich.
- iOS: Der Sync-Stand wird einmal pro Sekunde abgefragt, weil der lokale Speicher keine Beobachtung anbietet.
- Profil-Zeile (13, gedämpft, unter der letzten Gruppe): kein Platz im Prototyp festgelegt; bitte bestätigen.
