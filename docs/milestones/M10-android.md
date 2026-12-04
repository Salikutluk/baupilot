# M10 · Android · Neue Screens & Prüfinhalte

**Ziel:** Jede Zeile und jede Schaltfläche der Android-App führt zu echtem Inhalt: Prüfinhalte für alle Gewerke, Projekte anlegen und teilen, Profil, Vorlagen und die übrigen fehlenden Screens.

**Voraussetzung:** M8 · Android abgeschlossen. Darf parallel zu M9 · Android laufen (Entscheidung des Nutzers vom 01.12.2026); N6 erst nach W4 aus M9. M10 · iOS ist keine Voraussetzung, aber die Design-Aufgaben sind gemeinsam.

**Umfang:** `android/`, `design/` (nur neue Dateien, bestehende Prototypen und Referenzen bleiben unverändert), `fixtures/` (nur erweitern), das gemeinsame Appwrite-Backend (nur erweitern), `scripts/link-coverage.json` und `docs/m10-android-offene-punkte.md`. Nichts unter `ios/` ändern.

**Grundlage:** Plan vom 01.12.2026, Phase 3 und S1/S4. Standardantworten des Nutzers: Q1 Claude entwirft die Prüfinhalte, der Nutzer prüft sie fachlich. Q6 Ein Nutzer kann mehrere Projekte haben; der Bauherr legt an und lädt ein. Q7 Vorlagen sind zuerst Mängeltexte. Q8 Das Gewerk-Menü hat „Termine bearbeiten“, „Firma hinzufügen“, „Gewerk löschen“.

## Aufgaben

### Design (gemeinsam mit iOS; überspringen, was schon besteht)

- [ ] Neue Prototyp-Dateien unter `design/prototype/` im Stil der bestehenden (`Ios*.dc.html` und `And*.dc.html`, hell und dunkel), nur mit Tokens aus `design/tokens.json`: Projekt anlegen, Projekt wechseln, Mitglied einladen, Profil bearbeiten, Einstellungen (Konto, Benachrichtigungen, Datenexport, Hilfe), Vorlagen, Behobene Mängel, Anleitung, Dokumente nach Gewerk, Gewerk-Menü mit „Termine bearbeiten“ und „Firma hinzufügen“, Leerzustand ohne Projekt.
- [ ] Referenzbilder (1170 × 2532 px) mit der bestehenden Pipeline erzeugen; Zeilen 35 ff. in `design/screens.md`.
- [ ] **Visuelle Freigabe durch den Nutzer**, bevor ein neuer Screen gebaut wird. Bis dahin nur Inhalte und Backend.

### Inhalte (gemeinsam)

- [ ] **N1 Prüfinhalte:** Prüfschritte, Grenzwerte und Hinweise für alle Elemente, Räume und Prüfungen, die heute ohne Ziel sind (Fenster F1 bis F9, Rohbau, Elektro, Sanitär, Estrich, Fliesen, Maler; rund 45 Zeilen). Entwurf nach gängiger Praxis (DIN-Normen, VOB/C), je Eintrag mit Quelle. In `fixtures/` als Erweiterung, mit den bestehenden Screen-Typen (Prüfschritt, Raumprüfung, Maße, Gefälle, Objekte, Fliesen, Maler). Statuszeile „fachlich geprüft am …“ erst nach Prüfung durch den Nutzer.
- [ ] **N2 Gewerke:** Gewerk-Detail und Zeitplan-Daten für jedes Gewerk, nicht nur Estrich; „Fliesen & Maler“ im Zeitplan und alle Gewerk-Links öffnen ihr Ziel.
- [ ] **N7 Anleitung:** Hilfetext je Prüfung, aus N1 abgeleitet.

### Backend (gemeinsam; überspringen, was schon besteht)

- [ ] **S1 Isolation je Projekt (R23):** ein Appwrite-Team je Projekt, `rowSecurity: true`, Zeilenrechte über das Projekt-Team; die Rollen-Teams bleiben für Rollenrechte. Migration der bestehenden Zeilen. Muss vor N3 live sein.
- [ ] Projekt anlegen (nur Rolle `bauherr`), Einladung per E-Mail (Appwrite Team-Einladung), Annahme über Deep Link.
- [ ] Neue Tabelle `templates` (`id`, `kind` = `defect`, `title`, `text`), je Projekt.

### Android-App

- [ ] **N3 Projekte:** Projekt anlegen (Onboarding nach dem ersten Login und „Bauvorhaben anlegen“ im Login), Projekt wechseln, Mitglieder einladen. Alle Lesemodelle filtern nach dem aktiven Projekt.
- [ ] **S4 Leerzustand (R26):** Ohne Projekt zeigt die App den neuen Leerzustand mit „Bauvorhaben anlegen“.
- [ ] **N4 Profil:** „Bearbeiten“ bzw. die Profilkarte öffnet „Profil bearbeiten“; die Einstellungszeilen öffnen ihre Unterseiten; Datenexport erzeugt ein ZIP der Projektdaten zum Teilen.
- [ ] **N5 Vorlagen:** „Vorlagen“ in Abnahmen und Mängel öffnet die Vorlagenliste; im Formular „Mangel erfassen“ lässt sich eine Vorlage einsetzen.
- [ ] **N6 Behobene Mängel:** „Behobene Mängel“ öffnet die Liste mit Behebungsdatum (braucht W4 aus M9).
- [ ] **N8 Dokumente:** „Nach Gewerk“ gruppiert die Liste; die Hinweiskarte öffnet die Rechnungen.
- [ ] **N9 Gewerk-Menü:** „…“ öffnet das Menü mit den drei Aktionen; „Gewerk löschen“ mit Systembestätigung.
- [ ] Alle restlichen Platzhalter aus `scripts/link-coverage.json` haben ein Ziel oder stehen begründet im Bericht.

## Abnahmekriterien

- [ ] Die 68 bestehenden Android-Snapshots bleiben unverändert grün; jeder neue Screen hat hell und dunkel ein Referenzbild und einen grünen Snapshot-Test mit denselben Toleranzen.
- [ ] Ein zweiter Nutzer in einem anderen Projekt sieht keine Zeile und keine Datei des ersten (Test gegen das Testprojekt, Operator).
- [ ] Jede Zeile der Übersichten und jede Schaltfläche führt zu einem Ziel oder ist im Bericht begründet; `scripts/link-coverage.json` belegt es mit Android-UI-Tests.
- [ ] Prüfinhalte N1 tragen die Statuszeile der fachlichen Prüfung durch den Nutzer.
- [ ] Volle Android-Suite grün; Bericht `docs/m10-android-offene-punkte.md`.

## Auftrag an Claude Code

```text
Arbeite docs/milestones/M10-android.md ab. Ändere nichts unter ios/. Bestehende Prototypen und Referenzbilder bleiben unverändert; neue Screens erst nach der visuellen Freigabe des Nutzers bauen.
```
