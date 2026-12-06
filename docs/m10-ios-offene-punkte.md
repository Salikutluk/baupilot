# M10 · iOS · Offene Punkte

Laufprotokoll zu `docs/milestones/M10-ios.md` (Stand: Arbeitszweig, noch nicht fertig). Design und Snapshot-Regel: `docs/m10-design.md`.

## Stand

- Die 16 M10-Screens als `M10ScreenView(screen:)` (`ios/Baupilot/Screens/M10/M10Screens.swift`), aus den gemeinsamen Teilen der M10-Prototypen (Karten mit 46er-Zeilen, 48er-Felder, Hinweise, Aktionsleiste); Goldens unter `ios/BaupilotTests/Snapshots/Goldens/<Name>_<mode>.png` (`M10SnapshotTests`).
- Abweichung der Goldens von der Vorlage (hell): Konto 0,54 %, Leerzustand 0,63 %, Hilfe 0,74 %, Profil bearbeiten 0,98 %, Benachrichtigungen 1,21 %, Daten exportieren 1,36 %, Termine bearbeiten 1,36 %, Bauvorhaben anlegen 1,38 %, Gewerk-Menü 1,49 %; noch über 1,5 %: Beteiligte einladen 1,77 %, Firma hinzufügen 1,82 %, Bauvorhaben wechseln 1,95 %, Behobene Mängel 2,53 %, Nach Gewerk 2,62 %, Vorlagen 2,87 %, Anleitung 2,95 %.

## Entscheidungen

| # | Entscheidung | Begründung |
|---|---|---|
| I-D1 | Sieben textreiche Screens weichen mehr als 1,5 % von der Vorlage ab (hell/dunkel): Bauvorhaben wechseln 1,95/1,77 %, Beteiligte einladen 1,77/1,65 %, Firma hinzufügen 1,82/1,74 %, Behobene Mängel 2,53/2,22 %, Nach Gewerk 2,62/2,43 %, Vorlagen 2,87/2,58 %, Anleitung 2,94/2,66 %. Der Nutzer hat sie am 06.12.2026 im Projekt-Thread angenommen („those small ui differences are fine“). `M10SnapshotTests.acceptedAbove` hält je Screen den gemessenen Wert (auf 0,1 % aufgerundet) als Grenze; für alle übrigen gilt 1,5 %. Die Toleranz gegen die App-Goldens bleibt unverändert. | Ausnahme nur für diese sieben Screens; Ursache I-P1. |
| I-D2 | Route `AppRoute.m10(M10Screen)`. Einstiege an bestehenden Steuerelementen ohne sichtbare Änderung: Profilkarte → Profil bearbeiten (dessen Hinweis → Konto), Profil-Zeilen Projekt → Bauvorhaben wechseln, Beteiligte → Beteiligte einladen, Daten exportieren → Daten exportieren; „Vorlagen“ (Gewerke und Mängel), „Behobene Mängel“, „Anleitung“ (Fenster – Elemente), „Nach Gewerk“ (Dokumente), „…“ (Gewerk) → Gewerk-Menü → Termine bearbeiten / Firma hinzufügen; Leerzustand → Bauvorhaben anlegen / Abmelden. | Wie Android (M10A-D1, D7, D12). |

## Offene Punkte

- **I-P1:** Zeilen mit Untertitel (13 pt, `line-height: 1.35`) liegen gegenüber Chrome um etwa 1 pt anders (Titel tiefer, Zeilenabstand je Zeile +0,3 pt); einfache Verschiebungen verbessern einige Screens und verschlechtern andere. Nächster Schritt: Geometrie von `interText(.block/.greedy)` für 13/16 pt gegen eine Chrome-Messung kalibrieren.
- **I-P2:** Benachrichtigungen und Hilfe haben auf iOS noch keinen Einstieg (wie Android A-P1); Schreiben (Sichern, Anlegen, Einladen, Löschen) folgt mit dem Backend-Schritt S1.

## Verifikation

| Befehl | Ergebnis |
|---|---|
| `xcodebuild test -scheme Baupilot -destination 'platform=iOS Simulator,name=iPhone 15'` | `BaupilotTests` 908 Tests, davon die 68 bekannten roten `ScreenSnapshotTests` (Operator-Checkliste 2, unverändert), sonst 0 Fehler; `BaupilotUITests` 128/128 |
| `cd scripts && node --test test/` | 151/151 (Link-Abdeckung mit den iOS-Einträgen) |
| Neue Tests | `M10SnapshotTests` (hell/dunkel, Designprüfung), `M10UITests` (5) |
