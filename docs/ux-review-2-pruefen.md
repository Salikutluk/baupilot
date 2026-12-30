# UX-Review 2 · P8: „Prüfungen“ statt „Abnahmen“ (Punkt 28)

Stand 29.12.2026. Eigener PR, damit der Nutzer ihn für sich allein annehmen oder ablehnen kann.

## Regel

- **„Prüfung/Prüfungen“** heißt alles, was der Bauherr selbst prüft: der Tab, seine Titel und Zurück-Beschriftungen, das Fällig-Badge, „Heute wichtig“, Leer-Zustände, Hinweise und Fragen, die auf diese Prüfungen verweisen.
- **„Abnahme“** bleibt nur für die rechtliche Abnahme am Ende eines Gewerks: „Abnahme abschließen“ (Unterschrift), der Vorbehalt-Satz, das Abnahmeprotokoll, das Abnahme-Datum in „Termine bearbeiten“ und „Erinnerung vor der Abnahme“, die Zahlungen „Nach Abnahme“/„Nach der Abnahme …“, „Beauftragt · Abnahme offen“ (Kosten), „Pflicht vor Abnahme“, „von der Planung bis zur Abnahme“ (Anmeldung) und Fachbegriffe in Checklisten („Abnahme jeweils vor dem Betonieren“).
- Nur Texte. Bezeichner, Datenschlüssel, Routen und Dateinamen (`AbnGewerke`, `inspections`, `nav_tab_acceptance` …) bleiben. Kommentare und `<title>` der Prototypen bleiben.
- Plural als Tab-Name, wie die anderen Tabs (Übersicht, Zeitplan, Kosten, Dokumente): „Prüfungen“.

## Geänderte Texte (Prototyp, Android, iOS)

| Vorher | Nachher |
|---|---|
| Abnahmen (Tab, Titel, Zurück, Fixture `label`) | Prüfungen |
| Abnahmen, Bauvorhaben wechseln, aktuell … (Android-Kopf) | Prüfungen, Bauvorhaben wechseln, aktuell … |
| Abnahmen, N fällig (Badge, gesprochen) | Prüfungen, N fällig |
| Abnahme fällig: Fenster & Türen | Prüfung fällig: Fenster & Türen |
| Abnahmen, Zahlungen, Belegreife | Prüfungen, Zahlungen, Belegreife |
| Danach richten wir Zeitplan und Abnahmen aus. … | Danach richten wir Zeitplan und Prüfungen aus. … |
| Kellerabdichtung bleibt vorerst in den Abnahmen | Kellerabdichtung bleibt vorerst in den Prüfungen |
| … Prüfpunkte für die Abnahme legen Sie selbst an. | … Prüfpunkte legen Sie in der Prüfung selbst an. |
| … verschwindet aus Zeitplan, Kosten und Abnahmen. … | … verschwindet aus Zeitplan, Kosten und Prüfungen. … |
| bleibt, weil Abnahmen erfasst sind | bleibt, weil Prüfungen erfasst sind |
| Hier erscheinen Hinweise zu Terminen, Abnahmen und Nachrichten Ihrer Handwerker. | … Terminen, Prüfungen und Nachrichten … |
| Keine offenen Mängel. Mängel, die Sie bei einer Abnahme erfassen, erscheinen hier. | … bei einer Prüfung erfassen … |
| Zu den Abnahmen | Zu den Prüfungen |

Die Zurück-Beschriftung „Abnahme“ in „Eigener Prüfpunkt“ (iOS) bleibt: Sie führt zurück zu „Abnahme abschließen“.

## Referenzen

Neu gezeichnet mit `scripts/render-prototype` (alle Prototypen mit geänderten Texten und alle, die sie einbinden): siehe PR. „Erd“ und „Zimmerer“ (iOS) waren schon vorher nicht genau reproduzierbar (frisch gezeichnet 4,45 % / 4,02 % Abweichung zur alten Referenz bei unverändertem Prototyp); ihre neuen Referenzen enthalten diese Verschiebung mit.

Bildschirme, deren App-Golden nach dem Neuzeichnen über der Grenze liegt, gehen erst nach der Entscheidung des Nutzers ins Repo (Vorgabe vom 28.12.2026).

**Messung 29.12.2026** (mittlere Abweichung Golden ↔ Referenz bzw. Zustandsbild, vor → nach P8): 20 Zustandsbilder unter `docs/ux-review-2/{erster-start,felder}/zustaende/` mit derselben Konstante neu gezeichnet (Home_Schritte, Home_Beispiel, Home_SyncFehler, ProjektWechseln_Beispiel, BehobenMarkieren_Foto); HausFragen_Frage6/7 unverändert. App-Goldens neu aufgenommen: Android 42, iOS 60 (inkl. Galerie). **Kein Screen über seiner Grenze.** Alle Werte bleiben innerhalb von ± 0,02 Prozentpunkten, außer iOS Erd 0,70 → 1,44 (hell) / 0,64 → 1,34 (dunkel) und iOS Zimmerer 0,60 → 1,28 / 0,55 → 1,20, beide durch die alte, nicht reproduzierbare Referenz (siehe oben) und unter 1,5 %. Höchste Werte gegen ihre eigene Grenze: iOS SanUebersicht 3,14 (3,15), AbnMaengel 2,51 (2,55), Rohbau 2,50 (2,50); Android AbnMaengel 1,96 (2,00), Home_SyncFehler 1,85 (1,90), Home_Beispiel 1,79 (1,80).

Tests: Android `:app:testDebugUnitTest :app:compileReleaseKotlin` 1602 Tests, 0 Fehler. iOS BaupilotTests 1156 Tests, 0 Fehler. Skripte: `node --test` 151/151, `gen-tokens --check`, `gen-icons --check`, `lint-hex`, `design-freeze --check` (604 Dateien).

## Offen

- Backend-Texte (Push, E-Mail) nicht geändert (`backend/` bleibt in diesem PR unberührt).
