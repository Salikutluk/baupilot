# Fragen zum Bauvorhaben (Onboarding) und optionale Gewerke

Wunsch des Nutzers (24.12.2026): „Today we have a fix Timeline schedule, that is there out of the box. I was thinking about a first onboarding guide. Asking the user like do you have a Keller? If no are there any Erdarbeiten? If no, that steps doesn't need to be in the timeline. As well es asking if the user plans to install a PV Anlage. etc. He should also be able to mark things like that as optional.“

Design: https://claude.ai/artifact/LuTF7RhUDSXFi4c6vCydja – freigegeben vom Nutzer am 24.12.2026 12:18 (Berlin): „Go with your recommendations and proposes“. Damit gelten alle vier Punkte der Seite: (1) Bedeutung von optional wie unten, (2) die zwei Backend-Felder, (3) Gewerk-Menü (Screen 47) bekommt die neue Zeile, die Vorlage wird neu gerendert, (4) fünf Fragen, ohne Heizung und Eigenleistung.

## Ablauf

1. „Bauvorhaben anlegen“ (bestehend) → Server legt das Projekt an.
2. Neu: **Fragen zum Bauvorhaben** (Screen 65, `project/new/questions`), eine Frage pro Seite, „Frage n von N“ (nur gestellte Fragen: N = 4 nach „Ja, mit Keller“, sonst 5; UX-31), „Später“ auf Frage 1 und „Zurück“ ab Frage 2 (UX-34), „Überspringen“ (= heutiger Standard-Zeitplan).
3. Neu: **Ihr Zeitplan** (Screen 66, `project/new/plan`): Gewerke in Reihenfolge, „Optional“-Markierung, „Nicht im Zeitplan“, „Zeitplan übernehmen“ → Übersicht.

Nur für neue Projekte. Bestehende Projekte und das Demo-Projekt bleiben, wie sie sind; dort geht alles über Zeitplan „+“, Gewerk löschen und das neue „Als optional markieren“.

## Fragen und Wirkung

| # | Frage | Antworten → Wirkung |
|---|---|---|
| 1 | Bekommt Ihr Haus einen Keller? | Ja, mit Keller → Erdarbeiten fest, Frage 2 entfällt, Prüfpunkt Kellerabdichtung bleibt · Nein, auf Bodenplatte („Keine Kellerabdichtung zu prüfen“) → Frage 2, Prüfpunkt Kellerabdichtung ausgeblendet · Noch offen („Kellerabdichtung bleibt vorerst in den Abnahmen“) → Frage 2 |
| 2 | Vergeben Sie die Erdarbeiten an eine eigene Firma? (nur ohne Keller / offen) | Ja, eigene Firma → fest · Nein, macht die Rohbaufirma mit → Erdarbeiten fallen weg, folgende Gewerke rücken um deren Dauer nach vorn · Weiß ich noch nicht → optional |
| 3 | Welche Dachform ist geplant? | Steildach → Zimmerer + Dachdecker · Flachdach → Zimmerer fällt weg · Noch offen → Zimmerer optional |
| 4 | Planen Sie eine Photovoltaik-Anlage? | Ja → Photovoltaik nach Dachdecker, fest · Nein → nichts · Vielleicht später → optional |
| 5 | Was gehört noch dazu? | Je Zeile Ja / Vielleicht / Nein (Vielleicht = optional): Außenanlagen (Standard Ja), Bodenleger, Trockenbau, Küche, Treppe (Standard Nein) |

Einordnung neuer Gewerke (je 1 Monat, schieben nichts): Photovoltaik nach Dachdecker, Trockenbau nach Elektro, Treppe nach Estrich, Bodenleger nach Maler, Küche nach Maler.

## Optionale Gewerke

- Im Zeitplan gestrichelter Balken ohne Füllung, Legende „Optional“ nur wenn es eins gibt (Demo-Zeitplan bleibt pixelgleich).
- Zählen nicht zu Phase n von N und Fortschritt; nicht in der Kostenprognose.
- „Jetzt anfragen“, Angebote, Dokumente, Abnahmen funktionieren normal (man will oft erst Angebote, um zu entscheiden).
- Gewerk-Menü (Screen 47, geändert): neue Zeile „Als optional markieren“ bzw. „Fest einplanen“.

## Daten

- `trades.optional` (boolean, Standard false) – neue Spalte, Schemaänderung im Backend.
- `projects.basement` („yes“ / „no“ / „open“, leer = unbekannt) – blendet bei „no“ den Rohbau-Prüfpunkt Kellerabdichtung aus.
- Die übrigen Antworten werden nicht gespeichert; das Ergebnis sind die Gewerke selbst.

## Umsetzung

Texte und Zähler seit dem UX-Review geändert (UX-30 … UX-34, [ux-review-fixes.md](ux-review-fixes.md)). Kleine Entscheidungen, Golden-Abweichungen und Tests je Plattform: [Android (HF-A1 …)](haus-fragen/android.md), [iOS (HF-I1 …)](haus-fragen/ios.md). Die 12×20-Zurück-Pfeile der iOS-Prototypen 65/66 stehen in `scripts/icons.json` unter `nonIcons` (iOS nutzt die gemeinsame BackBar, HF-I4).
